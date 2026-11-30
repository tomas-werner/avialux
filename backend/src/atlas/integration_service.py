"""Trusted-service integration layer; PostgreSQL keeps its own RLS and triggers.

SQLite paths reproduce business transitions/audit for application tests only.
No fiscal engine, legal certification or Monte Carlo engine is implemented here.
"""
from datetime import date, datetime
from decimal import Decimal
import csv
import hashlib
import io
import json
from typing import Any
from uuid import UUID, uuid4

from fastapi import HTTPException
from pydantic import ValidationError
from sqlalchemy import func, select, text, update
from sqlalchemy.orm import Session

from . import integration_models as M
from . import integration_schemas as S
from .calculations import CATEGORIES, COLUMNS, InvalidCSV, MAX_CSV_BYTES, compute, parse_csv
from .db import aware_utc, utcnow
from .models import Analysis, AppUser, Company, CompanyAccess, Membership
from .security import Principal, authorized_company, require_active_company, require_organization
from .service import safe_csv_text

CAPABILITIES = {
    'analyst': {'read','write','submit','export'},
    'reviewer': {'read','review','export'},
    'director': {'read','write','submit','approve','publish','export'},
    'associate': {'read','export'},
}
RESOURCES = {
    'sections': M.ModuleSection, 'metrics': M.MetricValue, 'checks': M.QualityCheck,
    'balance': M.BalanceLine, 'risks': M.RiskItem, 'obligations': M.LegalObligation,
    'funding': M.FundingOption, 'scenarios': M.PlanningScenario, 'scenario_values': M.ScenarioValue,
}
RESOURCE_MODULES = {'balance': {'collecte','retraitements'}, 'risks': {'risques'},
                    'obligations': {'juridique_fiscal'}, 'funding': {'ingenierie'},
                    'scenarios': {'fpa'}, 'scenario_values': {'fpa'}}
INPUT_TABLES = {'version_source','version_dependency','import_batch','balance_line','module_section',
                'planning_scenario','scenario_value','risk_item','legal_obligation','funding_option','legacy_analysis_binding'}
PEDAGOGICAL_ENGINE = 'atlas-normalized-balance'


def fail(status: int, code: str, message: str):
    raise HTTPException(status, {'code': code, 'message': message})


def is_postgres(db: Session) -> bool:
    return db.get_bind().dialect.name == 'postgresql'


def check_revision(actual: int, expected: int):
    if actual != expected:
        fail(409, 'revision_conflict', 'La révision a changé ; rechargez les données avant de réessayer.')


def json_value(value):
    if isinstance(value, Decimal): return format(value, 'f')
    if isinstance(value, datetime): return aware_utc(value).isoformat()
    if isinstance(value, (date, UUID)): return str(value)
    if isinstance(value, dict): return {str(k): json_value(v) for k, v in value.items()}
    if isinstance(value, (list, tuple)): return [json_value(v) for v in value]
    return value


def serialize(row):
    return {column.name: json_value(getattr(row, column.name)) for column in row.__table__.columns}


def common(actor: Principal, company: Company | None = None, version=None):
    now = utcnow()
    data = dict(id=str(uuid4()), organization_id=actor.organization_id, revision=1,
                created_by=actor.user_id, updated_by=actor.user_id, created_at=now, updated_at=now)
    if company is not None: data['company_id'] = company.id
    if version is not None:
        data.update(company_id=version.company_id, period_id=version.period_id,
                    module_id=version.module_id, version_id=version.id)
    return data


def scoped(model, actor, company=None, version=None):
    query = select(model).where(model.organization_id == actor.organization_id)
    if company is not None: query = query.where(model.company_id == company.id)
    if version is not None:
        query = query.where(model.company_id == version.company_id, model.period_id == version.period_id,
                            model.module_id == version.module_id, model.version_id == version.id)
    return query


def allowed_actions(db: Session, actor: Principal, company: Company, module_id: str) -> set[str]:
    if actor.role == 'associate' and module_id != 'reporting': return set()
    enabled = db.execute(select(M.OrganizationModule.enabled).where(
        M.OrganizationModule.organization_id == actor.organization_id,
        M.OrganizationModule.module_id == module_id)).scalar_one_or_none()
    if not enabled: return set()
    actions = set(db.execute(select(M.ModulePermission.action).where(
        M.ModulePermission.organization_id == actor.organization_id,
        M.ModulePermission.company_id == company.id, M.ModulePermission.user_id == actor.user_id,
        M.ModulePermission.module_id == module_id, M.ModulePermission.active.is_(True))).scalars())
    return actions & CAPABILITIES.get(actor.role, set())


def require_module_access(db: Session, actor: Principal, company: Company, module_id: str, action: str = 'read'):
    """Call after authorized_company; also usable for the historical HTTP routes."""
    require_organization(actor, company.organization_id)
    assignment = db.execute(select(CompanyAccess.user_id).where(
        CompanyAccess.organization_id == actor.organization_id, CompanyAccess.company_id == company.id,
        CompanyAccess.user_id == actor.user_id)).scalar_one_or_none()
    actions = allowed_actions(db, actor, company, module_id)
    if assignment is None or action not in actions or ('read' not in actions):
        fail(403, 'module_forbidden', 'Le module ou cette action ne fait pas partie de vos autorisations.')


def require_director(actor):
    if actor.role != 'director': fail(403, 'director_only', 'Cette opération est réservée à la direction.')


def load_period(db, actor, company, period_id, *, write=False):
    period = db.execute(scoped(M.FiscalPeriod, actor, company).where(M.FiscalPeriod.id == str(period_id))).scalar_one_or_none()
    if period is None: fail(404, 'period_not_found', 'Période introuvable dans cette société.')
    if write:
        require_active_company(company)
        if period.status != 'open': fail(409, 'period_closed', 'La période est fermée ; la direction doit la rouvrir.')
    return period


def load_version(db, actor, company, period_id, module_id, version_id, *, edit=False, expected=None, lock=False):
    require_module_access(db, actor, company, module_id, 'write' if edit else 'read')
    period = load_period(db, actor, company, period_id, write=edit)
    query = scoped(M.ModuleVersion, actor, company).where(
        M.ModuleVersion.period_id == period.id, M.ModuleVersion.module_id == module_id,
        M.ModuleVersion.id == str(version_id))
    if actor.role == 'associate': query = query.where(M.ModuleVersion.status == 'published')
    if lock: query = query.with_for_update()
    version = db.execute(query).scalar_one_or_none()
    if version is None: fail(404, 'version_not_found', 'Version introuvable ou non accessible.')
    if expected is not None: check_revision(version.revision, expected)
    if edit and (version.status != 'draft' or version.prepared_by != actor.user_id):
        fail(409 if version.status != 'draft' else 403, 'version_locked', 'Seul l’auteur peut modifier sa version en brouillon.')
    return version


def audit_sqlite(db, actor, row, operation):
    if is_postgres(db): return
    db.add(M.IntegrationAuditEvent(id=str(uuid4()), organization_id=actor.organization_id,
        company_id=getattr(row, 'company_id', None), actor_id=actor.user_id, actor_role=actor.role,
        entity_table=row.__tablename__ if hasattr(row, '__tablename__') else row.__table__.name,
        entity_id=row.id, operation=operation, occurred_at=utcnow(),
        details={'revision': row.revision, 'module_id': getattr(row,'module_id',None),
                 'version_id': getattr(row,'version_id',None)}))
    db.flush()


def event_sqlite(db, actor, version, old_status=None, *, created=False, comment=''):
    if is_postgres(db): return
    db.add(M.VersionEvent(id=str(uuid4()), organization_id=version.organization_id,
        company_id=version.company_id, period_id=version.period_id, module_id=version.module_id,
        version_id=version.id, revision=version.revision, content_revision=version.content_revision,
        event_kind='created' if created else 'state_changed' if old_status != version.status else 'edited',
        from_status=old_status, to_status=version.status, actor_id=actor.user_id, actor_role=actor.role,
        occurred_at=utcnow(), comment=comment, content_sha256=version.content_sha256))
    db.flush()


def refresh_version(db, version):
    db.expire(version)
    db.refresh(version)
    return version


def child_changed(db, actor, version, row, operation, *, input_changed):
    db.flush()
    if is_postgres(db):
        refresh_version(db, version)
    else:
        previous = version.status
        version.revision += 1
        version.content_revision += int(input_changed)
        version.content_sha256 = None
        version.updated_at, version.updated_by = utcnow(), actor.user_id
        db.flush()
        event_sqlite(db, actor, version, previous)
        audit_sqlite(db, actor, row, operation)


def insert_child(db, actor, company, version, model, values, *, input_changed=None):
    values = {**common(actor, company, version), **values}
    row = model(**values)
    db.add(row)
    if input_changed is None: input_changed = model.__table__.name in INPUT_TABLES
    child_changed(db, actor, version, row, 'INSERT', input_changed=input_changed)
    return row


def update_child(db, actor, version, row, values, *, input_changed=None):
    for key, value in values.items(): setattr(row, key, value)
    row.revision += 1
    row.updated_by, row.updated_at = actor.user_id, utcnow()
    if input_changed is None: input_changed = row.__table__.name in INPUT_TABLES
    child_changed(db, actor, version, row, 'UPDATE', input_changed=input_changed)
    return row


def list_periods(db, actor, company):
    return [serialize(p) for p in db.execute(scoped(M.FiscalPeriod, actor, company).order_by(M.FiscalPeriod.start_date.desc())).scalars()]


def create_period(db, actor, company, body):
    require_director(actor); require_active_company(company)
    if body.currency != company.currency: fail(422,'currency_mismatch','La devise doit correspondre à celle de la société.')
    row = M.FiscalPeriod(**common(actor, company), **body.model_dump(), status='open')
    db.add(row); db.flush(); audit_sqlite(db, actor, row, 'INSERT')
    return serialize(row)


def patch_period(db, actor, company, period_id, body):
    require_director(actor); require_active_company(company)
    row = load_period(db, actor, company, period_id)
    check_revision(row.revision, body.expected_revision)
    data = body.model_dump(exclude_unset=True, exclude={'expected_revision'})
    if not data or any(value is None for value in data.values()): fail(422,'invalid_period','Renseignez un libellé ou un état valide.')
    for key, value in data.items(): setattr(row,key,value)
    row.revision += 1; row.updated_at, row.updated_by = utcnow(), actor.user_id
    db.flush(); audit_sqlite(db,actor,row,'UPDATE')
    return serialize(row)


def modules(db, actor, company):
    activations = {row.module_id: row for row in db.execute(scoped(M.OrganizationModule,actor)).scalars()}
    result=[]
    for item in db.execute(select(M.ModuleCatalog).order_by(M.ModuleCatalog.position)).scalars():
        activation=activations.get(item.module_id)
        result.append({**serialize(item), 'enabled': bool(activation and activation.enabled),
                       'revision': activation.revision if activation else 0,
                       'actions': sorted(allowed_actions(db,actor,company,item.module_id))})
    return result


def module_members(db, actor, company):
    require_director(actor)
    rows=db.execute(select(Membership.user_id,Membership.role,AppUser.name).join(AppUser,AppUser.id==Membership.user_id).join(
        CompanyAccess,(CompanyAccess.organization_id==Membership.organization_id)&(CompanyAccess.user_id==Membership.user_id)
    ).where(Membership.organization_id==actor.organization_id,CompanyAccess.organization_id==actor.organization_id,
            CompanyAccess.company_id==company.id,Membership.active.is_(True),AppUser.active.is_(True)).order_by(AppUser.name)).all()
    return [dict(user_id=row.user_id,role=row.role,name=row.name) for row in rows]


def permissions(db, actor, company):
    require_director(actor)
    return [serialize(p) for p in db.execute(scoped(M.ModulePermission,actor,company).order_by(M.ModulePermission.user_id,M.ModulePermission.module_id,M.ModulePermission.action)).scalars()]


def set_permissions(db, actor, company, body):
    require_director(actor); require_active_company(company)
    member=next((m for m in module_members(db,actor,company) if m['user_id']==str(body.user_id)),None)
    if member is None: fail(422,'invalid_member','Choisissez un membre actif déjà affecté à cette société.')
    caps=CAPABILITIES[member['role']]
    if not set(body.actions)<=caps or (member['role']=='associate' and body.module_id!='reporting' and body.actions):
        fail(422,'role_capability','Ces actions dépassent les capacités du rôle sélectionné.')
    activation=db.execute(scoped(M.OrganizationModule,actor).where(M.OrganizationModule.module_id==body.module_id)).scalar_one_or_none()
    if activation is None: fail(404,'module_not_configured','Le module n’est pas configuré pour cette organisation.')
    existing=list(db.execute(scoped(M.ModulePermission,actor,company).where(
        M.ModulePermission.user_id==str(body.user_id),M.ModulePermission.module_id==body.module_id).with_for_update()).scalars())
    if {row.id:row.revision for row in existing} != body.expected_revisions:
        fail(409,'revision_conflict','Les autorisations ont changé ; rechargez la matrice.')
    by_action={row.action:row for row in existing}
    for action in sorted(set(by_action)|set(body.actions)):
        active=action in body.actions
        row=by_action.get(action)
        if row is None:
            row=M.ModulePermission(**common(actor,company),user_id=str(body.user_id),module_id=body.module_id,action=action,active=active)
            db.add(row);db.flush();audit_sqlite(db,actor,row,'INSERT')
        elif row.active != active:
            row.active=active;row.revision+=1;row.updated_by=actor.user_id;row.updated_at=utcnow()
            db.flush();audit_sqlite(db,actor,row,'UPDATE')
    return permissions(db,actor,company)


def patch_module(db,actor,module_id,body):
    require_director(actor)
    row=db.execute(scoped(M.OrganizationModule,actor).where(M.OrganizationModule.module_id==module_id).with_for_update()).scalar_one_or_none()
    if row is None: fail(404,'module_not_configured','Module non configuré.')
    check_revision(row.revision,body.expected_revision)
    row.enabled=body.enabled;row.revision+=1;row.updated_at=utcnow();row.updated_by=actor.user_id
    db.flush();audit_sqlite(db,actor,row,'UPDATE')
    return serialize(row)


def preferences(db,actor):
    row=db.execute(scoped(M.UiPreference,actor).where(M.UiPreference.user_id==actor.user_id)).scalar_one_or_none()
    return serialize(row) if row else None


def save_preferences(db,actor,body):
    row=db.execute(scoped(M.UiPreference,actor).where(M.UiPreference.user_id==actor.user_id).with_for_update()).scalar_one_or_none()
    data=dict(preferences=body.preferences.model_dump(),theme=body.theme,locale=body.locale)
    if row is None:
        if body.expected_revision is not None: fail(409,'revision_conflict','Aucune préférence ne correspond à cette révision.')
        row=M.UiPreference(**common(actor),user_id=actor.user_id,schema_version=1,**data);db.add(row);operation='INSERT'
    else:
        check_revision(row.revision,body.expected_revision)
        for key,value in data.items():setattr(row,key,value)
        row.revision+=1;row.updated_at=utcnow();row.updated_by=actor.user_id;operation='UPDATE'
    db.flush();audit_sqlite(db,actor,row,operation)
    return serialize(row)


def list_versions(db,actor,company,period_id,module_id):
    require_module_access(db,actor,company,module_id)
    period=load_period(db,actor,company,period_id)
    query=scoped(M.ModuleVersion,actor,company).where(M.ModuleVersion.period_id==period.id,M.ModuleVersion.module_id==module_id)
    if actor.role=='associate':query=query.where(M.ModuleVersion.status=='published')
    return [serialize(v) for v in db.execute(query.order_by(M.ModuleVersion.version_no.desc())).scalars()]


def available_transitions(db,actor,company,version):
    period=load_period(db,actor,company,version.period_id)
    if not company.is_active or company.deleted_at or period.status!='open':return []
    actions=allowed_actions(db,actor,company,version.module_id);result=[]
    if version.status=='draft' and version.prepared_by==actor.user_id and 'submit' in actions:result.append('submitted')
    if version.status=='submitted':
        if actor.user_id!=version.prepared_by and 'review' in actions:result.append('reviewed')
        if (actor.user_id==version.prepared_by and 'submit' in actions) or 'review' in actions or 'approve' in actions:result.append('draft')
    if version.status=='reviewed':
        if actor.user_id not in {version.prepared_by,version.reviewed_by} and 'approve' in actions:result.append('approved')
        if 'review' in actions or 'approve' in actions:result.append('draft')
    if version.status=='approved' and 'publish' in actions:result.append('published')
    return result


def records_for(db,actor,company,version,resource,*,active_only=False):
    model=RESOURCES[resource]
    query=scoped(model,actor,company,version)
    if active_only:query=query.where(model.is_active.is_(True))
    return list(db.execute(query.order_by(model.created_at,model.id)).scalars())


def balance_categories(db,actor,company,version):
    result={}
    for batch in db.execute(scoped(M.ImportBatch,actor,company,version).where(M.ImportBatch.is_active.is_(True)).order_by(M.ImportBatch.created_at,M.ImportBatch.id)).scalars():
        result.update((batch.mapping_config or {}).get('categories',{}))
    return result


def version_detail(db,actor,company,version):
    period=load_period(db,actor,company,version.period_id)
    data={key:[] for key in RESOURCES}
    for resource in RESOURCES:
        if actor.role=='associate' and resource not in {'sections','metrics'}:continue
        rows=records_for(db,actor,company,version,resource)
        if actor.role=='associate':
            rows=[r for r in rows if r.is_active and (resource!='sections' or r.visibility=='published')]
        data[resource]=[serialize(row) for row in rows]
    if data['balance']:
        categories=balance_categories(db,actor,company,version)
        for row in data['balance']:row['category']=categories.get(row['account_code'])
    dependencies=[];sources=[];runs=[];events=[]
    if actor.role!='associate':
        dependencies=[serialize(r) for r in db.execute(scoped(M.VersionDependency,actor,company,version).order_by(M.VersionDependency.created_at)).scalars()]
        # A source additionally requires collecte/read; references never bypass its own ACL.
        if 'read' in allowed_actions(db,actor,company,'collecte'):
            docs=db.execute(select(M.SourceDocument).join(M.VersionSource,
                (M.VersionSource.organization_id==M.SourceDocument.organization_id)&
                (M.VersionSource.company_id==M.SourceDocument.company_id)&
                (M.VersionSource.source_period_id==M.SourceDocument.period_id)&
                (M.VersionSource.document_id==M.SourceDocument.id)).where(
                M.VersionSource.organization_id==actor.organization_id,M.VersionSource.company_id==company.id,
                M.VersionSource.period_id==version.period_id,M.VersionSource.module_id==version.module_id,
                M.VersionSource.version_id==version.id,M.VersionSource.is_active.is_(True))).scalars()
            for row in docs:
                source=serialize(row);source.pop('object_key',None);sources.append(source)
        runs=[serialize(r) for r in db.execute(scoped(M.CalculationRun,actor,company,version).order_by(M.CalculationRun.created_at)).scalars()]
        events=[serialize(r) for r in db.execute(scoped(M.VersionEvent,actor,company,version).order_by(M.VersionEvent.revision)).scalars()]
    can_edit=(version.status=='draft' and version.prepared_by==actor.user_id and company.is_active
              and not company.deleted_at and period.status=='open' and 'write' in allowed_actions(db,actor,company,version.module_id))
    return dict(version=serialize(version),records=data,dependencies=dependencies,sources=sources,runs=runs,events=events,
                can_edit=bool(can_edit),available_transitions=available_transitions(db,actor,company,version))


def create_version(db,actor,company,period_id,module_id,body):
    require_module_access(db,actor,company,module_id,'write')
    period=load_period(db,actor,company,period_id,write=True)
    pending=db.execute(scoped(M.ModuleVersion,actor,company).where(M.ModuleVersion.period_id==period.id,
        M.ModuleVersion.module_id==module_id,M.ModuleVersion.status.in_(['draft','submitted','reviewed']))).scalar_one_or_none()
    if pending:fail(409,'open_version_exists','Une version de ce module est déjà en préparation ou validation.')
    previous=None
    if body.parent_version_id:
        previous=load_version(db,actor,company,period_id,module_id,body.parent_version_id)
        if previous.status not in {'approved','published'}:fail(409,'invalid_parent','Le parent doit être approuvé ou publié.')
    number=db.execute(select(func.coalesce(func.max(M.ModuleVersion.version_no),0)).where(
        M.ModuleVersion.organization_id==actor.organization_id,M.ModuleVersion.company_id==company.id,
        M.ModuleVersion.period_id==period.id,M.ModuleVersion.module_id==module_id)).scalar_one()+1
    version=M.ModuleVersion(**common(actor,company),period_id=period.id,module_id=module_id,title=body.title,
        version_no=number,content_revision=0,schema_version=1,status='draft',prepared_by=actor.user_id,
        reviewed_by=None,approved_by=None,reviewed_at=None,approved_at=None,published_at=None,
        content_sha256=None,parent_version_id=previous.id if previous else None)
    db.add(version);db.flush();event_sqlite(db,actor,version,created=True)
    if previous:clone_content(db,actor,company,previous,version)
    return version_detail(db,actor,company,version)


def patch_version(db,actor,company,version,body):
    # load_version already checked write, ownership, state and expected_revision.
    before=version.status
    changed=body.title!=version.title
    version.title=body.title;version.revision+=1;version.content_revision+=int(changed)
    version.updated_at,version.updated_by=utcnow(),actor.user_id;version.content_sha256=None
    db.flush();event_sqlite(db,actor,version,before)
    if is_postgres(db):refresh_version(db,version)
    return version_detail(db,actor,company,version)


def assert_resource(module_id,resource):
    if resource not in RESOURCES or (resource in RESOURCE_MODULES and module_id not in RESOURCE_MODULES[resource]):
        fail(422,'resource_module_mismatch','Cette catégorie de données n’appartient pas à ce module.')


def validated_record(db,actor,company,version,resource,data,current=None):
    assert_resource(version.module_id,resource)
    schema=S.RESOURCE_SCHEMAS[resource]
    unknown=set(data)-set(schema.model_fields)
    if unknown:fail(422,'immutable_or_unknown_field','Champs non autorisés : '+', '.join(sorted(unknown)))
    values={}
    if current is not None:
        encoded=serialize(current)
        values={key:encoded[key] for key in schema.model_fields if key in encoded}
        if resource=='balance':values['category']=balance_categories(db,actor,company,version).get(current.account_code)
    values.update(data)
    try:
        result=schema.model_validate(values).model_dump()
    except ValidationError as exc:
        fail(422,'invalid_record',' ; '.join(error['msg'] for error in exc.errors(include_context=False)))
    for key,value in list(result.items()):
        if isinstance(value,UUID):result[key]=str(value)
    if 'currency' in result:
        amount=result.get('unit','amount')=='amount'
        result['currency']=result['currency'] or (company.currency if amount else None)
        if (amount and result['currency']!=company.currency) or (not amount and result['currency'] is not None):
            fail(422,'currency_mismatch','La devise doit correspondre à la société et uniquement aux montants.')
    # Match database scale explicitly instead of silently rounding user inputs.
    scales={'probability':6,'impact_amount':2,'tax_base':2,'amount_due':2,'amount':2,'fees':2,'debit':2,'credit':2}
    for key,value in result.items():
        if isinstance(value,Decimal):
            scale=scales.get(key,8)
            if value.as_tuple().exponent < -scale:fail(422,'decimal_scale',f'{key} accepte au plus {scale} décimales.')
    if resource=='scenario_values':
        query=scoped(M.PlanningScenario,actor,company,version).where(M.PlanningScenario.id==result['scenario_id'])
        if result['is_active']:query=query.where(M.PlanningScenario.is_active.is_(True))
        scenario=db.execute(query).scalar_one_or_none()
        if scenario is None:fail(422,'invalid_scenario','Le scénario doit être actif dans cette version.')
    if resource=='metrics':
        if current is not None and current.origin=='calculated':
            if set(data)!={'is_active'}:
                fail(409,'calculated_read_only','Un indicateur calculé doit être recalculé ; seuls son retrait et sa restauration sont autorisés.')
            if data['is_active']:
                run=db.execute(scoped(M.CalculationRun,actor,company,version).where(M.CalculationRun.id==current.run_id)).scalar_one_or_none()
                if run is None or run.status!='succeeded' or run.input_content_revision!=version.content_revision:
                    fail(409,'stale_calculation','Recalculez cet indicateur avant de le restaurer.')
            return {'is_active':data['is_active']}
        result.update(origin='manual',run_id=None)
    if resource=='checks':
        if current is not None and current.rule_version.startswith(PEDAGOGICAL_ENGINE):
            if set(data)!={'is_active'}:
                fail(409,'computed_check_read_only','Ce contrôle est produit par le moteur pédagogique ; relancez le calcul.')
            if data['is_active'] and current.checked_content_revision!=version.content_revision:
                fail(409,'stale_check','Recalculez ce contrôle avant de le restaurer.')
            return {'is_active':data['is_active']}
        if result['rule_version'].startswith(PEDAGOGICAL_ENGINE):
            fail(422,'reserved_rule','Cette version de règle est réservée aux contrôles calculés par le serveur.')
        if current is not None and 'status' not in data and result['is_active'] and result['status']!='pending' and current.checked_content_revision!=version.content_revision:
            fail(409,'stale_check','Réévaluez explicitement le résultat du contrôle sur les nouvelles entrées.')
        result['checked_content_revision']=version.content_revision if result['status']!='pending' else None
    return result


def prepare_balance_mapping(db,actor,company,version,data,current=None):
    category=data.pop('category',None)
    if version.module_id!='collecte':return data
    if not category:fail(422,'category_required','Une catégorie du modèle normalisé est nécessaire.')
    batches=list(db.execute(scoped(M.ImportBatch,actor,company,version).where(M.ImportBatch.is_active.is_(True)).order_by(M.ImportBatch.created_at.desc())).scalars())
    if not batches:fail(409,'import_required','Importez d’abord une balance normalisée dans cette version.')
    batch=next((b for b in batches if current is not None and current.batch_id==b.id),batches[0])
    mapping=dict(batch.mapping_config or {});categories=dict(mapping.get('categories',{}))
    if categories.get(data['account_code'])!=category:
        categories[data['account_code']]=category;mapping['categories']=categories
        update_child(db,actor,version,batch,{'mapping_config':mapping},input_changed=True)
    if current is None:data.update(batch_id=batch.id,source_line=None)
    return data


def create_record(db,actor,company,version,resource,body):
    data=validated_record(db,actor,company,version,resource,body.data)
    if resource=='balance':data=prepare_balance_mapping(db,actor,company,version,data)
    input_changed=RESOURCES[resource].__table__.name in INPUT_TABLES or resource=='metrics'
    insert_child(db,actor,company,version,RESOURCES[resource],data,input_changed=input_changed)
    return version_detail(db,actor,company,version)


def load_record(db,actor,company,version,resource,record_id):
    assert_resource(version.module_id,resource)
    model=RESOURCES[resource]
    row=db.execute(scoped(model,actor,company,version).where(model.id==str(record_id)).with_for_update()).scalar_one_or_none()
    if row is None:fail(404,'record_not_found','Élément introuvable dans cette version.')
    return row


def patch_record(db,actor,company,version,resource,record_id,body):
    row=load_record(db,actor,company,version,resource,record_id)
    check_revision(row.revision,body.expected_record_revision)
    data=validated_record(db,actor,company,version,resource,body.data,row)
    if resource=='balance':data=prepare_balance_mapping(db,actor,company,version,data,row)
    if resource=='scenarios' and row.is_active and not data['is_active']:
        deactivate_scenario_values(db,actor,company,version,row)
    input_changed=row.__table__.name in INPUT_TABLES or (resource=='metrics' and row.origin=='manual')
    update_child(db,actor,version,row,data,input_changed=input_changed)
    return version_detail(db,actor,company,version)


def deactivate_scenario_values(db,actor,company,version,scenario):
    for value in db.execute(scoped(M.ScenarioValue,actor,company,version).where(
        M.ScenarioValue.scenario_id==scenario.id,M.ScenarioValue.is_active.is_(True))).scalars():
        update_child(db,actor,version,value,{'is_active':False})


def delete_record(db,actor,company,version,resource,record_id,body):
    row=load_record(db,actor,company,version,resource,record_id)
    check_revision(row.revision,body.expected_record_revision)
    if not row.is_active:fail(409,'already_inactive','Cet élément est déjà désactivé.')
    if resource=='scenarios':
        deactivate_scenario_values(db,actor,company,version,row)
    input_changed=row.__table__.name in INPUT_TABLES or (resource=='metrics' and row.origin=='manual')
    update_child(db,actor,version,row,{'is_active':False},input_changed=input_changed)
    # The reason is operational metadata, never a fabricated validation event.
    append_operational_audit(db,actor,company,row.__table__.name,row.id,'UPDATE',{'reason':body.reason,'action':'deactivate'})
    return version_detail(db,actor,company,version)


def append_operational_audit(db,actor,company,entity,entity_id,operation,details):
    db.add(M.IntegrationAuditEvent(id=str(uuid4()),organization_id=actor.organization_id,
        company_id=company.id if company else None,actor_id=actor.user_id,actor_role=actor.role,
        entity_table=entity,entity_id=entity_id,operation=operation,occurred_at=utcnow(),details=details))
    db.flush()


def add_dependency(db,actor,company,version,body):
    source=load_version(db,actor,company,str(body.source_period_id),body.source_module_id,str(body.source_version_id))
    if source.status not in {'approved','published'}:fail(409,'dependency_not_frozen','La dépendance doit être approuvée ou publiée.')
    if source.id==version.id:fail(422,'self_dependency','Une version ne dépend pas d’elle-même.')
    previous=db.execute(scoped(M.VersionDependency,actor,company,version).where(M.VersionDependency.source_version_id==source.id)).scalar_one_or_none()
    if previous:
        if previous.is_active:fail(409,'duplicate_dependency','Cette dépendance est déjà active.')
        update_child(db,actor,version,previous,{'is_active':True,'purpose':body.purpose})
    else:
        insert_child(db,actor,company,version,M.VersionDependency,dict(source_period_id=source.period_id,
            source_module_id=source.module_id,source_version_id=source.id,purpose=body.purpose,is_active=True))
    return version_detail(db,actor,company,version)


def delete_dependency(db,actor,company,version,record_id,body):
    row=db.execute(scoped(M.VersionDependency,actor,company,version).where(M.VersionDependency.id==str(record_id))).scalar_one_or_none()
    if row is None:fail(404,'dependency_not_found','Dépendance introuvable.')
    check_revision(row.revision,body.expected_record_revision)
    # Respect the source ACL as well as the target, matching the PostgreSQL guard.
    load_version(db,actor,company,row.source_period_id,row.source_module_id,row.source_version_id)
    update_child(db,actor,version,row,{'is_active':False})
    return version_detail(db,actor,company,version)


def canonical_manifest(db,actor,company,version):
    ignored={'created_by','updated_by','created_at','updated_at','organization_id','company_id','period_id','module_id','version_id'}
    def body(row):return {k:v for k,v in serialize(row).items() if k not in ignored}
    manifest={'version_id':version.id,'module_id':version.module_id,'title':version.title,'schema_version':version.schema_version,
              'content_revision':version.content_revision,'records':{}}
    for resource in RESOURCES:
        manifest['records'][resource]=[body(row) for row in records_for(db,actor,company,version,resource,active_only=True)]
    for label,model in [('dependencies',M.VersionDependency),('sources',M.VersionSource),('imports',M.ImportBatch)]:
        manifest[label]=[body(row) for row in db.execute(scoped(model,actor,company,version).where(model.is_active.is_(True)).order_by(model.id)).scalars()]
    return manifest


def canonical_hash(db,actor,company,version):
    payload=json.dumps(canonical_manifest(db,actor,company,version),sort_keys=True,separators=(',',':'),ensure_ascii=False,allow_nan=False)
    return hashlib.sha256(payload.encode('utf-8')).hexdigest()


def normalized_rows(db,actor,company,version):
    categories=balance_categories(db,actor,company,version)
    rows=[]
    for line in records_for(db,actor,company,version,'balance',active_only=True):
        category=categories.get(line.account_code)
        if category not in CATEGORIES:fail(422,'mapping_required','Le mapping pédagogique de la balance est absent ou incomplet.')
        rows.append(dict(account=line.account_code,label=line.label,category=category,
                         debit=format(line.debit,'.2f'),credit=format(line.credit,'.2f')))
    if not rows:fail(422,'balance_required','Aucune ligne de balance normalisée active.')
    stream=io.StringIO(newline='');writer=csv.DictWriter(stream,fieldnames=COLUMNS,delimiter=';',lineterminator='\n')
    writer.writeheader();writer.writerows(rows)
    try:return parse_csv(stream.getvalue().encode('utf-8'))
    except InvalidCSV as exc:fail(422,'invalid_balance',str(exc))


def balance_input(db,actor,company,version):
    if records_for(db,actor,company,version,'balance',active_only=True):return normalized_rows(db,actor,company,version),version
    candidates=[]
    for link in db.execute(scoped(M.VersionDependency,actor,company,version).where(M.VersionDependency.is_active.is_(True))).scalars():
        source=load_version(db,actor,company,link.source_period_id,link.source_module_id,link.source_version_id)
        if source.status not in {'approved','published'}:fail(409,'dependency_not_frozen','Une dépendance n’est plus figée.')
        if records_for(db,actor,company,source,'balance',active_only=True):candidates.append(source)
    if len(candidates)!=1:fail(422,'balance_dependency_required','Choisissez une seule dépendance figée contenant la balance à analyser.')
    return normalized_rows(db,actor,company,candidates[0]),candidates[0]


def ensure_ready(db,actor,company,version):
    records={key:records_for(db,actor,company,version,key,active_only=True) for key in RESOURCES}
    dependencies=list(db.execute(scoped(M.VersionDependency,actor,company,version).where(M.VersionDependency.is_active.is_(True))).scalars())
    if not any(records.values()) and not dependencies:fail(422,'empty_version','Renseignez le dossier avant de le soumettre.')
    for check in records['checks']:
        if check.severity=='blocking' and (check.status!='passed' or check.checked_content_revision!=version.content_revision):
            fail(422,'blocking_checks','Un contrôle bloquant a échoué, est en attente ou doit être réévalué.')
    for metric in records['metrics']:
        if metric.origin=='calculated':
            run=db.execute(scoped(M.CalculationRun,actor,company,version).where(M.CalculationRun.id==metric.run_id)).scalar_one_or_none()
            if run is None or run.status!='succeeded' or run.input_content_revision!=version.content_revision:
                fail(422,'stale_calculation','Recalculez les indicateurs après modification des entrées.')
    if version.module_id=='collecte' or records['balance']:
        rows=normalized_rows(db,actor,company,version)
        _,checks=compute(rows)
        if any(c['severity']=='blocking' and not c['passed'] for c in checks):
            fail(422,'blocking_checks','La balance échoue aux contrôles pédagogiques recalculés par le serveur.')
    # Dependency approval is not fabricated: every source must still be visible and frozen.
    for dependency in dependencies:
        source=load_version(db,actor,company,dependency.source_period_id,dependency.source_module_id,dependency.source_version_id)
        if source.status not in {'approved','published'}:fail(409,'dependency_not_frozen','Une dépendance doit être figée avant soumission.')


def transition_version(db,actor,company,version,body):
    load_period(db,actor,company,version.period_id,write=True)
    check_revision(version.revision,body.expected_revision)
    if body.target not in available_transitions(db,actor,company,version):
        fail(403 if version.status not in {'published'} else 409,'transition_forbidden','Transition non autorisée pour ce rôle ou cet état.')
    before=version.status
    if body.target in {'submitted','reviewed','approved'}:ensure_ready(db,actor,company,version)
    submitted_hash=canonical_hash(db,actor,company,version) if body.target=='submitted' else None
    if body.target in {'reviewed','approved','published'} and canonical_hash(db,actor,company,version)!=version.content_sha256:
        fail(409,'snapshot_changed','Le contenu ne correspond plus à son empreinte de soumission.')
    if is_postgres(db):
        db.execute(text('SELECT atlas_next.transition_version(:org,:company,:period,:module,:version,:expected,:target,:comment,:hash)'),
            dict(org=actor.organization_id,company=company.id,period=version.period_id,module=version.module_id,
                 version=version.id,expected=body.expected_revision,target=body.target,comment=body.comment,hash=submitted_hash))
        refresh_version(db,version)
    else:
        version.status=body.target;version.revision+=1;version.updated_at=utcnow();version.updated_by=actor.user_id
        if body.target=='submitted':version.content_sha256=submitted_hash
        if body.target=='reviewed':version.reviewed_by=actor.user_id;version.reviewed_at=utcnow()
        if body.target=='approved':version.approved_by=actor.user_id;version.approved_at=utcnow()
        if body.target=='published':version.published_at=utcnow()
        if body.target=='draft':
            version.reviewed_by=None;version.approved_by=None;version.reviewed_at=None;version.approved_at=None;version.content_sha256=None
        db.flush();event_sqlite(db,actor,version,before,comment=body.comment)
    return version_detail(db,actor,company,version)


def recalculate(db,actor,company,version):
    if version.module_id not in {'collecte','fiabilisation','retraitements','analyse_financiere','reporting'}:
        fail(422,'engine_not_available','Ce module dispose de saisies structurées ; aucun moteur de calcul spécialisé n’est livré.')
    rows,source=balance_input(db,actor,company,version)
    metrics,checks=compute(rows)
    # Remove prior output observations without pretending to edit immutable runs.
    for row in records_for(db,actor,company,version,'metrics',active_only=True):
        if row.origin=='calculated':update_child(db,actor,version,row,{'is_active':False},input_changed=False)
        elif row.metric_code in metrics:fail(409,'manual_metric_conflict','Désactivez l’indicateur manuel portant le même code avant de recalculer.')
    for row in records_for(db,actor,company,version,'checks',active_only=True):
        if row.rule_version.startswith(PEDAGOGICAL_ENGINE):update_child(db,actor,version,row,{'is_active':False},input_changed=False)
        elif row.check_code in {c['code'] for c in checks}:fail(409,'manual_check_conflict','Un contrôle manuel utilise un code réservé au calcul pédagogique.')
    input_revision=version.content_revision
    digest=hashlib.sha256(json.dumps(rows,sort_keys=True,separators=(',',':'),ensure_ascii=False).encode()).hexdigest()
    now=utcnow()
    run=insert_child(db,actor,company,version,M.CalculationRun,dict(is_active=True,engine_name=PEDAGOGICAL_ENGINE,
        engine_version='1.0',input_content_revision=input_revision,input_sha256=digest,
        parameters={'scope':'educational-normalized-MAD','source_version_id':source.id,'source_content_revision':source.content_revision,
                    'cgnc_mapping':False,'complete_diagnosis':False},random_seed=None,iterations=None,status='succeeded',
        started_at=now,finished_at=now,error_code=None),input_changed=False)
    period=load_period(db,actor,company,version.period_id)
    for code,value in metrics.items():
        if value is not None:value=Decimal(value).quantize(Decimal('0.00000001'))
        insert_child(db,actor,company,version,M.MetricValue,dict(is_active=True,metric_code=code,value=value,
            unit='ratio' if code=='net_margin' else 'amount',currency=None if code=='net_margin' else company.currency,
            value_status='available' if value is not None else 'not_applicable',missing_reason=None if value is not None else 'Chiffre d’affaires nul ou négatif.',
            origin='calculated',run_id=run.id,method_version='educational-1.0',as_of=period.end_date),input_changed=False)
    for check in checks:
        insert_child(db,actor,company,version,M.QualityCheck,dict(is_active=True,check_code=check['code'],label=check['label'],
            rule_version=PEDAGOGICAL_ENGINE+'-1.0',severity=check['severity'],status='passed' if check['passed'] else 'failed',
            checked_content_revision=input_revision,evidence=check['detail'],waiver_reason=None),input_changed=False)
    return version_detail(db,actor,company,version)


def normalized_csv(rows):
    output=io.StringIO(newline='');writer=csv.DictWriter(output,fieldnames=COLUMNS,delimiter=';',lineterminator='\n')
    writer.writeheader();writer.writerows(rows)
    return output.getvalue().encode('utf-8')


def import_csv(db,actor,company,version,payload,filename,*,legacy=None):
    if version.module_id!='collecte':fail(422,'collecte_only','L’import est réservé à une version du module collecte.')
    try:rows=parse_csv(payload)
    except InvalidCSV as exc:fail(422,'invalid_csv',str(exc))
    if any(len(row['account'])>30 for row in rows):fail(422,'account_too_long','Le nouveau référentiel limite le code de compte à 30 caractères.')
    # Parse fully before mutation. A rejected import preserves the previous draft.
    canonical=normalized_csv(rows);digest=hashlib.sha256(canonical).hexdigest()
    filename=filename.replace('\\','/').rsplit('/',1)[-1][:255] or 'balance.csv'
    source_id=str(uuid4())
    source=M.SourceDocument(**{**common(actor,company),'id':source_id},period_id=version.period_id,module_id='collecte',
        original_name=filename,object_key=f'{actor.organization_id}/{company.id}/normalized/{source_id}.csv',
        sha256=digest,size_bytes=len(canonical),media_type='text/csv',source_kind='import',
        source_reference='CSV normalisé : empreinte du lot au moment de l’import ; fichier original non conservé. Les lignes restent éditables en brouillon et ne constituent pas une archive du fichier source.')
    db.add(source);db.flush();audit_sqlite(db,actor,source,'INSERT')
    for model in (M.BalanceLine,M.ImportBatch,M.VersionSource):
        for row in db.execute(scoped(model,actor,company,version).where(model.is_active.is_(True))).scalars():
            update_child(db,actor,version,row,{'is_active':False})
    insert_child(db,actor,company,version,M.VersionSource,dict(is_active=True,source_period_id=version.period_id,document_id=source.id,purpose='Balance pédagogique normalisée'))
    batch=insert_child(db,actor,company,version,M.ImportBatch,dict(is_active=True,document_id=source.id,
        parser_version='atlas-csv-1.0',mapping_version='educational-explicit-1.0',
        mapping_config={'categories':{r['account']:r['category'] for r in rows},'cgnc_automatic':False},
        input_sha256=digest,idempotency_key=str(uuid4())))
    for index,row in enumerate(rows,1):
        insert_child(db,actor,company,version,M.BalanceLine,dict(is_active=True,batch_id=batch.id,
            account_code=row['account'],label=row['label'],debit=Decimal(row['debit']),credit=Decimal(row['credit']),source_line=index))
    if legacy is not None:
        if legacy.status not in {'approved','published'}:fail(409,'legacy_not_frozen','La liaison historique exige une analyse approuvée ou publiée.')
        insert_child(db,actor,company,version,M.LegacyAnalysisBinding,dict(legacy_analysis_id=legacy.id,legacy_revision=legacy.revision,
            legacy_status=legacy.status,legacy_sha256=legacy.source_sha256,
            mapping_note='Copie ponctuelle des lignes dans un nouveau brouillon. Aucune validation historique n’est transférée.'))
    return recalculate(db,actor,company,version)


def import_legacy(db,actor,company,version):
    # The legacy data is read only; this function never imports into atlas.analysis.
    require_module_access(db,actor,company,'collecte','read')
    legacy=db.execute(select(Analysis).where(Analysis.organization_id==actor.organization_id,
        Analysis.company_id==company.id).with_for_update()).scalar_one_or_none()
    if legacy is None:fail(404,'legacy_missing','Aucune analyse historique à copier.')
    if legacy.status not in {'approved','published'}:fail(409,'legacy_not_frozen','Publiez ou approuvez l’analyse historique avant cette reprise liée.')
    return import_csv(db,actor,company,version,normalized_csv(legacy.rows),'reprise_balance_historique.csv',legacy=legacy)


def clone_content(db,actor,company,previous,version):
    batch_map={};scenario_map={}
    for model in (M.VersionSource,M.VersionDependency,M.ImportBatch):
        for old in db.execute(scoped(model,actor,company,previous).where(model.is_active.is_(True)).order_by(model.id)).scalars():
            values={key:value for key,value in serialize(old).items() if key not in common(actor,company,version)}
            if model in (M.VersionSource,M.ImportBatch):require_module_access(db,actor,company,'collecte','read')
            if model is M.VersionDependency:
                load_version(db,actor,company,old.source_period_id,old.source_module_id,old.source_version_id)
            if model is M.ImportBatch:values['idempotency_key']=str(uuid4())
            created=insert_child(db,actor,company,version,model,values)
            if model is M.ImportBatch:batch_map[old.id]=created.id
    # Inputs only; calculations and decisions are deliberately not inherited.
    for resource in ('sections','balance','metrics','risks','obligations','funding','scenarios','scenario_values'):
        for old in records_for(db,actor,company,previous,resource,active_only=True):
            if resource=='metrics' and old.origin!='manual':continue
            values={column.name:getattr(old,column.name) for column in old.__table__.columns if column.name not in common(actor,company,version)}
            if resource=='balance':values['batch_id']=batch_map.get(old.batch_id)
            if resource=='scenario_values':
                if old.scenario_id not in scenario_map:
                    fail(422,'inactive_scenario','Une valeur active référence un scénario désactivé ; corrigez cette incohérence avant de copier.')
                values['scenario_id']=scenario_map[old.scenario_id]
            created=insert_child(db,actor,company,version,RESOURCES[resource],values,input_changed=True)
            if resource=='scenarios':scenario_map[old.id]=created.id
    for old in records_for(db,actor,company,previous,'checks',active_only=True):
        values={column.name:getattr(old,column.name) for column in old.__table__.columns if column.name not in common(actor,company,version)}
        values.update(status='pending',checked_content_revision=None,waiver_reason=None)
        insert_child(db,actor,company,version,M.QualityCheck,values,input_changed=False)


def export_metrics(db,actor,company,version):
    require_module_access(db,actor,company,version.module_id,'export')
    if version.status!='published':fail(409,'published_only','Seules les versions publiées sont exportables.')
    output=io.StringIO(newline='');writer=csv.writer(output,delimiter=';',lineterminator='\r\n')
    writer.writerow(['company_code','period_id','module_id','version_id','version_no','content_sha256','metric_code','as_of','value','value_status','unit','currency','method_version'])
    for row in records_for(db,actor,company,version,'metrics',active_only=True):
        writer.writerow([safe_csv_text(company.code),version.period_id,version.module_id,version.id,version.version_no,
            version.content_sha256,safe_csv_text(row.metric_code),str(row.as_of),'' if row.value is None else format(row.value,'f'),
            row.value_status,row.unit,row.currency or '',safe_csv_text(row.method_version)])
    append_operational_audit(db,actor,company,'module_version',version.id,'UPDATE',{'action':'export_metrics_csv','revision':version.revision})
    return output.getvalue().encode('utf-8-sig')
