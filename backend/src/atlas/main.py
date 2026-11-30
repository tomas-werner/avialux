from contextlib import asynccontextmanager
from datetime import timedelta
import secrets
from uuid import UUID

from fastapi import FastAPI, File, Form, HTTPException, Request, Response, UploadFile
from fastapi.responses import JSONResponse
from sqlalchemy import delete, select
from sqlalchemy.engine import Engine
from sqlalchemy.exc import IntegrityError

from .calculations import MAX_CSV_BYTES
from .config import Settings
from .db import aware_utc, build_engine, check_runtime_database, set_context, utcnow
from .fixtures import EXAMPLE_CSV, ORG_A, PERSONAS
from .models import AppUser, AuditEvent, Company, CompanyAccess, Membership, WebSession
from .schemas import AnalysisResponse, AuditResponse, CompanyResponse, DevSessionRequest, ImportRevisionRequest, SessionResponse, TransitionRequest
from .security import Actor, COOKIE_NAME, Db, check_origin, authorized_company, require_action, require_organization, token_hash
from .service import audit, import_balance, load_analysis, published_csv, serialize_analysis, transition
from .crud_routes import router as crud_router
from .integration_routes import router as integration_router
from .integration_service import require_module_access
from .legacy_access import require_legacy_read, require_legacy_transition


class LimitedBodyMiddleware:
    """Bound incoming request bodies before multipart parsing, including chunked uploads."""
    def __init__(self, app, maximum: int = MAX_CSV_BYTES + 64 * 1024):
        self.app, self.maximum = app, maximum

    async def __call__(self, scope, receive, send):
        if scope["type"] != "http" or scope["method"] not in {"POST", "PUT", "PATCH", "DELETE"}:
            return await self.app(scope, receive, send)
        chunks, size = [], 0
        while True:
            message = await receive()
            if message["type"] == "http.disconnect":
                return
            chunk = message.get("body", b"")
            size += len(chunk)
            if size > self.maximum:
                response = JSONResponse(status_code=413, content={"detail": "Requête trop volumineuse ; CSV limité à 1 Mio."})
                return await response(scope, receive, send)
            chunks.append(chunk)
            if not message.get("more_body", False):
                break
        body, consumed = b"".join(chunks), False
        async def replay():
            nonlocal consumed
            if not consumed:
                consumed = True
                return {"type": "http.request", "body": body, "more_body": False}
            return await receive()
        await self.app(scope, replay, send)


def create_app(settings: Settings | None = None, engine: Engine | None = None) -> FastAPI:
    settings = settings or Settings.from_environment()
    settings.validate()
    owned_engine = engine is None
    engine = engine or build_engine(settings.database_url)

    @asynccontextmanager
    async def lifespan(_app):
        check_runtime_database(engine)
        yield
        if owned_engine:
            engine.dispose()

    app = FastAPI(
        title="Atlas Finance — API de développement",
        version="0.4.0", lifespan=lifespan,
        description="Espaces par société, exercice, module et version. Authentification de développement uniquement. Production refusée jusqu’à intégration OIDC. Les migrations/RLS PostgreSQL nécessitent une recette séparée.",
    )
    app.state.settings, app.state.engine = settings, engine
    app.add_middleware(LimitedBodyMiddleware)

    @app.exception_handler(IntegrityError)
    async def conflict(_request, _error):
        return JSONResponse(status_code=409, content={"detail": "Conflit d’intégrité ou modification concurrente ; aucune modification de ce lot n’a été validée."})

    @app.middleware("http")
    async def security_headers(request, call_next):
        response = await call_next(request)
        response.headers["Cache-Control"] = "no-store"
        response.headers["X-Content-Type-Options"] = "nosniff"
        response.headers["Referrer-Policy"] = "no-referrer"
        return response

    @app.get("/api/v1/health", tags=["system"])
    def health():
        return {"status": "ok", "environment": settings.environment, "authentication": "development-fixtures" if settings.dev_auth else "disabled", "production_ready": False}

    @app.post("/api/v1/auth/dev-session", response_model=SessionResponse, tags=["development"])
    def dev_session(body: DevSessionRequest, request: Request, response: Response, db: Db):
        if not settings.dev_auth or settings.environment not in {"development", "test"}:
            raise HTTPException(404, "Route indisponible.")
        check_origin(request)
        user_id, _ = PERSONAS[body.persona]
        set_context(db, ORG_A, user_id)
        user = db.get(AppUser, user_id)
        membership = db.get(Membership, (ORG_A, user_id))
        if user is None or not user.active or membership is None or not membership.active:
            raise HTTPException(401, "Personnage de démonstration absent ou désactivé ; vérifier le seed.")
        previous_cookie = request.cookies.get(COOKIE_NAME)
        if previous_cookie:
            db.execute(delete(WebSession).where(WebSession.token_hash == token_hash(previous_cookie)))
        token, csrf = secrets.token_urlsafe(32), secrets.token_urlsafe(32)
        now = utcnow()
        db.add(WebSession(token_hash=token_hash(token), user_id=user_id, organization_id=ORG_A, csrf_token=csrf, created_at=now, expires_at=now + timedelta(hours=settings.session_hours)))
        db.flush()
        response.set_cookie(COOKIE_NAME, token, max_age=settings.session_hours * 3600, httponly=True, secure=False, samesite="lax", path="/")
        return {"user": {"id": user.id, "name": user.name, "role": membership.role}, "organization_id": ORG_A, "csrf_token": csrf}

    @app.get("/api/v1/me", response_model=SessionResponse, tags=["session"])
    def me(actor: Actor):
        return {"user": {"id": actor.user_id, "name": actor.name, "role": actor.role}, "organization_id": actor.organization_id, "csrf_token": actor.csrf_token}

    @app.post("/api/v1/auth/logout", status_code=204, tags=["session"])
    def logout(actor: Actor, db: Db, response: Response):
        db.execute(delete(WebSession).where(WebSession.token_hash == actor.session_hash, WebSession.user_id == actor.user_id, WebSession.organization_id == actor.organization_id))
        response.delete_cookie(COOKIE_NAME, path="/")

    companies_path = "/api/v1/organizations/{organization_id}/companies"
    company_path = companies_path + "/{company_id}"

    @app.get(companies_path, response_model=list[CompanyResponse], tags=["companies"])
    def companies(organization_id: UUID, actor: Actor, db: Db, include_deleted: bool = False):
        org = str(organization_id)
        require_organization(actor, org)
        if include_deleted:
            require_action(actor, "companies_manage")
        query = select(Company).join(CompanyAccess,
            (CompanyAccess.organization_id == Company.organization_id) & (CompanyAccess.company_id == Company.id),
        ).where(Company.organization_id == org, CompanyAccess.organization_id == org, CompanyAccess.user_id == actor.user_id)
        if not include_deleted:
            query = query.where(Company.deleted_at.is_(None))
        return list(db.execute(query.order_by(Company.code)).scalars())

    @app.get(company_path + "/analysis", response_model=AnalysisResponse, tags=["analysis"])
    def get_analysis(organization_id: UUID, company_id: UUID, actor: Actor, db: Db):
        company = authorized_company(db, actor, str(organization_id), str(company_id))
        require_legacy_read(db, actor, company)
        analysis = load_analysis(db, actor, company)
        if analysis is None:
            raise HTTPException(404, "Aucune analyse accessible pour cette société.")
        return serialize_analysis(db, actor, analysis)

    @app.post(company_path + "/imports/example", response_model=AnalysisResponse, tags=["development", "imports"])
    def import_example(organization_id: UUID, company_id: UUID, actor: Actor, db: Db, body: ImportRevisionRequest | None = None):
        if settings.environment not in {"development", "test"}:
            raise HTTPException(404, "Route indisponible.")
        company = authorized_company(db, actor, str(organization_id), str(company_id), lock=True)
        require_legacy_read(db, actor, company)
        require_module_access(db, actor, company, 'collecte', 'write')
        return import_balance(db, actor, company, EXAMPLE_CSV, "balance_exemple_fictive.csv", body.expected_revision if body else None)

    @app.post(company_path + "/imports", response_model=AnalysisResponse, tags=["imports"])
    async def import_file(organization_id: UUID, company_id: UUID, actor: Actor, db: Db, file: UploadFile = File(...), expected_revision: str | None = Form(None)):
        company = authorized_company(db, actor, str(organization_id), str(company_id), lock=True)
        require_legacy_read(db, actor, company)
        require_module_access(db, actor, company, 'collecte', 'write')
        require_action(actor, "import")
        if not file.filename or not file.filename.lower().endswith(".csv"):
            raise HTTPException(422, "Ce parcours accepte uniquement un fichier .csv normalisé.")
        payload = await file.read(MAX_CSV_BYTES + 1)
        await file.close()
        if len(payload) > MAX_CSV_BYTES:
            raise HTTPException(413, "CSV supérieur à 1 Mio.")
        revision = None
        if expected_revision is not None:
            if not expected_revision.isascii() or not expected_revision.isdecimal() or len(expected_revision) > 18 or int(expected_revision) < 1:
                raise HTTPException(422, "expected_revision doit être un entier positif.")
            revision = int(expected_revision)
        return import_balance(db, actor, company, payload, file.filename, revision)

    @app.post(company_path + "/analysis/transitions", response_model=AnalysisResponse, tags=["workflow"])
    def make_transition(organization_id: UUID, company_id: UUID, body: TransitionRequest, actor: Actor, db: Db):
        company = authorized_company(db, actor, str(organization_id), str(company_id), lock=True)
        require_legacy_transition(db, actor, company, body.action)
        return transition(db, actor, company, body)

    @app.get(company_path + "/analysis/export.csv", response_class=Response, tags=["reporting"], responses={200: {"content": {"text/csv": {"schema": {"type": "string"}}}}})
    def export(organization_id: UUID, company_id: UUID, actor: Actor, db: Db):
        company = authorized_company(db, actor, str(organization_id), str(company_id))
        require_action(actor, "export")
        require_module_access(db, actor, company, 'reporting', 'export')
        analysis = load_analysis(db, actor, company)
        if analysis is None:
            raise HTTPException(404, "Aucune analyse accessible pour cette société.")
        if analysis.status != "published":
            raise HTTPException(409, "Seule une version publiée peut être exportée.")
        payload = published_csv(analysis, company)
        audit(db, actor, analysis, "export_csv", "Téléchargement de la balance normalisée publiée.", {"revision": analysis.revision, "source_sha256": analysis.source_sha256})
        return Response(payload, media_type="text/csv; charset=utf-8", headers={"Content-Disposition": f'attachment; filename="atlas_balance_{company.id}_r{analysis.revision}.csv"'})

    @app.get("/api/v1/organizations/{organization_id}/audit", response_model=list[AuditResponse], tags=["audit"])
    def audit_log(organization_id: UUID, actor: Actor, db: Db):
        org = str(organization_id)
        require_organization(actor, org)
        require_action(actor, "audit")
        events = db.execute(select(AuditEvent).join(CompanyAccess,
            (CompanyAccess.organization_id == AuditEvent.organization_id) & (CompanyAccess.company_id == AuditEvent.company_id),
        ).where(AuditEvent.organization_id == org, CompanyAccess.organization_id == org, CompanyAccess.user_id == actor.user_id).order_by(AuditEvent.at.desc(), AuditEvent.id).limit(200)).scalars()
        return [AuditResponse(id=item.id, at=aware_utc(item.at), actor=item.actor, action=item.action, comment=item.comment, company_id=item.company_id, analysis_id=item.analysis_id, details=item.details) for item in events]

    app.include_router(crud_router)
    app.include_router(integration_router)
    return app


app = create_app()

