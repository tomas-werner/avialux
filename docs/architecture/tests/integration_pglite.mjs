/**
 * Execute the additive SQL proposal in an ephemeral PostgreSQL WASM instance.
 * Usage: node integration_pglite.mjs [/absolute/baseline.sql] [/absolute/report.json]
 * Default baseline: atlas_v0_3_baseline.sql beside this file (test fixture only).
 * PGLITE_MODULE_URL may point to an isolated PGlite dist/index.js file URL.
 * Otherwise @electric-sql/pglite must resolve from this script's node_modules.
 * No server, socket, repository SQL rewrite, or existing database is used.
 * Never run the baseline fixture against an existing application database.
 */
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { readFile, writeFile } from 'node:fs/promises';
import { isAbsolute, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const baselinePath = process.argv[2] ? resolve(process.argv[2]) : fileURLToPath(new URL('./atlas_v0_3_baseline.sql', import.meta.url));
const reportPath = process.argv[3] && resolve(process.argv[3]);
let moduleSpecifier = process.env.PGLITE_MODULE_URL || '@electric-sql/pglite';
if (isAbsolute(moduleSpecifier)) moduleSpecifier = pathToFileURL(moduleSpecifier).href;
const report = {
  suite: 'atlas_next integration',
  started_at: new Date().toISOString(),
  runtime: 'ephemeral PGlite in-process, one connection',
  baseline: baselinePath,
  inputs: {},
  checks: [],
  limitations: [
    'The measured WASM PostgreSQL version may differ from native PostgreSQL 16.',
    'One connection: no concurrent sessions, lock contention or race verification.',
    'SET ROLE checks privileges/RLS; login authentication, sockets, TLS and pooling are not exercised.',
    'Direct execution of Alembic-generated baseline SQL; no SQLAlchemy/psycopg/online migration or HTTP test.',
    'No persistence, backup/restore, Compose, worker, accounting engine or export-file generation test.',
    'Application context is trusted backend input; this suite does not authorize direct SQL access for users.',
  ],
};
const digest = content => createHash('sha256').update(content).digest('hex');
const actors = {
  analyst: { org: 'smoke-org-a', user: 'smoke-analyst-a', role: 'analyst' },
  reviewer: { org: 'smoke-org-a', user: 'smoke-reviewer-a', role: 'reviewer' },
  director: { org: 'smoke-org-a', user: 'smoke-director-a', role: 'director' },
  associate: { org: 'smoke-org-a', user: 'smoke-associate-a', role: 'associate' },
  noAcl: { org: 'smoke-org-a', user: 'smoke-noacl-a', role: 'analyst' },
  analystB: { org: 'smoke-org-b', user: 'smoke-analyst-b', role: 'analyst' },
  directorB: { org: 'smoke-org-b', user: 'smoke-director-b', role: 'director' },
};
const orgA = actors.director.org, orgB = actors.directorB.org;
const companyA = 'smoke-company-a', companyA2 = 'smoke-company-a2';
const companyHidden = 'smoke-company-hidden', companyB = 'smoke-company-b';
const periodA = 'smoke-period-a', periodA2 = 'smoke-period-a2', periodB = 'smoke-period-b';
const versionModules = { 'smoke-collect': 'collecte', 'smoke-finance': 'analyse_financiere', 'smoke-report': 'reporting' };
const preferences = { density: 'compact', accent: 'blue', formPresentation: 'drawer', sidebarCollapsed: false, portfolioView: 'list', portfolioColumns: ['sector', 'status'], showKpis: true };
let db, stage = 'load runtime', protectedTables = [];

async function rows(sql, values = []) { return (await db.query(sql, values)).rows; }
async function check(name, operation) {
  stage = name;
  const detail = await operation();
  report.checks.push({ name, ok: true, ...(detail === undefined ? {} : { detail }) });
}
async function asActor(actor, operation) {
  await db.exec('BEGIN; SET LOCAL ROLE atlas_app;');
  try {
    await db.query("SELECT set_config('atlas.organization_id',$1,true),set_config('atlas.user_id',$2,true),set_config('atlas.role','',true)", [actor?.org || '', actor?.user || '']);
    if (actor) {
      const membership = await rows('SELECT m.role FROM atlas.organization_membership m JOIN atlas.app_user u ON u.id=m.user_id WHERE m.organization_id=$1 AND m.user_id=$2 AND m.active AND u.active', [actor.org, actor.user]);
      assert.equal(membership.length, 1, 'Fixture actor must have active membership');
      assert.equal(membership[0].role, actor.role, 'Application role must come from membership');
      await db.query("SELECT set_config('atlas.role',$1,true)", [membership[0].role]);
    }
    const result = await operation();
    await db.exec('COMMIT;');
    return result;
  } catch (error) {
    await db.exec('ROLLBACK;');
    throw error;
  }
}
async function rejects(code, operation) {
  try { await operation(); }
  catch (error) {
    assert.equal(error.code, code, `Expected SQLSTATE ${code}, received ${error.code}: ${error.message}`);
    return code;
  }
  throw new Error(`Expected SQLSTATE ${code}; operation unexpectedly succeeded`);
}
function identifier(value) { assert.match(value, /^[a-z_][a-z_0-9]*$/); return `"${value}"`; }
async function insert(table, values) {
  const entries = Object.entries(values);
  return (await rows(`INSERT INTO atlas_next.${identifier(table)} (${entries.map(([key]) => identifier(key)).join(',')}) VALUES (${entries.map((_, index) => '$' + (index + 1)).join(',')}) RETURNING *`, entries.map(([, value]) => value)))[0];
}
function actorFields(actor = actors.analyst) { return { created_by: actor.user, updated_by: actor.user }; }
function scoped(versionId, extra = {}, actor = actors.analyst) {
  return { organization_id: orgA, company_id: companyA, period_id: periodA, module_id: versionModules[versionId], version_id: versionId, ...actorFields(actor), ...extra };
}
async function version(id) {
  const found = await rows('SELECT id,status,revision::integer AS revision,content_revision::integer AS content_revision,prepared_by,reviewed_by,approved_by,content_sha256 FROM atlas_next.module_version WHERE id=$1', [id]);
  assert.equal(found.length, 1, `Version ${id} must be visible to the fixture actor`);
  return found[0];
}
async function transition(id, target, { expected, comment = 'Fixture decision', hash } = {}) {
  const current = await version(id);
  return (await rows('SELECT id,status,revision::integer AS revision,content_revision::integer AS content_revision,prepared_by,reviewed_by,approved_by,content_sha256 FROM atlas_next.transition_version($1,$2,$3,$4,$5,$6,$7,$8,$9)', [orgA, companyA, periodA, versionModules[id], id, expected ?? current.revision, target, comment, hash ?? (target === 'submitted' ? 'a'.repeat(64) : null)]))[0];
}
async function completeWorkflow(id) {
  await asActor(actors.analyst, () => transition(id, 'submitted'));
  await asActor(actors.reviewer, () => transition(id, 'reviewed'));
  await asActor(actors.director, () => transition(id, 'approved'));
  return asActor(actors.director, () => transition(id, 'published'));
}
async function zeroProtectedRows() {
  for (const table of protectedTables) {
    assert.equal((await rows(`SELECT count(*)::integer AS n FROM atlas_next.${identifier(table)}`))[0].n, 0, `${table} must not expose rows without context`);
  }
  for (const name of ['workflow_event', 'published_reporting_metrics', 'effective_module_access']) {
    assert.equal((await rows(`SELECT count(*)::integer AS n FROM atlas_next.${identifier(name)}`))[0].n, 0, `${name} must retain caller RLS`);
  }
}
async function addRun(id, inputRevision) {
  return insert('calculation_run', scoped('smoke-finance', { id, engine_name: 'fixture-only', engine_version: '1', input_content_revision: inputRevision, input_sha256: 'c'.repeat(64), status: 'succeeded', started_at: '2026-01-01T00:00:00Z', finished_at: '2026-01-01T00:00:01Z' }));
}
async function addCalculatedMetric(id, runId) {
  return insert('metric_value', scoped('smoke-finance', { id, metric_code: id, value: '12.34567890', unit: 'ratio', value_status: 'available', origin: 'calculated', run_id: runId, method_version: 'fixture-1', as_of: '2026-12-31' }));
}

try {
  const { PGlite } = await import(moduleSpecifier);
  db = new PGlite();
  report.engine = (await rows('SELECT version() AS version,current_database() AS database,current_user AS bootstrap_user'))[0];
  const baseline = await readFile(baselinePath, 'utf8');
  report.inputs[baselinePath] = digest(baseline);
  const sqlFiles = [];
  for (const name of ['01_schema.sql', '02_security.sql', '03_workflow.sql', '04_catalog_and_views.sql']) {
    const path = fileURLToPath(new URL('../sql/' + name, import.meta.url));
    const sql = await readFile(path, 'utf8');
    report.inputs[path] = digest(sql);
    sqlFiles.push({ name, sql });
  }
  const examplesPath = fileURLToPath(new URL('../sql/05_api_queries.sql', import.meta.url));
  const examples = await readFile(examplesPath, 'utf8');
  report.inputs[examplesPath] = digest(examples);
  await check('01_baseline_roles_and_fictional_two_organization_fixture', async () => {
    await db.exec('CREATE ROLE atlas_migrator NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS; CREATE ROLE atlas_app NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS;');
    const database = '"' + report.engine.database.replaceAll('"', '""') + '"';
    await db.exec(`GRANT CREATE ON DATABASE ${database} TO atlas_migrator; GRANT USAGE,CREATE ON SCHEMA public TO atlas_migrator; SET ROLE atlas_migrator;`);
    await db.exec(baseline);
    assert.deepEqual(await rows('SELECT version_num FROM public.alembic_version'), [{ version_num: '0002_reversible_management' }]);
    await db.query('INSERT INTO atlas.organization(id,name) VALUES ($1,$2),($3,$4)', [orgA, 'Fictional organization A', orgB, 'Fictional organization B']);
    for (const [key, actor] of Object.entries(actors)) {
      await db.query('INSERT INTO atlas.app_user(id,name,persona,active) VALUES ($1,$2,$3,true)', [actor.user, 'Fixture ' + key, 'fixture-' + key]);
      await db.query('INSERT INTO atlas.organization_membership(organization_id,user_id,role,active) VALUES ($1,$2,$3,true)', [actor.org, actor.user, actor.role]);
    }
    for (const [id, org, code] of [[companyA, orgA, 'A'], [companyA2, orgA, 'A2'], [companyHidden, orgA, 'HIDDEN'], [companyB, orgB, 'A']]) {
      await db.query("INSERT INTO atlas.company(id,organization_id,code,name,sector,city,currency,fiscal_year) VALUES ($1,$2,$3,$4,'Fixture','Fixture','MAD',2026)", [id, org, code, 'Fictional ' + id]);
    }
    for (const actor of Object.values(actors)) {
      for (const company of actor.org === orgA ? (actor === actors.noAcl ? [companyA] : [companyA, companyA2]) : [companyB]) {
        await db.query('INSERT INTO atlas.company_access VALUES ($1,$2,$3)', [actor.org, company, actor.user]);
      }
    }
    // Historical fixtures only, inserted by the baseline owner before atlas_next
    // installation. Every binding assertion below runs as the runtime role.
    for (const [id, company, status, sha] of [['smoke-legacy-draft', companyA, 'draft', '1'.repeat(64)], ['smoke-legacy-published', companyA2, 'published', '2'.repeat(64)]]) {
      await db.query("INSERT INTO atlas.analysis(id,organization_id,company_id,status,revision,prepared_by,reviewed_by,approved_by,updated_at,source_filename,source_sha256,rows,checks,metrics) VALUES ($1,$2,$3,$4,1,$5,$6,$7,now(),'fictional-legacy.csv',$8,'[]','[]','{}')", [id, orgA, company, status, actors.analyst.user, status === 'published' ? actors.reviewer.user : null, status === 'published' ? actors.director.user : null, sha]);
    }
  });
  await check('02_atomic_extension_installation_01_to_04', async () => {
    await db.exec('BEGIN;');
    try {
      for (const file of sqlFiles) { stage = '02_install_' + file.name; await db.exec(file.sql); }
      await db.exec('COMMIT;');
    } catch (error) { await db.exec('ROLLBACK;'); throw error; }
  });
  await check('03_twenty_three_force_rls_tables_and_runtime_privileges', async () => {
    const tables = await rows("SELECT c.relname,c.relrowsecurity,c.relforcerowsecurity,pg_get_userbyid(c.relowner) AS owner FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='atlas_next' AND c.relkind='r' ORDER BY c.relname");
    assert.equal(tables.length, 25);
    protectedTables = tables.filter(t => !['schema_meta', 'module_catalog'].includes(t.relname)).map(t => t.relname);
    assert.equal(protectedTables.length, 23);
    for (const table of tables) {
      assert.equal(table.owner, 'atlas_migrator');
      if (protectedTables.includes(table.relname)) assert.ok(table.relrowsecurity && table.relforcerowsecurity, table.relname);
    }
    const role = (await rows("SELECT rolsuper,rolbypassrls,pg_has_role('atlas_app','atlas_migrator','MEMBER') AS member FROM pg_roles WHERE rolname='atlas_app'"))[0];
    assert.deepEqual(role, { rolsuper: false, rolbypassrls: false, member: false });
    assert.equal((await rows("SELECT count(*)::integer AS n FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='atlas_next' AND p.prosecdef"))[0].n, 0);
    await rejects('42501', () => asActor(actors.analyst, () => db.exec('CREATE TABLE atlas_next.forbidden_runtime_ddl(id integer)')));
    await rejects('42501', () => asActor(actors.analyst, () => db.exec('TRUNCATE atlas_next.module_version')));
    return { total_tables: 25, force_rls_tables: 23 };
  });
  await check('04_director_bootstrap_modules_explicit_permissions_and_periods', async () => {
    for (const actor of [actors.director, actors.directorB]) {
      await asActor(actor, async () => {
        for (const module of ['collecte', 'analyse_financiere', 'reporting', 'fiabilisation']) {
          await insert('organization_module', { organization_id: actor.org, module_id: module, enabled: module !== 'fiabilisation', ...actorFields(actor) });
        }
        const company = actor.org === orgA ? companyA : companyB;
        const users = actor.org === orgA ? [actors.analyst, actors.reviewer, actors.director, actors.associate] : [actors.analystB, actors.directorB];
        for (const user of users) {
          const actions = { analyst: ['read', 'write', 'submit', 'export'], reviewer: ['read', 'review', 'export'], director: ['read', 'write', 'submit', 'approve', 'publish', 'export'], associate: ['read', 'export'] }[user.role];
          for (const module of user.role === 'associate' ? ['reporting'] : ['collecte', 'analyse_financiere', 'reporting', 'fiabilisation']) {
            for (const action of actions) await insert('module_permission', { organization_id: actor.org, company_id: company, user_id: user.user, module_id: module, action, ...actorFields(actor) });
          }
        }
        if (actor.org === orgA) {
          for (const action of ['read', 'write']) await insert('module_permission', { organization_id: orgA, company_id: companyA2, user_id: actors.analyst.user, module_id: 'collecte', action, ...actorFields(actor) });
        }
        for (const [id, scopedCompany] of actor.org === orgA ? [[periodA, companyA], [periodA2, companyA2]] : [[periodB, companyB]]) {
          await insert('fiscal_period', { id, organization_id: actor.org, company_id: scopedCompany, label: 'Fixture 2026', start_date: '2026-01-01', end_date: '2026-12-31', kind: 'annual', currency: 'MAD', ...actorFields(actor) });
        }
      });
    }
  });
  await check('05_no_context_exposes_zero_business_rows_and_views', () => asActor(null, zeroProtectedRows));
  await check('06_company_and_organization_read_isolation', async () => {
    await asActor(actors.analyst, async () => {
      assert.deepEqual(await rows('SELECT id FROM atlas_next.fiscal_period ORDER BY id'), [{ id: periodA }, { id: periodA2 }]);
      assert.deepEqual(await rows('SELECT id FROM atlas.company WHERE id IN ($1,$2)', [companyHidden, companyB]), []);
      assert.deepEqual(await rows('SELECT id FROM atlas_next.organization_module WHERE organization_id=$1', [orgB]), []);
    });
    await asActor(actors.analystB, async () => assert.deepEqual(await rows('SELECT id FROM atlas_next.fiscal_period ORDER BY id'), [{ id: periodB }]));
  });
  await check('07_visual_preferences_are_owned_by_user_and_organization', async () => {
    await asActor(actors.analyst, () => insert('ui_preference', { id: 'smoke-preference', organization_id: orgA, user_id: actors.analyst.user, preferences: JSON.stringify(preferences), ...actorFields() }));
    await asActor(actors.analyst, async () => assert.equal((await rows('SELECT preferences FROM atlas_next.ui_preference'))[0].preferences.density, 'compact'));
    await asActor(actors.reviewer, async () => assert.deepEqual(await rows('SELECT id FROM atlas_next.ui_preference'), []));
    await asActor(actors.analystB, async () => assert.deepEqual(await rows('SELECT id FROM atlas_next.ui_preference'), []));
    await rejects('42501', () => asActor(actors.analyst, () => insert('ui_preference', { organization_id: orgA, user_id: actors.reviewer.user, preferences: JSON.stringify(preferences), ...actorFields() })));
  });
  await check('08_preference_whitelist_rejects_authority_and_invalid_values', async () => {
    for (const invalid of [{ ...preferences, role: 'director' }, { ...preferences, density: 'tiny' }, { ...preferences, portfolioColumns: ['sector', 'sector'] }]) {
      await rejects('P0001', () => asActor(actors.analyst, () => db.query('UPDATE atlas_next.ui_preference SET preferences=$1::jsonb,revision=revision+1 WHERE id=$2', [JSON.stringify(invalid), 'smoke-preference'])));
    }
  });
  await check('09_preference_revision_conflict_is_rejected', async () => {
    await asActor(actors.analyst, () => db.exec("UPDATE atlas_next.ui_preference SET theme='dark',revision=2 WHERE id='smoke-preference'"));
    await rejects('40001', () => asActor(actors.analyst, () => db.exec("UPDATE atlas_next.ui_preference SET theme='light',revision=2 WHERE id='smoke-preference'")));
    await asActor(actors.analyst, async () => assert.deepEqual(await rows("SELECT theme,revision::integer AS revision FROM atlas_next.ui_preference WHERE id='smoke-preference'"), [{ theme: 'dark', revision: 2 }]));
  });
  await check('10_missing_or_disabled_module_and_missing_acl_are_denied', async () => {
    for (const [actor, module] of [[actors.analyst, 'strategie'], [actors.analyst, 'fiabilisation'], [actors.noAcl, 'collecte']]) {
      await asActor(actor, async () => assert.equal((await rows("SELECT atlas_next.module_allowed($1,$2,$3,'write') AS ok", [orgA, companyA, module]))[0].ok, false));
      await rejects('P0001', () => asActor(actor, () => insert('module_version', { organization_id: orgA, company_id: companyA, period_id: periodA, module_id: module, version_no: 1, prepared_by: actor.user, ...actorFields(actor) })));
    }
  });
  await check('11_role_context_must_match_verified_membership', () => asActor(actors.analyst, async () => {
    await db.query("SELECT set_config('atlas.role','director',true)");
    assert.equal((await rows('SELECT atlas_next.current_role() AS role'))[0].role, null);
    assert.deepEqual(await rows('SELECT id FROM atlas_next.fiscal_period'), []);
  }));
  await check('12_cross_organization_company_and_period_writes_are_denied', async () => {
    const base = { module_id: 'collecte', version_no: 1, prepared_by: actors.analyst.user, ...actorFields() };
    await rejects('42501', () => asActor(actors.analyst, () => insert('module_version', { ...base, organization_id: orgB, company_id: companyB, period_id: periodB })));
    await rejects('P0001', () => asActor(actors.analyst, () => insert('module_version', { ...base, organization_id: orgA, company_id: companyA, period_id: periodA2 })));
    await rejects('P0001', () => asActor(actors.analyst, () => insert('module_version', { ...base, organization_id: orgA, company_id: companyA2, period_id: periodA })));
  });
  await check('13_owned_draft_versions_have_canonical_creation_events', () => asActor(actors.analyst, async () => {
    for (const [id, module] of Object.entries(versionModules)) {
      await insert('module_version', { id, organization_id: orgA, company_id: companyA, period_id: periodA, module_id: module, version_no: 1, prepared_by: actors.analyst.user, ...actorFields() });
      assert.deepEqual(await rows('SELECT revision::integer AS revision,event_kind,to_status FROM atlas_next.version_event WHERE version_id=$1', [id]), [{ revision: 1, event_kind: 'created', to_status: 'draft' }]);
    }
  }));
  await check('14_section_and_balance_mutations_advance_parent_and_content_revisions', () => asActor(actors.analyst, async () => {
    await insert('module_section', scoped('smoke-collect', { id: 'smoke-section', section_code: 'overview', title: 'Fixture', narrative: 'Internal fixture' }));
    await insert('balance_line', scoped('smoke-collect', { id: 'smoke-line', account_code: '1111', debit: '12345678901234567890.12', credit: '0.00' }));
    await db.exec("UPDATE atlas_next.module_section SET narrative='Updated fixture',revision=revision+1 WHERE id='smoke-section'");
    const current = await version('smoke-collect');
    assert.equal(current.revision, 4); assert.equal(current.content_revision, 3);
    assert.equal((await rows("SELECT debit::text AS debit FROM atlas_next.balance_line WHERE id='smoke-line'"))[0].debit, '12345678901234567890.12');
  }));
  await check('15_source_document_import_hash_and_cross_scope_children', async () => {
    await asActor(actors.analyst, async () => {
      await insert('source_document', { id: 'smoke-document', organization_id: orgA, company_id: companyA, period_id: periodA, original_name: 'fictional.csv', object_key: `${orgA}/${companyA}/fixture/source.csv`, sha256: 'd'.repeat(64), size_bytes: 100, media_type: 'text/csv', source_kind: 'import', ...actorFields() });
      await insert('import_batch', scoped('smoke-collect', { id: 'smoke-batch', document_id: 'smoke-document', parser_version: 'fixture-1', mapping_version: 'fixture-1', input_sha256: 'd'.repeat(64), idempotency_key: 'fixture-import-1' }));
    });
    await rejects('P0001', () => asActor(actors.analyst, () => insert('import_batch', scoped('smoke-collect', { document_id: 'smoke-document', parser_version: 'fixture-1', mapping_version: 'fixture-1', input_sha256: 'e'.repeat(64), idempotency_key: 'fixture-import-invalid' }))));
    await rejects('P0001', () => asActor(actors.analyst, () => insert('module_section', scoped('smoke-collect', { period_id: periodA2, section_code: 'cross-period' }))));
    await rejects('23503', () => asActor(actors.analyst, () => insert('balance_line', scoped('smoke-collect', { batch_id: 'nonexistent-batch', account_code: 'BADFK', debit: '0', credit: '0' }))));
  });
  await check('16_nonfinite_financial_numbers_and_stale_child_revision_are_rejected', async () => {
    await rejects('23514', () => asActor(actors.analyst, () => insert('balance_line', scoped('smoke-collect', { account_code: 'NAN', debit: 'NaN', credit: '0' }))));
    await rejects('23514', () => asActor(actors.analyst, () => insert('metric_value', scoped('smoke-finance', { metric_code: 'nan', value: 'NaN', unit: 'ratio', value_status: 'available', origin: 'manual', method_version: 'fixture-1', as_of: '2026-12-31' }))));
    await rejects('40001', () => asActor(actors.analyst, () => db.exec("UPDATE atlas_next.module_section SET narrative='Stale edit',revision=2 WHERE id='smoke-section'")));
  });
  await check('17_calculations_and_calculated_metrics_do_not_advance_input_revision', () => asActor(actors.analyst, async () => {
    await addRun('smoke-run-old', 0); await addCalculatedMetric('smoke-metric-old', 'smoke-run-old');
    const current = await version('smoke-finance');
    assert.equal(current.content_revision, 0); assert.equal(current.revision, 3);
    assert.equal((await rows("SELECT value::text AS value FROM atlas_next.metric_value WHERE id='smoke-metric-old'"))[0].value, '12.34567890');
  }));
  await check('18_input_mutation_makes_prior_calculations_stale_and_blocks_submission', async () => {
    await asActor(actors.analyst, () => insert('module_section', scoped('smoke-finance', { section_code: 'inputs', narrative: 'New input' })));
    await rejects('P0001', () => asActor(actors.analyst, () => addCalculatedMetric('smoke-metric-stale', 'smoke-run-old')));
    await rejects('P0001', () => asActor(actors.analyst, () => addRun('smoke-run-stale', 0)));
    await rejects('P0001', () => asActor(actors.analyst, () => transition('smoke-finance', 'submitted')));
  });
  await check('19_stale_metric_can_be_deactivated_and_recalculated_without_rewriting_run', () => asActor(actors.analyst, async () => {
    await db.exec("UPDATE atlas_next.metric_value SET is_active=false,revision=revision+1 WHERE id='smoke-metric-old'");
    const before = await version('smoke-finance');
    await addRun('smoke-run-current', before.content_revision); await addCalculatedMetric('smoke-metric-current', 'smoke-run-current');
    assert.equal((await version('smoke-finance')).content_revision, before.content_revision);
  }));
  await check('20_blocking_quality_controls_require_current_passed_evidence', async () => {
    await asActor(actors.analyst, () => insert('quality_check', scoped('smoke-finance', { id: 'smoke-quality', check_code: 'fixture-blocking', rule_version: 'fixture-1', severity: 'blocking', status: 'pending' })));
    await rejects('P0001', () => asActor(actors.analyst, () => transition('smoke-finance', 'submitted')));
    await rejects('P0001', () => asActor(actors.analyst, () => db.exec("UPDATE atlas_next.quality_check SET status='passed',checked_content_revision=0,revision=revision+1 WHERE id='smoke-quality'")));
    await asActor(actors.analyst, async () => {
      const current = await version('smoke-finance');
      await db.query("UPDATE atlas_next.quality_check SET status='passed',checked_content_revision=$1,revision=revision+1 WHERE id='smoke-quality'", [current.content_revision]);
    });
  });
  await check('21_legacy_binding_requires_frozen_source_in_the_same_company', async () => {
    await asActor(actors.analyst, async () => {
      await insert('module_version', { id: 'smoke-legacy-target', organization_id: orgA, company_id: companyA2, period_id: periodA2, module_id: 'collecte', version_no: 1, prepared_by: actors.analyst.user, ...actorFields() });
      await insert('legacy_analysis_binding', { id: 'smoke-legacy-binding', organization_id: orgA, company_id: companyA2, period_id: periodA2, module_id: 'collecte', version_id: 'smoke-legacy-target', legacy_analysis_id: 'smoke-legacy-published', legacy_revision: 1, legacy_status: 'published', legacy_sha256: '2'.repeat(64), ...actorFields() });
      assert.deepEqual(await rows("SELECT legacy_analysis_id,legacy_status FROM atlas_next.legacy_analysis_binding WHERE id='smoke-legacy-binding'"), [{ legacy_analysis_id: 'smoke-legacy-published', legacy_status: 'published' }]);
    });
    await rejects('P0001', () => asActor(actors.analyst, () => insert('legacy_analysis_binding', scoped('smoke-collect', { legacy_analysis_id: 'smoke-legacy-draft', legacy_revision: 1, legacy_status: 'draft', legacy_sha256: '1'.repeat(64) }))));
    await rejects('P0001', () => asActor(actors.analyst, () => insert('legacy_analysis_binding', scoped('smoke-collect', { legacy_analysis_id: 'smoke-legacy-published', legacy_revision: 1, legacy_status: 'published', legacy_sha256: '2'.repeat(64) }))));
  });
  await check('22_dependency_cannot_use_an_unapproved_source', () => rejects('P0001', () => asActor(actors.analyst, () => insert('version_dependency', scoped('smoke-report', { source_period_id: periodA, source_module_id: 'collecte', source_version_id: 'smoke-collect' })))));
  await check('23_closed_period_suspends_draft_writes_and_can_be_reopened', async () => {
    await asActor(actors.director, () => db.exec("UPDATE atlas_next.fiscal_period SET status='closed',revision=revision+1 WHERE id='smoke-period-a'"));
    await rejects('P0001', () => asActor(actors.analyst, () => insert('module_section', scoped('smoke-finance', { section_code: 'closed-period' }))));
    await asActor(actors.analyst, async () => assert.deepEqual(await rows("UPDATE atlas_next.balance_line SET debit=999,revision=revision+1 WHERE id='smoke-line' RETURNING id"), []));
    await asActor(actors.director, () => db.exec("UPDATE atlas_next.fiscal_period SET status='open',revision=revision+1 WHERE id='smoke-period-a'"));
  });
  await check('24_workflow_requires_revision_comment_and_independent_reviewer', async () => {
    // Call SQL directly: the transition helper intentionally defaults omitted
    // revisions, so it must not conceal this explicit NULL regression case.
    await rejects('40001', () => asActor(actors.analyst, () => db.query('SELECT id FROM atlas_next.transition_version($1,$2,$3,$4,$5,$6::bigint,$7,$8,$9)', [orgA, companyA, periodA, 'collecte', 'smoke-collect', null, 'submitted', 'Fixture decision', 'a'.repeat(64)])));
    await rejects('40001', () => asActor(actors.analyst, () => transition('smoke-collect', 'submitted', { expected: 1 })));
    await rejects('P0001', () => asActor(actors.analyst, () => transition('smoke-collect', 'submitted', { comment: '' })));
    await asActor(actors.analyst, () => transition('smoke-collect', 'submitted'));
    await rejects('P0001', () => asActor(actors.analyst, () => transition('smoke-collect', 'reviewed')));
    return { rejected_null_expected_revision_sqlstate: '40001' };
  });
  await check('25_three_distinct_actors_approve_and_freeze_parent_and_children', async () => {
    await asActor(actors.reviewer, () => transition('smoke-collect', 'reviewed'));
    await rejects('P0001', () => asActor(actors.reviewer, () => transition('smoke-collect', 'approved')));
    await asActor(actors.director, async () => {
      const approved = await transition('smoke-collect', 'approved');
      assert.equal(approved.prepared_by, actors.analyst.user); assert.equal(approved.reviewed_by, actors.reviewer.user); assert.equal(approved.approved_by, actors.director.user);
    });
    await rejects('P0001', () => asActor(actors.analyst, () => db.exec("UPDATE atlas_next.module_version SET title='Must fail',revision=revision+1,content_revision=content_revision+1 WHERE id='smoke-collect'")));
    await rejects('P0001', () => asActor(actors.analyst, () => insert('module_section', scoped('smoke-collect', { section_code: 'after-approval' }))));
    await asActor(actors.analyst, async () => assert.deepEqual(await rows("UPDATE atlas_next.balance_line SET debit=999,revision=revision+1 WHERE id='smoke-line' RETURNING id"), []));
  });
  await check('26_dependency_accepts_an_accessible_approved_source_only', async () => {
    await asActor(actors.analyst, () => insert('version_dependency', scoped('smoke-report', { id: 'smoke-dependency', source_period_id: periodA, source_module_id: 'collecte', source_version_id: 'smoke-collect' })));
    await rejects('P0001', () => asActor(actors.analyst, () => insert('version_dependency', scoped('smoke-report', { source_period_id: periodB, source_module_id: 'collecte', source_version_id: 'smoke-collect' }))));
  });
  await check('27_publication_preserves_hash_and_blocks_followup_parent_writes', async () => {
    const published = await asActor(actors.director, () => transition('smoke-collect', 'published'));
    assert.equal(published.content_sha256, 'a'.repeat(64));
    await rejects('P0001', () => asActor(actors.director, () => db.exec("UPDATE atlas_next.module_version SET revision=revision+1 WHERE id='smoke-collect'")));
  });
  await check('28_reporting_contains_separate_internal_and_published_sections', () => asActor(actors.analyst, async () => {
    await insert('module_section', scoped('smoke-report', { id: 'smoke-report-public', section_code: 'summary', narrative: 'Published fixture', visibility: 'published' }));
    await insert('module_section', scoped('smoke-report', { id: 'smoke-report-internal', section_code: 'internal', narrative: 'Internal fixture', visibility: 'internal' }));
    await insert('metric_value', scoped('smoke-report', { id: 'smoke-report-metric', metric_code: 'fixture_amount', value: '100.12000000', unit: 'amount', currency: 'MAD', value_status: 'available', origin: 'manual', method_version: 'fixture-1', as_of: '2026-12-31' }));
  }));
  await check('29_associate_cannot_read_draft_reporting_before_three_actor_publication', async () => {
    await asActor(actors.associate, async () => assert.deepEqual(await rows('SELECT id FROM atlas_next.module_version'), []));
    const published = await completeWorkflow('smoke-report'); assert.equal(published.status, 'published');
  });
  await check('30_associate_reads_only_published_reporting_without_internal_material', () => asActor(actors.associate, async () => {
    assert.deepEqual(await rows('SELECT id FROM atlas_next.module_version ORDER BY id'), [{ id: 'smoke-report' }]);
    assert.deepEqual(await rows('SELECT id FROM atlas_next.module_section ORDER BY id'), [{ id: 'smoke-report-public' }]);
    assert.deepEqual(await rows('SELECT metric_code,value::text AS value FROM atlas_next.published_reporting_metrics'), [{ metric_code: 'fixture_amount', value: '100.12000000' }]);
    for (const table of ['balance_line', 'source_document', 'version_dependency', 'version_event', 'integration_audit_event']) assert.deepEqual(await rows(`SELECT id FROM atlas_next.${identifier(table)}`), [], table);
    assert.deepEqual(await rows('SELECT id FROM atlas_next.workflow_event'), []);
  }));
  await check('31_report_artifact_requires_published_snapshot_and_export_acl', async () => {
    const data = scoped('smoke-report', { id: 'smoke-artifact', format: 'pdf', locale: 'fr', template_version: 'fixture-1', content_sha256: 'a'.repeat(64), object_key: `${orgA}/${companyA}/exports/fixture.pdf`, file_sha256: 'f'.repeat(64), size_bytes: 100, media_type: 'application/pdf' }, actors.director);
    await rejects('P0001', () => asActor(actors.director, () => insert('report_artifact', { ...data, id: 'smoke-artifact-invalid', content_sha256: 'b'.repeat(64) })));
    await asActor(actors.director, () => insert('report_artifact', data));
    await asActor(actors.associate, async () => assert.deepEqual(await rows('SELECT id FROM atlas_next.report_artifact'), [{ id: 'smoke-artifact' }]));
    await asActor(actors.director, () => db.query("UPDATE atlas_next.module_permission SET active=false,revision=revision+1 WHERE organization_id=$1 AND company_id=$2 AND user_id=$3 AND module_id='reporting' AND action='export'", [orgA, companyA, actors.associate.user]));
    await asActor(actors.associate, async () => {
      assert.equal((await rows("SELECT atlas_next.module_allowed($1,$2,'reporting','export') AS ok", [orgA, companyA]))[0].ok, false);
      assert.deepEqual(await rows('SELECT id FROM atlas_next.report_artifact'), []);
      assert.deepEqual(await rows('SELECT id FROM atlas_next.module_version'), [{ id: 'smoke-report' }]);
    });
  });
  await check('32_fresh_calculations_and_controls_allow_financial_publication', async () => {
    const published = await completeWorkflow('smoke-finance'); assert.equal(published.status, 'published');
  });
  await check('33_every_version_revision_has_exactly_one_canonical_event', () => asActor(actors.analyst, async () => {
    for (const id of Object.keys(versionModules)) {
      const current = await version(id);
      const events = await rows('SELECT revision::integer AS revision FROM atlas_next.version_event WHERE version_id=$1 ORDER BY revision', [id]);
      assert.deepEqual(events.map(event => event.revision), Array.from({ length: current.revision }, (_, index) => index + 1));
    }
    assert.equal((await rows('SELECT count(*)::integer AS n FROM atlas_next.workflow_event'))[0].n, 12);
  }));
  await check('34_forged_future_and_duplicate_events_are_rejected', async () => {
    const make = async future => {
      const current = await version('smoke-report');
      return insert('version_event', { organization_id: orgA, company_id: companyA, period_id: periodA, module_id: 'reporting', version_id: 'smoke-report', revision: current.revision + (future ? 1 : 0), content_revision: current.content_revision, event_kind: 'edited', from_status: 'published', to_status: 'published', actor_id: actors.director.user, actor_role: 'director', content_sha256: current.content_sha256 });
    };
    await rejects('P0001', () => asActor(actors.director, () => make(true)));
    await rejects('23505', () => asActor(actors.director, () => make(false)));
  });
  await check('35_canonical_and_operational_journals_cannot_be_modified_or_deleted', async () => {
    for (const table of ['version_event', 'integration_audit_event']) {
      await rejects('42501', () => asActor(actors.director, () => db.exec(`UPDATE atlas_next.${identifier(table)} SET actor_id=actor_id`)));
      await rejects('42501', () => asActor(actors.director, () => db.exec(`DELETE FROM atlas_next.${identifier(table)}`)));
    }
    await rejects('P0001', () => asActor(actors.analyst, () => insert('integration_audit_event', { organization_id: orgA, company_id: companyA, actor_id: actors.director.user, actor_role: 'director', entity_table: 'module_section', entity_id: 'smoke-section', operation: 'UPDATE' })));
  });
  await check('36_closed_period_rejects_new_versions_sources_and_child_changes', async () => {
    await asActor(actors.director, () => db.exec("UPDATE atlas_next.fiscal_period SET status='closed',revision=revision+1 WHERE id='smoke-period-a'"));
    await rejects('P0001', () => asActor(actors.analyst, () => insert('module_version', { organization_id: orgA, company_id: companyA, period_id: periodA, module_id: 'collecte', version_no: 2, parent_version_id: 'smoke-collect', prepared_by: actors.analyst.user, ...actorFields() })));
    await rejects('P0001', () => asActor(actors.analyst, () => insert('module_section', scoped('smoke-report', { section_code: 'after-close' }))));
    await rejects('42501', () => asActor(actors.analyst, () => insert('source_document', { organization_id: orgA, company_id: companyA, period_id: periodA, original_name: 'after-close.csv', object_key: `${orgA}/${companyA}/fixture/after-close.csv`, sha256: 'd'.repeat(64), size_bytes: 1, media_type: 'text/csv', source_kind: 'import', ...actorFields() })));
  });
  await check('37_api_examples_prepare_under_runtime_without_executing_business_writes', () => asActor(null, async () => {
    await db.exec(examples);
    const prepared = await rows("SELECT name FROM pg_prepared_statements WHERE name LIKE 'atlas_%' ORDER BY name");
    assert.equal(prepared.length, 13);
    await db.exec('DEALLOCATE ALL;');
    return { prepared_statements: prepared.length, business_execution: false };
  }));
  await check('38_context_cleanup_baseline_preservation_and_stable_input_files', async () => {
    await asActor(null, zeroProtectedRows);
    assert.deepEqual(await rows('SELECT atlas.context_organization_id() AS org,atlas.context_user_id() AS actor,atlas.context_role() AS role'), [{ org: null, actor: null, role: null }]);
    assert.deepEqual(await rows('SELECT version_num FROM public.alembic_version'), [{ version_num: '0002_reversible_management' }]);
    for (const [path, sha] of Object.entries(report.inputs)) assert.equal(digest(await readFile(path, 'utf8')), sha, 'Input file changed during the run: ' + path);
  });
  report.ok = true;
} catch (error) {
  report.ok = false;
  report.failure = { stage, name: error.name, sqlstate: error.code, message: error.message };
  process.exitCode = 1;
} finally {
  if (db) await db.close();
  report.finished_at = new Date().toISOString();
  report.passed = report.checks.length;
  const output = JSON.stringify(report, (_, value) => typeof value === 'bigint' ? value.toString() : value, 2) + '\n';
  if (reportPath) await writeFile(reportPath, output, { flag: 'w', mode: 0o600 });
  console.log(output);
}
