import {useEffect,useRef,useState,type ReactNode} from 'react';
import {Link,useLocation,useNavigate} from 'react-router-dom';
import {Building2,ChartNoAxesCombined,ChevronDown,ChevronRight,ClipboardList,Compass,Download,FolderInput,Grid2X2,Landmark,LayoutGrid,LockKeyhole,Menu,Moon,PanelLeftClose,PanelLeftOpen,PanelsTopLeft,RotateCcw,Scale,Search,Settings2,ShieldCheck,SlidersHorizontal,Stethoscope,Sun,TriangleAlert,Workflow,X,BriefcaseBusiness,type LucideIcon} from 'lucide-react';
import {useAtlas} from '../context';
import {API_MODE} from '../api';
import {modules,roleName,tr} from '../i18n';
import type {Persona} from '../types';
import {usePreferences} from '../preferences';
import PreferencesPanel from './PreferencesPanel';
import {Modal} from '../crud/Modal';

const moduleIcons:Record<string,LucideIcon>={Building2,ChartNoAxesCombined,Compass,FolderInput,Landmark,PanelsTopLeft,Scale,ShieldCheck,SlidersHorizontal,Stethoscope,TriangleAlert,Workflow,BriefcaseBusiness};

function AppLauncher({onClose}:{onClose:()=>void}){
  const {session,companies,locale,t,copy,companyUrl}=useAtlas();
  const location=useLocation();
  const [query,setQuery]=useState('');
  const companyId=location.pathname.match(/\/societes\/([^/]+)/)?.[1];
  const availableCompanies=companies.filter(c=>!c.deleted_at);
  const current=availableCompanies.find(c=>c.id===companyId)??availableCompanies[0];
  const visibleModules=session.user.role==='associate'?modules.filter(m=>m.id==='reporting'):modules;
  const needle=query.trim().toLocaleLowerCase(locale);
  const foundModules=visibleModules.filter(m=>(tr(locale,m.name)+' '+tr(locale,m.description)).toLocaleLowerCase(locale).includes(needle));
  const foundCompanies=availableCompanies.filter(c=>(c.name+' '+c.code+' '+c.city).toLocaleLowerCase(locale).includes(needle));
  return <Modal title={copy('Applications & dossiers','Applications & dossiers','التطبيقات والملفات')} onClose={onClose} wide presentation="dialog">
    <label className="launcher-search"><Search size={20}/><span className="sr-only">{copy('Rechercher une société ou un module','Search a company or module','البحث عن شركة أو وحدة')}</span><input autoFocus value={query} onChange={e=>setQuery(e.target.value)} placeholder={copy('Rechercher une société ou un module…','Search a company or module…','البحث عن شركة أو وحدة…')}/>{query&&<button type="button" className="icon-button" aria-label={copy('Effacer la recherche','Clear search','مسح البحث')} onClick={()=>setQuery('')}><X size={16}/></button>}</label>
    <div className="launcher-section-title"><h3>{copy('Mes applications','My applications','تطبيقاتي')}</h3><span>{current?.name??copy('Choisissez une société','Choose a company','اختر شركة')}</span></div>
    {current?<div className="application-grid">{foundModules.map(module=>{const Icon=moduleIcons[module.icon]??ClipboardList;return <Link className={`application-tile ${module.active?'application-ready':''}`} key={module.id} to={companyUrl(current.id,module.id)} onClick={onClose}><span className="application-icon"><Icon size={23}/></span><strong>{tr(locale,module.name)}</strong><small>{module.active?t('partial'):t('planned')}</small></Link>;})}</div>:<p className="launcher-empty">{copy('Créez une société depuis le portefeuille pour ouvrir ses modules.','Create a company from the portfolio to open its modules.','أنشئ شركة من المحفظة لفتح وحداتها.')}</p>}
    {current&&foundModules.length===0&&<p className="launcher-empty">{copy('Aucun module correspondant.','No matching module.','لا توجد وحدة مطابقة.')}</p>}
    <div className="launcher-section-title"><h3>{copy('Sociétés de mon périmètre','Companies in my scope','الشركات ضمن صلاحياتي')}</h3><span>{foundCompanies.length}</span></div>
    <div className="launcher-company-list">{foundCompanies.map(c=><Link key={c.id} onClick={onClose} to={companyUrl(c.id,session.user.role==='associate'?'reporting':'dossier')}><Building2 size={19}/><span><strong>{c.name}</strong><small>{c.code} · {c.city} · {c.fiscal_year}</small></span>{!c.is_active&&<span className="soft-badge">{copy('Désactivée','Inactive','معطلة')}</span>}</Link>)}</div>
    {foundCompanies.length===0&&<p className="launcher-empty">{t('noResults')}</p>}
  </Modal>;
}

interface WorkspaceLayoutProps {
  children:ReactNode;
  theme:'light'|'dark';
  onThemeChange:(theme:'light'|'dark')=>void;
  showPersona:boolean;
  onPersonaChange:(persona:Persona)=>void;
  onReset:()=>void;
}

export default function WorkspaceLayout({children,theme,onThemeChange,showPersona,onPersonaChange,onReset}:WorkspaceLayoutProps){
  const {session,companies,locale,t,copy,companyUrl,busy}=useAtlas();
  const {preferences,setPreferences}=usePreferences();
  const location=useLocation(),navigate=useNavigate();
  const [navOpen,setNavOpen]=useState(false),[settingsOpen,setSettingsOpen]=useState(false),[launcherOpen,setLauncherOpen]=useState(false);
  const [mobile,setMobile]=useState(()=>window.matchMedia('(max-width:900px)').matches);
  const menuButtonRef=useRef<HTMLButtonElement>(null),sidebarRef=useRef<HTMLElement>(null);
  const selectedId=location.pathname.match(/\/societes\/([^/]+)/)?.[1];
  const selectedModule=location.pathname.match(/\/societes\/[^/]+\/([^/?]+)/)?.[1];
  const visibleCompanies=companies.filter(c=>!c.deleted_at);
  const currentCompany=selectedId?visibleCompanies.find(c=>c.id===selectedId):visibleCompanies[0];
  const module=modules.find(m=>m.id===selectedModule);
  const isAudit=location.pathname.includes('/audit');
  const navModules=session.user.role==='associate'?modules.filter(m=>m.id==='reporting'):modules;
  const viewTitle=module?tr(locale,module.name):isAudit?t('audit'):t('portfolio');
  useEffect(()=>{setNavOpen(false);},[location.pathname]);
  useEffect(()=>{const query=window.matchMedia('(max-width:900px)');const update=()=>{setMobile(query.matches);if(!query.matches)setNavOpen(false);};query.addEventListener('change',update);return()=>query.removeEventListener('change',update);},[]);
  useEffect(()=>{
    if(!mobile||!navOpen)return;
    const aside=sidebarRef.current,opener=menuButtonRef.current;
    const focusable=()=>Array.from(aside?.querySelectorAll<HTMLElement>('a[href],button:not([disabled])')??[]).filter(el=>el.getClientRects().length>0);
    focusable()[0]?.focus();
    const handleKey=(event:KeyboardEvent)=>{
      if(event.key==='Escape'){event.preventDefault();setNavOpen(false);return;}
      if(event.key!=='Tab')return;
      const items=focusable(),first=items[0],last=items[items.length-1];
      if(!first)return;
      if(event.shiftKey&&document.activeElement===first){event.preventDefault();last?.focus();}
      else if(!event.shiftKey&&document.activeElement===last){event.preventDefault();first.focus();}
    };
    window.addEventListener('keydown',handleKey);
    return()=>{window.removeEventListener('keydown',handleKey);if(opener?.isConnected&&window.matchMedia('(max-width:900px)').matches)opener.focus({preventScroll:true});};
  },[navOpen,mobile]);
  return <div className={`app-shell enterprise-shell ${preferences.sidebarCollapsed?'nav-collapsed':''}`}>
    <a className="skip-link" href="#main-content">{copy('Aller au contenu','Skip to content','الانتقال إلى المحتوى')}</a>
    <header className="enterprise-topbar" inert={mobile&&navOpen}>
      <div className="enterprise-brand-area"><button ref={menuButtonRef} className="icon-button mobile-menu" aria-label={t('menu')} aria-expanded={navOpen} aria-controls="enterprise-navigation" onClick={()=>setNavOpen(!navOpen)}><Menu size={21}/></button><Link to={`/${locale}`} className="enterprise-brand" aria-label="Atlas Finance"><span className="brand-mark">A</span><span>Atlas <strong>Finance</strong></span></Link><button className="icon-button desktop-nav-toggle" aria-label={preferences.sidebarCollapsed?copy('Déployer la navigation','Expand navigation','توسيع التنقل'):copy('Réduire la navigation','Collapse navigation','طي التنقل')} title={preferences.sidebarCollapsed?copy('Déployer la navigation','Expand navigation','توسيع التنقل'):copy('Réduire la navigation','Collapse navigation','طي التنقل')} onClick={()=>setPreferences({sidebarCollapsed:!preferences.sidebarCollapsed})}>{preferences.sidebarCollapsed?<PanelLeftOpen size={18}/>:<PanelLeftClose size={18}/>}</button></div>
      <button className="erp-launcher-button" onClick={()=>setLauncherOpen(true)} aria-label={copy('Ouvrir les applications','Open applications','فتح التطبيقات')} title={copy('Applications & dossiers','Applications & dossiers','التطبيقات والملفات')}><Grid2X2 size={21}/><span>{copy('Applications','Applications','التطبيقات')}</span></button>
      <button className="enterprise-search" onClick={()=>setLauncherOpen(true)}><Search size={18}/><span>{copy('Rechercher un dossier ou un module','Search a dossier or module','البحث عن ملف أو وحدة')}</span></button>
      <div className="enterprise-user-tools"><div className="select-chevron"><select className="language-select" aria-label={t('language')} value={locale} onChange={e=>navigate(location.pathname.replace(/^\/(fr|en|ar)/,`/${e.target.value}`)+location.search)}><option value="fr">FR</option><option value="en">EN</option><option value="ar">العربية</option></select><ChevronDown size={12}/></div><button className="icon-button theme-toggle" aria-label={t('theme')} title={t('theme')} onClick={()=>onThemeChange(theme==='light'?'dark':'light')}>{theme==='light'?<Moon size={18}/>:<Sun size={18}/>}</button><button className="erp-personalize" onClick={()=>setSettingsOpen(true)} aria-label={copy('Personnaliser mon espace','Personalize my workspace','تخصيص مساحة العمل')}><Settings2 size={18}/><span>{copy('Personnaliser','Personalize','تخصيص')}</span></button><span className="erp-header-divider"/>{showPersona?<label className="erp-persona"><span>{API_MODE==='demo'?t('demo'):t('live')}</span><div className="select-chevron"><select data-testid="persona-select" aria-label={copy('Profil de démonstration','Demonstration profile','ملف العرض التوضيحي')} value={session.user.role} disabled={busy} onChange={e=>onPersonaChange(e.target.value as Persona)}>{(['analyst','reviewer','director','associate'] as Persona[]).map(role=><option key={role} value={role}>{roleName(locale,role)}</option>)}</select><ChevronDown size={12}/></div></label>:<span>{roleName(locale,session.user.role)}</span>}<div className="erp-avatar" aria-hidden="true">{session.user.name.split(/[\s·]+/).filter(Boolean).slice(0,2).map(word=>word[0]).join('')}</div></div>
    </header>
    {navOpen&&<button className="sidebar-backdrop" tabIndex={-1} aria-label={t('close')} onClick={()=>setNavOpen(false)}/>}
    <aside ref={sidebarRef} id="enterprise-navigation" inert={mobile&&!navOpen} aria-hidden={mobile&&!navOpen?true:undefined} role={mobile?'dialog':undefined} aria-modal={mobile&&navOpen?true:undefined} aria-label={copy('Navigation principale','Main navigation','التنقل الرئيسي')} className={`sidebar enterprise-sidebar ${navOpen?'sidebar-open':''}`}>
      <div className="erp-workspace-label"><span className="erp-workspace-symbol"><Landmark size={18}/></span><div><strong>{copy('Espace financier','Finance workspace','المساحة المالية')}</strong><small>{copy('Pilotage des sociétés','Company management','إدارة الشركات')}</small></div><button className="icon-button sidebar-close" aria-label={t('close')} onClick={()=>setNavOpen(false)}><X size={20}/></button></div>
      <nav className="sidebar-navigation" aria-label={copy('Navigation principale','Main navigation','التنقل الرئيسي')}>
        <div className="nav-section-label">{copy('ESPACE DE TRAVAIL','WORKSPACE','مساحة العمل')}</div>
        <Link to={`/${locale}`} className={`nav-item ${!selectedId&&!isAudit?'active':''}`} title={t('portfolio')} aria-current={!selectedId&&!isAudit?'page':undefined}><LayoutGrid size={18}/><span>{t('portfolio')}</span><span className="nav-count">{visibleCompanies.length}</span></Link>
        <div className="nav-section-label company-section">{copy('MODULES DU DOSSIER','DOSSIER MODULES','وحدات الملف')}</div>
        <div className="module-nav">{navModules.map(item=>{const Icon=moduleIcons[item.icon]??ClipboardList;return <Link key={item.id} to={currentCompany?companyUrl(currentCompany.id,item.id):`/${locale}`} className={`nav-item ${selectedModule===item.id?'active':''}`} title={`${tr(locale,item.name)}${item.active?'':' · '+t('planned')}`} aria-current={selectedModule===item.id?'page':undefined}><Icon size={18}/><span>{tr(locale,item.name)}</span>{!item.active&&<span className="erp-planned-mark" aria-label={t('planned')}>·</span>}</Link>;})}</div>
      </nav>
      <div className="sidebar-bottom">{session.user.role!=='associate'&&<Link to={`/${locale}/o/${session.organization_id}/audit`} className={`nav-item ${isAudit?'active':''}`} title={t('audit')} aria-current={isAudit?'page':undefined}><ClipboardList size={18}/><span>{t('audit')}</span></Link>}<button className="nav-item erp-nav-settings" onClick={()=>{setNavOpen(false);setSettingsOpen(true);}} title={copy('Préférences d’affichage','Display preferences','تفضيلات العرض')}><Settings2 size={18}/><span>{copy('Préférences d’affichage','Display preferences','تفضيلات العرض')}</span></button><div className="sidebar-footnote"><LockKeyhole size={13}/><span>{API_MODE==='demo'?t('privateDemo'):t('live')}</span><span>v0.4</span></div></div>
    </aside>
    <div className="main-shell" inert={mobile&&navOpen}>
      <div className="workspace-context"><div className="workspace-breadcrumb"><Link to={`/${locale}`}>{copy('Accueil','Home','الرئيسية')}</Link><ChevronRight size={13}/>{selectedId&&currentCompany&&<><span className="breadcrumb-company">{currentCompany.name}</span><ChevronRight size={13}/></>}<strong>{viewTitle}</strong></div><div className="workspace-selection"><Building2 size={16}/><div className="select-chevron"><select aria-label={t('chooseCompany')} value={currentCompany?.id??''} onChange={e=>navigate(companyUrl(e.target.value,session.user.role==='associate'?'reporting':selectedModule??'dossier'))}><option value="" disabled>{t('chooseCompany')}</option>{visibleCompanies.map(c=><option key={c.id} value={c.id}>{c.name}{c.is_active?'':' · '+copy('Désactivée','Inactive','معطلة')}</option>)}</select><ChevronDown size={12}/></div></div></div>
      <div className="demo-banner"><div><ShieldCheck size={16}/><strong>{API_MODE==='demo'?t('privateDemo'):t('live')}</strong><span>{API_MODE==='demo'?t('demoNote'):t('liveNote')}</span></div>{API_MODE==='demo'&&<button disabled={busy} onClick={onReset}><RotateCcw size={14}/><span>{t('reset')}</span></button>}</div>
      <main id="main-content" className="main-content" tabIndex={-1}>{children}<footer className="main-footer"><span>Atlas Finance <span className="footer-dot">·</span> {API_MODE==='demo'?t('fictional'):copy('Socle de développement','Development foundation','نسخة تطوير')}</span>{API_MODE==='demo'&&<a className="download-project-link" href="/downloads/Atlas_Finance_Projet_v0_4.zip" download><Download size={14}/>{copy('Télécharger le projet (.zip)','Download project (.zip)','تنزيل المشروع (.zip)')}</a>}<span>{copy('Espace personnel configurable','Configurable personal workspace','مساحة شخصية قابلة للتخصيص')}</span></footer></main>
    </div>
    {launcherOpen&&<AppLauncher onClose={()=>setLauncherOpen(false)}/>}
    {settingsOpen&&<PreferencesPanel onClose={()=>setSettingsOpen(false)} theme={theme} onThemeChange={onThemeChange}/>}
  </div>;
}
