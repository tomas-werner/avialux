import assert from 'node:assert/strict';
import { test, after } from 'node:test';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { pathToFileURL, fileURLToPath } from 'node:url';
import { execFileSync } from 'node:child_process';

const root=fileURLToPath(new URL('../..',import.meta.url));
const temp=mkdtempSync(path.join(tmpdir(),'atlas-preferences-'));
execFileSync(process.execPath,[path.join(root,'node_modules/typescript/bin/tsc'),'--target','ES2022','--module','ESNext','--moduleResolution','Bundler','--strict','--skipLibCheck','--outDir',temp,path.join(root,'frontend/src/preferences-model.ts')],{cwd:root,stdio:'pipe'});
writeFileSync(path.join(temp,'package.json'),'{"type":"module"}');
const p=await import(pathToFileURL(path.join(temp,'preferences-model.js')).href);
after(()=>rmSync(temp,{recursive:true,force:true}));

function memoryStorage(initial=[]){
  const values=new Map(initial);
  const ops={get:0,set:0,remove:0};
  return {
    values,ops,
    getItem(key){ops.get++;return values.get(key)??null;},
    setItem(key,value){ops.set++;values.set(key,value);},
    removeItem(key){ops.remove++;values.delete(key);},
  };
}

test('only explicit display preference keys survive serialization',()=>{
  const result=p.sanitizePreferences({
    density:'compact',accent:'teal',showKpis:false,
    query:'company private query',rows:[{credit:'9000'}],organization_id:'secret',
    __proto__:{sidebarCollapsed:true},
  });
  assert.equal(result.density,'compact');
  assert.equal(result.accent,'teal');
  assert.equal(result.showKpis,false);
  assert.equal(result.sidebarCollapsed,false);
  assert.deepEqual(Object.keys(result).sort(),Object.keys(p.DEFAULT_UI_PREFERENCES).sort());
  const storage=memoryStorage();
  assert.equal(p.savePreferences(storage,'org:user',result),true);
  const persisted=JSON.parse(storage.getItem(p.preferencesStorageKey('org:user')));
  assert.equal('rows' in persisted,false);
  assert.equal('query' in persisted,false);
});

test('invalid enum and boolean values cannot change current valid settings',()=>{
  const base=p.sanitizePreferences({density:'compact',accent:'plum',sidebarCollapsed:true,showKpis:false});
  const value=p.sanitizePreferences({density:'dense',accent:'pink',formPresentation:'window',sidebarCollapsed:'false',showKpis:1,portfolioView:[]},base);
  assert.deepEqual(value,base);
});

test('columns retain only distinct allowed entries and allow hiding all optional columns',()=>{
  assert.deepEqual(p.sanitizePreferences({portfolioColumns:['source','secret','sector','sector',null,12,'year']}).portfolioColumns,['source','sector','year']);
  assert.deepEqual(p.sanitizePreferences({portfolioColumns:[]}).portfolioColumns,[]);
});

test('malformed or structurally invalid stored data safely falls back to fresh defaults',()=>{
  for(const raw of ['{bad','null','[]','44','"compact"'])assert.deepEqual(p.parseStoredPreferences(raw),p.DEFAULT_UI_PREFERENCES);
  const first=p.parseStoredPreferences(null);
  first.portfolioColumns.length=0;
  assert.equal(p.parseStoredPreferences(null).portfolioColumns.length,5);
});

test('hydration does not write even missing or corrupt scoped records',()=>{
  const key=p.preferencesStorageKey('org:a');
  const storage=memoryStorage([[key,'{corrupt']]);
  assert.deepEqual(p.loadPreferences(storage,'org:a').preferences,p.DEFAULT_UI_PREFERENCES);
  assert.deepEqual(p.loadPreferences(storage,'org:b').preferences,p.DEFAULT_UI_PREFERENCES);
  assert.equal(storage.ops.set,0);
  assert.equal(storage.ops.remove,0);
  assert.equal(storage.values.get(key),'{corrupt');
});

test('scope load save and reset affect only the selected organization and profile',()=>{
  const storage=memoryStorage();
  p.savePreferences(storage,'org:a',p.sanitizePreferences({accent:'plum'}));
  p.savePreferences(storage,'org:b',p.sanitizePreferences({accent:'teal'}));
  assert.equal(p.loadPreferences(storage,'org:a').preferences.accent,'plum');
  assert.equal(p.loadPreferences(storage,'org:b').preferences.accent,'teal');
  p.removeStoredPreferences(storage,'org:a');
  assert.equal(p.loadPreferences(storage,'org:a').preferences.accent,'blue');
  assert.equal(p.loadPreferences(storage,'org:b').preferences.accent,'teal');
});

test('unavailable or throwing storage never breaks the preference flow',()=>{
  const blocked={
    getItem(){throw new Error('blocked');},
    setItem(){throw new Error('quota');},
    removeItem(){throw new Error('blocked');},
  };
  for(const storage of [null,blocked]){
    assert.equal(p.loadPreferences(storage,'org:a').storageAvailable,false);
    assert.equal(p.savePreferences(storage,'org:a',p.DEFAULT_UI_PREFERENCES),false);
    assert.equal(p.removeStoredPreferences(storage,'org:a'),false);
  }
});

test('empty scope cannot read write or clear an unrelated record',()=>{
  const storage=memoryStorage();
  assert.throws(()=>p.preferencesStorageKey('  '));
  assert.equal(p.loadPreferences(storage,'').storageAvailable,false);
  assert.equal(p.savePreferences(storage,'',p.DEFAULT_UI_PREFERENCES),false);
  assert.equal(p.removeStoredPreferences(storage,''),false);
  assert.deepEqual(storage.ops,{get:0,set:0,remove:0});
});
