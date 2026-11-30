from collections.abc import Generator
from datetime import datetime, timezone

from fastapi import Request
from sqlalchemy import create_engine, event, inspect, text
from sqlalchemy.engine import Engine
from sqlalchemy.orm import Session
from sqlalchemy.pool import StaticPool


INTEGRATION_TABLES = (
    "schema_meta", "module_catalog", "organization_module", "module_permission",
    "fiscal_period", "module_version", "ui_preference", "source_document",
    "version_source", "version_dependency", "import_batch", "balance_line",
    "quality_check", "module_section", "calculation_run", "metric_value",
    "planning_scenario", "scenario_value", "risk_item", "legal_obligation",
    "funding_option", "report_artifact", "legacy_analysis_binding",
    "version_event", "integration_audit_event",
)
INTEGRATION_PROTECTED_TABLES = tuple(
    name for name in INTEGRATION_TABLES if name not in {"schema_meta", "module_catalog"}
)
BASE_TABLES = (
    "organization", "app_user", "organization_membership", "company",
    "company_access", "web_session", "analysis", "audit_event", "dossier_item",
)
BASE_PROTECTED_TABLES = (
    "organization", "organization_membership", "company_access", "company",
    "analysis", "audit_event", "dossier_item",
)


def utcnow() -> datetime:
    return datetime.now(timezone.utc)


def aware_utc(value: datetime) -> datetime:
    return value.replace(tzinfo=timezone.utc) if value.tzinfo is None else value.astimezone(timezone.utc)


def build_engine(url: str) -> Engine:
    options: dict = {"pool_pre_ping": True}
    if url.startswith("sqlite"):
        options.update(connect_args={"check_same_thread": False}, execution_options={"schema_translate_map": {"atlas": None, "atlas_next": None}})
        if ":memory:" in url or url in {"sqlite://", "sqlite+pysqlite://"}:
            options["poolclass"] = StaticPool
    engine = create_engine(url, **options)
    if engine.dialect.name == "sqlite":
        @event.listens_for(engine, "connect")
        def sqlite_foreign_keys(connection, _record):
            cursor = connection.cursor()
            cursor.execute("PRAGMA foreign_keys=ON")
            cursor.close()
    return engine


def set_context(db: Session, organization_id: str, user_id: str) -> None:
    if db.bind is not None and db.bind.dialect.name == "postgresql":
        # The session lookup has already opened this request's transaction.
        # Never SET a context for the lifetime of a pooled connection.
        db.execute(text("SELECT set_config('atlas.organization_id', :org, true), set_config('atlas.user_id', :actor, true), set_config('atlas.role', '', true)"), {"org": organization_id, "actor": user_id})


def set_role_context(db: Session, verified_role: str) -> None:
    """Call only after reading and checking the active server-side membership."""
    if db.bind is not None and db.bind.dialect.name == "postgresql":
        db.execute(text("SELECT set_config('atlas.role', :role, true)"), {"role": verified_role})


def lock_company(db: Session, organization_id: str, company_id: str) -> None:
    """Serialize all writes for a company, including writes when no analysis exists.

    An advisory transaction lock avoids granting company UPDATE policies to an
    analyst merely to support SELECT FOR UPDATE. Every API mutation uses this
    lock before loading the company and, subsequently, any analysis or item.
    SQLite does not implement or validate this PostgreSQL locking behaviour.
    """
    if db.bind is not None and db.bind.dialect.name == "postgresql":
        db.execute(text("SELECT pg_advisory_xact_lock(hashtextextended(:key, 0))"), {"key": f"atlas.company:{organization_id}:{company_id}"})


def check_runtime_database(engine: Engine) -> None:
    if engine.dialect.name == "postgresql":
        with engine.connect() as connection:
            flags = connection.execute(text("SELECT rolsuper, rolbypassrls FROM pg_roles WHERE rolname = current_user")).one()
            owns = connection.execute(text("""
                SELECT EXISTS (
                    SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
                    WHERE n.nspname IN ('atlas','atlas_next')
                      AND c.relkind IN ('r','p','v','m','f','S')
                      AND pg_has_role(current_user,c.relowner,'MEMBER')
                ) OR EXISTS (
                    SELECT 1 FROM pg_namespace n WHERE n.nspname IN ('atlas','atlas_next')
                      AND pg_has_role(current_user,n.nspowner,'MEMBER')
                ) OR EXISTS (
                    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
                    WHERE n.nspname IN ('atlas','atlas_next')
                      AND pg_has_role(current_user,p.proowner,'MEMBER')
                )
            """)).scalar_one()
            if flags.rolsuper or flags.rolbypassrls or owns:
                raise RuntimeError("Unsafe PostgreSQL runtime role: use atlas_app, not the table owner, a superuser or BYPASSRLS role.")
            state = {
                (row.schema_name, row.relname): row
                for row in connection.execute(text("""
                    SELECT n.nspname AS schema_name,c.relname,c.relrowsecurity,c.relforcerowsecurity
                    FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
                    WHERE n.nspname IN ('atlas','atlas_next') AND c.relkind='r'
                """))
            }
            expected = {("atlas", name) for name in BASE_TABLES} | {("atlas_next", name) for name in INTEGRATION_TABLES}
            missing = sorted(expected - state.keys())
            if missing:
                raise RuntimeError("Integrated database schema is missing tables. Run alembic upgrade head before starting the API: " + ", ".join(".".join(key) for key in missing))
            disabled = ["atlas." + name for name in BASE_PROTECTED_TABLES if not state[("atlas", name)].relrowsecurity]
            disabled += ["atlas_next." + name for name in INTEGRATION_PROTECTED_TABLES if not (state[("atlas_next", name)].relrowsecurity and state[("atlas_next", name)].relforcerowsecurity)]
            if disabled:
                raise RuntimeError("Required PostgreSQL row-level security is disabled or not forced: " + ", ".join(disabled))
            extension = connection.execute(text("SELECT value FROM atlas_next.schema_meta WHERE key='extension_version'")).scalar_one_or_none()
            if extension != "1.0.0":
                raise RuntimeError("Unsupported integrated workspace schema version. Apply the reviewed migrations before starting.")
    else:
        available = set(inspect(engine).get_table_names())
        missing = (set(BASE_TABLES) | set(INTEGRATION_TABLES)) - available
        if missing:
            raise RuntimeError("Database schema is missing. Run alembic upgrade head before starting the API: " + ", ".join(sorted(missing)))


def get_db(request: Request) -> Generator[Session, None, None]:
    with Session(request.app.state.engine, expire_on_commit=False) as db:
        try:
            yield db
            db.commit()
        except BaseException:
            db.rollback()
            raise

