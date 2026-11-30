"""Reversible companies, internal dossier items and balance-row editing.

Additive migration: 0001 is intentionally unchanged. PostgreSQL RLS and advisory
locks require verification on a real PostgreSQL server. SQLite verifies the
application rules and preservation of existing data, not those PG mechanisms.
"""
from datetime import datetime, timezone

from alembic import op
import sqlalchemy as sa

revision = "0002_reversible_management"
down_revision = "0001_first_path"
branch_labels = None
depends_on = None


def upgrade():
    postgres = op.get_context().dialect.name == "postgresql"
    schema = "atlas" if postgres else None
    prefix = "atlas." if postgres else ""
    op.add_column("company", sa.Column("revision", sa.Integer, nullable=False, server_default=sa.text("1")), schema=schema)
    op.add_column("company", sa.Column("is_active", sa.Boolean, nullable=False, server_default=sa.true()), schema=schema)
    op.add_column("company", sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True), schema=schema)
    # SQLite cannot ADD a NOT NULL column with a nonconstant timestamp default
    # on a populated table. Use the migration instant as its additive default;
    # all application inserts explicitly provide their actual UTC timestamp.
    timestamp_default = sa.text("CURRENT_TIMESTAMP") if postgres else sa.text("'" + datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M:%S.%f") + "'")
    op.add_column("company", sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=timestamp_default), schema=schema)
    if postgres:
        op.alter_column("audit_event", "analysis_id", nullable=True, existing_type=sa.String(36), schema=schema)
    else:
        # No table references audit_event, so batch recreation preserves its
        # rows and foreign keys without disabling referential integrity.
        with op.batch_alter_table("audit_event") as batch:
            batch.alter_column("analysis_id", nullable=True, existing_type=sa.String(36))

    op.create_table("dossier_item",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("organization_id", sa.String(36), nullable=False),
        sa.Column("company_id", sa.String(36), nullable=False),
        sa.Column("module_id", sa.String(30), nullable=False),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("description", sa.Text, nullable=False),
        sa.Column("kind", sa.String(20), nullable=False),
        sa.Column("status", sa.String(20), nullable=False),
        sa.Column("is_active", sa.Boolean, nullable=False),
        sa.Column("revision", sa.Integer, nullable=False),
        sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_by", sa.String(36), nullable=False),
        sa.Column("updated_by", sa.String(36), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["organization_id", "company_id"], [prefix + "company.organization_id", prefix + "company.id"]),
        sa.ForeignKeyConstraint(["organization_id", "created_by"], [prefix + "organization_membership.organization_id", prefix + "organization_membership.user_id"]),
        sa.ForeignKeyConstraint(["organization_id", "updated_by"], [prefix + "organization_membership.organization_id", prefix + "organization_membership.user_id"]),
        sa.CheckConstraint("revision >= 1", name="dossier_item_positive_revision"),
        sa.CheckConstraint("kind IN ('note','task','assumption')", name="dossier_item_kind"),
        sa.CheckConstraint("status IN ('todo','in_progress','done')", name="dossier_item_status"),
        sa.CheckConstraint("module_id IN ('dossier','collecte','fiabilisation','modele_plan','strategie','retraitements','analyse_financiere','diagnostic','risques','juridique_fiscal','ingenierie','fpa','reporting')", name="dossier_item_module"), schema=schema)
    op.create_index("ix_atlas_dossier_item_organization_id", "dossier_item", ["organization_id"], schema=schema)
    op.create_index("ix_atlas_dossier_item_company_id", "dossier_item", ["company_id"], schema=schema)
    if postgres:
        install_postgresql_management()


def install_postgresql_management():
    statements = [
        """CREATE FUNCTION atlas.context_role() RETURNS text LANGUAGE sql STABLE
AS $$ SELECT nullif(current_setting('atlas.role', true), '') $$""",
        "REVOKE ALL ON FUNCTION atlas.context_role() FROM PUBLIC",
        "DROP POLICY membership_scope ON atlas.organization_membership",
        """CREATE POLICY membership_scope ON atlas.organization_membership FOR SELECT
USING (organization_id=atlas.context_organization_id() AND active
  AND (user_id=atlas.context_user_id() OR atlas.context_role()='director'))""",
        """CREATE POLICY company_insert ON atlas.company FOR INSERT
WITH CHECK (organization_id=atlas.context_organization_id() AND atlas.context_role()='director')""",
        """CREATE POLICY company_update ON atlas.company FOR UPDATE
USING (organization_id=atlas.context_organization_id() AND atlas.context_role()='director' AND EXISTS (
  SELECT 1 FROM atlas.company_access a
  WHERE a.organization_id=company.organization_id AND a.company_id=company.id AND a.user_id=atlas.context_user_id()
))
WITH CHECK (organization_id=atlas.context_organization_id() AND atlas.context_role()='director')""",
        # Do not refer to company here: company SELECT already depends on
        # company_access. Composite FKs enforce the company organisation, and
        # the service creates only the creator plus explicitly chosen members.
        """CREATE POLICY assignment_insert ON atlas.company_access FOR INSERT
WITH CHECK (organization_id=atlas.context_organization_id() AND atlas.context_role()='director' AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m JOIN atlas.app_user u ON u.id=m.user_id
  WHERE m.organization_id=company_access.organization_id AND m.user_id=company_access.user_id AND m.active AND u.active
))""",
        "ALTER TABLE atlas.dossier_item ENABLE ROW LEVEL SECURITY",
        """CREATE POLICY dossier_item_read ON atlas.dossier_item FOR SELECT
USING (organization_id=atlas.context_organization_id() AND atlas.context_role() IN ('analyst','reviewer','director') AND EXISTS (
  SELECT 1 FROM atlas.company_access a
  WHERE a.organization_id=dossier_item.organization_id AND a.company_id=dossier_item.company_id AND a.user_id=atlas.context_user_id()
))""",
    ]
    write_scope = """organization_id=atlas.context_organization_id()
AND atlas.context_role() IN ('analyst','director')
AND EXISTS (
  SELECT 1 FROM atlas.company c
  WHERE c.organization_id=dossier_item.organization_id AND c.id=dossier_item.company_id
    AND c.is_active AND c.deleted_at IS NULL
)
AND NOT EXISTS (
  SELECT 1 FROM atlas.analysis a
  WHERE a.organization_id=dossier_item.organization_id AND a.company_id=dossier_item.company_id AND a.status <> 'draft'
)"""
    statements.extend([
        "CREATE POLICY dossier_item_insert ON atlas.dossier_item FOR INSERT WITH CHECK (" + write_scope + " AND created_by=atlas.context_user_id() AND updated_by=atlas.context_user_id() AND deleted_at IS NULL)",
        "CREATE POLICY dossier_item_update ON atlas.dossier_item FOR UPDATE USING (" + write_scope + ") WITH CHECK (" + write_scope + " AND updated_by=atlas.context_user_id())",
        """CREATE FUNCTION atlas.protect_company_identity() RETURNS trigger LANGUAGE plpgsql
SET search_path=pg_catalog,atlas,pg_temp AS $$
BEGIN
  IF NEW.revision <> OLD.revision + 1 THEN
    RAISE EXCEPTION 'Company updates must increment revision exactly once';
  END IF;
  IF ROW(NEW.id, NEW.organization_id, NEW.code, NEW.fiscal_year, NEW.currency)
     IS DISTINCT FROM ROW(OLD.id, OLD.organization_id, OLD.code, OLD.fiscal_year, OLD.currency) THEN
    RAISE EXCEPTION 'Company identifiers, code, fiscal year and currency are immutable';
  END IF;
  IF ROW(NEW.name, NEW.sector, NEW.city) IS DISTINCT FROM ROW(OLD.name, OLD.sector, OLD.city)
     AND EXISTS (SELECT 1 FROM atlas.analysis a WHERE a.organization_id=OLD.organization_id AND a.company_id=OLD.id AND a.status <> 'draft') THEN
    RAISE EXCEPTION 'Company presentation is frozen after submission';
  END IF;
  RETURN NEW;
END; $$""",
        "REVOKE ALL ON FUNCTION atlas.protect_company_identity() FROM PUBLIC",
        "CREATE TRIGGER protect_company_identity BEFORE UPDATE ON atlas.company FOR EACH ROW EXECUTE FUNCTION atlas.protect_company_identity()",
        """CREATE FUNCTION atlas.protect_dossier_item_identity() RETURNS trigger LANGUAGE plpgsql
SET search_path=pg_catalog,atlas,pg_temp AS $$
BEGIN
  IF NEW.revision <> OLD.revision + 1 THEN
    RAISE EXCEPTION 'Dossier item updates must increment revision exactly once';
  END IF;
  IF ROW(NEW.id, NEW.organization_id, NEW.company_id, NEW.module_id, NEW.created_by, NEW.created_at)
     IS DISTINCT FROM ROW(OLD.id, OLD.organization_id, OLD.company_id, OLD.module_id, OLD.created_by, OLD.created_at) THEN
    RAISE EXCEPTION 'Dossier item identity and creator are immutable';
  END IF;
  RETURN NEW;
END; $$""",
        "REVOKE ALL ON FUNCTION atlas.protect_dossier_item_identity() FROM PUBLIC",
        "CREATE TRIGGER protect_dossier_item_identity BEFORE UPDATE ON atlas.dossier_item FOR EACH ROW EXECUTE FUNCTION atlas.protect_dossier_item_identity()",
        """DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='atlas_app') THEN
    GRANT INSERT, UPDATE ON atlas.company TO atlas_app;
    GRANT INSERT ON atlas.company_access TO atlas_app;
    GRANT SELECT, INSERT, UPDATE ON atlas.dossier_item TO atlas_app;
    GRANT EXECUTE ON FUNCTION atlas.context_role(), atlas.protect_company_identity(), atlas.protect_dossier_item_identity() TO atlas_app;
  END IF;
END; $$""",
    ])
    for statement in statements:
        op.execute(statement)


def downgrade():
    raise RuntimeError("v0.2 preserves reversible business data. Use a reviewed roll-forward migration instead of dropping companies, items or audit events.")
