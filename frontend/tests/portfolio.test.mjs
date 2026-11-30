import assert from 'node:assert/strict';
import {test,after} from 'node:test';
import {mkdtempSync,rmSync,writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {pathToFileURL,fileURLToPath} from 'node:url';
import {execFileSync} from 'node:child_process';

const root=fileURLToPath(new URL('../..',import.meta.url));
const temp=mkdtempSync(path.join(tmpdir(),'atlas-portfolio-'));
execFileSync(process.execPath,[path.join(root,'node_modules/typescript/bin/tsc'),'--target','ES2022','--module','ESNext','--moduleResolution','Bundler','--strict','--skipLibCheck','--outDir',temp,path.join(root,'frontend/src/pages/portfolio-model.ts'),path.join(root,'frontend/src/types.ts')],{cwd:root,stdio:'pipe'});
writeFileSync(path.join(temp,'package.json'),'{"type":"module"}');
const {selectPortfolioCompanies,portfolioYears,analysisAvailability}=await import(pathToFileURL(path.join(temp,'pages/portfolio-model.js')).href);
after(()=>rmSync(temp,{recursive:true,force:true}));

const company=(id,name,city,year,extra={})=>({id,name,city,fiscal_year:year,code:`S${id}`,sector:'Industrie',organization_id:'org',currency:'MAD',revision:1,is_active:true,deleted_at:null,updated_at:'2026-01-01T00:00:00Z',...extra});
const companies=[
  company('3','Cèdre Énergie','Agadir',2024),
  company('1','Atlas Services','Rabat',2023,{is_active:false,sector:'Services'}),
  company('2','Borj Industrie','Casablanca',2025),
  company('4','Dossier archivé','Fès',2022,{is_active:false,deleted_at:'2026-01-02T00:00:00Z'}),
];
const defaults={query:'',lifecycle:'all',fiscalYear:'all',sort:'name_asc'};
const ids=(filters={},director=true)=>selectPortfolioCompanies(companies,{...defaults,...filters},'fr',director).map(c=>c.id);

test('lifecycle filtering excludes trash and never reveals it to a non-director',()=>{
  assert.deepEqual(ids(),['1','2','3']);
  assert.deepEqual(ids({lifecycle:'active'}),['2','3']);
  assert.deepEqual(ids({lifecycle:'inactive'}),['1']);
  assert.deepEqual(ids({lifecycle:'trash'}),['4']);
  assert.deepEqual(ids({lifecycle:'trash'},false),['1','2','3']);
});

test('search combines normalized terms with year and lifecycle without mutating companies',()=>{
  const before=structuredClone(companies);
  assert.deepEqual(ids({query:'  energie   agadir ',fiscalYear:2024,lifecycle:'active'}),['3']);
  assert.deepEqual(ids({query:'s2'}),['2']);
  assert.deepEqual(ids({query:'services',lifecycle:'active'}),[]);
  assert.deepEqual(ids({query:'energie',fiscalYear:2025}),[]);
  assert.deepEqual(companies,before);
});

test('all six sort choices operate on their actual name, year or city values',()=>{
  assert.deepEqual(ids({sort:'name_asc'}),['1','2','3']);
  assert.deepEqual(ids({sort:'name_desc'}),['3','2','1']);
  assert.deepEqual(ids({sort:'year_desc'}),['2','3','1']);
  assert.deepEqual(ids({sort:'year_asc'}),['1','3','2']);
  assert.deepEqual(ids({sort:'city_asc'}),['3','2','1']);
  assert.deepEqual(ids({sort:'city_desc'}),['1','2','3']);
});

test('year options are unique real company years, with trash excluded outside direction',()=>{
  assert.deepEqual(portfolioYears([...companies,companies[0]],true),[2025,2024,2023,2022]);
  assert.deepEqual(portfolioYears(companies,false),[2025,2024,2023]);
  assert.deepEqual(portfolioYears([],true),[]);
});

test('failed or forbidden loads take precedence over stale analyses and missing sources',()=>{
  const company=companies[0],record={id:'analysis',status:'published'};
  assert.equal(analysisAvailability(company,{[company.id]:record},{[company.id]:'unavailable'},'director'),'unavailable');
  assert.equal(analysisAvailability(company,{[company.id]:record},{[company.id]:'restricted'},'director'),'restricted');
  assert.equal(analysisAvailability(company,{},{},'analyst'),'unavailable');
  assert.equal(analysisAvailability(company,{[company.id]:null},{},'analyst'),'empty');
  assert.equal(analysisAvailability(company,{[company.id]:record},{},'director'),'available');
});

test('associates only receive available state for a published analysis',()=>{
  const company=companies[0];
  for(const status of ['draft','submitted','reviewed','approved']){
    assert.equal(analysisAvailability(company,{[company.id]:{status}},{},'associate'),'restricted');
  }
  assert.equal(analysisAvailability(company,{[company.id]:null},{},'associate'),'restricted');
  assert.equal(analysisAvailability(company,{[company.id]:{status:'published'}},{},'associate'),'available');
});

test('trashed dossiers remain archived without inferring their analysis or source state',()=>{
  const company=companies[3];
  assert.equal(analysisAvailability(company,{},{[company.id]:'deleted'},'director'),'archived');
  assert.equal(analysisAvailability(company,{[company.id]:{status:'published'}},{},'director'),'archived');
});
