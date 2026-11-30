from dataclasses import dataclass
import hashlib
import hmac
from typing import Annotated

from fastapi import Depends, HTTPException, Request
from sqlalchemy import select
from sqlalchemy.orm import Session

from .db import aware_utc, get_db, lock_company, set_context, set_role_context, utcnow
from .models import AppUser, Company, CompanyAccess, Membership, WebSession

COOKIE_NAME = "atlas_session"
Db = Annotated[Session, Depends(get_db, scope="function")]
ROLE_ACTIONS = {
    "analyst": {"read", "import", "submit", "export", "audit", "items_read", "items_write"},
    "reviewer": {"read", "review", "request_changes", "export", "audit", "items_read"},
    "director": {"read", "approve", "publish", "request_changes", "export", "audit", "companies_manage", "items_read", "items_write"},
    "associate": {"read", "export"},
}


def token_hash(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def check_origin(request: Request) -> None:
    origin = request.headers.get("origin")
    if origin is not None and origin.rstrip("/") not in request.app.state.settings.allowed_origins:
        raise HTTPException(403, "Origine de la requête non autorisée.")


@dataclass(frozen=True)
class Principal:
    user_id: str
    name: str
    organization_id: str
    role: str
    csrf_token: str
    session_hash: str


def current_principal(request: Request, db: Db) -> Principal:
    cookie = request.cookies.get(COOKIE_NAME)
    if not cookie or len(cookie) > 200:
        raise HTTPException(401, "Une session de développement est nécessaire.")
    session = db.get(WebSession, token_hash(cookie))
    if session is None or aware_utc(session.expires_at) <= utcnow():
        raise HTTPException(401, "Session expirée ou inconnue.")
    # Only values read from the trusted session table can set the SQL context.
    set_context(db, session.organization_id, session.user_id)
    user = db.get(AppUser, session.user_id)
    membership = db.get(Membership, (session.organization_id, session.user_id))
    if user is None or not user.active or membership is None or not membership.active:
        raise HTTPException(401, "Session révoquée.")
    set_role_context(db, membership.role)
    if request.method not in {"GET", "HEAD", "OPTIONS"}:
        check_origin(request)
        supplied = request.headers.get("x-csrf-token", "")
        if not supplied or not hmac.compare_digest(supplied, session.csrf_token):
            raise HTTPException(403, "Jeton CSRF absent ou invalide.")
    return Principal(user.id, user.name, session.organization_id, membership.role, session.csrf_token, session.token_hash)


Actor = Annotated[Principal, Depends(current_principal)]


def require_action(actor: Principal, action: str) -> None:
    if action not in ROLE_ACTIONS.get(actor.role, set()):
        raise HTTPException(403, "Votre rôle ne permet pas cette action.")


def require_organization(actor: Principal, organization_id: str) -> None:
    if actor.organization_id != organization_id:
        raise HTTPException(404, "Ressource introuvable.")


def authorized_company(db: Session, actor: Principal, organization_id: str, company_id: str, *, allow_deleted: bool = False, lock: bool = False) -> Company:
    require_organization(actor, organization_id)
    if lock:
        lock_company(db, organization_id, company_id)
    company = db.execute(
        select(Company).join(
            CompanyAccess,
            (CompanyAccess.organization_id == Company.organization_id) & (CompanyAccess.company_id == Company.id),
        ).where(
            Company.organization_id == organization_id,
            Company.id == company_id,
            CompanyAccess.organization_id == organization_id,
            CompanyAccess.user_id == actor.user_id,
        )
    ).scalar_one_or_none()
    if company is None or (company.deleted_at is not None and not allow_deleted):
        raise HTTPException(404, "Ressource introuvable.")
    return company


def require_active_company(company: Company) -> None:
    if company.deleted_at is not None:
        raise HTTPException(404, "Ressource introuvable.")
    if not company.is_active:
        raise HTTPException(409, "Cette société est désactivée ; la direction doit la réactiver avant toute modification métier.")

