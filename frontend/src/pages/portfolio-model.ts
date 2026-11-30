import type {Analysis,Company,Locale,Persona} from '../types';

export type LifecycleFilter='all'|'active'|'inactive'|'trash';
export type PortfolioSort='name_asc'|'name_desc'|'year_desc'|'year_asc'|'city_asc'|'city_desc';
export type AnalysisAvailability='available'|'empty'|'restricted'|'unavailable'|'archived';
export interface PortfolioFilters {query:string;lifecycle:LifecycleFilter;fiscalYear:number|'all';sort:PortfolioSort}

function normalized(value:string,locale:Locale):string {
  return value.normalize('NFKD').replace(/\p{M}/gu,'').toLocaleLowerCase(locale).trim();
}

/** Filters are transient; this function never writes company data or preferences. */
export function selectPortfolioCompanies(companies:readonly Company[],filters:PortfolioFilters,locale:Locale,canManage:boolean):Company[] {
  const lifecycle=filters.lifecycle==='trash'&&!canManage?'all':filters.lifecycle;
  const tokens=normalized(filters.query,locale).split(/\s+/).filter(Boolean);
  const collator=new Intl.Collator(locale,{numeric:true,sensitivity:'base'});
  const result=companies.filter(company=>{
    if(lifecycle==='trash'?!company.deleted_at:!!company.deleted_at)return false;
    if(lifecycle==='active'&&!company.is_active)return false;
    if(lifecycle==='inactive'&&company.is_active)return false;
    if(filters.fiscalYear!=='all'&&company.fiscal_year!==filters.fiscalYear)return false;
    const haystack=normalized(`${company.code} ${company.name} ${company.sector} ${company.city} ${company.fiscal_year}`,locale);
    return tokens.every(token=>haystack.includes(token));
  });
  return result.sort((a,b)=>{
    let order=0;
    switch(filters.sort){
      case 'name_asc':order=collator.compare(a.name,b.name);break;
      case 'name_desc':order=collator.compare(b.name,a.name);break;
      case 'year_desc':order=b.fiscal_year-a.fiscal_year;break;
      case 'year_asc':order=a.fiscal_year-b.fiscal_year;break;
      case 'city_asc':order=collator.compare(a.city,b.city);break;
      case 'city_desc':order=collator.compare(b.city,a.city);break;
    }
    return order||collator.compare(a.name,b.name)||collator.compare(a.code,b.code)||collator.compare(a.id,b.id);
  });
}

export function portfolioYears(companies:readonly Company[],canManage:boolean):number[] {
  return [...new Set(companies.filter(company=>canManage||!company.deleted_at).map(company=>company.fiscal_year))].sort((a,b)=>b-a);
}

/** A load failure or access restriction must never be presented as a missing source. */
export function analysisAvailability(company:Company,analyses:Record<string,Analysis|null>,errors:Record<string,string>,role:Persona):AnalysisAvailability {
  if(company.deleted_at)return 'archived';
  if(errors[company.id]==='restricted')return 'restricted';
  if(errors[company.id])return 'unavailable';
  if(!Object.hasOwn(analyses,company.id))return 'unavailable';
  const analysis=analyses[company.id];
  if(role==='associate'&&analysis?.status!=='published')return 'restricted';
  return analysis?'available':'empty';
}
