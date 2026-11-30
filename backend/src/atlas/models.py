from datetime import datetime
from typing import Any

from sqlalchemy import (
    Boolean, CheckConstraint, DateTime, ForeignKey, ForeignKeyConstraint,
    Integer, JSON, String, Text, UniqueConstraint,
)
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column

from .db import utcnow


SCHEMA = "atlas"


class Base(DeclarativeBase):
    pass


class Organization(Base):
    __tablename__ = "organization"
    __table_args__ = {"schema": SCHEMA}
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    name: Mapped[str] = mapped_column(String(200))


class AppUser(Base):
    __tablename__ = "app_user"
    __table_args__ = {"schema": SCHEMA}
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    name: Mapped[str] = mapped_column(String(120))
    persona: Mapped[str] = mapped_column(String(40), unique=True)
    active: Mapped[bool] = mapped_column(Boolean, default=True)


class Membership(Base):
    __tablename__ = "organization_membership"
    __table_args__ = (
        CheckConstraint("role IN ('analyst','reviewer','director','associate')", name="membership_role"),
        {"schema": SCHEMA},
    )
    organization_id: Mapped[str] = mapped_column(ForeignKey("atlas.organization.id"), primary_key=True)
    user_id: Mapped[str] = mapped_column(ForeignKey("atlas.app_user.id"), primary_key=True)
    role: Mapped[str] = mapped_column(String(20))
    active: Mapped[bool] = mapped_column(Boolean, default=True)


class Company(Base):
    __tablename__ = "company"
    __table_args__ = (
        UniqueConstraint("organization_id", "id", name="company_organization_id_unique"),
        UniqueConstraint("organization_id", "code", name="company_organization_code_unique"),
        {"schema": SCHEMA},
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    organization_id: Mapped[str] = mapped_column(ForeignKey("atlas.organization.id"))
    code: Mapped[str] = mapped_column(String(30))
    name: Mapped[str] = mapped_column(String(200))
    sector: Mapped[str] = mapped_column(String(120))
    city: Mapped[str] = mapped_column(String(80))
    currency: Mapped[str] = mapped_column(String(3), default="MAD")
    fiscal_year: Mapped[int] = mapped_column(Integer, default=2025)
    revision: Mapped[int] = mapped_column(Integer, default=1)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)


class CompanyAccess(Base):
    __tablename__ = "company_access"
    __table_args__ = (
        ForeignKeyConstraint(["organization_id", "company_id"], ["atlas.company.organization_id", "atlas.company.id"]),
        ForeignKeyConstraint(["organization_id", "user_id"], ["atlas.organization_membership.organization_id", "atlas.organization_membership.user_id"]),
        {"schema": SCHEMA},
    )
    organization_id: Mapped[str] = mapped_column(String(36), primary_key=True)
    company_id: Mapped[str] = mapped_column(String(36), primary_key=True)
    user_id: Mapped[str] = mapped_column(String(36), primary_key=True)


class WebSession(Base):
    __tablename__ = "web_session"
    __table_args__ = (
        ForeignKeyConstraint(["organization_id", "user_id"], ["atlas.organization_membership.organization_id", "atlas.organization_membership.user_id"]),
        {"schema": SCHEMA},
    )
    token_hash: Mapped[str] = mapped_column(String(64), primary_key=True)
    user_id: Mapped[str] = mapped_column(String(36))
    organization_id: Mapped[str] = mapped_column(String(36))
    csrf_token: Mapped[str] = mapped_column(String(80))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))


class Analysis(Base):
    __tablename__ = "analysis"
    __table_args__ = (
        ForeignKeyConstraint(["organization_id", "company_id"], ["atlas.company.organization_id", "atlas.company.id"]),
        ForeignKeyConstraint(["organization_id", "prepared_by"], ["atlas.organization_membership.organization_id", "atlas.organization_membership.user_id"]),
        ForeignKeyConstraint(["organization_id", "reviewed_by"], ["atlas.organization_membership.organization_id", "atlas.organization_membership.user_id"]),
        ForeignKeyConstraint(["organization_id", "approved_by"], ["atlas.organization_membership.organization_id", "atlas.organization_membership.user_id"]),
        UniqueConstraint("organization_id", "company_id", name="one_current_analysis_per_company"),
        UniqueConstraint("organization_id", "id", name="analysis_organization_id_unique"),
        CheckConstraint("status IN ('draft','submitted','reviewed','approved','published')", name="analysis_status"),
        CheckConstraint("revision >= 1", name="analysis_positive_revision"),
        CheckConstraint("reviewed_by IS NULL OR reviewed_by <> prepared_by", name="independent_review"),
        CheckConstraint("approved_by IS NULL OR approved_by <> prepared_by", name="independent_approval"),
        CheckConstraint("approved_by IS NULL OR reviewed_by IS NULL OR approved_by <> reviewed_by", name="independent_final_approval"),
        CheckConstraint("status IN ('draft','submitted') OR reviewed_by IS NOT NULL", name="review_required"),
        CheckConstraint("status NOT IN ('approved','published') OR approved_by IS NOT NULL", name="approval_required"),
        {"schema": SCHEMA},
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    organization_id: Mapped[str] = mapped_column(String(36))
    company_id: Mapped[str] = mapped_column(String(36))
    status: Mapped[str] = mapped_column(String(20), default="draft")
    revision: Mapped[int] = mapped_column(Integer, default=1)
    prepared_by: Mapped[str] = mapped_column(String(36))
    reviewed_by: Mapped[str | None] = mapped_column(String(36), nullable=True)
    approved_by: Mapped[str | None] = mapped_column(String(36), nullable=True)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    source_filename: Mapped[str] = mapped_column(String(255))
    source_sha256: Mapped[str] = mapped_column(String(64))
    rows: Mapped[list[dict[str, Any]]] = mapped_column(JSON)
    checks: Mapped[list[dict[str, Any]]] = mapped_column(JSON)
    metrics: Mapped[dict[str, Any]] = mapped_column(JSON)


class AuditEvent(Base):
    __tablename__ = "audit_event"
    __table_args__ = (
        ForeignKeyConstraint(["organization_id", "company_id"], ["atlas.company.organization_id", "atlas.company.id"]),
        ForeignKeyConstraint(["organization_id", "analysis_id"], ["atlas.analysis.organization_id", "atlas.analysis.id"]),
        ForeignKeyConstraint(["organization_id", "actor_id"], ["atlas.organization_membership.organization_id", "atlas.organization_membership.user_id"]),
        {"schema": SCHEMA},
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    organization_id: Mapped[str] = mapped_column(String(36), index=True)
    company_id: Mapped[str] = mapped_column(String(36))
    analysis_id: Mapped[str | None] = mapped_column(String(36), nullable=True)
    actor_id: Mapped[str] = mapped_column(String(36))
    actor: Mapped[str] = mapped_column(String(120))
    action: Mapped[str] = mapped_column(String(40))
    comment: Mapped[str] = mapped_column(Text, default="")
    at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    details: Mapped[dict[str, Any]] = mapped_column(JSON)


class DossierItem(Base):
    __tablename__ = "dossier_item"
    __table_args__ = (
        ForeignKeyConstraint(["organization_id", "company_id"], ["atlas.company.organization_id", "atlas.company.id"]),
        ForeignKeyConstraint(["organization_id", "created_by"], ["atlas.organization_membership.organization_id", "atlas.organization_membership.user_id"]),
        ForeignKeyConstraint(["organization_id", "updated_by"], ["atlas.organization_membership.organization_id", "atlas.organization_membership.user_id"]),
        CheckConstraint("revision >= 1", name="dossier_item_positive_revision"),
        CheckConstraint("kind IN ('note','task','assumption')", name="dossier_item_kind"),
        CheckConstraint("status IN ('todo','in_progress','done')", name="dossier_item_status"),
        CheckConstraint("module_id IN ('dossier','collecte','fiabilisation','modele_plan','strategie','retraitements','analyse_financiere','diagnostic','risques','juridique_fiscal','ingenierie','fpa','reporting')", name="dossier_item_module"),
        {"schema": SCHEMA},
    )
    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    organization_id: Mapped[str] = mapped_column(String(36), index=True)
    company_id: Mapped[str] = mapped_column(String(36), index=True)
    module_id: Mapped[str] = mapped_column(String(30))
    title: Mapped[str] = mapped_column(String(200))
    description: Mapped[str] = mapped_column(Text, default="")
    kind: Mapped[str] = mapped_column(String(20), default="note")
    status: Mapped[str] = mapped_column(String(20), default="todo")
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    revision: Mapped[int] = mapped_column(Integer, default=1)
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_by: Mapped[str] = mapped_column(String(36))
    updated_by: Mapped[str] = mapped_column(String(36))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utcnow)



# Register additive tables for migrations and isolated SQLite service tests.
from . import integration_models  # noqa: E402,F401
