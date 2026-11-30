import assert from 'node:assert/strict';
import {test,after} from 'node:test';
import {mkdtempSync,rmSync,writeFileSync,readFileSync,readdirSync} from 'node:fs';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {pathToFileURL,fileURLToPath} from 'node:url';
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
const root=fileURLToPath(new URL('../..',import.meta.url));
const temp=mkdtempSync(path.join(tmpdir(),'atlas-crud-'));
execFileSync(process.execPath,[path.join(root,'node_modules/typescript/bin/tsc'),'--target','ES2022','--module','ESNext','--moduleResolution','Bundler','--strict','--skipLibCheck','--outDir',temp,path.join(root,'frontend/src/api-demo.ts'),path.join(root,'frontend/src/i18n.ts')],{cwd:root,stdio:'pipe'});
writeFileSync(path.join(temp,'package.json'),'{"type":"module"}');
for(const file of readdirSync(temp,{recursive:true}).filter(name=>name.endsWith('.js'))){const full=path.join(temp,file);writeFileSync(full,readFileSync(full,'utf8').replace(/from (['"])(\.{1,2}\/[^'"]+)(['"])/g,(_,q,p,end)=>`from ${q}${p.endsWith('.js')?p:p+'.js'}${end}`));}
const {createDemoClient,PERSONA_IDS}=await import(pathToFileURL(path.join(temp,'api-demo.js')).href);
const {COMPANY_A,sampleRows}=await import(pathToFileURL(path.join(temp,'domain.js')).href);
const {normalizedCsv,validateRows}=await import(pathToFileURL(path.join(temp,'row-validation.js')).href);
const {money}=await import(pathToFileURL(path.join(temp,'i18n.js')).href);
after(()=>rmSync(temp,{recursive:true,force:true}));
const rejected=(promise,code)=>assert.rejects(promise,error=>error.code===code);
const companyBody=(code='NEW-2030',members=[])=>({code,name:'Société exemple',sector:'Services',city:'Rabat',fiscal_year:2030,member_ids:members});
const itemBody={title:'Vérifier le contrat',description:'Documenter une hypothèse.',kind:'task',status:'todo',is_active:true};

test('new companies use fixture UUID identities and explicit memberships only',async()=>{
 const api=createDemoClient();assert.equal((await api.session()).user.id,PERSONA_IDS.analyst);
 await rejected(api.createCompany(companyBody()),'director_only');
 await api.persona('director');const c=await api.createCompany(companyBody());
 assert.equal(c.fiscal_year,2030);assert.equal(c.is_active,true);assert.equal(c.revision,1);
 assert.ok((await api.companies()).some(x=>x.id===c.id));
 await api.persona('analyst');assert.ok(!(await api.companies()).some(x=>x.id===c.id));await rejected(api.analysis(c.id),'forbidden');
 await api.persona('director');const shared=await api.createCompany(companyBody('WITH-ANALYST',[PERSONA_IDS.analyst]));
 await api.persona('analyst');assert.ok((await api.companies()).some(x=>x.id===shared.id));
 await api.persona('reviewer');assert.ok(!(await api.companies()).some(x=>x.id===shared.id));
 await api.persona('director');await rejected(api.createCompany(companyBody('OTHER',['30000000-0000-4000-8000-999999999999'])),'invalid_members');
});
test('company trash preserves data and restores inactive without changing grants',async()=>{
 const api=createDemoClient();await api.session();const a=await api.analysis(COMPANY_A);await api.persona('director');let c=(await api.companies()).find(x=>x.id===COMPANY_A);
 await rejected(api.deleteCompany(c.id,c.revision,' '),'reason_required');
 c=await api.deleteCompany(c.id,c.revision,'Doublon de démonstration');assert.ok(c.deleted_at);assert.equal(c.is_active,false);
 assert.ok(!(await api.companies()).some(x=>x.id===c.id));assert.ok((await api.companies(true)).some(x=>x.id===c.id));
 await rejected(api.analysis(c.id),'forbidden');await rejected(api.createCompany({...companyBody(c.code),name:'Réemploi'}),'duplicate_company');
 c=await api.restoreCompany(c.id,c.revision);assert.equal(c.deleted_at,null);assert.equal(c.is_active,false);assert.equal((await api.analysis(c.id)).id,a.id);
 await api.persona('analyst');await rejected(api.updateRows(c.id,a.revision,a.rows,'test'),'company_inactive');await rejected(api.example(c.id,a.revision),'company_inactive');await rejected(api.transition(c.id,'submit',a.revision,''),'company_inactive');
 await api.persona('director');c=await api.updateCompany(c.id,{expected_revision:c.revision,is_active:true});assert.equal(c.is_active,true);
});
test('company identity and stale revisions are protected while lifecycle remains available',async()=>{
 const api=createDemoClient();await api.session();const a=await api.analysis(COMPANY_A);await api.transition(COMPANY_A,'submit',a.revision,'');await api.persona('director');const c=(await api.companies()).find(x=>x.id===COMPANY_A);
 await rejected(api.updateCompany(c.id,{expected_revision:c.revision,name:'Changement'}),'company_identity_locked');
 const inactive=await api.updateCompany(c.id,{expected_revision:c.revision,is_active:false});assert.equal(inactive.is_active,false);
 await rejected(api.updateCompany(c.id,{expected_revision:c.revision,is_active:true}),'revision_conflict');
});
test('internal items support audited edits, reversible deletion and separate activation',async()=>{
 const api=createDemoClient();await api.session();let item=await api.createItem(COMPANY_A,'strategie',itemBody);const originalRev=item.revision;
 item=await api.updateItem(COMPANY_A,'strategie',item.id,{expected_revision:item.revision,status:'done'});assert.equal(item.status,'done');
 await rejected(api.updateItem(COMPANY_A,'strategie',item.id,{expected_revision:originalRev,title:'écrasement'}),'revision_conflict');
 await rejected(api.deleteItem(COMPANY_A,'strategie',item.id,item.revision,''),'reason_required');
 item=await api.deleteItem(COMPANY_A,'strategie',item.id,item.revision,'Remplacé');assert.equal((await api.items(COMPANY_A,'strategie')).length,0);
 assert.equal((await api.items(COMPANY_A,'strategie',true)).length,1);
 item=await api.restoreItem(COMPANY_A,'strategie',item.id,item.revision);assert.equal(item.is_active,false);assert.equal(item.deleted_at,null);
 item=await api.updateItem(COMPANY_A,'strategie',item.id,{expected_revision:item.revision,is_active:true});assert.equal(item.is_active,true);
 const audit=await api.audit();assert.ok(audit.some(e=>e.action==='item_activate'));assert.ok(audit.filter(e=>e.action.startsWith('item_')).every(e=>e.analysis_id===null));
});
test('items stay private and lock after submission or company deactivation',async()=>{
 const api=createDemoClient();await api.session();const item=await api.createItem(COMPANY_A,'fpa',itemBody);await api.persona('reviewer');assert.equal((await api.items(COMPANY_A,'fpa')).length,1);await rejected(api.createItem(COMPANY_A,'fpa',itemBody),'module_forbidden');
 await api.persona('associate');await rejected(api.items(COMPANY_A,'fpa'),'module_forbidden');
 await api.persona('analyst');const a=await api.analysis(COMPANY_A);await api.transition(COMPANY_A,'submit',a.revision,'');await rejected(api.updateItem(COMPANY_A,'fpa',item.id,{expected_revision:item.revision,title:'x'}),'items_locked');
 await api.persona('director');let c=(await api.companies()).find(x=>x.id===COMPANY_A);await api.updateCompany(c.id,{expected_revision:c.revision,is_active:false});assert.equal((await api.items(c.id,'fpa')).length,1);await rejected(api.createItem(c.id,'fpa',itemBody),'company_inactive');
});
test('row saving is exact and atomic, recomputes source, and blocks subsequent submission if unbalanced',async()=>{
 const api=createDemoClient();await api.session();const before=await api.analysis(COMPANY_A);const rows=structuredClone(before.rows);rows[0].debit='1250000.01';
 const after=await api.updateRows(COMPANY_A,before.revision,rows,'Ajustement centime');assert.equal(after.revision,before.revision+1);assert.equal(after.source.filename,'balance_modifiee.csv');assert.equal(after.source.sha256,createHash('sha256').update(normalizedCsv(rows)).digest('hex'));
 assert.equal(after.metrics.total_assets,'2800000.01');assert.ok(after.checks.some(c=>c.severity==='blocking'&&!c.passed));
 await rejected(api.transition(COMPANY_A,'submit',after.revision,''),'blocking_checks');
 const invalid=structuredClone(rows);invalid[0].debit='NaN';await rejected(api.updateRows(COMPANY_A,after.revision,invalid,'Invalide'),'invalid_rows');assert.deepEqual(await api.analysis(COMPANY_A),after);
 await rejected(api.updateRows(COMPANY_A,after.revision,rows,''),'reason_required');
 await rejected(api.example(COMPANY_A),'revision_conflict');await rejected(api.example(COMPANY_A,before.revision),'revision_conflict');
});
test('concurrent mock row edits keep one revision and reject the stale writer',async()=>{
 const api=createDemoClient();await api.session();const before=await api.analysis(COMPANY_A);const results=await Promise.allSettled([api.updateRows(COMPANY_A,before.revision,before.rows,'A'),api.updateRows(COMPANY_A,before.revision,before.rows,'B')]);assert.equal(results.filter(r=>r.status==='fulfilled').length,1);assert.equal(results.filter(r=>r.status==='rejected'&&r.reason.code==='revision_conflict').length,1);assert.equal((await api.analysis(COMPANY_A)).revision,before.revision+1);
});
test('normalized row validation rejects duplicate, missing and ambiguous amounts without inventing zero',()=>{
 const rows=sampleRows();rows[0].debit='';assert.ok(validateRows(rows).issues.some(e=>e.code==='amount'));rows[0].debit='1250000.00';rows[0].credit='1.00';assert.ok(validateRows(rows).issues.some(e=>e.code==='both_sides'));rows[0].credit='0.00';rows[1].account=rows[0].account;assert.ok(validateRows(rows).issues.some(e=>e.code==='duplicate'));assert.ok(validateRows(rows.slice(1)).issues.some(e=>e.code==='missing_categories'));
});
test('detailed amounts retain the last cent at the maximum permitted precision',()=>{
 assert.equal(money('en','99999999999999.99'),'99,999,999,999,999.99');assert.equal(money('en','-0.01'),'-0.01');assert.equal(money('en','0.00'),'0');assert.equal(money('fr',null),'—');assert.ok(money('fr','99999999999999.99').endsWith(',99'));
});
