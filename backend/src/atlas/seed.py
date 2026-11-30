"""Idempotent fictitious seed. Never creates schema and never resets analyses."""
import os
from datetime import date

from sqlalchemy import inspect, select
from sqlalchemy.orm import Session

from .config import Settings
from .db import build_engine, check_runtime_database, set_context, set_role_context
from .fixtures import COMPANY_A, COMPANY_B, COMPANY_C, ORG_A, ORG_B, PERSONAS
from .models import AppUser, Base, Company, CompanyAccess, Membership, Organization


# The extension seed is deliberately restricted to these existing fictional IDs.
# It never grants a newly created organization/company/user implicit permissions.
DEMO_COMPANIES = (COMPANY_A, COMPANY_B)
MODULE_DEFINITIONS = (
    ("dossier", "Dossier et identité", "Company profile", "ملف الشركة وهويتها", "initial"),
    ("collecte", "Collecte des informations", "Information collection", "جمع المعلومات", "initial"),
    ("fiabilisation", "Fiabilisation comptable", "Accounting reliability", "التحقق من موثوقية المحاسبة", "initial"),
    ("modele_plan", "Business model et business plan", "Business model and plan", "نموذج الأعمال وخطة العمل", "planned"),
    ("strategie", "Analyse stratégique", "Strategic analysis", "التحليل الاستراتيجي", "planned"),
    ("retraitements", "Retraitements financiers", "Financial adjustments", "التعديلات المالية", "planned"),
    ("analyse_financiere", "Analyse financière", "Financial analysis", "التحليل المالي", "initial"),
    ("diagnostic", "Diagnostic financier", "Financial diagnosis", "التشخيص المالي", "planned"),
    ("risques", "Analyse des risques", "Risk analysis", "تحليل المخاطر", "planned"),
    ("juridique_fiscal", "Analyse juridique et fiscale", "Legal and tax analysis", "التحليل القانوني والضريبي", "planned"),
    ("ingenierie", "Ingénierie financière", "Financial engineering", "الهندسة المالية", "planned"),
    ("fpa", "FP&A et simulations", "FP&A and simulations", "التخطيط والتحليل المالي والمحاكاة", "planned"),
    ("reporting", "Reporting et Business Intelligence", "Reporting and Business Intelligence", "التقارير وذكاء الأعمال", "initial"),
)
ROLE_ACTIONS = {
    "analyst": ("read", "write", "submit", "export"),
    "reviewer": ("read", "review", "export"),
    "director": ("read", "write", "submit", "approve", "publish", "export"),
    "associate": ("read", "export"),
}


def seed_database(engine) -> None:
    with Session(engine) as db, db.begin():
        for identifier, name in ((ORG_A, "Atlas Démonstration"), (ORG_B, "Organisation de test isolée")):
            if db.get(Organization, identifier) is None:
                db.add(Organization(id=identifier, name=name))
        db.flush()
        companies = [
            (COMPANY_A, ORG_A, "S01", "Démo Distribution SARL", "Distribution", "Casablanca"),
            (COMPANY_B, ORG_A, "S02", "Démo Services SARL", "Services", "Rabat"),
            (COMPANY_C, ORG_B, "S01", "Société isolée de test", "Test", "Marrakech"),
        ]
        for identifier, organization, code, name, sector, city in companies:
            if db.get(Company, identifier) is None:
                db.add(Company(id=identifier, organization_id=organization, code=code, name=name, sector=sector, city=city, currency="MAD", fiscal_year=2025))
        for persona, (identifier, name) in PERSONAS.items():
            if db.get(AppUser, identifier) is None:
                db.add(AppUser(id=identifier, name=name, persona=persona, active=True))
        db.flush()
        for persona, (identifier, _) in PERSONAS.items():
            if db.get(Membership, (ORG_A, identifier)) is None:
                db.add(Membership(organization_id=ORG_A, user_id=identifier, role=persona, active=True))
        db.flush()
        for persona, (identifier, _) in PERSONAS.items():
            for company_id in ([COMPANY_A] if persona == "associate" else [COMPANY_A, COMPANY_B]):
                if db.get(CompanyAccess, (ORG_A, company_id, identifier)) is None:
                    db.add(CompanyAccess(organization_id=ORG_A, company_id=company_id, user_id=identifier))
    # SQLite test fixtures create metadata directly. PostgreSQL must instead use
    # the separate runtime engine, because atlas_next forces RLS on its owner too.
    if engine.dialect.name == "sqlite" and inspect(engine).has_table("organization_module"):
        seed_integration_defaults(engine)


def seed_integration_defaults(engine) -> None:
    """Initialize only the known demonstration workspace through runtime rights.

    PostgreSQL callers MUST supply ATLAS_DATABASE_URL (atlas_app), never the
    migration engine. Existing ACLs, disabled modules, periods and business data
    are preserved; no source/analysis/version/publication/history is fabricated.
    """
    check_runtime_database(engine)
    tables = {name: Base.metadata.tables["atlas_next." + name] for name in (
        "schema_meta", "module_catalog", "organization_module", "module_permission", "fiscal_period",
    )}
    director_id = PERSONAS["director"][0]
    with Session(engine) as db, db.begin():
        set_context(db, ORG_A, director_id)
        membership = db.get(Membership, (ORG_A, director_id))
        account = db.get(AppUser, director_id)
        if membership is None or not membership.active or membership.role != "director" or account is None or not account.active or account.persona != "director":
            raise RuntimeError("The active fictitious director membership is required for the integration seed.")
        set_role_context(db, membership.role)
        if db.get(Organization, ORG_A) is None:
            raise RuntimeError("The fictitious organization must exist before the integration seed.")

        catalog = tables["module_catalog"]
        if engine.dialect.name == "sqlite":
            # Test-only metadata creation has no SQL migration seed/triggers.
            known = set(db.execute(select(catalog.c.module_id)).scalars())
            for position, (module_id, fr, en, ar, maturity) in enumerate(MODULE_DEFINITIONS, 1):
                if module_id not in known:
                    db.execute(catalog.insert().values(module_id=module_id, position=position, label_fr=fr, label_en=en, label_ar=ar, maturity=maturity))
            meta = tables["schema_meta"]
            keys = set(db.execute(select(meta.c.key)).scalars())
            for key, value in {"extension_version": "1.0.0", "baseline_alembic_revision": "0002_reversible_management", "minimum_postgresql_version": "16", "installation_mode": "sqlite_test_fixture", "runtime_status": "SQLite does not implement PostgreSQL RLS or triggers"}.items():
                if key not in keys:
                    db.execute(meta.insert().values(key=key, value=value))
        installed = set(db.execute(select(catalog.c.module_id)).scalars())
        if not {row[0] for row in MODULE_DEFINITIONS}.issubset(installed):
            raise RuntimeError("The integration module catalog is incomplete. Apply migration 0003 first.")

        actor_values = {"created_by": director_id, "updated_by": director_id}
        modules = tables["organization_module"]
        existing_modules = set(db.execute(select(modules.c.module_id).where(modules.c.organization_id == ORG_A)).scalars())
        for module_id, *_ in MODULE_DEFINITIONS:
            if module_id not in existing_modules:
                db.execute(modules.insert().values(organization_id=ORG_A, module_id=module_id, enabled=True, **actor_values))

        permissions, periods = tables["module_permission"], tables["fiscal_period"]
        for company_id in DEMO_COMPANIES:
            company = db.get(Company, company_id)
            if company is None or company.organization_id != ORG_A or company.deleted_at is not None or not company.is_active:
                continue
            # No new company assignment is created in this extension seed.
            assigned = set(db.execute(select(CompanyAccess.user_id).where(CompanyAccess.organization_id == ORG_A, CompanyAccess.company_id == company_id)).scalars())
            if director_id not in assigned:
                continue
            existing = set(db.execute(select(permissions.c.user_id, permissions.c.module_id, permissions.c.action).where(permissions.c.organization_id == ORG_A, permissions.c.company_id == company_id)).all())
            for persona, (user_id, _) in PERSONAS.items():
                if user_id not in assigned:
                    continue
                member = db.get(Membership, (ORG_A, user_id))
                user = db.get(AppUser, user_id)
                if member is None or not member.active or member.role != persona or user is None or not user.active or user.persona != persona:
                    continue
                allowed_modules = ("reporting",) if persona == "associate" else tuple(row[0] for row in MODULE_DEFINITIONS)
                for module_id in allowed_modules:
                    for action in ROLE_ACTIONS[member.role]:
                        if (user_id, module_id, action) not in existing:
                            db.execute(permissions.insert().values(organization_id=ORG_A, company_id=company_id, user_id=user_id, module_id=module_id, action=action, active=True, **actor_values))
            period = db.execute(select(periods.c.id).where(periods.c.organization_id == ORG_A, periods.c.company_id == company_id, periods.c.start_date == date(2025, 1, 1), periods.c.end_date == date(2025, 12, 31), periods.c.kind == "annual")).scalar_one_or_none()
            if period is None:
                db.execute(periods.insert().values(organization_id=ORG_A, company_id=company_id, label="Exercice 2025", start_date=date(2025, 1, 1), end_date=date(2025, 12, 31), kind="annual", currency=company.currency, status="open", **actor_values))


def main():
    settings = Settings.from_environment()
    settings.validate()
    if settings.environment not in {"development", "test"}:
        raise RuntimeError("Fictitious seed is only allowed in development/test.")
    url = os.getenv("ATLAS_MIGRATION_DATABASE_URL", settings.database_url)
    engine = build_engine(url)
    try:
        seed_database(engine)
    finally:
        engine.dispose()
    if engine.dialect.name == "postgresql":
        runtime = build_engine(settings.database_url)
        try:
            seed_integration_defaults(runtime)
        finally:
            runtime.dispose()
    print("Fictitious organisations, companies, personas and integrated workspace are ready. Existing analyses, ACL choices and publications were preserved.")


if __name__ == "__main__":
    main()

