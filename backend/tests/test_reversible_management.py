import copy
import csv
from datetime import datetime, timezone
import hashlib
import io
from pathlib import Path
from uuid import uuid4

import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import MetaData, func, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from atlas.calculations import COLUMNS, compute, parse_csv
from atlas.config import Settings
from atlas.db import build_engine
from atlas.fixtures import COMPANY_A, COMPANY_B, EXAMPLE_CSV, ORG_A, ORG_B, PERSONAS
from atlas.main import create_app
from atlas.models import Analysis, AppUser, AuditEvent, Company, CompanyAccess, DossierItem, Membership
from atlas.seed import seed_database
from test_first_path import BASE, PATH, advance_to, change, import_example, login

ORG_PATH = f"/api/v1/organizations/{ORG_A}"
ITEMS = PATH + "/modules/strategie/items"


def company_body(code="NEW01", members=None):
    return {
        "code": code, "name": "Nouvelle société", "sector": "Services",
        "city": "Tanger", "fiscal_year": 2025,
        "member_ids": [] if members is None else members,
    }


def item_body(**changes):
    return {"title": " Vérifier les hypothèses ", "description": "Document interne", "kind": "task", "status": "todo", "is_active": True, **changes}


def create_item(client, headers, **changes):
    response = client.post(ITEMS, headers=headers, json=item_body(**changes))
    assert response.status_code == 200, response.text
    return response.json()


def company_state(client, company_id=COMPANY_A, deleted=False):
    response = client.get(BASE, params={"include_deleted": str(deleted).lower()})
    assert response.status_code == 200, response.text
    return next(item for item in response.json() if item["id"] == company_id)


def patch_company(client, headers, revision, **changes):
    return client.patch(BASE + f"/{COMPANY_A}", headers=headers, json={"expected_revision": revision, **changes})


def put_rows(client, headers, analysis, rows=None, **changes):
    body = {
        "expected_revision": analysis["revision"],
        "rows": analysis["rows"] if rows is None else rows,
        "comment": "Ajustement documenté de la balance", **changes,
    }
    return client.put(PATH + "/analysis/rows", headers=headers, json=body)


def test_members_are_scoped_active_and_director_only(client, engine):
    login(client, "director")
    response = client.get(ORG_PATH + "/members")
    assert response.status_code == 200
    assert len(response.json()) == 4
    assert all(set(row) == {"user_id", "name", "role"} for row in response.json())
    assert client.get(f"/api/v1/organizations/{ORG_B}/members").status_code == 404
    with Session(engine) as db, db.begin():
        db.execute(update(AppUser).where(AppUser.id == PERSONAS["reviewer"][0]).values(active=False))
    assert len(client.get(ORG_PATH + "/members").json()) == 3
    login(client, "analyst")
    assert client.get(ORG_PATH + "/members").status_code == 403


def test_company_creation_assigns_only_selected_members_and_creator(client):
    headers = login(client, "director")
    response = client.post(BASE, headers=headers, json=company_body(members=[PERSONAS["analyst"][0], PERSONAS["associate"][0], PERSONAS["analyst"][0]]))
    assert response.status_code == 200, response.text
    company = response.json()
    assert company["revision"] == 1 and company["is_active"] is True
    assert company["deleted_at"] is None and company["updated_at"].endswith("Z")
    assert company["currency"] == "MAD" and company["organization_id"] == ORG_A
    for persona, included in [("director", True), ("analyst", True), ("associate", True), ("reviewer", False)]:
        login(client, persona)
        assert (company["id"] in {row["id"] for row in client.get(BASE).json()}) is included
    login(client, "director")
    event = client.get(ORG_PATH + "/audit").json()[0]
    assert event["action"] == "company_create" and event["analysis_id"] is None
    assert set(event["details"]["member_ids"]) == {PERSONAS[role][0] for role in ("director", "analyst", "associate")}


def test_default_new_company_belongs_only_to_creator(client):
    headers = login(client, "director")
    response = client.post(BASE, headers=headers, json=company_body())
    assert response.status_code == 200
    created = response.json()["id"]
    login(client, "analyst")
    assert created not in {row["id"] for row in client.get(BASE).json()}
    assert client.get(BASE + f"/{created}/modules/dossier/items").status_code == 404


@pytest.mark.parametrize("persona", ["analyst", "reviewer", "associate"])
def test_company_management_forbidden_to_non_direction(client, persona):
    headers = login(client, persona)
    assert client.post(BASE, headers=headers, json=company_body()).status_code == 403
    assert patch_company(client, headers, 1, name="Interdit").status_code == 403
    assert client.request("DELETE", PATH, headers=headers, json={"expected_revision": 1, "reason": "Interdit"}).status_code == 403
    assert client.get(BASE, params={"include_deleted": "true"}).status_code == 403


def test_foreign_or_inactive_members_cannot_be_assigned(client, engine):
    stranger = str(uuid4())
    with Session(engine) as db, db.begin():
        db.add(AppUser(id=stranger, name="Autre organisation", persona="foreign-test", active=True))
        db.flush()
        db.add(Membership(organization_id=ORG_B, user_id=stranger, role="analyst", active=True))
    headers = login(client, "director")
    assert client.post(BASE, headers=headers, json=company_body(members=[stranger])).status_code == 422
    with Session(engine) as db, db.begin():
        db.execute(update(Membership).where(Membership.organization_id == ORG_A, Membership.user_id == PERSONAS["analyst"][0]).values(active=False))
    assert client.post(BASE, headers=headers, json=company_body(members=[PERSONAS["analyst"][0]])).status_code == 422
    assert client.post(f"/api/v1/organizations/{ORG_B}/companies", headers=headers, json=company_body()).status_code == 404


def test_company_unique_code_validation_and_immutable_fields(client):
    headers = login(client, "director")
    assert client.post(BASE, headers=headers, json=company_body(code="S01")).status_code == 409
    assert client.post(BASE, headers=headers, json={**company_body(), "fiscal_year": 2101}).status_code == 422
    assert client.post(BASE, headers=headers, json={**company_body(), "name": "   "}).status_code == 422
    for key, value in [("code", "OTHER"), ("currency", "EUR"), ("fiscal_year", 2024), ("organization_id", ORG_B)]:
        assert patch_company(client, headers, 1, **{key: value}).status_code == 422
    assert company_state(client)["revision"] == 1


def test_company_changes_are_versioned_and_stale_update_does_not_overwrite(client):
    headers = login(client, "director")
    changed = patch_company(client, headers, 1, name="Nom corrigé", city="Agadir")
    assert changed.status_code == 200
    assert changed.json()["revision"] == 2
    assert patch_company(client, headers, 1, city="Écrasement périmé").status_code == 409
    assert company_state(client)["city"] == "Agadir"


def test_company_deactivation_blocks_all_new_business_writes(client):
    headers = login(client)
    analysis = import_example(client, headers)
    item = create_item(client, headers)
    headers = login(client, "director")
    inactive = patch_company(client, headers, 1, is_active=False)
    assert inactive.status_code == 200 and inactive.json()["is_active"] is False
    headers = login(client)
    assert company_state(client)["is_active"] is False
    assert client.get(PATH + "/analysis").status_code == 200
    assert client.get(ITEMS).status_code == 200
    assert client.post(PATH + "/imports/example", headers=headers, json={"expected_revision": analysis["revision"]}).status_code == 409
    assert change(client, headers, "submit", analysis["revision"]).status_code == 409
    assert put_rows(client, headers, analysis).status_code == 409
    assert client.post(ITEMS, headers=headers, json=item_body()).status_code == 409
    assert client.patch(ITEMS + "/" + item["id"], headers=headers, json={"expected_revision": 1, "title": "Bloqué"}).status_code == 409


def test_company_trash_restore_preserves_analysis_items_and_history(client):
    headers = login(client)
    analysis = import_example(client, headers)
    item = create_item(client, headers)
    headers = login(client, "director")
    missing_reason = client.request("DELETE", PATH, headers=headers, json={"expected_revision": 1, "reason": " "})
    assert missing_reason.status_code == 422
    removed = client.request("DELETE", PATH, headers=headers, json={"expected_revision": 1, "reason": "Dossier à vérifier"})
    assert removed.status_code == 200
    assert removed.json()["deleted_at"].endswith("Z") and not removed.json()["is_active"]
    assert COMPANY_A not in {row["id"] for row in client.get(BASE).json()}
    assert company_state(client, deleted=True)["revision"] == 2
    assert client.get(PATH + "/analysis").status_code == 404
    assert client.get(ITEMS).status_code == 404
    assert client.post(PATH + "/imports/example", headers=headers).status_code == 404
    event = client.get(ORG_PATH + "/audit").json()[0]
    assert event["action"] == "company_delete" and event["analysis_id"] is None
    assert client.post(PATH + "/restore", headers=headers, json={"expected_revision": 1}).status_code == 409
    restored = client.post(PATH + "/restore", headers=headers, json={"expected_revision": 2})
    assert restored.status_code == 200
    assert restored.json()["deleted_at"] is None and restored.json()["is_active"] is False
    assert client.get(PATH + "/analysis").json() == analysis
    assert client.get(ITEMS).json()[0]["id"] == item["id"]
    assert client.post(PATH + "/restore", headers=headers, json={"expected_revision": 3}).status_code == 409
    assert patch_company(client, headers, 3, is_active=True).status_code == 200
    login(client, "analyst")
    assert company_state(client)["is_active"] is True


def test_company_metadata_frozen_after_submission_but_lifecycle_possible(client):
    advance_to(client, "approved")
    headers = login(client, "director")
    assert patch_company(client, headers, 1, name="Ne doit pas changer", is_active=False).status_code == 409
    assert company_state(client)["is_active"] is True
    assert patch_company(client, headers, 1, is_active=False).status_code == 200
    assert patch_company(client, headers, 2, is_active=True).status_code == 200
    assert company_state(client)["name"] == "Démo Distribution SARL"


@pytest.mark.parametrize("module", ["dossier", "collecte", "fiabilisation", "modele_plan", "strategie", "retraitements", "analyse_financiere", "diagnostic", "risques", "juridique_fiscal", "ingenierie", "fpa", "reporting"])
def test_internal_items_available_in_all_declared_modules_without_fake_calculation(client, module):
    headers = login(client)
    path = PATH + f"/modules/{module}/items"
    response = client.post(path, headers=headers, json=item_body())
    assert response.status_code == 200
    assert response.json()["module_id"] == module
    assert client.get(PATH + "/analysis").status_code == 404


def test_item_lifecycle_revision_scope_and_inactive_restore(client):
    headers = login(client)
    item = create_item(client, headers)
    assert item["title"] == "Vérifier les hypothèses"
    assert item["created_at"].endswith("Z") and item["updated_at"].endswith("Z")
    url = ITEMS + "/" + item["id"]
    changed = client.patch(url, headers=headers, json={"expected_revision": 1, "status": "in_progress", "title": "Contrôle en cours"})
    assert changed.status_code == 200 and changed.json()["revision"] == 2
    assert client.patch(url, headers=headers, json={"expected_revision": 1, "title": "Périmé"}).status_code == 409
    assert client.patch(PATH + "/modules/fpa/items/" + item["id"], headers=headers, json={"expected_revision": 2, "title": "Faux module"}).status_code == 404
    assert client.patch(BASE + f"/{COMPANY_B}/modules/strategie/items/{item['id']}", headers=headers, json={"expected_revision": 2, "title": "Fausse société"}).status_code == 404
    removed = client.request("DELETE", url, headers=headers, json={"expected_revision": 2, "reason": "Doublon de travail"})
    assert removed.status_code == 200 and removed.json()["deleted_at"].endswith("Z")
    assert client.get(ITEMS).json() == []
    assert client.get(ITEMS, params={"include_deleted": "true"}).json()[0]["id"] == item["id"]
    restored = client.post(url + "/restore", headers=headers, json={"expected_revision": 3})
    assert restored.status_code == 200
    assert restored.json()["deleted_at"] is None and restored.json()["is_active"] is False
    assert restored.json()["revision"] == 4
    active = client.patch(url, headers=headers, json={"expected_revision": 4, "is_active": True})
    assert active.status_code == 200 and active.json()["revision"] == 5
    assert active.json()["created_by"] == item["created_by"]


def test_reviewer_items_readonly_and_associate_never_sees_internal_items(client):
    headers = login(client)
    item = create_item(client, headers)
    headers = login(client, "reviewer")
    assert client.get(ITEMS).status_code == 200
    assert client.get(ITEMS, params={"include_deleted": "true"}).status_code == 403
    assert client.post(ITEMS, headers=headers, json=item_body()).status_code == 403
    assert client.patch(ITEMS + "/" + item["id"], headers=headers, json={"expected_revision": 1, "title": "Interdit"}).status_code == 403
    advance_to(client, "published")
    login(client, "associate")
    assert client.get(PATH + "/analysis").status_code == 200
    assert client.get(ITEMS).status_code == 403
    assert client.get(ITEMS, params={"include_deleted": "true"}).status_code == 403
    assert "Document interne" not in client.get(PATH + "/analysis/export.csv").text


@pytest.mark.parametrize("state", ["submitted", "reviewed", "approved", "published"])
def test_internal_item_mutations_frozen_after_submission(client, state):
    headers = login(client)
    item = create_item(client, headers)
    advance_to(client, state)
    for persona in ("analyst", "director"):
        headers = login(client, persona)
        assert client.post(ITEMS, headers=headers, json=item_body()).status_code == 409
        assert client.patch(ITEMS + "/" + item["id"], headers=headers, json={"expected_revision": 1, "title": "Modification"}).status_code == 409
        assert client.request("DELETE", ITEMS + "/" + item["id"], headers=headers, json={"expected_revision": 1, "reason": "Suppression"}).status_code == 409
    assert client.get(ITEMS).json()[0]["revision"] == 1


@pytest.mark.parametrize("change", [{"title": "  "}, {"description": "x" * 4001}, {"kind": "financial_model"}, {"status": "published"}, {"is_active": "true"}, {"organization_id": ORG_B}])
def test_item_schema_rejects_invalid_or_unauthorized_fields(client, change):
    headers = login(client)
    assert client.post(ITEMS, headers=headers, json=item_body(**change)).status_code == 422
    assert client.get(ITEMS).json() == []


def test_item_update_does_not_change_financial_snapshot(client):
    headers = login(client)
    analysis = import_example(client, headers)
    create_item(client, headers, kind="assumption")
    assert client.get(PATH + "/analysis").json() == analysis
    audit = client.get(ORG_PATH + "/audit").json()
    assert audit[0]["analysis_id"] is None and audit[0]["action"] == "item_create"


def test_row_editor_recomputes_all_values_and_canonical_source(client):
    headers = login(client)
    original = import_example(client, headers)
    rows = copy.deepcopy(original["rows"])
    next(row for row in rows if row["category"] == "cash")["debit"] = "450000"
    next(row for row in rows if row["category"] == "equity")["credit"] = "900000.0"
    response = put_rows(client, headers, original, rows)
    assert response.status_code == 200, response.text
    changed = response.json()
    assert changed["revision"] == 2 and changed["source"]["filename"] == "balance_modifiee.csv"
    assert changed["metrics"]["total_assets"] == "2900000.00"
    assert changed["metrics"]["equity"] == "1400000.00"
    assert changed["metrics"]["frng"] == "750000.00"
    assert changed["metrics"]["net_cash"] == "450000.00"
    assert all(check["passed"] for check in changed["checks"])
    normalized = io.StringIO(newline="")
    writer = csv.DictWriter(normalized, fieldnames=COLUMNS, delimiter=";", lineterminator="\n")
    writer.writeheader()
    writer.writerows(changed["rows"])
    assert changed["source"]["sha256"] == hashlib.sha256(normalized.getvalue().encode()).hexdigest()
    event = client.get(ORG_PATH + "/audit").json()[0]
    assert event["action"] == "analysis_rows_update"
    assert event["details"]["before_sha256"] == original["source"]["sha256"]
    assert event["details"]["after_sha256"] == changed["source"]["sha256"]
    assert put_rows(client, headers, original, rows).status_code == 409


def test_unbalanced_row_edit_is_saved_as_blocked_draft(client):
    headers = login(client)
    original = import_example(client, headers)
    rows = copy.deepcopy(original["rows"])
    rows[0]["debit"] = "1250001.00"
    response = put_rows(client, headers, original, rows)
    assert response.status_code == 200
    changed = response.json()
    assert changed["status"] == "draft" and changed["revision"] == 2
    assert any(not check["passed"] for check in changed["checks"] if check["severity"] == "blocking")
    assert change(client, headers, "submit", changed["revision"]).status_code == 422


@pytest.mark.parametrize("invalid", [123, "NaN", "Infinity", "-1.00", "100000000000000.00", "1.001", ""])
def test_row_editor_requires_explicit_bounded_decimal_strings(client, invalid):
    headers = login(client)
    original = import_example(client, headers)
    rows = copy.deepcopy(original["rows"])
    rows[0]["debit"] = invalid
    assert put_rows(client, headers, original, rows).status_code == 422
    assert client.get(PATH + "/analysis").json() == original


def test_row_editor_missing_categories_duplicate_accounts_reason_and_size(client):
    headers = login(client)
    original = import_example(client, headers)
    assert put_rows(client, headers, original, original["rows"][1:]).status_code == 422
    assert put_rows(client, headers, original, original["rows"] + [original["rows"][0]]).status_code == 422
    assert put_rows(client, headers, original, original["rows"] * 223).status_code == 422
    assert put_rows(client, headers, original, comment=" ").status_code == 422
    assert client.get(PATH + "/analysis").json() == original


@pytest.mark.parametrize("state", ["submitted", "reviewed", "approved", "published"])
def test_row_editor_cannot_change_a_frozen_analysis(client, state):
    original = advance_to(client, state)
    headers = login(client)
    assert put_rows(client, headers, original).status_code == 409
    assert client.get(PATH + "/analysis").json() == original


def test_row_editor_is_analyst_only_and_requires_existing_analysis(client):
    headers = login(client)
    assert client.put(PATH + "/analysis/rows", headers=headers, json={"expected_revision": 1, "rows": parse_csv(EXAMPLE_CSV), "comment": "Préparation"}).status_code == 404
    original = import_example(client, headers)
    for persona in ("reviewer", "director", "associate"):
        headers = login(client, persona)
        assert put_rows(client, headers, original).status_code == 403


def test_existing_import_requires_expected_revision_for_example_and_upload(client):
    headers = login(client)
    original = import_example(client, headers)
    assert client.post(PATH + "/imports/example", headers=headers).status_code == 409
    assert client.post(PATH + "/imports", headers=headers, files={"file": ("lot.csv", EXAMPLE_CSV, "text/csv")}).status_code == 409
    response = client.post(PATH + "/imports", headers=headers, data={"expected_revision": "1"}, files={"file": ("lot.csv", EXAMPLE_CSV, "text/csv")})
    assert response.status_code == 200 and response.json()["revision"] == 2
    assert client.post(PATH + "/imports/example", headers=headers, json={"expected_revision": 1}).status_code == 409
    assert client.post(PATH + "/imports", headers=headers, data={"expected_revision": "1.0"}, files={"file": ("lot.csv", EXAMPLE_CSV, "text/csv")}).status_code == 422


def test_new_crud_mutations_require_csrf_and_delete_body_is_bounded(client):
    headers = login(client, "director")
    assert client.post(BASE, json=company_body()).status_code == 403
    assert client.patch(PATH, json={"expected_revision": 1, "name": "Interdit"}).status_code == 403
    response = client.request("DELETE", PATH, json={"expected_revision": 1, "reason": "Interdit"})
    assert response.status_code == 403 and "CSRF" in response.json()["detail"]
    assert client.post(ITEMS, json=item_body()).status_code == 403
    assert client.request("DELETE", PATH, headers=headers, content=b"x" * (2 * 1024 * 1024)).status_code == 413


def test_company_and_item_audit_failures_roll_back_atomically(client, engine, monkeypatch):
    def fail(*_args, **_kwargs):
        raise IntegrityError("audit failure", {}, ValueError("simulated"))
    headers = login(client, "director")
    monkeypatch.setattr("atlas.crud.audit_resource", fail)
    assert client.post(BASE, headers=headers, json=company_body()).status_code == 409
    assert client.post(ITEMS, headers=headers, json=item_body()).status_code == 409
    assert patch_company(client, headers, 1, name="Rollback").status_code == 409
    with Session(engine) as db:
        assert db.scalar(select(func.count()).select_from(Company)) == 3
        assert db.scalar(select(func.count()).select_from(CompanyAccess)) == 7
        assert db.scalar(select(func.count()).select_from(DossierItem)) == 0
        assert db.get(Company, COMPANY_A).revision == 1


def test_row_editor_audit_failure_does_not_change_snapshot(client, monkeypatch):
    headers = login(client)
    original = import_example(client, headers)
    def fail(*_args, **_kwargs):
        raise IntegrityError("audit failure", {}, ValueError("simulated"))
    monkeypatch.setattr("atlas.service.audit", fail)
    assert put_rows(client, headers, original).status_code == 409
    assert client.get(PATH + "/analysis").json() == original


def test_migration_0002_preserves_populated_0001_database(tmp_path, monkeypatch):
    root = Path(__file__).resolve().parents[1]
    url = "sqlite:///" + str(tmp_path / "legacy.db")
    monkeypatch.setenv("ATLAS_MIGRATION_DATABASE_URL", url)
    config = Config(str(root / "alembic.ini"))
    command.upgrade(config, "0001_first_path")
    engine = build_engine(url)
    metadata = MetaData()
    metadata.reflect(engine)
    timestamp = datetime(2025, 1, 3, 12, 0, tzinfo=timezone.utc)
    analysis_id, audit_id = str(uuid4()), str(uuid4())
    metrics, checks = compute(parse_csv(EXAMPLE_CSV))
    with engine.begin() as connection:
        connection.execute(metadata.tables["organization"].insert(), {"id": ORG_A, "name": "Organisation historique"})
        connection.execute(metadata.tables["app_user"].insert(), {"id": PERSONAS["analyst"][0], "name": "Analyste historique", "persona": "analyst", "active": True})
        connection.execute(metadata.tables["organization_membership"].insert(), {"organization_id": ORG_A, "user_id": PERSONAS["analyst"][0], "role": "analyst", "active": True})
        connection.execute(metadata.tables["company"].insert(), {"id": COMPANY_A, "organization_id": ORG_A, "code": "S01", "name": "Société historique", "sector": "Distribution", "city": "Casablanca", "currency": "MAD", "fiscal_year": 2024})
        connection.execute(metadata.tables["company_access"].insert(), {"organization_id": ORG_A, "company_id": COMPANY_A, "user_id": PERSONAS["analyst"][0]})
        connection.execute(metadata.tables["analysis"].insert(), {
            "id": analysis_id, "organization_id": ORG_A, "company_id": COMPANY_A,
            "status": "draft", "revision": 7, "prepared_by": PERSONAS["analyst"][0],
            "reviewed_by": None, "approved_by": None, "updated_at": timestamp,
            "source_filename": "historique.csv", "source_sha256": hashlib.sha256(EXAMPLE_CSV).hexdigest(),
            "rows": parse_csv(EXAMPLE_CSV), "metrics": metrics, "checks": checks,
        })
        connection.execute(metadata.tables["audit_event"].insert(), {
            "id": audit_id, "organization_id": ORG_A, "company_id": COMPANY_A,
            "analysis_id": analysis_id, "actor_id": PERSONAS["analyst"][0], "actor": "Analyste historique",
            "action": "import", "comment": "À conserver", "at": timestamp, "details": {"revision": 7},
        })
    engine.dispose()
    command.upgrade(config, "head")
    engine = build_engine(url)
    seed_database(engine)
    with TestClient(create_app(Settings(environment="test", dev_auth=True, database_url=url), engine)) as client:
        headers = login(client)
        current = client.get(PATH + "/analysis").json()
        assert current["id"] == analysis_id and current["revision"] == 7
        assert current["metrics"] == metrics and current["rows"] == parse_csv(EXAMPLE_CSV)
        assert current["source"]["filename"] == "historique.csv"
        assert current["history"][0]["id"] == audit_id and current["history"][0]["comment"] == "À conserver"
        company = company_state(client)
        assert company["revision"] == 1 and company["is_active"] is True and company["deleted_at"] is None
        assert company["name"] == "Société historique" and company["fiscal_year"] == 2024
        assert create_item(client, headers)["revision"] == 1
    engine.dispose()
