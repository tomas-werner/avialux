import assert from 'node:assert/strict';
import {test,after} from 'node:test';
import {mkdtempSync,rmSync,writeFileSync,readFileSync,readdirSync} from 'node:fs';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {pathToFileURL,fileURLToPath} from 'node:url';
import {execFileSync} from 'node:child_process';

const root=fileURLToPath(new URL('../..',import.meta.url));
const temp=mkdtempSync(path.join(tmpdir(),'atlas-integrated-'));
execFileSync(process.execPath,[path.join(root,'node_modules/typescript/bin/tsc'),'--target','ES2022','--module','ESNext','--moduleResolution','Bundler','--strict','--skipLibCheck','--outDir',temp,path.join(root,'frontend/src/api-demo.ts')],{cwd:root,stdio:'pipe'});
writeFileSync(path.join(temp,'package.json'),'{"type":"module"}');
for(const file of readdirSync(temp,{recursive:true}).filter(name=>name.endsWith('.js'))){const full=path.join(temp,file);writeFileSync(full,readFileSync(full,'utf8').replace(/from (['"])(\.{1,2}\/[^'"]+)(['"])/g,(_,q,p,end)=>`from ${q}${p.endsWith('.js')?p:p+'.js'}${end}`));}
const {createDemoClient,PERSONA_IDS}=await import(pathToFileURL(path.join(temp,'api-demo.js')).href);
const {COMPANY_A,COMPANY_B}=await import(pathToFileURL(path.join(temp,'domain.js')).href);
const {DEFAULT_UI_PREFERENCES}=await import(pathToFileURL(path.join(temp,'preferences-model.js')).href);
after(()=>rmSync(temp,{recursive:true,force:true}));
const rejected=(promise,code)=>assert.rejects(promise,error=>error.code===code);
async function setup(module='collecte'){
  const api=createDemoClient();await api.session();const integration=api.integration;
  const period=(await integration.periods(COMPANY_A))[0];
  let detail=await integration.createVersion(COMPANY_A,period.id,module,{title:'Exercice de test'});
  return {api,integration,period,detail,args:[COMPANY_A,period.id,module,detail.version.id]};
}
async function publish(ctx,detail){
  let d=await ctx.integration.transition(...ctx.args,{expected_revision:detail.version.revision,target:'submitted',comment:'Préparation vérifiée'});
  await ctx.api.persona('reviewer');d=await ctx.integration.transition(...ctx.args,{expected_revision:d.version.revision,target:'reviewed',comment:'Revue indépendante'});
  await ctx.api.persona('director');d=await ctx.integration.transition(...ctx.args,{expected_revision:d.version.revision,target:'approved',comment:'Approbation de la direction'});
  return ctx.integration.transition(...ctx.args,{expected_revision:d.version.revision,target:'published',comment:'Publication autorisée'});
}
const section=(code='conclusion',visibility='internal')=>({section_code:code,title:'Conclusion',narrative:'Analyse documentée.',visibility,payload:{}});
const metric=(code='marge',value='0.12345678')=>({metric_code:code,value_status:'available',value,unit:'ratio',currency:null,as_of:'2025-12-31',method_version:'manual/v1',missing_reason:''});

test('explicit company, period and module identities prevent cross-context reads and require permissions on new companies',async()=>{
  const c=await setup('strategie');
  const other=(await c.integration.periods(COMPANY_B))[0];
  await rejected(c.integration.version(COMPANY_B,other.id,'strategie',c.detail.version.id),'forbidden');
  await rejected(c.integration.version(COMPANY_A,c.period.id,'risques',c.detail.version.id),'forbidden');
  await rejected(c.integration.versions(COMPANY_A,'2025','strategie'),'forbidden');
  await c.api.persona('director');
  const company=await c.api.createCompany({code:'NEW',name:'Nouvelle société',sector:'Services',city:'Rabat',fiscal_year:2026,member_ids:[PERSONA_IDS.analyst]});
  assert.deepEqual(await c.integration.periods(company.id),[]);
  assert.ok((await c.integration.modules(company.id)).every(m=>m.actions.length===0));
  const p=await c.integration.createPeriod(company.id,{label:'2026',start_date:'2026-01-01',end_date:'2026-12-31',kind:'annual',currency:'MAD'});
  await rejected(c.integration.createVersion(company.id,p.id,'collecte',{title:'Interdit'}),'module_forbidden');
});

test('independent workflow freezes published records and exposes only public reporting to associates',async()=>{
  const c=await setup('reporting');let d=c.detail;
  d=await c.integration.createRecord(...c.args,'sections',{expected_revision:d.version.revision,data:section('internal')});
  d=await c.integration.createRecord(...c.args,'sections',{expected_revision:d.version.revision,data:section('public','published')});
  d=await c.integration.createRecord(...c.args,'metrics',{expected_revision:d.version.revision,data:metric('-1+2')});
  await rejected(c.integration.transition(...c.args,{expected_revision:d.version.revision,target:'approved',comment:'Saut de revue'}),'transition_forbidden');
  d=await publish(c,d);assert.match(d.version.content_sha256,/^[a-f0-9]{64}$/);
  assert.equal(d.events.length,d.version.revision);
  await c.api.persona('analyst');
  await rejected(c.integration.createRecord(...c.args,'sections',{expected_revision:d.version.revision,data:section('late')}),'immutable');
  await c.api.persona('associate');const view=await c.integration.version(...c.args);
  assert.equal(view.records.sections.length,1);assert.equal(view.records.sections[0].section_code,'public');
  assert.equal(view.records.metrics.length,1);assert.deepEqual(view.events,[]);assert.deepEqual(view.runs,[]);assert.deepEqual(view.sources,[]);
  assert.match(await (await c.integration.exportCsv(...c.args)).text(),/"'-1\+2"/);
});

test('collection edits invalidate outputs, cannot bypass failed checks, and frozen clones require recalculation',async()=>{
  const c=await setup();let d=await c.integration.importExample(...c.args,c.detail.version.revision);
  const line=d.records.balance.find(r=>r.is_active&&r.account_code==='211100');
  const actual=line??d.records.balance.find(r=>r.is_active&&r.category==='fixed_assets');
  d=await c.integration.updateRecord(...c.args,'balance',actual.id,{expected_revision:d.version.revision,expected_record_revision:actual.revision,data:{debit:'1250000.01'}});
  await rejected(c.integration.transition(...c.args,{expected_revision:d.version.revision,target:'submitted',comment:'Test'}),'blocking_checks');
  d=await c.integration.recalculateVersion(...c.args,d.version.revision);
  assert.ok(d.records.checks.some(q=>q.is_active&&q.severity==='blocking'&&q.status==='failed'));
  const check=d.records.checks.find(q=>q.is_active&&q.severity==='blocking');
  await rejected(c.integration.updateRecord(...c.args,'checks',check.id,{expected_revision:d.version.revision,expected_record_revision:check.revision,data:{status:'passed'}}),'computed_check_read_only');
  d=await c.integration.importExample(...c.args,d.version.revision);d=await publish(c,d);
  await c.api.persona('analyst');const clone=await c.integration.createVersion(COMPANY_A,c.period.id,'collecte',{title:'Nouvelle édition',parent_version_id:d.version.id});
  assert.equal(clone.version.status,'draft');assert.equal(clone.version.content_sha256,null);assert.equal(clone.version.reviewed_by,null);
  assert.equal(clone.runs.length,0);assert.equal(clone.records.metrics.length,0);assert.ok(clone.records.checks.every(q=>q.status==='pending'));
  const next=await c.integration.recalculateVersion(COMPANY_A,c.period.id,'collecte',clone.version.id,clone.version.revision);
  assert.ok(next.records.metrics.some(m=>m.is_active&&m.origin==='calculated'));
});

test('financial calculations use a visible frozen balance dependency and fail after source access is revoked',async()=>{
  const c=await setup();let d=await c.integration.importExample(...c.args,c.detail.version.revision);d=await publish(c,d);
  await c.api.persona('analyst');let analysis=await c.integration.createVersion(COMPANY_A,c.period.id,'analyse_financiere',{title:'Analyse issue de la collecte'});
  const args=[COMPANY_A,c.period.id,'analyse_financiere',analysis.version.id];
  analysis=await c.integration.addDependency(...args,{expected_revision:analysis.version.revision,source_period_id:c.period.id,source_module_id:'collecte',source_version_id:d.version.id,purpose:'Balance source validée'});
  analysis=await c.integration.recalculateVersion(...args,analysis.version.revision);
  assert.equal(analysis.records.metrics.find(m=>m.is_active&&m.metric_code==='total_assets').value,'2800000.00');
  await c.api.persona('director');const perms=(await c.integration.permissions(COMPANY_A)).filter(p=>p.user_id===PERSONA_IDS.analyst&&p.module_id==='collecte');
  await c.integration.setPermissions(COMPANY_A,{user_id:PERSONA_IDS.analyst,module_id:'collecte',actions:[],expected_revisions:Object.fromEntries(perms.map(p=>[p.id,p.revision]))});
  await c.api.persona('analyst');await rejected(c.integration.recalculateVersion(...args,analysis.version.revision),'module_forbidden');
  await rejected(c.api.analysis(COMPANY_A),'module_forbidden');
  await rejected(c.api.example(COMPANY_A),'module_forbidden');
});

test('simultaneous imports commit one batch and retain the winner intact',async()=>{
  const c=await setup();const results=await Promise.allSettled([c.integration.importExample(...c.args,c.detail.version.revision),c.integration.importExample(...c.args,c.detail.version.revision)]);
  assert.equal(results.filter(r=>r.status==='fulfilled').length,1);assert.equal(results.filter(r=>r.status==='rejected'&&r.reason.code==='revision_conflict').length,1);
  const d=await c.integration.version(...c.args);assert.equal(d.sources.length,1);assert.equal(d.runs.length,1);assert.equal(d.records.balance.filter(r=>r.is_active).length,9);
});

test('switching profile during hashing leaves the import completely unchanged',async()=>{
  const c=await setup();const original=crypto.subtle.digest;let release,entered;
  const blocked=new Promise(resolve=>{release=resolve;}),started=new Promise(resolve=>{entered=resolve;});
  Object.defineProperty(crypto.subtle,'digest',{configurable:true,value:async(...args)=>{entered();await blocked;return original.apply(crypto.subtle,args);}});
  try{
    const operation=c.integration.importExample(...c.args,c.detail.version.revision);await started;await c.api.persona('director');release();
    await rejected(operation,'context_changed');await c.api.persona('analyst');assert.deepEqual(await c.integration.version(...c.args),c.detail);
  }finally{Object.defineProperty(crypto.subtle,'digest',{configurable:true,value:original});release();}
});

test('scenario values preserve decimals, reject foreign scenarios and follow scenario deactivation',async()=>{
  const c=await setup('fpa');let d=await c.integration.createRecord(...c.args,'scenarios',{expected_revision:c.detail.version.revision,data:{code:'BASE',label:'Central',kind:'baseline',description:'Prévision saisie'}});
  const scenario=d.records.scenarios[0];
  d=await c.integration.createRecord(...c.args,'scenario_values',{expected_revision:d.version.revision,data:{scenario_id:scenario.id,value_code:'CA',bucket_date:'2026-01-01',value:'99999999999999.12345678',unit:'amount',currency:'MAD',value_kind:'forecast'}});
  assert.equal(d.records.scenario_values[0].value,'99999999999999.12345678');
  await rejected(c.integration.createRecord(...c.args,'scenario_values',{expected_revision:d.version.revision,data:{...d.records.scenario_values[0],id:'injected'}}),'invalid_record');
  d=await c.integration.updateRecord(...c.args,'scenarios',scenario.id,{expected_revision:d.version.revision,expected_record_revision:scenario.revision,data:{is_active:false}});
  assert.ok(d.records.scenario_values.every(v=>!v.is_active));
});

test('remote preferences are scoped, strictly whitelisted and protected by revisions',async()=>{
  const c=await setup('dossier');const preferences=structuredClone(DEFAULT_UI_PREFERENCES);
  let doc=await c.integration.savePreferences({expected_revision:null,preferences,theme:'dark',locale:'ar'});
  await rejected(c.integration.savePreferences({expected_revision:null,preferences,theme:'light',locale:'fr'}),'revision_conflict');
  await rejected(c.integration.savePreferences({expected_revision:doc.revision,preferences:{...preferences,organization_id:'unsafe'},theme:'light',locale:'fr'}),'invalid_preferences');
  await c.api.persona('reviewer');assert.equal(await c.integration.preferences(),null);
  await c.api.persona('analyst');assert.equal((await c.integration.preferences()).theme,'dark');
});
