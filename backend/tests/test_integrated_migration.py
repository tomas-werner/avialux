"""Migration/seed checks. Optional PGlite cases use stdin/stdout, never sockets."""
from contextlib import nullcontext
import importlib.util
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
from types import SimpleNamespace

from alembic import command
from alembic.config import Config
import pytest
from sqlalchemy import inspect, select, text
from sqlalchemy.orm import Session

from atlas.db import build_engine, check_runtime_database
from atlas.fixtures import COMPANY_A, COMPANY_B, ORG_A, ORG_B, PERSONAS
from atlas.models import Base, Organization
from atlas.seed import seed_database, seed_integration_defaults


ROOT = Path(__file__).resolve().parents[1]
MIGRATION_PATH = ROOT / "migrations" / "versions" / "0003_integrated_workspace.py"
spec = importlib.util.spec_from_file_location("atlas_migration_0003", MIGRATION_PATH)
migration = importlib.util.module_from_spec(spec)
spec.loader.exec_module(migration)


def config_for(monkeypatch, url, output=None):
    monkeypatch.setenv("ATLAS_ENV", "test")
    monkeypatch.setenv("ATLAS_DATABASE_URL", url)
    monkeypatch.setenv("ATLAS_MIGRATION_DATABASE_URL", url)
    return Config(str(ROOT / "alembic.ini"), output_buffer=output)


def test_0003_preserves_populated_baseline_and_refuses_destructive_downgrade(tmp_path, monkeypatch):
    url = "sqlite:///" + str(tmp_path / "integrated.sqlite")
    config = config_for(monkeypatch, url)
    command.upgrade(config, "0002_reversible_management")
    engine = build_engine(url)
    seed_database(engine)
    with engine.begin() as db:
        db.execute(text("INSERT INTO analysis (id,organization_id,company_id,status,revision,prepared_by,updated_at,source_filename,source_sha256,rows,checks,metrics) VALUES (:id,:org,:company,'draft',1,:actor,CURRENT_TIMESTAMP,'preserve.csv',:sha,'[]','[]','{}')"), {"id": "preserved-analysis", "org": ORG_A, "company": COMPANY_A, "actor": PERSONAS["analyst"][0], "sha": "1" * 64})
    command.upgrade(config, "head")
    command.upgrade(config, "head")
    seed_database(engine)
    check_runtime_database(engine)
    with engine.connect() as db:
        assert db.execute(text("SELECT source_filename FROM analysis WHERE id='preserved-analysis'")).scalar_one() == "preserve.csv"
        assert db.execute(text("SELECT version_num FROM alembic_version")).scalar_one() == "0003_integrated_workspace"
        assert db.execute(text("SELECT count(*) FROM module_catalog")).scalar_one() == 13
        assert db.execute(text("SELECT count(*) FROM fiscal_period")).scalar_one() == 2
    with pytest.raises(RuntimeError, match="Destructive downgrade is disabled"):
        command.downgrade(config, "0002_reversible_management")
    with engine.connect() as db:
        assert db.execute(text("SELECT count(*) FROM analysis WHERE id='preserved-analysis'")).scalar_one() == 1
        assert db.execute(text("SELECT version_num FROM alembic_version")).scalar_one() == "0003_integrated_workspace"
    engine.dispose()


def test_integration_seed_is_idempotent_demo_only_and_preserves_disabled_choices():
    engine = build_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    seed_database(engine)
    with Session(engine) as db, db.begin():
        db.add(Organization(id="not-a-demo-tenant", name="Unseeded tenant"))
        db.execute(text("UPDATE organization_module SET enabled=false,revision=2 WHERE module_id='risques'"))
        db.execute(text("UPDATE module_permission SET active=false,revision=2 WHERE user_id=:user AND module_id='collecte' AND action='write'"), {"user": PERSONAS["analyst"][0]})
    seed_integration_defaults(engine)
    seed_database(engine)
    with engine.connect() as db:
        assert db.execute(text("SELECT count(*) FROM organization_module")).scalar_one() == 13
        assert db.execute(text("SELECT count(*) FROM module_permission")).scalar_one() == 340
        assert db.execute(text("SELECT count(*) FROM fiscal_period")).scalar_one() == 2
        assert db.execute(text("SELECT enabled FROM organization_module WHERE module_id='risques'")).scalar_one() == 0
        assert db.execute(text("SELECT count(*) FROM module_permission WHERE user_id=:user AND module_id='collecte' AND action='write' AND active"), {"user": PERSONAS["analyst"][0]}).scalar_one() == 0
        assert db.execute(text("SELECT count(*) FROM organization_module WHERE organization_id<>:org"), {"org": ORG_A}).scalar_one() == 0
        assert db.execute(text("SELECT count(*) FROM module_permission WHERE user_id=:user AND (module_id<>'reporting' OR company_id<>:company OR action NOT IN ('read','export'))"), {"user": PERSONAS["associate"][0], "company": COMPANY_A}).scalar_one() == 0
        assert db.execute(text("SELECT count(*) FROM module_permission WHERE organization_id=:org"), {"org": ORG_B}).scalar_one() == 0
        assert set(db.execute(text("SELECT company_id FROM fiscal_period")).scalars()) == {COMPANY_A, COMPANY_B}
    engine.dispose()


def test_runtime_check_rejects_missing_integrated_table():
    engine = build_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    with engine.begin() as db:
        db.execute(text("DROP TABLE ui_preference"))  # Disposable test database only.
    with pytest.raises(RuntimeError, match="ui_preference"):
        check_runtime_database(engine)
    engine.dispose()


def test_sql_assets_are_immutable_exact_copies_and_contract_is_complete():
    contract = migration.load_contract()
    assets = migration.load_sql_assets(contract)
    assert len(assets) == 4
    for name, sql in zip(migration.SQL_FILES, assets):
        assert sql == (ROOT.parent / "docs" / "architecture" / "sql" / name).read_text()
    assert len(contract["expected"]["module_catalog"]) == 13
    assert sum(row["relkind"] == "r" for row in contract["expected"]["relations"]) == 25
    assert sum(row["relrowsecurity"] and row["relforcerowsecurity"] for row in contract["expected"]["relations"]) == 23


def offline_sql(monkeypatch):
    stream = io.StringIO()
    config = config_for(monkeypatch, "postgresql+psycopg://atlas_migrator:fixture@unused/atlas", stream)
    command.upgrade(config, "head", sql=True)
    return stream.getvalue()


def test_offline_sql_is_fresh_only_and_has_one_transaction(monkeypatch):
    sql = offline_sql(monkeypatch)
    assert sql.count("BEGIN;") == 1
    assert sql.count("COMMIT;") == 1
    assert "Offline 0003 requires atlas_next to be absent" in sql
    assert "CREATE POLICY assignment_directory_for_director" in sql
    assert "PREPARE atlas_" not in sql


# PGlite is an optional isolated test dependency. This bridge only transports
# SQL through subprocess stdin/stdout to an ephemeral WASM instance. It is not
# a PostgreSQL server, a network protocol, or a production database adapter.
NODE_BRIDGE = r"""
import {createInterface} from 'node:readline';
const {PGlite}=await import(process.env.PGLITE_MODULE_URL);
const db=new PGlite();
const io=createInterface({input:process.stdin});
for await(const line of io){
  let request;try{
    request=JSON.parse(line);
    if(request.close){await db.close();io.close();process.stdin.destroy();process.stdout.write('{"ok":true}\n');break;}
    const result=await db.exec(request.sql);
    process.stdout.write(JSON.stringify({ok:true,rows:result.at(-1)?.rows??[]})+'\n');
  }catch(error){process.stdout.write(JSON.stringify({ok:false,code:error.code,message:error.message})+'\n');}
}
"""


class WasmSqlError(RuntimeError):
    def __init__(self, data):
        super().__init__(data["message"])
        self.code = data.get("code")


class BridgeResult:
    def __init__(self, rows):
        self.rows = rows

    def mappings(self):
        return self

    def all(self):
        return self.rows

    def one(self):
        assert len(self.rows) == 1
        return SimpleNamespace(**self.rows[0])

    def scalar_one(self):
        assert len(self.rows) == 1
        return next(iter(self.rows[0].values()))

    def scalar_one_or_none(self):
        return self.scalar_one() if self.rows else None

    def __iter__(self):
        return iter(SimpleNamespace(**row) for row in self.rows)


class PgBridge:
    dialect = SimpleNamespace(name="postgresql")

    def __init__(self):
        module_url = os.getenv("PGLITE_MODULE_URL")
        if not module_url or not shutil.which("node"):
            pytest.skip("Set PGLITE_MODULE_URL to the isolated PGlite module for actual PostgreSQL WASM catalog checks.")
        self.process = subprocess.Popen([shutil.which("node"), "--input-type=module", "-e", NODE_BRIDGE], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.exec_driver_sql("CREATE ROLE atlas_migrator NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS; CREATE ROLE atlas_app NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS; GRANT CREATE ON DATABASE postgres TO atlas_migrator; GRANT USAGE,CREATE ON SCHEMA public TO atlas_migrator; SET ROLE atlas_migrator;")

    def exec_driver_sql(self, sql):
        self.process.stdin.write(json.dumps({"sql": str(sql)}) + "\n")
        self.process.stdin.flush()
        result = json.loads(self.process.stdout.readline())
        if not result["ok"]:
            raise WasmSqlError(result)
        return BridgeResult(result["rows"])

    def execute(self, sql):
        return self.exec_driver_sql(str(sql))

    def connect(self):
        return nullcontext(self)

    def close(self):
        try:
            if self.process.poll() is None:
                self.process.stdin.write('{"close":true}\n')
                self.process.stdin.flush()
                self.process.stdout.readline()
                self.process.wait(timeout=10)
        finally:
            if self.process.poll() is None:
                self.process.kill()
                self.process.wait(timeout=10)
            for pipe in (self.process.stdin, self.process.stdout, self.process.stderr):
                pipe.close()


@pytest.fixture
def pg():
    connection = PgBridge()
    try:
        yield connection
    finally:
        connection.close()


def load_baseline(pg):
    pg.exec_driver_sql((ROOT.parent / "docs/architecture/tests/atlas_v0_3_baseline.sql").read_text())


def install_manual(pg):
    load_baseline(pg)
    for sql in migration.load_sql_assets(migration.load_contract()):
        pg.exec_driver_sql(sql)


def upgrade_on_bridge(pg, monkeypatch):
    monkeypatch.setattr(migration.op, "get_context", lambda: SimpleNamespace(as_sql=False, dialect=pg.dialect))
    monkeypatch.setattr(migration.op, "get_bind", lambda: pg)
    pg.exec_driver_sql("BEGIN;")
    try:
        migration.upgrade()
        pg.exec_driver_sql("COMMIT;")
    except BaseException:
        pg.exec_driver_sql("ROLLBACK;")
        raise


def test_pglite_executes_complete_offline_migration_and_runtime_gate(pg, monkeypatch):
    pg.exec_driver_sql(offline_sql(monkeypatch))
    assert pg.exec_driver_sql("SELECT version_num FROM public.alembic_version").scalar_one() == "0003_integrated_workspace"
    with pytest.raises(RuntimeError, match="Unsafe PostgreSQL runtime role"):
        check_runtime_database(pg)
    pg.exec_driver_sql("SET ROLE atlas_app;")
    check_runtime_database(pg)
    pg.exec_driver_sql("SET ROLE atlas_migrator; ALTER TABLE atlas_next.module_version NO FORCE ROW LEVEL SECURITY; SET ROLE atlas_app;")
    with pytest.raises(RuntimeError, match="not forced"):
        check_runtime_database(pg)


def test_pglite_online_upgrade_installs_fresh_schema(pg, monkeypatch):
    load_baseline(pg)
    upgrade_on_bridge(pg, monkeypatch)
    migration.verify_existing_schema(pg)
    assert len(pg.exec_driver_sql(migration.load_contract()["additional_policy_query"]).all()) == 1


def test_pglite_adopts_exact_manual_schema_and_keeps_director_financial_scope(pg, monkeypatch):
    install_manual(pg)
    pg.exec_driver_sql("""
      INSERT INTO atlas.organization VALUES ('fixture-org','Fixture'),('foreign-org','Foreign');
      INSERT INTO atlas.app_user VALUES ('fixture-director','Director','fixture-director',true),('fixture-analyst','Analyst','fixture-analyst',true);
      INSERT INTO atlas.organization_membership VALUES ('fixture-org','fixture-director','director',true),('fixture-org','fixture-analyst','analyst',true);
      INSERT INTO atlas.company(id,organization_id,code,name,sector,city,currency,fiscal_year) VALUES ('allowed-company','fixture-org','A','Allowed','Test','Test','MAD',2025),('unassigned-company','fixture-org','B','Unassigned','Test','Test','MAD',2025);
      INSERT INTO atlas.company_access VALUES ('fixture-org','allowed-company','fixture-director'),('fixture-org','allowed-company','fixture-analyst'),('fixture-org','unassigned-company','fixture-analyst');
      INSERT INTO atlas.analysis(id,organization_id,company_id,status,revision,prepared_by,updated_at,source_filename,source_sha256,rows,checks,metrics) VALUES ('hidden-analysis','fixture-org','unassigned-company','draft',1,'fixture-analyst',now(),'fixture.csv',repeat('a',64),'[]','[]','{}');
      SET ROLE atlas_app;
      SELECT set_config('atlas.organization_id','fixture-org',false),set_config('atlas.user_id','fixture-director',false),set_config('atlas.role','director',false);
      INSERT INTO atlas_next.ui_preference(id,organization_id,user_id,created_by,updated_by,preferences) VALUES ('preserved-preference','fixture-org','fixture-director','fixture-director','fixture-director','{"density":"compact","accent":"blue","formPresentation":"drawer","sidebarCollapsed":false,"portfolioView":"list","portfolioColumns":[],"showKpis":true}');
      SET ROLE atlas_migrator;
    """)
    upgrade_on_bridge(pg, monkeypatch)
    pg.exec_driver_sql("SET ROLE atlas_app;")
    assert pg.exec_driver_sql("SELECT id FROM atlas_next.ui_preference").all() == [{"id": "preserved-preference"}]
    assert pg.exec_driver_sql("SELECT count(*) FROM atlas.company_access").scalar_one() == 3
    assert pg.exec_driver_sql("SELECT id FROM atlas.company ORDER BY id").all() == [{"id": "allowed-company"}]
    assert pg.exec_driver_sql("SELECT id FROM atlas.analysis").all() == []
    pg.exec_driver_sql("SELECT set_config('atlas.user_id','fixture-analyst',false),set_config('atlas.role','analyst',false);")
    assert pg.exec_driver_sql("SELECT count(*) FROM atlas.company_access").scalar_one() == 2


@pytest.mark.parametrize("drift,category", [
    ("ALTER TABLE atlas_next.module_version NO FORCE ROW LEVEL SECURITY", "relations"),
    ("ALTER TABLE atlas_next.metric_value DROP CONSTRAINT metric_value_unit_currency_check", "constraints"),
    ("ALTER FUNCTION atlas_next.current_role() SECURITY DEFINER", "functions"),
    ("GRANT UPDATE ON atlas_next.version_event TO atlas_app", "relation_grants"),
])
def test_pglite_refuses_divergent_manual_adoption_without_repair(pg, monkeypatch, drift, category):
    install_manual(pg)
    pg.exec_driver_sql(drift)
    with pytest.raises(RuntimeError, match=category):
        upgrade_on_bridge(pg, monkeypatch)
    assert pg.exec_driver_sql(migration.load_contract()["additional_policy_query"]).all() == []
    assert pg.exec_driver_sql("SELECT version_num FROM public.alembic_version").scalar_one() == "0002_reversible_management"


def test_pglite_offline_0003_refuses_existing_manual_schema(pg, monkeypatch):
    install_manual(pg)
    stream = io.StringIO()
    config = config_for(monkeypatch, "postgresql+psycopg://atlas_migrator:fixture@unused/atlas", stream)
    command.upgrade(config, "0002_reversible_management:head", sql=True)
    with pytest.raises(WasmSqlError, match="Offline 0003 requires"):
        pg.exec_driver_sql(stream.getvalue())
    pg.exec_driver_sql("ROLLBACK;")
    migration.verify_existing_schema(pg)
