from uuid import UUID

from fastapi import APIRouter
from sqlalchemy import select

from . import crud
from .models import AppUser, DossierItem, Membership
from .schemas import (
    AnalysisResponse, AnalysisRowsRequest, CompanyCreateRequest, CompanyPatchRequest,
    CompanyResponse, DeleteRequest, DossierItemCreateRequest, DossierItemPatchRequest,
    DossierItemResponse, MemberResponse, ModuleId, RevisionRequest,
)
from .security import Actor, Db, authorized_company, require_action, require_organization
from .service import edit_analysis_rows
from .integration_service import require_module_access
from .legacy_access import require_legacy_read

router = APIRouter(prefix="/api/v1/organizations/{organization_id}")


@router.get("/members", response_model=list[MemberResponse], tags=["companies"])
def list_members(organization_id: UUID, actor: Actor, db: Db):
    require_organization(actor, str(organization_id))
    require_action(actor, "companies_manage")
    rows = db.execute(select(Membership.user_id, AppUser.name, Membership.role).join(
        AppUser, AppUser.id == Membership.user_id,
    ).where(
        Membership.organization_id == actor.organization_id,
        Membership.active.is_(True), AppUser.active.is_(True),
    ).order_by(AppUser.name)).all()
    return [MemberResponse(user_id=row.user_id, name=row.name, role=row.role) for row in rows]


@router.post("/companies", response_model=CompanyResponse, tags=["companies"])
def create_company(organization_id: UUID, body: CompanyCreateRequest, actor: Actor, db: Db):
    require_organization(actor, str(organization_id))
    return crud.create_company(db, actor, body)


@router.patch("/companies/{company_id}", response_model=CompanyResponse, tags=["companies"])
def patch_company(organization_id: UUID, company_id: UUID, body: CompanyPatchRequest, actor: Actor, db: Db):
    company = authorized_company(db, actor, str(organization_id), str(company_id), lock=True)
    return crud.patch_company(db, actor, company, body)


@router.delete("/companies/{company_id}", response_model=CompanyResponse, tags=["companies"])
def delete_company(organization_id: UUID, company_id: UUID, body: DeleteRequest, actor: Actor, db: Db):
    company = authorized_company(db, actor, str(organization_id), str(company_id), allow_deleted=True, lock=True)
    return crud.delete_company(db, actor, company, body)


@router.post("/companies/{company_id}/restore", response_model=CompanyResponse, tags=["companies"])
def restore_company(organization_id: UUID, company_id: UUID, body: RevisionRequest, actor: Actor, db: Db):
    company = authorized_company(db, actor, str(organization_id), str(company_id), allow_deleted=True, lock=True)
    return crud.restore_company(db, actor, company, body)


@router.get("/companies/{company_id}/modules/{module_id}/items", response_model=list[DossierItemResponse], tags=["dossier-items"])
def list_items(organization_id: UUID, company_id: UUID, module_id: ModuleId, actor: Actor, db: Db, include_deleted: bool = False):
    company = authorized_company(db, actor, str(organization_id), str(company_id))
    require_action(actor, "items_read")
    require_module_access(db, actor, company, module_id, 'write' if include_deleted else 'read')
    if include_deleted:
        require_action(actor, "items_write")
    query = select(DossierItem).where(
        DossierItem.organization_id == actor.organization_id,
        DossierItem.company_id == company.id, DossierItem.module_id == module_id,
    )
    if not include_deleted:
        query = query.where(DossierItem.deleted_at.is_(None))
    return list(db.execute(query.order_by(DossierItem.updated_at.desc(), DossierItem.id)).scalars())


@router.post("/companies/{company_id}/modules/{module_id}/items", response_model=DossierItemResponse, tags=["dossier-items"])
def create_item(organization_id: UUID, company_id: UUID, module_id: ModuleId, body: DossierItemCreateRequest, actor: Actor, db: Db):
    company = authorized_company(db, actor, str(organization_id), str(company_id), lock=True)
    require_module_access(db, actor, company, module_id, 'write')
    return crud.create_item(db, actor, company, module_id, body)


@router.patch("/companies/{company_id}/modules/{module_id}/items/{item_id}", response_model=DossierItemResponse, tags=["dossier-items"])
def patch_item(organization_id: UUID, company_id: UUID, module_id: ModuleId, item_id: UUID, body: DossierItemPatchRequest, actor: Actor, db: Db):
    company = authorized_company(db, actor, str(organization_id), str(company_id), lock=True)
    require_module_access(db, actor, company, module_id, 'write')
    return crud.patch_item(db, actor, company, module_id, str(item_id), body)


@router.delete("/companies/{company_id}/modules/{module_id}/items/{item_id}", response_model=DossierItemResponse, tags=["dossier-items"])
def delete_item(organization_id: UUID, company_id: UUID, module_id: ModuleId, item_id: UUID, body: DeleteRequest, actor: Actor, db: Db):
    company = authorized_company(db, actor, str(organization_id), str(company_id), lock=True)
    require_module_access(db, actor, company, module_id, 'write')
    return crud.delete_item(db, actor, company, module_id, str(item_id), body)


@router.post("/companies/{company_id}/modules/{module_id}/items/{item_id}/restore", response_model=DossierItemResponse, tags=["dossier-items"])
def restore_item(organization_id: UUID, company_id: UUID, module_id: ModuleId, item_id: UUID, body: RevisionRequest, actor: Actor, db: Db):
    company = authorized_company(db, actor, str(organization_id), str(company_id), lock=True)
    require_module_access(db, actor, company, module_id, 'write')
    return crud.restore_item(db, actor, company, module_id, str(item_id), body)


@router.put("/companies/{company_id}/analysis/rows", response_model=AnalysisResponse, tags=["analysis"])
def put_analysis_rows(organization_id: UUID, company_id: UUID, body: AnalysisRowsRequest, actor: Actor, db: Db):
    company = authorized_company(db, actor, str(organization_id), str(company_id), lock=True)
    require_legacy_read(db, actor, company)
    require_module_access(db, actor, company, 'collecte', 'write')
    return edit_analysis_rows(db, actor, company, body)
