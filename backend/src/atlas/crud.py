"""Reversible company and dossier-item operations for the v0.2 contract."""
from uuid import uuid4

from fastapi import HTTPException
from sqlalchemy import select, update
from sqlalchemy.orm import Session

from .db import aware_utc, utcnow
from .models import AppUser, Company, CompanyAccess, DossierItem, Membership
from .schemas import (
    CompanyCreateRequest, CompanyPatchRequest, CompanyResponse, DeleteRequest,
    DossierItemCreateRequest, DossierItemPatchRequest, DossierItemResponse,
    RevisionRequest,
)
from .security import Principal, require_action, require_active_company
from .service import audit_resource, load_analysis


def check_revision(actual: int, expected: int) -> None:
    if actual != expected:
        raise HTTPException(409, "La révision a changé ; rechargez les données avant de les modifier.")


def require_draft_dossier(db: Session, actor: Principal, company: Company) -> None:
    require_active_company(company)
    analysis = load_analysis(db, actor, company, lock=True)
    if analysis is not None and analysis.status != "draft":
        raise HTTPException(409, "Les éléments internes sont figés après soumission de l’analyse.")


def company_summary(company: Company) -> dict:
    return {
        "name": company.name, "sector": company.sector, "city": company.city,
        "is_active": company.is_active,
        "deleted_at": aware_utc(company.deleted_at).isoformat() if company.deleted_at else None,
        "revision": company.revision,
    }


def create_company(db: Session, actor: Principal, body: CompanyCreateRequest) -> CompanyResponse:
    require_action(actor, "companies_manage")
    chosen = {str(value) for value in body.member_ids} | {actor.user_id}
    members = set(db.execute(select(Membership.user_id).join(AppUser, AppUser.id == Membership.user_id).where(
        Membership.organization_id == actor.organization_id, Membership.user_id.in_(chosen),
        Membership.active.is_(True), AppUser.active.is_(True),
    )).scalars())
    if members != chosen:
        raise HTTPException(422, "Tous les membres affectés doivent être actifs dans cette organisation.")
    company = Company(
        id=str(uuid4()), organization_id=actor.organization_id, code=body.code,
        name=body.name, sector=body.sector, city=body.city,
        currency="MAD", fiscal_year=body.fiscal_year,
        revision=1, is_active=True, deleted_at=None, updated_at=utcnow(),
    )
    # All fields are explicit: no RETURNING/refresh before the creator's
    # assignment exists, because the PostgreSQL SELECT policy uses assignments.
    db.add(company)
    db.flush()
    for user_id in sorted(chosen):
        db.add(CompanyAccess(organization_id=actor.organization_id, company_id=company.id, user_id=user_id))
    db.flush()
    audit_resource(db, actor, company.id, "company_create", "Création de la société et affectations explicites.", {
        "revision": 1, "member_ids": sorted(chosen), "code": company.code,
    })
    return CompanyResponse.model_validate(company)


def apply_company_update(db: Session, actor: Principal, company: Company, expected: int, values: dict, action: str, reason: str) -> CompanyResponse:
    check_revision(company.revision, expected)
    before = company_summary(company)
    company_id = company.id
    changed = db.execute(update(Company).where(
        Company.organization_id == actor.organization_id, Company.id == company.id,
        Company.revision == expected,
    ).values(**values, revision=expected + 1, updated_at=utcnow()).execution_options(synchronize_session=False))
    if changed.rowcount != 1:
        raise HTTPException(409, "La société a été modifiée ; rechargez le portefeuille.")
    db.expire(company)
    # Access assignments are preserved through deletion, so the direction can
    # still reload the newly deleted row and return its lifecycle state.
    company = db.execute(select(Company).where(Company.organization_id == actor.organization_id, Company.id == company_id)).scalar_one()
    audit_resource(db, actor, company.id, action, reason, {"before": before, "after": company_summary(company)})
    return CompanyResponse.model_validate(company)


def patch_company(db: Session, actor: Principal, company: Company, body: CompanyPatchRequest) -> CompanyResponse:
    require_action(actor, "companies_manage")
    check_revision(company.revision, body.expected_revision)
    values = body.model_dump(exclude_unset=True, exclude={"expected_revision"})
    metadata_changes = any(key in values and values[key] != getattr(company, key) for key in ("name", "sector", "city"))
    if metadata_changes:
        analysis = load_analysis(db, actor, company, lock=True)
        if analysis is not None and analysis.status != "draft":
            raise HTTPException(409, "L’identité de présentation ne peut être modifiée après soumission de l’analyse.")
    if set(values) == {"is_active"}:
        action = "company_activate" if values["is_active"] else "company_deactivate"
    else:
        action = "company_update"
    return apply_company_update(db, actor, company, body.expected_revision, values, action, "Modification de la société.")


def delete_company(db: Session, actor: Principal, company: Company, body: DeleteRequest) -> CompanyResponse:
    require_action(actor, "companies_manage")
    check_revision(company.revision, body.expected_revision)
    if company.deleted_at is not None:
        raise HTTPException(409, "Cette société est déjà dans la corbeille.")
    return apply_company_update(db, actor, company, body.expected_revision, {"deleted_at": utcnow(), "is_active": False}, "company_delete", body.reason)


def restore_company(db: Session, actor: Principal, company: Company, body: RevisionRequest) -> CompanyResponse:
    require_action(actor, "companies_manage")
    check_revision(company.revision, body.expected_revision)
    if company.deleted_at is None:
        raise HTTPException(409, "Cette société n’est pas dans la corbeille.")
    return apply_company_update(db, actor, company, body.expected_revision, {"deleted_at": None, "is_active": False}, "company_restore", "Restauration ; réactivation séparée requise.")


def load_item(db: Session, actor: Principal, company: Company, module_id: str, item_id: str, *, allow_deleted: bool = False) -> DossierItem:
    item = db.execute(select(DossierItem).where(
        DossierItem.organization_id == actor.organization_id, DossierItem.company_id == company.id,
        DossierItem.module_id == module_id, DossierItem.id == item_id,
    )).scalar_one_or_none()
    if item is None or (item.deleted_at is not None and not allow_deleted):
        raise HTTPException(404, "Élément introuvable.")
    return item


def create_item(db: Session, actor: Principal, company: Company, module_id: str, body: DossierItemCreateRequest) -> DossierItemResponse:
    require_action(actor, "items_write")
    require_draft_dossier(db, actor, company)
    now = utcnow()
    item = DossierItem(
        id=str(uuid4()), organization_id=actor.organization_id, company_id=company.id,
        module_id=module_id, **body.model_dump(), revision=1, deleted_at=None,
        created_by=actor.user_id, updated_by=actor.user_id, created_at=now, updated_at=now,
    )
    db.add(item)
    db.flush()
    audit_resource(db, actor, company.id, "item_create", "Création d’un élément interne de dossier.", {"item_id": item.id, "module_id": module_id, "revision": 1, "kind": item.kind})
    return DossierItemResponse.model_validate(item)


def apply_item_update(db: Session, actor: Principal, company: Company, item: DossierItem, expected: int, values: dict, action: str, comment: str) -> DossierItemResponse:
    check_revision(item.revision, expected)
    item_id, module_id = item.id, item.module_id
    changed = db.execute(update(DossierItem).where(
        DossierItem.organization_id == actor.organization_id, DossierItem.company_id == company.id,
        DossierItem.module_id == item.module_id, DossierItem.id == item.id, DossierItem.revision == expected,
    ).values(**values, updated_by=actor.user_id, updated_at=utcnow(), revision=expected + 1).execution_options(synchronize_session=False))
    if changed.rowcount != 1:
        raise HTTPException(409, "L’élément a été modifié ; rechargez le dossier.")
    db.expire(item)
    item = load_item(db, actor, company, module_id, item_id, allow_deleted=True)
    audit_resource(db, actor, company.id, action, comment, {
        "item_id": item.id, "module_id": item.module_id, "before_revision": expected,
        "after_revision": item.revision, "changed_fields": sorted(values),
    })
    return DossierItemResponse.model_validate(item)


def patch_item(db: Session, actor: Principal, company: Company, module_id: str, item_id: str, body: DossierItemPatchRequest) -> DossierItemResponse:
    require_action(actor, "items_write")
    require_draft_dossier(db, actor, company)
    item = load_item(db, actor, company, module_id, item_id)
    values = body.model_dump(exclude_unset=True, exclude={"expected_revision"})
    if set(values) == {"is_active"}:
        action = "item_activate" if values["is_active"] else "item_deactivate"
    else:
        action = "item_update"
    return apply_item_update(db, actor, company, item, body.expected_revision, values, action, "Modification d’un élément interne de dossier.")


def delete_item(db: Session, actor: Principal, company: Company, module_id: str, item_id: str, body: DeleteRequest) -> DossierItemResponse:
    require_action(actor, "items_write")
    require_draft_dossier(db, actor, company)
    item = load_item(db, actor, company, module_id, item_id, allow_deleted=True)
    check_revision(item.revision, body.expected_revision)
    if item.deleted_at is not None:
        raise HTTPException(409, "Cet élément est déjà dans la corbeille.")
    return apply_item_update(db, actor, company, item, body.expected_revision, {"deleted_at": utcnow(), "is_active": False}, "item_delete", body.reason)


def restore_item(db: Session, actor: Principal, company: Company, module_id: str, item_id: str, body: RevisionRequest) -> DossierItemResponse:
    require_action(actor, "items_write")
    require_draft_dossier(db, actor, company)
    item = load_item(db, actor, company, module_id, item_id, allow_deleted=True)
    check_revision(item.revision, body.expected_revision)
    if item.deleted_at is None:
        raise HTTPException(409, "Cet élément n’est pas dans la corbeille.")
    return apply_item_update(db, actor, company, item, body.expected_revision, {"deleted_at": None, "is_active": False}, "item_restore", "Restauration ; réactivation séparée requise.")
