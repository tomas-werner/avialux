import {useEffect,useId,useRef,useState,type ReactNode} from 'react';
import {Link} from 'react-router-dom';
import {BarChart3,Building2,Columns3,FileText,FolderOpen,LayoutGrid,List,Plus,RefreshCw,Search,Settings2,ShieldCheck,TriangleAlert} from 'lucide-react';
import {useAtlas} from '../context';
import {Loading,StatusBadge} from '../components';
import {API_MODE} from '../api';
import {usePreferences,type PortfolioColumn} from '../preferences';
import {PORTFOLIO_COLUMNS} from '../preferences-model';
import type {Company} from '../types';
import CompanyManager from '../crud/CompanyManager';
import {analysisAvailability,portfolioYears,selectPortfolioCompanies,type LifecycleFilter,type PortfolioSort} from './portfolio-model';
import './portfolio.css';

export default function Portfolio(){
  const {companies,analyses,analysisErrors,t,copy,companyUrl,loading,busy,session,locale,refresh,notify}=useAtlas();
  const {preferences,setPreferences}=usePreferences();
  const [query,setQuery]=useState('');
  const [lifecycle,setLifecycle]=useState<LifecycleFilter>('all');
  const [fiscalYear,setFiscalYear]=useState<number|'all'>('all');
  const [sort,setSort]=useState<PortfolioSort>('name_asc');
  const [editing,setEditing]=useState<Company|undefined|null>(null);
  const [columnsOpen,setColumnsOpen]=useState(false);
  const [refreshing,setRefreshing]=useState(false);
  const columnsRef=useRef<HTMLDivElement>(null);
  const columnsButtonRef=useRef<HTMLButtonElement>(null);
  const uiId=useId();
  const canManage=session.user.role==='director';
  const activeLifecycle=lifecycle==='trash'&&!canManage?'all':lifecycle;
  const filters={query,lifecycle:activeLifecycle,fiscalYear,sort};
  const filtered=selectPortfolioCompanies(companies,filters,locale,canManage);
  const years=portfolioYears(companies,canManage);
  const columns=PORTFOLIO_COLUMNS.filter(column=>preferences.portfolioColumns.includes(column));
  const states=new Map(filtered.map(company=>[company.id,analysisAvailability(company,analyses,analysisErrors,session.user.role)]));
  const records=filtered.flatMap(company=>states.get(company.id)==='available'&&analyses[company.id]?[analyses[company.id]!]:[]);
  const unavailable=filtered.filter(company=>states.get(company.id)==='unavailable').length;
  const excluded=filtered.filter(company=>['unavailable','restricted','archived'].includes(states.get(company.id)!)).length;
  const waiting=records.filter(analysis=>['submitted','reviewed','approved'].includes(analysis.status)).length;
  const published=records.filter(analysis=>analysis.status==='published').length;
  const hasFilters=!!query.trim()||activeLifecycle!=='all'||fiscalYear!=='all';
  const number=(value:number)=>new Intl.NumberFormat(locale).format(value);
  const yearLabel=(year:number)=>String(year);
  const lifecycleLabels:Record<LifecycleFilter,string>={
    all:copy('Toutes','All','الكل'),active:copy('Actives','Active','نشطة'),
    inactive:copy('Désactivées','Inactive','معطلة'),trash:copy('Corbeille','Trash','المحذوفات'),
  };
  const columnLabels:Record<PortfolioColumn,string>={
    sector:copy('Secteur','Sector','القطاع'),city:copy('Ville','City','المدينة'),
    year:copy('Exercice','Fiscal year','السنة المالية'),status:copy('État · Parcours initial','Status · Initial workflow','الحالة · المسار الأولي'),
    source:copy('Source · Parcours initial','Source · Initial workflow','المصدر · المسار الأولي'),
  };
  const sortOptions:[PortfolioSort,string][]=[
    ['name_asc',copy('Nom · A à Z','Name · A to Z','الاسم · تصاعدي')],
    ['name_desc',copy('Nom · Z à A','Name · Z to A','الاسم · تنازلي')],
    ['year_desc',copy('Exercice · récent','Year · newest','السنة · الأحدث')],
    ['year_asc',copy('Exercice · ancien','Year · oldest','السنة · الأقدم')],
    ['city_asc',copy('Ville · A à Z','City · A to Z','المدينة · تصاعدي')],
    ['city_desc',copy('Ville · Z à A','City · Z to A','المدينة · تنازلي')],
  ];

  useEffect(()=>{
    setQuery('');setLifecycle('all');setFiscalYear('all');setSort('name_asc');setEditing(null);setColumnsOpen(false);
  },[session.organization_id,session.user.id]);

  useEffect(()=>{
    if(!columnsOpen)return;
    const outside=(event:PointerEvent)=>{if(event.target instanceof Node&&!columnsRef.current?.contains(event.target))setColumnsOpen(false);};
    const escape=(event:KeyboardEvent)=>{if(event.key==='Escape'){setColumnsOpen(false);columnsButtonRef.current?.focus();}};
    document.addEventListener('pointerdown',outside);document.addEventListener('keydown',escape);
    return()=>{document.removeEventListener('pointerdown',outside);document.removeEventListener('keydown',escape);};
  },[columnsOpen]);

  function resetFilters(){setQuery('');setLifecycle('all');setFiscalYear('all');}
  function toggleColumn(column:PortfolioColumn){
    setPreferences({portfolioColumns:preferences.portfolioColumns.includes(column)?preferences.portfolioColumns.filter(value=>value!==column):[...preferences.portfolioColumns,column]});
  }
  async function reload(){
    setRefreshing(true);
    try{await refresh();}
    catch{notify(copy('Impossible de charger le portefeuille. Réessayez.','The portfolio could not be loaded. Please try again.','تعذر تحميل المحفظة. يرجى المحاولة مجدداً.'));}
    finally{setRefreshing(false);}
  }
  function lifecycleBadge(company:Company){
    const state=company.deleted_at?'trash':company.is_active?'active':'inactive';
    return <span className={`erp-lifecycle erp-lifecycle-${state}`}>{state==='active'?copy('Active','Active','نشطة'):state==='inactive'?copy('Désactivée','Inactive','معطلة'):copy('Corbeille','Trash','المحذوفات')}</span>;
  }
  function companyName(company:Company){
    return company.deleted_at?
      <button type="button" className="erp-company-name" data-testid={`company-${company.code}`} onClick={()=>setEditing(company)}>{company.name}</button>:
      <Link className="erp-company-name" data-testid={`company-${company.code}`} to={companyUrl(company.id,session.user.role==='associate'?'reporting':'dossier')}>{company.name}</Link>;
  }
  function actions(company:Company){
    return <div className="erp-company-actions">
      {canManage&&<button type="button" className="erp-action erp-action-secondary" onClick={()=>setEditing(company)} aria-label={`${copy('Gérer','Manage','إدارة')} ${company.name}`}><Settings2 size={16} aria-hidden="true"/>{copy('Gérer','Manage','إدارة')}</button>}
      {!company.deleted_at&&<Link className="erp-action erp-action-open" to={companyUrl(company.id,session.user.role==='associate'?'reporting':'dossier')} aria-label={`${copy('Ouvrir','Open','فتح')} ${company.name}`}><FolderOpen size={16} aria-hidden="true"/>{copy('Ouvrir','Open','فتح')}</Link>}
    </div>;
  }
  function field(company:Company,column:PortfolioColumn):ReactNode {
    const availability=states.get(company.id);
    const analysis=availability==='available'?analyses[company.id]:null;
    if(column==='sector')return company.sector||copy('Non renseigné','Not provided','غير محدد');
    if(column==='city')return company.city||copy('Non renseignée','Not provided','غير محددة');
    if(column==='year')return <bdi>{yearLabel(company.fiscal_year)}</bdi>;
    if(column==='status'){
      if(availability==='archived')return <span className="erp-field-muted">{copy('Dossier conservé','Dossier retained','الملف محفوظ')}</span>;
      if(availability==='unavailable')return <span className="erp-field-error">{copy('Indisponible','Unavailable','غير متاح')}</span>;
      if(availability==='restricted')return <span className="erp-field-muted">{copy('Accès restreint','Restricted access','وصول مقيّد')}</span>;
      return <StatusBadge status={analysis?.status??'empty'}/>;
    }
    if(availability==='archived')return <span className="erp-field-muted">{copy('Non consultée en corbeille','Not loaded in trash','لا تُحمّل في المحذوفات')}</span>;
    if(availability==='unavailable')return <span className="erp-field-error">{copy('Chargement échoué','Loading failed','فشل التحميل')}</span>;
    if(availability==='restricted')return <span className="erp-field-muted">{session.user.role==='associate'?copy('Version publiée requise','Published version required','يلزم إصدار منشور'):copy('Non consultable','Not accessible','غير قابل للعرض')}</span>;
    if(!analysis)return <span className="erp-field-muted">{copy('Non importée','Not imported','غير مستوردة')}</span>;
    return <div className="erp-source"><span><FileText size={15} aria-hidden="true"/><bdi title={analysis.source.filename}>{analysis.source.filename}</bdi></span><small>{copy(`${number(analysis.rows.length)} lignes · version ${number(analysis.revision)}`,`${number(analysis.rows.length)} rows · version ${number(analysis.revision)}`,`${number(analysis.rows.length)} سطر · الإصدار ${number(analysis.revision)}`)}</small></div>;
  }

  return <div className="erp-portfolio" data-density={preferences.density}>
    <header className="erp-portfolio-heading">
      <div><h1>{copy('Portefeuille de sociétés','Company portfolio','محفظة الشركات')}</h1><p>{copy('Recherchez une société, ouvrez son dossier et suivez son analyse.','Find a company, open its dossier and track its analysis.','ابحث عن شركة، وافتح ملفها، وتابع تحليلها.')}</p></div>
      <span className="erp-scope-label"><Building2 size={16} aria-hidden="true"/>{copy('Sociétés autorisées','Authorized companies','الشركات المصرح بها')}</span>
    </header>

    <section className="erp-portfolio-controls" aria-label={copy('Outils du portefeuille','Portfolio tools','أدوات المحفظة')}>
      <div className="erp-toolbar-primary">
        {canManage&&<button type="button" className="erp-control erp-new-company" data-testid="create-company" onClick={()=>setEditing(undefined)} disabled={busy}><Plus size={17} aria-hidden="true"/>{copy('Nouveau','New','جديد')}</button>}
        <label className="erp-portfolio-search" htmlFor={`${uiId}-search`}><Search size={18} aria-hidden="true"/><span className="sr-only">{copy('Rechercher une société par code, nom, secteur ou ville','Search companies by code, name, sector or city','ابحث عن شركة بالرمز أو الاسم أو القطاع أو المدينة')}</span><input id={`${uiId}-search`} type="search" value={query} onChange={event=>setQuery(event.target.value)} placeholder={copy('Rechercher une société…','Search companies…','البحث عن شركة…')}/></label>
        <div className="erp-presentation-controls">
          <div className="erp-view-switch" role="group" aria-label={copy('Vue du portefeuille','Portfolio view','طريقة عرض المحفظة')}>
            <button type="button" aria-pressed={preferences.portfolioView==='list'} className={preferences.portfolioView==='list'?'selected':''} onClick={()=>setPreferences({portfolioView:'list'})}><List size={17} aria-hidden="true"/>{copy('Liste','List','قائمة')}</button>
            <button type="button" aria-pressed={preferences.portfolioView==='cards'} className={preferences.portfolioView==='cards'?'selected':''} onClick={()=>setPreferences({portfolioView:'cards'})}><LayoutGrid size={17} aria-hidden="true"/>{copy('Cartes','Cards','بطاقات')}</button>
          </div>
          <div className="erp-column-picker" ref={columnsRef}>
            <button type="button" ref={columnsButtonRef} className={`erp-control${columnsOpen?' selected':''}`} aria-expanded={columnsOpen} aria-controls={`${uiId}-columns`} onClick={()=>setColumnsOpen(value=>!value)}><Columns3 size={17} aria-hidden="true"/>{copy('Colonnes','Columns','الأعمدة')}</button>
            {columnsOpen&&<div id={`${uiId}-columns`} className="erp-column-popover"><fieldset><legend>{copy('Champs à afficher','Fields to display','الحقول المعروضة')}</legend><p>{copy('Société et actions restent visibles dans les deux vues.','Company and actions stay visible in both views.','تبقى الشركة والإجراءات ظاهرة في كلا العرضين.')}</p>{PORTFOLIO_COLUMNS.map(column=><label key={column}><input type="checkbox" checked={preferences.portfolioColumns.includes(column)} onChange={()=>toggleColumn(column)}/>{columnLabels[column]}</label>)}</fieldset><button type="button" className="erp-text-control" onClick={()=>setPreferences({portfolioColumns:[...PORTFOLIO_COLUMNS]})}>{copy('Rétablir toutes les colonnes','Restore all columns','إظهار جميع الأعمدة')}</button><button type="button" className="erp-control erp-column-done" onClick={()=>{setColumnsOpen(false);columnsButtonRef.current?.focus();}}>{copy('Terminer','Done','تم')}</button></div>}
          </div>
          <button type="button" className={`erp-control${preferences.showKpis?' selected':''}`} aria-pressed={preferences.showKpis} aria-controls={`${uiId}-summary`} onClick={()=>setPreferences({showKpis:!preferences.showKpis})}><BarChart3 size={17} aria-hidden="true"/>{copy('Synthèse','Summary','ملخص')}</button>
        </div>
      </div>
      <div className="erp-toolbar-secondary">
        <div className="erp-lifecycle-filters" role="group" aria-label={copy('Cycle de vie des sociétés','Company lifecycle','دورة حياة الشركات')}>
          {(['all','active','inactive',...(canManage?['trash']:[])] as LifecycleFilter[]).map(value=><button type="button" key={value} className={activeLifecycle===value?'selected':''} aria-pressed={activeLifecycle===value} onClick={()=>setLifecycle(value)}>{lifecycleLabels[value]}<span>{loading?'—':number(selectPortfolioCompanies(companies,{...filters,lifecycle:value},locale,canManage).length)}</span></button>)}
        </div>
        <div className="erp-select-controls">
          <label htmlFor={`${uiId}-year`}><span>{columnLabels.year}</span><select id={`${uiId}-year`} value={fiscalYear} onChange={event=>setFiscalYear(event.target.value==='all'?'all':Number(event.target.value))}><option value="all">{copy('Tous les exercices','All fiscal years','جميع السنوات')}</option>{years.map(year=><option value={year} key={year}>{yearLabel(year)}</option>)}</select></label>
          <label htmlFor={`${uiId}-sort`}><span>{copy('Trier par','Sort by','ترتيب حسب')}</span><select id={`${uiId}-sort`} value={sort} onChange={event=>setSort(event.target.value as PortfolioSort)}>{sortOptions.map(([value,label])=><option key={value} value={value}>{label}</option>)}</select></label>
          {hasFilters&&<button type="button" className="erp-text-control" onClick={resetFilters}>{copy('Effacer les filtres','Clear filters','مسح عوامل التصفية')}</button>}
        </div>
      </div>
    </section>

    {preferences.showKpis&&<section id={`${uiId}-summary`} className="erp-portfolio-summary" aria-label={copy('Synthèse des sociétés et du parcours initial','Company and initial-workflow summary','ملخص الشركات والمسار الأولي')}>
      <p><strong>{copy('Parcours initial','Initial workflow','المسار الأولي')}</strong> · {copy('Les compteurs d’analyses concernent ce parcours. Les versions par période se consultent dans le dossier de chaque société.','Analysis counts refer to this workflow. Versions by period are available in each company’s dossier.','تخص أعداد التحليلات هذا المسار. يمكن الاطلاع على النسخ حسب الفترة في ملف كل شركة.')}</p>
      <dl><div><dt>{copy('Sociétés affichées','Companies shown','الشركات المعروضة')}</dt><dd>{loading?'—':number(filtered.length)}</dd></div><div><dt>{copy('Sources consultables','Accessible sources','المصادر المتاحة')}</dt><dd>{loading?'—':number(records.length)}</dd></div><div><dt>{copy('En validation / publication','In review / publication','قيد الاعتماد أو النشر')}</dt><dd>{loading?'—':number(waiting)}</dd></div><div><dt>{copy('Analyses publiées visibles','Visible published analyses','التحليلات المنشورة المتاحة')}</dt><dd>{loading?'—':number(published)}</dd></div></dl>
      {!loading&&excluded>0&&<p>{copy(`${number(excluded)} dossier(s) non consultable(s) ou conservé(s) en corbeille : leur source et leur état d’analyse ne sont pas comptés.`,`${number(excluded)} inaccessible or trashed dossier(s): their source and analysis status are not counted.`,`${number(excluded)} ملف غير متاح أو في المحذوفات: لا يُحتسب مصدره أو حالة تحليله.`)}</p>}
    </section>}

    {!loading&&unavailable>0&&<div className="erp-portfolio-warning" role="status"><TriangleAlert size={19} aria-hidden="true"/><p>{copy(`Le chargement de ${number(unavailable)} dossier(s) a échoué. Leur état reste indisponible.`,`${number(unavailable)} dossier(s) could not be loaded. Their status is unavailable.`,`تعذر تحميل ${number(unavailable)} ملف. لا تتوفر حالة تحليلها.`)}</p><button type="button" className="erp-control" onClick={()=>void reload()} disabled={refreshing||busy}><RefreshCw size={16} className={refreshing?'spin':''} aria-hidden="true"/>{copy('Actualiser','Refresh','تحديث')}</button></div>}

    <section className="erp-portfolio-results" aria-label={copy('Résultats du portefeuille','Portfolio results','نتائج المحفظة')} aria-busy={loading}>
      <div className="erp-results-heading"><h2>{activeLifecycle==='trash'?copy('Sociétés en corbeille','Trashed companies','الشركات في المحذوفات'):copy('Sociétés','Companies','الشركات')}</h2><span aria-live="polite" aria-atomic="true">{loading?copy('Chargement…','Loading…','جارٍ التحميل…'):copy(`${number(filtered.length)} résultat${filtered.length===1?'':'s'}`,`${number(filtered.length)} result${filtered.length===1?'':'s'}`,`${number(filtered.length)} نتيجة`)}</span></div>
      {loading?<Loading/>:filtered.length===0?<div className="erp-portfolio-empty"><Building2 size={27} aria-hidden="true"/><h3>{hasFilters?copy('Aucune société ne correspond à ces filtres','No companies match these filters','لا توجد شركات تطابق هذه التصفية'):copy('Aucune société dans votre périmètre','No companies in your scope','لا توجد شركات ضمن نطاقك')}</h3><p>{hasFilters?copy('Modifiez la recherche, le cycle de vie ou l’exercice.','Adjust your search, lifecycle or fiscal year.','عدّل البحث أو دورة الحياة أو السنة المالية.'):canManage?copy('Créez une société et choisissez explicitement les personnes qui y auront accès.','Create a company and explicitly assign the people who can access it.','أنشئ شركة وحدّد الأشخاص المصرح لهم بالوصول إليها.'):copy('Les sociétés affectées à votre compte apparaîtront ici.','Companies assigned to your account will appear here.','ستظهر هنا الشركات المخصصة لحسابك.')}</p>{hasFilters&&<button type="button" className="erp-control" onClick={resetFilters}>{copy('Effacer les filtres','Clear filters','مسح عوامل التصفية')}</button>}</div>:preferences.portfolioView==='list'?
        <div className="erp-table-scroll" role="region" tabIndex={0} aria-label={copy('Liste des sociétés, défilement horizontal disponible','Company list, horizontal scrolling available','قائمة الشركات مع إمكانية التمرير الأفقي')}><table className="erp-company-table" style={{minWidth:columns.length>3?1060:columns.length>1?820:540}}><caption className="sr-only">{copy('Sociétés autorisées et état de leurs dossiers','Authorized companies and dossier status','الشركات المصرح بها وحالة ملفاتها')}</caption><thead><tr><th scope="col">{t('company')}</th>{columns.map(column=><th key={column} scope="col" className={`erp-col-${column}`}>{columnLabels[column]}</th>)}<th scope="col" className="erp-col-actions">{copy('Actions','Actions','الإجراءات')}</th></tr></thead><tbody>{filtered.map(company=><tr key={company.id}><th scope="row"><div className="erp-company-identity">{companyName(company)}<div className="erp-company-meta"><bdi>{company.code}</bdi>{lifecycleBadge(company)}</div></div></th>{columns.map(column=><td key={column} className={`erp-col-${column}`}>{field(company,column)}</td>)}<td className="erp-col-actions">{actions(company)}</td></tr>)}</tbody></table></div>:
        <div className="erp-company-grid">{filtered.map(company=><article className="erp-company-card" key={company.id}><header><div className="erp-card-code"><bdi>{company.code}</bdi>{lifecycleBadge(company)}</div><h3>{companyName(company)}</h3></header>{columns.length>0&&<dl>{columns.map(column=><div key={column} className={`erp-card-field erp-card-field-${column}`}><dt>{columnLabels[column]}</dt><dd>{field(company,column)}</dd></div>)}</dl>}<footer>{actions(company)}</footer></article>)}</div>}
      <div className="erp-portfolio-footnote"><ShieldCheck size={15} aria-hidden="true"/><p>{API_MODE==='demo'?copy('Démonstration : les sociétés et les montants sont fictifs.','Demonstration: companies and amounts are fictional.','عرض توضيحي: الشركات والمبالغ افتراضية.'):copy('Seules les sociétés autorisées pour votre compte sont affichées.','Only companies authorized for your account are shown.','تُعرض فقط الشركات المصرح بها لحسابك.')}</p></div>
    </section>
    {canManage&&editing!==null&&<CompanyManager key={editing?.id??'create'} company={editing} onClose={()=>setEditing(null)}/>}
  </div>;
}
