"""Install or strictly adopt the reviewed integrated workspace without data loss.

The four SQL assets are immutable copies of the validated proposal. PostgreSQL
online adoption compares an existing manual installation to a catalog contract;
it never silently skips CREATE statements or rewrites business history. Catalog
deparsing differences between PostgreSQL versions cause a conservative refusal
requiring review, rather than a weaker adoption. Fresh offline SQL is supported
only when atlas_next does not exist. SQLite serves application tests, not RLS.
"""
from hashlib import sha256
import json
from pathlib import Path

from alembic import op
import sqlalchemy as sa


revision = "0003_integrated_workspace"
down_revision = "0002_reversible_management"
branch_labels = None
depends_on = None

ASSET_DIRECTORY = Path(__file__).resolve().parents[1] / "sql" / "0003"
CONTRACT_SHA256 = "a39e5296b02a02978eacd473b8b9f74ec9560cdeaebfca50f9e49bf17d9692af"
SQL_FILES = ("01_schema.sql", "02_security.sql", "03_workflow.sql", "04_catalog_and_views.sql")
DIRECTORY_POLICY_SQL = """
CREATE POLICY assignment_directory_for_director ON atlas.company_access
FOR SELECT TO atlas_app USING (
    organization_id=atlas.context_organization_id()
    AND atlas_next.current_role()='director'
)
"""
OFFLINE_GUARD_SQL = """
DO $atlas_0003_offline_guard$
BEGIN
  IF to_regnamespace('atlas_next') IS NOT NULL THEN
    RAISE EXCEPTION 'Offline 0003 requires atlas_next to be absent. Use alembic upgrade head online for strict adoption of an existing manual installation.';
  END IF;
END
$atlas_0003_offline_guard$;
"""


def load_contract():
    raw = (ASSET_DIRECTORY / "catalog_contract.json").read_bytes()
    if sha256(raw).hexdigest() != CONTRACT_SHA256:
        raise RuntimeError("Migration 0003 catalog contract was modified. Restore the reviewed migration assets.")
    contract = json.loads(raw)
    if contract.get("format_version") != 1:
        raise RuntimeError("Unsupported 0003 catalog contract format.")
    return contract


def load_sql_assets(contract):
    assets = []
    for filename in SQL_FILES:
        raw = (ASSET_DIRECTORY / filename).read_bytes()
        if sha256(raw).hexdigest() != contract["source_sha256"][filename]:
            raise RuntimeError(f"Migration 0003 SQL asset was modified: {filename}.")
        assets.append(raw.decode("utf-8"))
    return assets


def _rows(connection, query):
    return [dict(row) for row in connection.exec_driver_sql(query).mappings().all()]


def verify_existing_schema(connection, contract=None):
    """Read-only, strict adoption gate. This function never repairs a divergence."""
    contract = contract or load_contract()
    owners = _rows(connection, """
        SELECT 'schema' AS object_kind,n.nspname AS object_name
          FROM pg_namespace n WHERE n.nspname='atlas_next'
            AND n.nspowner<>(SELECT oid FROM pg_roles WHERE rolname=current_user)
        UNION ALL
        SELECT 'relation',c.relname FROM pg_class c
          JOIN pg_namespace n ON n.oid=c.relnamespace
          WHERE n.nspname='atlas_next'
            AND c.relowner<>(SELECT oid FROM pg_roles WHERE rolname=current_user)
        UNION ALL
        SELECT 'function',p.proname FROM pg_proc p
          JOIN pg_namespace n ON n.oid=p.pronamespace
          WHERE n.nspname='atlas_next'
            AND p.proowner<>(SELECT oid FROM pg_roles WHERE rolname=current_user)
        ORDER BY object_kind,object_name
    """)
    if owners:
        raise RuntimeError("Refusing atlas_next adoption: the migration role must own every schema object. Review ownership explicitly; no ownership was changed.")
    differences = []
    for category, query in contract["queries"].items():
        if _rows(connection, query) != contract["expected"][category]:
            differences.append(category)
    if differences:
        raise RuntimeError("Refusing divergent manual atlas_next schema. Review these catalog sections: " + ", ".join(differences) + ". No existing data or SQL definitions were rewritten.")


def _install_directory_policy(connection, contract):
    # A director may enumerate assignments in their organization. Financial
    # policies still require a.user_id=current actor and explicit company scope.
    # No company lookup here: company SELECT already depends on company_access.
    existing = _rows(connection, contract["additional_policy_query"])
    if existing:
        if existing != contract["additional_policy"]:
            raise RuntimeError("Refusing divergent assignment_directory_for_director policy. No policy was replaced.")
    else:
        connection.exec_driver_sql(DIRECTORY_POLICY_SQL)


def _upgrade_sqlite(connection, contract):
    from atlas.models import Base

    tables = [table for table in Base.metadata.sorted_tables if table.schema == "atlas_next"]
    if len(tables) != 25:
        raise RuntimeError("Integrated SQLite metadata is incomplete; expected 25 tables.")
    overlap = set(sa.inspect(connection).get_table_names()) & {table.name for table in tables}
    if overlap:
        raise RuntimeError("SQLite manual-schema adoption is unsupported; existing integration tables require explicit review: " + ", ".join(sorted(overlap)))
    connection = connection.execution_options(schema_translate_map={"atlas": None, "atlas_next": None})
    for table in tables:
        table.create(connection, checkfirst=False)
    for table_name in ("module_catalog", "schema_meta"):
        table = Base.metadata.tables["atlas_next." + table_name]
        connection.execute(table.insert(), contract["expected"][table_name])


def upgrade():
    context = op.get_context()
    contract = load_contract()
    assets = load_sql_assets(contract)
    if context.dialect.name == "postgresql":
        if context.as_sql:
            # Alembic owns the surrounding transaction. No nested BEGIN/COMMIT.
            op.execute(OFFLINE_GUARD_SQL)
            for sql in assets:
                op.execute(sql)
            op.execute(DIRECTORY_POLICY_SQL)
            return
        connection = op.get_bind()
        present = _rows(connection, "SELECT to_regnamespace('atlas_next') IS NOT NULL AS present")[0]["present"]
        if present:
            # Reuse the immutable prerequisite DO block without CREATE SCHEMA.
            prerequisite = assets[0].split("CREATE SCHEMA atlas_next;", 1)[0]
            connection.exec_driver_sql(prerequisite)
            verify_existing_schema(connection, contract)
        else:
            for sql in assets:
                connection.exec_driver_sql(sql)
        _install_directory_policy(connection, contract)
    elif context.dialect.name == "sqlite":
        if context.as_sql:
            raise RuntimeError("SQLite migration 0003 must run online against a disposable development/test database.")
        _upgrade_sqlite(op.get_bind(), contract)
    else:
        raise RuntimeError("Migration 0003 supports PostgreSQL and SQLite development tests only.")


def downgrade():
    raise RuntimeError("Migration 0003 preserves integrated business versions, sources, permissions and audit history. Destructive downgrade is disabled; use an explicitly reviewed roll-forward migration or recovery procedure.")
