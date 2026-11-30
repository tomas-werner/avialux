"""HTTP surface for periods, modules and versioned integration workspaces."""
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, File, Form, HTTPException, UploadFile
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse, Response
from fastapi.routing import APIRoute
from sqlalchemy.exc import DBAPIError, IntegrityError

from . import integration_schemas as S
from . import integration_service as service
from .calculations import MAX_CSV_BYTES
from .fixtures import EXAMPLE_CSV
from .security import Actor, Db, authorized_company, require_organization


class IntegrationRoute(APIRoute):
    def get_route_handler(self):
        handler=super().get_route_handler()
        async def guarded(request):
            try:
                return await handler(request)
            except RequestValidationError as exc:
                return JSONResponse(status_code=422,content={'detail':{'code':'invalid_request','message':'Requête invalide ; vérifiez les champs et leurs types.',
                    'fields':[{'location':list(e['loc']),'message':e['msg']} for e in exc.errors()]}})
            except HTTPException as exc:
                detail=exc.detail if isinstance(exc.detail,dict) else {'code':'request_refused','message':str(exc.detail)}
                return JSONResponse(status_code=exc.status_code,content={'detail':detail},headers=exc.headers)
            except IntegrityError:
                return JSONResponse(status_code=409,content={'detail':{'code':'integrity_conflict','message':'Conflit d’identité ou de révision ; aucune modification n’a été validée.'}})
            except DBAPIError as exc:
                code=getattr(exc.orig,'sqlstate',None)
                if code in {'P0001','40001','40P01','42501','23514','23503','22003'}:
                    status=403 if code=='42501' else 422 if code in {'23514','23503','22003'} else 409
                    return JSONResponse(status_code=status,content={'detail':{'code':'database_rule','message':'La règle de sécurité, de version ou de cohérence interdit cette modification.'}})
                raise
        return guarded


router=APIRouter(prefix='/api/v1/organizations/{organization_id}',tags=['integration-workspace'],route_class=IntegrationRoute)
COMPANY='/companies/{company_id}'
VERSIONS=COMPANY+'/periods/{period_id}/modules/{module_id}/versions'
VERSION=VERSIONS+'/{version_id}'


def company_scope(db,actor,organization_id,company_id,*,write=False):
    return authorized_company(db,actor,str(organization_id),str(company_id),lock=write)


def version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,*,edit=False,expected=None,lock=False):
    company=company_scope(db,actor,organization_id,company_id,write=edit or lock)
    version=service.load_version(db,actor,company,str(period_id),module_id,str(version_id),edit=edit,expected=expected,lock=edit or lock)
    return company,version


@router.get(COMPANY+'/periods')
def periods(organization_id:UUID,company_id:UUID,actor:Actor,db:Db):
    return service.list_periods(db,actor,company_scope(db,actor,organization_id,company_id))


@router.post(COMPANY+'/periods',status_code=201)
def create_period(organization_id:UUID,company_id:UUID,body:S.PeriodCreate,actor:Actor,db:Db):
    return service.create_period(db,actor,company_scope(db,actor,organization_id,company_id,write=True),body)


@router.patch(COMPANY+'/periods/{period_id}')
def patch_period(organization_id:UUID,company_id:UUID,period_id:UUID,body:S.PeriodPatch,actor:Actor,db:Db):
    return service.patch_period(db,actor,company_scope(db,actor,organization_id,company_id,write=True),str(period_id),body)


@router.get(COMPANY+'/modules')
def modules(organization_id:UUID,company_id:UUID,actor:Actor,db:Db):
    return service.modules(db,actor,company_scope(db,actor,organization_id,company_id))


@router.get(COMPANY+'/module-members')
def members(organization_id:UUID,company_id:UUID,actor:Actor,db:Db):
    return service.module_members(db,actor,company_scope(db,actor,organization_id,company_id))


@router.get(COMPANY+'/module-permissions')
def permissions(organization_id:UUID,company_id:UUID,actor:Actor,db:Db):
    return service.permissions(db,actor,company_scope(db,actor,organization_id,company_id))


@router.put(COMPANY+'/module-permissions')
def set_permissions(organization_id:UUID,company_id:UUID,body:S.PermissionSet,actor:Actor,db:Db):
    return service.set_permissions(db,actor,company_scope(db,actor,organization_id,company_id,write=True),body)


@router.patch('/modules/{module_id}')
def patch_module(organization_id:UUID,module_id:S.ModuleId,body:S.ModulePatch,actor:Actor,db:Db):
    require_organization(actor,str(organization_id))
    return service.patch_module(db,actor,module_id,body)


@router.get('/me/ui-preferences')
def preferences(organization_id:UUID,actor:Actor,db:Db):
    require_organization(actor,str(organization_id))
    return service.preferences(db,actor)


@router.put('/me/ui-preferences')
def save_preferences(organization_id:UUID,body:S.PreferenceSave,actor:Actor,db:Db):
    require_organization(actor,str(organization_id))
    return service.save_preferences(db,actor,body)


@router.get(VERSIONS)
def versions(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,actor:Actor,db:Db):
    return service.list_versions(db,actor,company_scope(db,actor,organization_id,company_id),str(period_id),module_id)


@router.post(VERSIONS,status_code=201)
def create_version(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,body:S.VersionCreate,actor:Actor,db:Db):
    return service.create_version(db,actor,company_scope(db,actor,organization_id,company_id,write=True),str(period_id),module_id,body)


@router.get(VERSION)
def version(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id)
    return service.version_detail(db,actor,company,item)


@router.patch(VERSION)
def patch_version(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,body:S.VersionPatch,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,edit=True,expected=body.expected_revision)
    return service.patch_version(db,actor,company,item,body)


@router.post(VERSION+'/records/{resource}',status_code=201)
def create_record(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,resource:S.ResourceName,body:S.RecordCreate,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,edit=True,expected=body.expected_revision)
    return service.create_record(db,actor,company,item,resource,body)


@router.patch(VERSION+'/records/{resource}/{record_id}')
def patch_record(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,resource:S.ResourceName,record_id:UUID,body:S.RecordPatch,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,edit=True,expected=body.expected_revision)
    return service.patch_record(db,actor,company,item,resource,str(record_id),body)


@router.delete(VERSION+'/records/{resource}/{record_id}')
def delete_record(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,resource:S.ResourceName,record_id:UUID,body:S.RecordDelete,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,edit=True,expected=body.expected_revision)
    return service.delete_record(db,actor,company,item,resource,str(record_id),body)


@router.post(VERSION+'/transitions')
def transition(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,body:S.Transition,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,expected=body.expected_revision,lock=True)
    return service.transition_version(db,actor,company,item,body)


@router.post(VERSION+'/dependencies',status_code=201)
def add_dependency(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,body:S.DependencyCreate,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,edit=True,expected=body.expected_revision)
    return service.add_dependency(db,actor,company,item,body)


@router.delete(VERSION+'/dependencies/{record_id}')
def delete_dependency(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,record_id:UUID,body:S.RecordDelete,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,edit=True,expected=body.expected_revision)
    return service.delete_dependency(db,actor,company,item,str(record_id),body)


@router.post(VERSION+'/imports/example')
def import_example(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,body:S.Expected,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,edit=True,expected=body.expected_revision)
    return service.import_csv(db,actor,company,item,EXAMPLE_CSV,'balance_exemple_fictive.csv')


@router.post(VERSION+'/imports/legacy')
def import_legacy(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,body:S.Expected,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,edit=True,expected=body.expected_revision)
    return service.import_legacy(db,actor,company,item)


@router.post(VERSION+'/imports')
async def import_file(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,actor:Actor,db:Db,
                      file:UploadFile=File(...),expected_revision:int=Form(...,ge=1,le=9223372036854775806)):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,edit=True,expected=expected_revision)
    payload=await file.read(MAX_CSV_BYTES+1)
    if len(payload)>MAX_CSV_BYTES:service.fail(413,'file_too_large','Le CSV est limité à 1 Mio.')
    return service.import_csv(db,actor,company,item,payload,file.filename or 'balance.csv')


@router.post(VERSION+'/calculations')
def recalculate(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,body:S.Expected,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,edit=True,expected=body.expected_revision)
    return service.recalculate(db,actor,company,item)


@router.get(VERSION+'/export.csv')
def export_csv(organization_id:UUID,company_id:UUID,period_id:UUID,module_id:S.ModuleId,version_id:UUID,actor:Actor,db:Db):
    company,item=version_scope(db,actor,organization_id,company_id,period_id,module_id,version_id,lock=True)
    payload=service.export_metrics(db,actor,company,item)
    return Response(payload,media_type='text/csv; charset=utf-8',headers={'Content-Disposition':f'attachment; filename="Atlas_{item.id}.csv"'})
