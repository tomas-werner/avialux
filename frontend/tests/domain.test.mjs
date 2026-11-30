import assert from 'node:assert/strict';
import { test, after } from 'node:test';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { pathToFileURL, fileURLToPath } from 'node:url';
import { execFileSync } from 'node:child_process';

const root=fileURLToPath(new URL('../..',import.meta.url));
const temp=mkdtempSync(path.join(tmpdir(),'atlas-domain-'));
execFileSync(process.execPath,[path.join(root,'node_modules/typescript/bin/tsc'),'--target','ES2022','--module','ESNext','--moduleResolution','Bundler','--strict','--skipLibCheck','--outDir',temp,path.join(root,'frontend/src/domain.ts'),path.join(root,'frontend/src/types.ts')],{cwd:root,stdio:'pipe'});
writeFileSync(path.join(temp,'package.json'),'{"type":"module"}');
const {sampleRows,computeMetrics,computeChecks,cents,decimal,totals,permittedTransitions,transitionError,csvExport}=await import(pathToFileURL(path.join(temp,'domain.js')).href);
after(()=>rmSync(temp,{recursive:true,force:true}));

test('fixture balance and documented financial identities agree exactly',()=>{
  const rows=sampleRows();assert.equal(rows.length,9);
  assert.deepEqual(totals(rows),{debit:'5500000.00',credit:'5500000.00'});
  assert.deepEqual(computeMetrics(rows),{revenue:'3200000.00',expenses:'2700000.00',result:'500000.00',total_assets:'2800000.00',equity:'1300000.00',stable_cca:'600000.00',frng:'650000.00',bfr:'300000.00',net_cash:'350000.00',net_margin:'0.15625'});
  assert.ok(computeChecks(rows).every(c=>c.passed));
});
test('decimal conversion does not lose cent precision',()=>{assert.equal(cents('90071992547409.91'),9007199254740991n);assert.equal(decimal(-105n),'-1.05');assert.throws(()=>cents('1.001'));});
test('unbalanced source blocks submission',()=>{const rows=sampleRows();rows[0].debit='1250000.01';const checks=computeChecks(rows);assert.equal(checks.find(c=>c.code==='trial_balance').passed,false);const a={status:'draft',revision:1,prepared_by:'a',checks};assert.equal(transitionError(a,'analyst','a','submit',1),'blocking_checks');});
test('zero or negative revenue produces a missing margin rather than infinity',()=>{const rows=sampleRows();rows.find(r=>r.category==='revenue').credit='0.00';assert.equal(computeMetrics(rows).net_margin,null);rows.find(r=>r.category==='revenue').debit='10.00';assert.equal(computeMetrics(rows).net_margin,null);});
test('workflow roles cannot bypass human review or mutate a published version',()=>{
  assert.deepEqual(permittedTransitions('analyst','draft'),['submit']);assert.deepEqual(permittedTransitions('reviewer','submitted'),['review','request_changes']);assert.deepEqual(permittedTransitions('director','reviewed'),['approve','request_changes']);assert.deepEqual(permittedTransitions('director','approved'),['publish']);
  for(const role of ['analyst','reviewer','director','associate'])assert.deepEqual(permittedTransitions(role,'published'),[]);
  assert.deepEqual(permittedTransitions('analyst','submitted'),[]);assert.deepEqual(permittedTransitions('associate','draft'),[]);
});
test('revision conflicts and self-review are refused',()=>{const a={status:'submitted',revision:3,prepared_by:'same',checks:computeChecks(sampleRows())};assert.equal(transitionError(a,'reviewer','different','review',2),'revision_conflict');assert.equal(transitionError(a,'reviewer','same','review',3),'independent_review');assert.equal(transitionError(a,'reviewer','different','review',3),null);});
test('CSV preserves normalized rows and provenance and neutralizes formula labels',()=>{const rows=sampleRows();rows[0].label='=1+2';const csv=csvExport({id:'example-id',company_id:'company',rows,source:{sha256:'abc'},status:'published',revision:5},'DEMO-01');assert.ok(csv.includes('analysis_id;company_code;revision;status;source_sha256;account;label;category;debit;credit'));assert.ok(csv.includes("example-id;DEMO-01;5;published;abc;A01;'=1+2;fixed_assets;1250000.00;0.00"));});
