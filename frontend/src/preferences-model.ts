export type PortfolioColumn='sector'|'city'|'year'|'status'|'source';
export interface UIPreferences {
  density:'comfortable'|'compact';
  accent:'blue'|'plum'|'teal';
  formPresentation:'dialog'|'drawer';
  sidebarCollapsed:boolean;
  portfolioView:'list'|'cards';
  portfolioColumns:PortfolioColumn[];
  showKpis:boolean;
}

export const DEFAULT_UI_PREFERENCES:UIPreferences={
  density:'comfortable',accent:'blue',formPresentation:'drawer',sidebarCollapsed:false,
  portfolioView:'list',portfolioColumns:['sector','city','year','status','source'],showKpis:true,
};
export const PORTFOLIO_COLUMNS:readonly PortfolioColumn[]=['sector','city','year','status','source'];
export const PREFERENCES_STORAGE_PREFIX='atlas-ui:v1:';
export interface PreferencesStorage {getItem(key:string):string|null;setItem(key:string,value:string):void;removeItem(key:string):void}
export interface LoadedPreferences {preferences:UIPreferences;storageAvailable:boolean}

function freshDefaults():UIPreferences {
  return {density:'comfortable',accent:'blue',formPresentation:'drawer',sidebarCollapsed:false,portfolioView:'list',portfolioColumns:[...PORTFOLIO_COLUMNS],showKpis:true};
}
function isRecord(value:unknown):value is Record<string,unknown>{return typeof value==='object'&&value!==null&&!Array.isArray(value);}
function own(source:Record<string,unknown>,key:string){return Object.prototype.hasOwnProperty.call(source,key);}

/** Whitelist only visual preferences. Unknown keys are never copied or persisted. */
export function sanitizePreferences(value:unknown,base:UIPreferences=DEFAULT_UI_PREFERENCES):UIPreferences {
  const result=freshDefaults();
  function apply(source:unknown){
    if(!isRecord(source))return;
    if(own(source,'density')&&(source.density==='comfortable'||source.density==='compact'))result.density=source.density;
    if(own(source,'accent')&&(source.accent==='blue'||source.accent==='plum'||source.accent==='teal'))result.accent=source.accent;
    if(own(source,'formPresentation')&&(source.formPresentation==='dialog'||source.formPresentation==='drawer'))result.formPresentation=source.formPresentation;
    if(own(source,'sidebarCollapsed')&&typeof source.sidebarCollapsed==='boolean')result.sidebarCollapsed=source.sidebarCollapsed;
    if(own(source,'portfolioView')&&(source.portfolioView==='list'||source.portfolioView==='cards'))result.portfolioView=source.portfolioView;
    if(own(source,'showKpis')&&typeof source.showKpis==='boolean')result.showKpis=source.showKpis;
    if(own(source,'portfolioColumns')&&Array.isArray(source.portfolioColumns)){
      result.portfolioColumns=[...new Set(source.portfolioColumns.filter((column):column is PortfolioColumn=>typeof column==='string'&&PORTFOLIO_COLUMNS.includes(column as PortfolioColumn)))];
    }
  }
  apply(base);apply(value);return result;
}
export function parseStoredPreferences(raw:string|null):UIPreferences {
  if(raw===null)return freshDefaults();
  try{return sanitizePreferences(JSON.parse(raw));}catch{return freshDefaults();}
}
export function preferencesStorageKey(scope:string):string {
  if(typeof scope!=='string'||!scope.trim())throw new Error('Preference scope is required');
  return `${PREFERENCES_STORAGE_PREFIX}${scope}`;
}
/** Read-only hydration: malformed or missing records are not rewritten. */
export function loadPreferences(storage:PreferencesStorage|null,scope:string):LoadedPreferences {
  if(!storage)return {preferences:freshDefaults(),storageAvailable:false};
  try{return {preferences:parseStoredPreferences(storage.getItem(preferencesStorageKey(scope))),storageAvailable:true};}
  catch{return {preferences:freshDefaults(),storageAvailable:false};}
}
export function savePreferences(storage:PreferencesStorage|null,scope:string,value:UIPreferences):boolean {
  if(!storage)return false;
  try{storage.setItem(preferencesStorageKey(scope),JSON.stringify(sanitizePreferences(value)));return true;}catch{return false;}
}
export function removeStoredPreferences(storage:PreferencesStorage|null,scope:string):boolean {
  if(!storage)return false;
  try{storage.removeItem(preferencesStorageKey(scope));return true;}catch{return false;}
}
