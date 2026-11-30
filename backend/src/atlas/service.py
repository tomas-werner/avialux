import csv
import hashlib
import io
from uuid import uuid4

from fastapi import HTTPException
from sqlalchemy import select, update
from sqlalchemy.orm import Session

from .calculations import COLUMNS, InvalidCSV, compute, parse_csv
from .db import aware_utc, utcnow
from .models import Analysis, AuditEvent, Company
from .schemas import AnalysisResponse, AnalysisRowsRequest, TransitionRequest
from .security import Principal, require_action, require_active_company


def load_analysis(db: Session, actor: Principal, company: Company, *, lock: bool = False) -> Analysis | None:
    query = select(Analysis).where(
        Analysis.organization_id == actor.organization_id,
        Analysis.company_id == company.id,
    )
    if actor.role == "associate":
        query = query.where(Analysis.status == "published")
    if lock:
        query = query.with_for_update()
    return db.execute(query).scalar_one_or_none()


def audit(db: Session, actor: Principal, analysis: Analysis, action: str, comment: str, details: dict) -> None:
    audit_resource(db, actor, analysis.company_id, action, comment, details, analysis.id)


def audit_resource(db: Session, actor: Principal, company_id: str, action: str, comment: str, details: dict, analysis_id: str | None = None) -> None:
    db.add(AuditEvent(
        id=str(uuid4()), organization_id=actor.organization_id, company_id=company_id,
        analysis_id=analysis_id, actor_id=actor.user_id, actor=actor.name,
        action=action, comment=comment, at=utcnow(), details=details,
    ))
    db.flush()


def serialize_analysis(db: Session, actor: Principal, analysis: Analysis) -> AnalysisResponse:
    # Internal review comments are not exposed to an associate, including after
    # publication of the financial snapshot.
    if actor.role == "associate":
        history = []
    else:
        events = db.execute(select(AuditEvent).where(
            AuditEvent.organization_id == actor.organization_id,
            AuditEvent.company_id == analysis.company_id,
            AuditEvent.analysis_id == analysis.id,
        ).order_by(AuditEvent.at, AuditEvent.id)).scalars()
        history = [dict(id=item.id, at=aware_utc(item.at), actor=item.actor, action=item.action, comment=item.comment) for item in events]
    return AnalysisResponse(
        id=analysis.id, company_id=analysis.company_id, status=analysis.status,
        revision=analysis.revision, prepared_by=analysis.prepared_by,
        reviewed_by=analysis.reviewed_by, approved_by=analysis.approved_by,
        updated_at=aware_utc(analysis.updated_at),
        source={"filename": analysis.source_filename, "sha256": analysis.source_sha256},
        rows=analysis.rows, checks=analysis.checks, metrics=analysis.metrics, history=history,
    )


def import_balance(db: Session, actor: Principal, company: Company, payload: bytes, filename: str, expected_revision: int | None = None) -> AnalysisResponse:
    require_action(actor, "import")
    require_active_company(company)
    existing = load_analysis(db, actor, company, lock=True)
    if existing is not None and existing.status != "draft":
        raise HTTPException(409, "Import refusé : cette version n’est plus un brouillon. La création d’une nouvelle version est un lot ultérieur.")
    if existing is not None and expected_revision != existing.revision:
        raise HTTPException(409, "Un réimport exige la révision actuelle ; rechargez le dossier avant de remplacer le lot.")
    if existing is None and expected_revision is not None:
        raise HTTPException(409, "Aucune version ne correspond à la révision fournie.")
    # Parse and calculate before changing any data. Malformed input cannot
    # overwrite the saved draft after its expected revision was checked.
    try:
        rows = parse_csv(payload)
        metrics, checks = compute(rows)
    except InvalidCSV as exc:
        raise HTTPException(422, str(exc)) from exc
    source_hash = hashlib.sha256(payload).hexdigest()
    filename = filename.replace("\\", "/").rsplit("/", 1)[-1][:255] or "balance.csv"
    if existing is None:
        analysis = Analysis(
            id=str(uuid4()), organization_id=actor.organization_id, company_id=company.id,
            status="draft", revision=1, prepared_by=actor.user_id,
            reviewed_by=None, approved_by=None, updated_at=utcnow(),
            source_filename=filename, source_sha256=source_hash,
            rows=rows, metrics=metrics, checks=checks,
        )
        db.add(analysis)
        db.flush()
    else:
        old_revision = existing.revision
        changed = db.execute(update(Analysis).where(
            Analysis.organization_id == actor.organization_id,
            Analysis.company_id == company.id,
            Analysis.id == existing.id, Analysis.status == "draft", Analysis.revision == old_revision,
        ).values(
            revision=old_revision + 1, prepared_by=actor.user_id,
            reviewed_by=None, approved_by=None, updated_at=utcnow(),
            source_filename=filename, source_sha256=source_hash, rows=rows, metrics=metrics, checks=checks,
        ).execution_options(synchronize_session=False))
        if changed.rowcount != 1:
            raise HTTPException(409, "La version a changé ; rechargez le dossier.")
        db.expire(existing)
        analysis = load_analysis(db, actor, company)
        assert analysis is not None
    audit(db, actor, analysis, "import", "Import du lot normalisé ; contrôles disponibles avant soumission.", {
        "revision": analysis.revision, "source_sha256": source_hash, "row_count": len(rows),
        "blocking_passed": all(item["passed"] for item in checks if item["severity"] == "blocking"),
    })
    return serialize_analysis(db, actor, analysis)


def transition(db: Session, actor: Principal, company: Company, request: TransitionRequest) -> AnalysisResponse:
    require_action(actor, request.action)
    require_active_company(company)
    analysis = load_analysis(db, actor, company, lock=True)
    if analysis is None:
        raise HTTPException(404, "Aucune analyse accessible pour cette société.")
    if request.expected_revision != analysis.revision:
        raise HTTPException(409, "La version a changé ; rechargez le dossier avant de décider.")
    action = request.action
    transitions = {
        "submit": ("draft", "submitted", "analyst"),
        "review": ("submitted", "reviewed", "reviewer"),
        "approve": ("reviewed", "approved", "director"),
        "publish": ("approved", "published", "director"),
    }
    if action == "request_changes":
        allowed = (analysis.status == "submitted" and actor.role == "reviewer") or (analysis.status == "reviewed" and actor.role == "director")
        if not allowed:
            raise HTTPException(409, "Une correction ne peut être demandée qu’au stade de revue correspondant.")
        if not request.comment.strip():
            raise HTTPException(422, "Une demande de correction doit être motivée.")
        new_status = "draft"
    else:
        before, new_status, role = transitions[action]
        if actor.role != role:
            raise HTTPException(403, "Votre rôle ne permet pas cette transition.")
        if analysis.status != before:
            raise HTTPException(409, "Transition incompatible avec l’état actuel.")
    if action in {"review", "approve", "request_changes"} and analysis.prepared_by == actor.user_id:
        raise HTTPException(403, "L’auteur ne peut pas revoir ou approuver son propre travail.")
    if action == "approve" and analysis.reviewed_by == actor.user_id:
        raise HTTPException(403, "La revue et l’approbation finale doivent être indépendantes.")
    if action in {"submit", "review", "approve", "publish"}:
        if any(not item["passed"] for item in analysis.checks if item["severity"] == "blocking"):
            raise HTTPException(422, "Les contrôles bloquants doivent être résolus avant cette transition.")
    before_status, old_revision = analysis.status, analysis.revision
    values = {"status": new_status, "revision": old_revision + 1, "updated_at": utcnow()}
    if action == "review":
        values["reviewed_by"] = actor.user_id
    if action == "approve":
        values["approved_by"] = actor.user_id
    if action == "request_changes":
        values.update(reviewed_by=None, approved_by=None)
    changed = db.execute(update(Analysis).where(
        Analysis.organization_id == actor.organization_id,
        Analysis.company_id == company.id,
        Analysis.id == analysis.id, Analysis.status == before_status,
        Analysis.revision == old_revision,
    ).values(**values).execution_options(synchronize_session=False))
    if changed.rowcount != 1:
        raise HTTPException(409, "Une autre décision a modifié cette version ; rechargez le dossier.")
    db.expire(analysis)
    analysis = load_analysis(db, actor, company)
    assert analysis is not None
    audit(db, actor, analysis, action, request.comment.strip(), {
        "from": before_status, "to": new_status, "revision": analysis.revision,
    })
    return serialize_analysis(db, actor, analysis)


def edit_analysis_rows(db: Session, actor: Principal, company: Company, request: AnalysisRowsRequest) -> AnalysisResponse:
    require_action(actor, "import")
    require_active_company(company)
    analysis = load_analysis(db, actor, company, lock=True)
    if analysis is None:
        raise HTTPException(404, "Importer une balance avant de modifier ses lignes.")
    if analysis.status != "draft":
        raise HTTPException(409, "Les lignes ne sont modifiables qu’en brouillon.")
    if request.expected_revision != analysis.revision:
        raise HTTPException(409, "La version a changé ; rechargez le dossier avant de modifier ses lignes.")
    normalized = io.StringIO(newline="")
    writer = csv.DictWriter(normalized, fieldnames=COLUMNS, delimiter=";", lineterminator="\n")
    writer.writeheader()
    writer.writerows(row.model_dump() for row in request.rows)
    payload = normalized.getvalue().encode("utf-8")
    try:
        rows = parse_csv(payload)
        metrics, checks = compute(rows)
    except InvalidCSV as exc:
        raise HTTPException(422, str(exc)) from exc
    # Hash the canonical values that will actually be stored, including two
    # decimal places, rather than preserving arbitrary formatting from JSON.
    normalized = io.StringIO(newline="")
    writer = csv.DictWriter(normalized, fieldnames=COLUMNS, delimiter=";", lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    source_hash = hashlib.sha256(normalized.getvalue().encode("utf-8")).hexdigest()
    previous_hash, previous_revision = analysis.source_sha256, analysis.revision
    changed = db.execute(update(Analysis).where(
        Analysis.organization_id == actor.organization_id,
        Analysis.company_id == company.id, Analysis.id == analysis.id,
        Analysis.status == "draft", Analysis.revision == previous_revision,
    ).values(
        revision=previous_revision + 1, prepared_by=actor.user_id,
        reviewed_by=None, approved_by=None, updated_at=utcnow(),
        source_filename="balance_modifiee.csv", source_sha256=source_hash,
        rows=rows, metrics=metrics, checks=checks,
    ).execution_options(synchronize_session=False))
    if changed.rowcount != 1:
        raise HTTPException(409, "Une autre modification a changé le lot ; rechargez le dossier.")
    db.expire(analysis)
    analysis = load_analysis(db, actor, company)
    assert analysis is not None
    audit(db, actor, analysis, "analysis_rows_update", request.comment, {
        "before_revision": previous_revision, "after_revision": analysis.revision,
        "before_sha256": previous_hash, "after_sha256": source_hash,
        "row_count": len(rows),
    })
    return serialize_analysis(db, actor, analysis)


def safe_csv_text(value: str) -> str:
    # Quoting CSV is not sufficient against spreadsheet formula evaluation.
    if value.lstrip().startswith(("=", "+", "-", "@")) or value.startswith(("\t", "\r", "\n")):
        return "'" + value
    return value


def published_csv(analysis: Analysis, company: Company) -> bytes:
    output = io.StringIO(newline="")
    writer = csv.writer(output, delimiter=";", lineterminator="\r\n")
    writer.writerow(["analysis_id", "company_code", "revision", "status", "source_sha256", "account", "label", "category", "debit", "credit"])
    for row in analysis.rows:
        writer.writerow([
            analysis.id, safe_csv_text(company.code), analysis.revision,
            analysis.status, analysis.source_sha256,
            safe_csv_text(row["account"]), safe_csv_text(row["label"]),
            safe_csv_text(row["category"]), row["debit"], row["credit"],
        ])
    return output.getvalue().encode("utf-8-sig")

