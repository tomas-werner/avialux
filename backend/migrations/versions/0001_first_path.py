"""First development path, with PostgreSQL isolation and narrowly scoped grants.

The thirteen legacy SQL files are reference material and are NOT executed here.
PostgreSQL statements must be tested on a real PostgreSQL service before release.
SQLite exercises application rules only and cannot validate PostgreSQL RLS.
"""
from alembic import op
import sqlalchemy as sa

revision = "0001_first_path"
down_revision = None
branch_labels = None
depends_on = None


def upgrade():
    postgres = op.get_context().dialect.name == "postgresql"
    schema = "atlas" if postgres else None
    prefix = "atlas." if postgres else ""
    if postgres:
        op.execute("CREATE SCHEMA IF NOT EXISTS atlas")
        op.execute("REVOKE CREATE ON SCHEMA atlas FROM PUBLIC")

    op.create_table("organization",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("name", sa.String(200), nullable=False), schema=schema)
    op.create_table("app_user",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("name", sa.String(120), nullable=False),
        sa.Column("persona", sa.String(40), nullable=False, unique=True),
        sa.Column("active", sa.Boolean, nullable=False), schema=schema)
    op.create_table("organization_membership",
        sa.Column("organization_id", sa.String(36), sa.ForeignKey(prefix + "organization.id"), primary_key=True),
        sa.Column("user_id", sa.String(36), sa.ForeignKey(prefix + "app_user.id"), primary_key=True),
        sa.Column("role", sa.String(20), nullable=False),
        sa.Column("active", sa.Boolean, nullable=False),
        sa.CheckConstraint("role IN ('analyst','reviewer','director','associate')", name="membership_role"), schema=schema)
    op.create_table("company",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("organization_id", sa.String(36), sa.ForeignKey(prefix + "organization.id"), nullable=False),
        sa.Column("code", sa.String(30), nullable=False),
        sa.Column("name", sa.String(200), nullable=False),
        sa.Column("sector", sa.String(120), nullable=False),
        sa.Column("city", sa.String(80), nullable=False),
        sa.Column("currency", sa.String(3), nullable=False),
        sa.Column("fiscal_year", sa.Integer, nullable=False),
        sa.UniqueConstraint("organization_id", "id", name="company_organization_id_unique"),
        sa.UniqueConstraint("organization_id", "code", name="company_organization_code_unique"), schema=schema)
    op.create_table("company_access",
        sa.Column("organization_id", sa.String(36), primary_key=True),
        sa.Column("company_id", sa.String(36), primary_key=True),
        sa.Column("user_id", sa.String(36), primary_key=True),
        sa.ForeignKeyConstraint(["organization_id", "company_id"], [prefix + "company.organization_id", prefix + "company.id"]),
        sa.ForeignKeyConstraint(["organization_id", "user_id"], [prefix + "organization_membership.organization_id", prefix + "organization_membership.user_id"]), schema=schema)
    op.create_table("web_session",
        sa.Column("token_hash", sa.String(64), primary_key=True),
        sa.Column("user_id", sa.String(36), nullable=False),
        sa.Column("organization_id", sa.String(36), nullable=False),
        sa.Column("csrf_token", sa.String(80), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.ForeignKeyConstraint(["organization_id", "user_id"], [prefix + "organization_membership.organization_id", prefix + "organization_membership.user_id"]), schema=schema)
    op.create_table("analysis",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("organization_id", sa.String(36), nullable=False),
        sa.Column("company_id", sa.String(36), nullable=False),
        sa.Column("status", sa.String(20), nullable=False),
        sa.Column("revision", sa.Integer, nullable=False),
        sa.Column("prepared_by", sa.String(36), nullable=False),
        sa.Column("reviewed_by", sa.String(36), nullable=True),
        sa.Column("approved_by", sa.String(36), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("source_filename", sa.String(255), nullable=False),
        sa.Column("source_sha256", sa.String(64), nullable=False),
        sa.Column("rows", sa.JSON, nullable=False),
        sa.Column("checks", sa.JSON, nullable=False),
        sa.Column("metrics", sa.JSON, nullable=False),
        sa.ForeignKeyConstraint(["organization_id", "company_id"], [prefix + "company.organization_id", prefix + "company.id"]),
        sa.ForeignKeyConstraint(["organization_id", "prepared_by"], [prefix + "organization_membership.organization_id", prefix + "organization_membership.user_id"]),
        sa.ForeignKeyConstraint(["organization_id", "reviewed_by"], [prefix + "organization_membership.organization_id", prefix + "organization_membership.user_id"]),
        sa.ForeignKeyConstraint(["organization_id", "approved_by"], [prefix + "organization_membership.organization_id", prefix + "organization_membership.user_id"]),
        sa.UniqueConstraint("organization_id", "company_id", name="one_current_analysis_per_company"),
        sa.UniqueConstraint("organization_id", "id", name="analysis_organization_id_unique"),
        sa.CheckConstraint("status IN ('draft','submitted','reviewed','approved','published')", name="analysis_status"),
        sa.CheckConstraint("revision >= 1", name="analysis_positive_revision"),
        sa.CheckConstraint("reviewed_by IS NULL OR reviewed_by <> prepared_by", name="independent_review"),
        sa.CheckConstraint("approved_by IS NULL OR approved_by <> prepared_by", name="independent_approval"),
        sa.CheckConstraint("approved_by IS NULL OR reviewed_by IS NULL OR approved_by <> reviewed_by", name="independent_final_approval"),
        sa.CheckConstraint("status IN ('draft','submitted') OR reviewed_by IS NOT NULL", name="review_required"),
        sa.CheckConstraint("status NOT IN ('approved','published') OR approved_by IS NOT NULL", name="approval_required"), schema=schema)
    op.create_table("audit_event",
        sa.Column("id", sa.String(36), primary_key=True),
        sa.Column("organization_id", sa.String(36), nullable=False),
        sa.Column("company_id", sa.String(36), nullable=False),
        sa.Column("analysis_id", sa.String(36), nullable=False),
        sa.Column("actor_id", sa.String(36), nullable=False),
        sa.Column("actor", sa.String(120), nullable=False),
        sa.Column("action", sa.String(40), nullable=False),
        sa.Column("comment", sa.Text, nullable=False),
        sa.Column("at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("details", sa.JSON, nullable=False),
        sa.ForeignKeyConstraint(["organization_id", "company_id"], [prefix + "company.organization_id", prefix + "company.id"]),
        sa.ForeignKeyConstraint(["organization_id", "analysis_id"], [prefix + "analysis.organization_id", prefix + "analysis.id"]),
        sa.ForeignKeyConstraint(["organization_id", "actor_id"], [prefix + "organization_membership.organization_id", prefix + "organization_membership.user_id"]), schema=schema)
    op.create_index("ix_audit_event_organization_id", "audit_event", ["organization_id"], schema=schema)

    if postgres:
        install_postgresql_policy()


def install_postgresql_policy():
    op.execute("""
CREATE FUNCTION atlas.context_organization_id() RETURNS text LANGUAGE sql STABLE
AS $$ SELECT nullif(current_setting('atlas.organization_id', true), '') $$;
CREATE FUNCTION atlas.context_user_id() RETURNS text LANGUAGE sql STABLE
AS $$ SELECT nullif(current_setting('atlas.user_id', true), '') $$;
REVOKE ALL ON FUNCTION atlas.context_organization_id() FROM PUBLIC;
REVOKE ALL ON FUNCTION atlas.context_user_id() FROM PUBLIC;

ALTER TABLE atlas.organization ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.organization_membership ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.company_access ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.company ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.analysis ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.audit_event ENABLE ROW LEVEL SECURITY;

CREATE POLICY organization_scope ON atlas.organization FOR SELECT
USING (id = atlas.context_organization_id());
CREATE POLICY membership_scope ON atlas.organization_membership FOR SELECT
USING (organization_id = atlas.context_organization_id() AND user_id = atlas.context_user_id() AND active);
CREATE POLICY assignment_scope ON atlas.company_access FOR SELECT
USING (organization_id = atlas.context_organization_id() AND user_id = atlas.context_user_id() AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m
  WHERE m.organization_id=company_access.organization_id AND m.user_id=atlas.context_user_id() AND m.active
));
CREATE POLICY company_scope ON atlas.company FOR SELECT
USING (organization_id = atlas.context_organization_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a
  WHERE a.organization_id=company.organization_id AND a.company_id=company.id AND a.user_id=atlas.context_user_id()
));
CREATE POLICY analysis_read ON atlas.analysis FOR SELECT
USING (organization_id = atlas.context_organization_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a
  WHERE a.organization_id=analysis.organization_id AND a.company_id=analysis.company_id AND a.user_id=atlas.context_user_id()
) AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m
  WHERE m.organization_id=analysis.organization_id AND m.user_id=atlas.context_user_id()
    AND m.active AND (m.role <> 'associate' OR analysis.status='published')
));
CREATE POLICY analysis_insert ON atlas.analysis FOR INSERT
WITH CHECK (organization_id = atlas.context_organization_id() AND prepared_by=atlas.context_user_id() AND status='draft' AND EXISTS (
  SELECT 1 FROM atlas.company_access a WHERE a.organization_id=analysis.organization_id AND a.company_id=analysis.company_id AND a.user_id=atlas.context_user_id()
) AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m WHERE m.organization_id=analysis.organization_id AND m.user_id=atlas.context_user_id() AND m.active AND m.role='analyst'
));
CREATE POLICY analysis_update ON atlas.analysis FOR UPDATE
USING (organization_id = atlas.context_organization_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a WHERE a.organization_id=analysis.organization_id AND a.company_id=analysis.company_id AND a.user_id=atlas.context_user_id()
) AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m WHERE m.organization_id=analysis.organization_id AND m.user_id=atlas.context_user_id() AND m.active AND m.role IN ('analyst','reviewer','director')
))
WITH CHECK (organization_id = atlas.context_organization_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a WHERE a.organization_id=analysis.organization_id AND a.company_id=analysis.company_id AND a.user_id=atlas.context_user_id()
));
CREATE POLICY audit_read ON atlas.audit_event FOR SELECT
USING (organization_id = atlas.context_organization_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a WHERE a.organization_id=audit_event.organization_id AND a.company_id=audit_event.company_id AND a.user_id=atlas.context_user_id()
) AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m WHERE m.organization_id=audit_event.organization_id AND m.user_id=atlas.context_user_id() AND m.active AND m.role <> 'associate'
));
CREATE POLICY audit_append ON atlas.audit_event FOR INSERT
WITH CHECK (organization_id = atlas.context_organization_id() AND actor_id=atlas.context_user_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a WHERE a.organization_id=audit_event.organization_id AND a.company_id=audit_event.company_id AND a.user_id=atlas.context_user_id()
));

CREATE FUNCTION atlas.protect_analysis_version() RETURNS trigger LANGUAGE plpgsql
SET search_path = pg_catalog, atlas, pg_temp AS $$
BEGIN
  IF NEW.revision <> OLD.revision + 1 THEN
    RAISE EXCEPTION 'Analysis updates must increment revision exactly once';
  END IF;
  IF OLD.status='published' THEN
    RAISE EXCEPTION 'Published analysis is immutable';
  END IF;
  IF OLD.status='approved' THEN
    IF NEW.status <> 'published' OR
       (to_jsonb(NEW) - 'status' - 'revision' - 'updated_at') IS DISTINCT FROM
       (to_jsonb(OLD) - 'status' - 'revision' - 'updated_at') THEN
      RAISE EXCEPTION 'Approved payload is immutable; only publication is allowed';
    END IF;
  END IF;
  RETURN NEW;
END; $$;
REVOKE ALL ON FUNCTION atlas.protect_analysis_version() FROM PUBLIC;
CREATE TRIGGER protect_analysis_version BEFORE UPDATE ON atlas.analysis
FOR EACH ROW EXECUTE FUNCTION atlas.protect_analysis_version();

DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='atlas_app') THEN
    GRANT USAGE ON SCHEMA atlas TO atlas_app;
    GRANT SELECT ON atlas.organization, atlas.app_user, atlas.organization_membership, atlas.company, atlas.company_access TO atlas_app;
    GRANT SELECT, INSERT, UPDATE, DELETE ON atlas.web_session TO atlas_app;
    GRANT SELECT, INSERT, UPDATE ON atlas.analysis TO atlas_app;
    GRANT SELECT, INSERT ON atlas.audit_event TO atlas_app;
    GRANT EXECUTE ON FUNCTION atlas.context_organization_id(), atlas.context_user_id(), atlas.protect_analysis_version() TO atlas_app;
  END IF;
END; $$;
""")


def downgrade():
    postgres = op.get_context().dialect.name == "postgresql"
    schema = "atlas" if postgres else None
    for table in ("audit_event", "analysis", "web_session", "company_access", "company", "organization_membership", "app_user", "organization"):
        op.drop_table(table, schema=schema)
    if postgres:
        op.execute("DROP FUNCTION IF EXISTS atlas.protect_analysis_version()")
        op.execute("DROP FUNCTION IF EXISTS atlas.context_user_id()")
        op.execute("DROP FUNCTION IF EXISTS atlas.context_organization_id()")

