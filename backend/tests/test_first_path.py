from decimal import Decimal
import hashlib
import json

import pytest
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import func, inspect, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from atlas.calculations import InvalidCSV, compute, parse_csv
from atlas.config import Settings
from atlas.db import build_engine
from atlas.fixtures import COMPANY_A, COMPANY_B, COMPANY_C, EXAMPLE_CSV, ORG_A, ORG_B, PERSONAS
from atlas.main import create_app
from atlas.models import Analysis, AppUser, AuditEvent, CompanyAccess, Membership, WebSession
from atlas.seed import seed_database

BASE = f"/api/v1/organizations/{ORG_A}/companies"
PATH = BASE + f"/{COMPANY_A}"


def login(client, persona="analyst"):
    response = client.post("/api/v1/auth/dev-session", json={"persona": persona})
    assert response.status_code == 200, response.text
    return {"X-CSRF-Token": response.json()["csrf_token"]}


def import_example(client, headers, expected_revision=None):
    response = client.post(PATH + "/imports/example", headers=headers, json={"expected_revision": expected_revision} if expected_revision is not None else None)
    assert response.status_code == 200, response.text
    return response.json()


def change(client, headers, action, revision, comment="Contrôle documenté"):
    return client.post(PATH + "/analysis/transitions", headers=headers, json={"action": action, "expected_revision": revision, "comment": comment})


def advance_to(client, desired="published", payload=None):
    headers = login(client)
    if payload is None:
        analysis = import_example(client, headers)
    else:
        response = client.post(PATH + "/imports", headers=headers, files={"file": ("test.csv", payload, "text/csv")})
        assert response.status_code == 200, response.text
        analysis = response.json()
    for persona, action in [("analyst", "submit"), ("reviewer", "review"), ("director", "approve"), ("director", "publish")]:
        headers = login(client, persona)
        response = change(client, headers, action, analysis["revision"])
        assert response.status_code == 200, response.text
        analysis = response.json()
        if analysis["status"] == desired:
            return analysis
    return analysis


def test_decimal_fixture_matches_financial_identity():
    metrics, checks = compute(parse_csv(EXAMPLE_CSV))
    assert metrics == {
        "revenue": "3200000.00", "expenses": "2700000.00", "result": "500000.00",
        "total_assets": "2800000.00", "equity": "1300000.00", "stable_cca": "600000.00",
        "frng": "650000.00", "bfr": "300000.00", "net_cash": "350000.00", "net_margin": "0.15625",
    }
    assert all(check["passed"] for check in checks)
    assert Decimal(metrics["frng"]) - Decimal(metrics["bfr"]) == Decimal(metrics["net_cash"])


@pytest.mark.parametrize("value", ["NaN", "Infinity", "-Infinity", "1e3", "-1.00", "1.001", "999999999999999.99", "1,00", "", ".01"])
def test_non_finite_unbounded_and_ambiguous_values_rejected(value):
    payload = EXAMPLE_CSV.replace(b"1250000.00", value.encode(), 1)
    with pytest.raises(InvalidCSV):
        parse_csv(payload)


def test_non_positive_revenue_has_no_margin():
    rows = parse_csv(EXAMPLE_CSV)
    revenue = next(row for row in rows if row["category"] == "revenue")
    revenue.update(debit="0.00", credit="0.00")
    assert compute(rows)[0]["net_margin"] is None
    revenue.update(debit="10.00", credit="0.00")
    metrics, checks = compute(rows)
    assert metrics["net_margin"] is None
    assert not next(item for item in checks if item["code"] == "category_direction")["passed"]


def test_no_metrics_without_import_and_session_required(client):
    assert client.get(BASE).status_code == 401
    login(client)
    assert client.get(PATH + "/analysis").status_code == 404


def test_complete_review_publish_export_and_audit(client):
    analysis = advance_to(client)
    assert analysis["status"] == "published"
    assert analysis["revision"] == 5
    assert analysis["prepared_by"] != analysis["reviewed_by"] != analysis["approved_by"]
    assert analysis["updated_at"].endswith("Z")
    assert analysis["source"]["sha256"] == hashlib.sha256(EXAMPLE_CSV).hexdigest()
    assert [item["action"] for item in analysis["history"]] == ["import", "submit", "review", "approve", "publish"]
    response = client.get(PATH + "/analysis/export.csv")
    assert response.status_code == 200
    assert "text/csv" in response.headers["content-type"]
    assert "1250000.00" in response.content.decode("utf-8-sig")
    audit = client.get(f"/api/v1/organizations/{ORG_A}/audit")
    assert audit.status_code == 200
    assert audit.json()[0]["action"] == "export_csv"


def test_unbalanced_draft_cannot_be_submitted(client):
    headers = login(client)
    bad = EXAMPLE_CSV.replace(b"350000.00", b"350001.00", 1)
    response = client.post(PATH + "/imports", headers=headers, files={"file": ("unbalanced.csv", bad, "text/csv")})
    assert response.status_code == 200
    analysis = response.json()
    assert analysis["status"] == "draft"
    assert any(not check["passed"] for check in analysis["checks"] if check["severity"] == "blocking")
    assert change(client, headers, "submit", analysis["revision"]).status_code == 422
    assert client.get(PATH + "/analysis").json()["revision"] == 1


@pytest.mark.parametrize("bad", [
    b"wrong;header\n1;2\n",
    EXAMPLE_CSV.replace(b"fixed_assets", b"unknown_category", 1),
    EXAMPLE_CSV + b"A01;Duplicate;cash;0.00;0.00\n",
    EXAMPLE_CSV.replace(b"A04;Banque;cash;350000.00;0.00\n", b""),
    EXAMPLE_CSV.replace(b"A01;", b"\x00;", 1),
    b"\xff\xfe\x00",
])
def test_malformed_import_does_not_destroy_existing_draft(client, bad):
    headers = login(client)
    original = import_example(client, headers)
    response = client.post(PATH + "/imports", headers=headers, data={"expected_revision": str(original["revision"])}, files={"file": ("invalid.csv", bad, "text/csv")})
    assert response.status_code == 422
    current = client.get(PATH + "/analysis").json()
    assert current == original


def test_draft_reimport_increments_revision_and_preserves_audit(client):
    headers = login(client)
    initial = import_example(client, headers)
    changed = import_example(client, headers, initial["revision"])
    assert changed["id"] == initial["id"]
    assert changed["revision"] == initial["revision"] + 1
    assert len(changed["history"]) == 2


@pytest.mark.parametrize("persona", ["reviewer", "director", "associate"])
def test_non_analyst_cannot_import(client, persona):
    headers = login(client, persona)
    assert client.post(PATH + "/imports/example", headers=headers).status_code == 403


def test_roles_and_status_guard_all_transitions(client):
    headers = login(client)
    analysis = import_example(client, headers)
    assert change(client, headers, "approve", analysis["revision"]).status_code == 403
    headers = login(client, "director")
    assert change(client, headers, "publish", analysis["revision"]).status_code == 409
    assert client.get(PATH + "/analysis/export.csv").status_code == 409


@pytest.mark.parametrize("target_role,target_status,action", [("reviewer", "submitted", "review"), ("director", "reviewed", "approve")])
def test_author_cannot_review_or_approve_own_analysis(client, engine, target_role, target_status, action):
    analysis = advance_to(client, target_status)
    # Construct an otherwise valid record attributed to the attempted checker.
    with Session(engine) as db, db.begin():
        db.execute(update(Analysis).where(Analysis.id == analysis["id"]).values(prepared_by=PERSONAS[target_role][0]))
    headers = login(client, target_role)
    response = change(client, headers, action, analysis["revision"])
    assert response.status_code == 403
    assert "propre travail" in response.json()["detail"]


def test_stale_revision_is_rejected_without_mutation(client):
    headers = login(client)
    analysis = import_example(client, headers)
    assert change(client, headers, "submit", analysis["revision"]).status_code == 200
    stale = change(client, headers, "submit", analysis["revision"])
    assert stale.status_code == 409
    latest = client.get(PATH + "/analysis").json()
    assert latest["revision"] == 2 and latest["status"] == "submitted"


def test_changes_request_requires_reason_and_reopens_draft(client):
    analysis = advance_to(client, "submitted")
    headers = login(client, "reviewer")
    assert change(client, headers, "request_changes", analysis["revision"], " ").status_code == 422
    response = change(client, headers, "request_changes", analysis["revision"], "Corriger la pièce jointe")
    assert response.status_code == 200
    assert response.json()["status"] == "draft"
    assert response.json()["revision"] == 3
    assert response.json()["history"][-1]["comment"] == "Corriger la pièce jointe"


@pytest.mark.parametrize("state", ["approved", "published"])
def test_application_prevents_overwriting_approved_payload(client, state):
    original = advance_to(client, state)
    headers = login(client, "analyst")
    assert client.post(PATH + "/imports/example", headers=headers).status_code == 409
    current = client.get(PATH + "/analysis").json()
    assert current == original
    headers = login(client, "director")
    assert change(client, headers, "request_changes", current["revision"], "Attempt").status_code == 409


def test_organization_and_company_scopes(client):
    login(client)
    companies = client.get(BASE)
    assert companies.status_code == 200
    assert {item["id"] for item in companies.json()} == {COMPANY_A, COMPANY_B}
    assert client.get(f"/api/v1/organizations/{ORG_B}/companies").status_code == 404
    assert client.get(BASE + f"/{COMPANY_C}/analysis").status_code == 404
    assert client.get(f"/api/v1/organizations/{ORG_B}/companies/{COMPANY_C}/analysis").status_code == 404
    assert client.get(f"/api/v1/organizations/{ORG_B}/audit").status_code == 404


def test_associate_sees_only_assigned_published_data(client):
    analysis = advance_to(client, "approved")
    headers = login(client, "associate")
    assert [company["id"] for company in client.get(BASE).json()] == [COMPANY_A]
    assert client.get(PATH + "/analysis").status_code == 404
    assert client.get(PATH + "/analysis/export.csv").status_code == 404
    assert client.get(BASE + f"/{COMPANY_B}/analysis").status_code == 404
    assert client.get(f"/api/v1/organizations/{ORG_A}/audit").status_code == 403
    assert change(client, headers, "publish", analysis["revision"]).status_code == 403
    headers = login(client, "director")
    assert change(client, headers, "publish", analysis["revision"]).status_code == 200
    login(client, "associate")
    response = client.get(PATH + "/analysis")
    assert response.status_code == 200
    assert response.json()["status"] == "published"
    assert response.json()["history"] == []
    assert client.get(PATH + "/analysis/export.csv").status_code == 200


def test_csrf_missing_invalid_and_origin_are_rejected(client):
    headers = login(client)
    assert client.post(PATH + "/imports/example").status_code == 403
    assert client.post(PATH + "/imports/example", headers={"X-CSRF-Token": "wrong"}).status_code == 403
    assert client.post(PATH + "/imports/example", headers={**headers, "Origin": "https://attacker.invalid"}).status_code == 403
    assert client.get(PATH + "/analysis").status_code == 404
    assert client.post("/api/v1/auth/dev-session", json={"persona": "analyst"}, headers={"Origin": "https://attacker.invalid"}).status_code == 403


def test_cookie_is_httponly_session_secret_is_hashed_and_logout_revokes(client, engine):
    response = client.post("/api/v1/auth/dev-session", json={"persona": "analyst"})
    cookie_header = response.headers["set-cookie"].lower()
    assert "httponly" in cookie_header and "samesite=lax" in cookie_header
    raw_token = client.cookies.get("atlas_session")
    with Session(engine) as db:
        session = db.execute(select(WebSession)).scalar_one()
        assert session.token_hash == hashlib.sha256(raw_token.encode()).hexdigest()
        assert session.token_hash != raw_token
    assert client.post("/api/v1/auth/logout", headers={"X-CSRF-Token": response.json()["csrf_token"]}).status_code == 204
    assert client.get("/api/v1/me").status_code == 401


def test_disabled_user_session_is_revoked(client, engine):
    login(client)
    with Session(engine) as db, db.begin():
        db.execute(update(AppUser).where(AppUser.id == PERSONAS["analyst"][0]).values(active=False))
    assert client.get("/api/v1/me").status_code == 401


@pytest.mark.parametrize("size", [1024 * 1024 + 1, 2 * 1024 * 1024])
def test_oversized_upload_is_rejected(client, size):
    headers = login(client)
    response = client.post(PATH + "/imports", headers=headers, files={"file": ("large.csv", b"a" * size, "text/csv")})
    assert response.status_code == 413
    assert client.get(PATH + "/analysis").status_code == 404


@pytest.mark.parametrize("prefix", ["=", "+", "-", "@"])
def test_csv_export_neutralizes_spreadsheet_formula_cells(client, prefix):
    unsafe = EXAMPLE_CSV.replace("Immobilisations nettes".encode(), (prefix + "HYPERLINK(test)").encode(), 1)
    advance_to(client, payload=unsafe)
    response = client.get(PATH + "/analysis/export.csv")
    text = response.content.decode("utf-8-sig")
    assert "'" + prefix + "HYPERLINK(test)" in text


def test_audit_failure_rolls_back_import_atomically(client, engine, monkeypatch):
    headers = login(client)
    def fail(*_args, **_kwargs):
        raise IntegrityError("test audit failure", {}, ValueError("simulated"))
    monkeypatch.setattr("atlas.service.audit", fail)
    response = client.post(PATH + "/imports/example", headers=headers)
    assert response.status_code == 409
    with Session(engine) as db:
        assert db.scalar(select(func.count()).select_from(Analysis)) == 0
        assert db.scalar(select(func.count()).select_from(AuditEvent)) == 0


def test_commit_failure_precedes_success_response(client, engine, monkeypatch):
    headers = login(client)
    def fail(_self):
        raise IntegrityError("test commit failure", {}, ValueError("simulated"))
    monkeypatch.setattr(Session, "commit", fail)
    response = client.post(PATH + "/imports/example", headers=headers)
    assert response.status_code == 409
    with engine.connect() as connection:
        assert connection.scalar(select(func.count()).select_from(Analysis)) == 0


def test_compound_company_foreign_key_prevents_cross_organization_reference(engine):
    with pytest.raises(IntegrityError):
        with Session(engine) as db, db.begin():
            db.add(CompanyAccess(organization_id=ORG_A, company_id=COMPANY_C, user_id=PERSONAS["analyst"][0]))


def test_development_auth_is_explicit_and_production_refuses_start(engine):
    for enabled in (False, True):
        with pytest.raises(RuntimeError, match="Production authentication is not implemented"):
            create_app(Settings(environment="production", dev_auth=enabled), engine)
    with TestClient(create_app(Settings(environment="test", dev_auth=False), engine)) as client:
        assert client.post("/api/v1/auth/dev-session", json={"persona": "analyst"}).status_code == 404


def test_seed_is_idempotent_and_does_not_reset_analysis(client, engine):
    headers = login(client)
    original = import_example(client, headers)
    seed_database(engine)
    assert client.get(PATH + "/analysis").json() == original


def test_sqlite_alembic_migration_and_seed(tmp_path, monkeypatch):
    from pathlib import Path
    root = Path(__file__).resolve().parents[1]
    url = "sqlite:///" + str(tmp_path / "migration.db")
    monkeypatch.setenv("ATLAS_MIGRATION_DATABASE_URL", url)
    config = Config(str(root / "alembic.ini"))
    command.upgrade(config, "head")
    engine = build_engine(url)
    seed_database(engine)
    assert "analysis" in inspect(engine).get_table_names()
    with TestClient(create_app(Settings(environment="test", dev_auth=True, database_url=url), engine)) as client:
        headers = login(client)
        assert import_example(client, headers)["metrics"]["result"] == "500000.00"
    engine.dispose()


def test_openapi_is_exportable_and_matches_required_routes(client):
    response = client.get("/openapi.json")
    assert response.status_code == 200
    document = response.json()
    paths = document["paths"]
    assert "/api/v1/organizations/{organization_id}/companies/{company_id}/analysis/transitions" in paths
    assert "/api/v1/organizations/{organization_id}/companies/{company_id}/analysis/export.csv" in paths
    assert document["components"]["schemas"]["AnalysisResponse"]["properties"]["metrics"]["$ref"].endswith("MetricsResponse")
    json.dumps(document)

