import { useEffect, useRef, useState } from 'react';
import { BrowserRouter, Navigate, Route, Routes, useLocation, useNavigate, useParams } from 'react-router-dom';
import { LoaderCircle, CheckCircle2, CircleAlert, X } from 'lucide-react';
import { API_MODE, ApiError, client, LOCAL_DEVELOPMENT } from './api';
import { AtlasContext } from './context';
import { PreferencesProvider } from './preferences';
import WorkspaceLayout from './ui/WorkspaceLayout';
import type { Analysis, Company, Locale, Persona, Session } from './types';
import { t, tr } from './i18n';
import { Portfolio, CompanyWorkspace, AuditPage } from './pages';

function initialPreference(key:string,fallback:string){try{return localStorage.getItem(key)??fallback;}catch{return fallback;}}
function storePreference(key:string,value:string){try{localStorage.setItem(key,value);}catch{}}
function errorText(locale:Locale,error:unknown){
  const key=error instanceof ApiError?error.code:'';
  const messages:Record<string,readonly[string,string,string]>={
    revision_conflict:['Ce dossier a changé. Actualisez-le avant de réessayer.','This dossier has changed. Refresh before retrying.','تم تعديل الملف. حدّث الصفحة قبل المحاولة.'],
    transition_forbidden:['Cette action n’est pas autorisée pour ce profil ou cet état.','This action is not allowed for this profile or status.','هذا الإجراء غير مسموح لهذا المستخدم أو لهذه الحالة.'],
    independent_review:['La revue doit être effectuée par une autre personne.','Review must be performed by a different person.','يجب أن يقوم شخص آخر بالمراجعة.'],
    blocking_checks:['Corrigez les contrôles bloquants avant de soumettre.','Resolve blocking checks before submitting.','صحح الضوابط المانعة قبل الإرسال.'],
    comment_required:['Veuillez renseigner le motif de correction.','Please provide a reason for the correction.','يرجى إدخال سبب التصحيح.'],
    immutable:['Cette version est verrouillée. L’import est réservé au brouillon.','This version is locked. Import is available only in draft.','هذه النسخة مقفلة. الاستيراد متاح للمسودة فقط.'],
    analyst_only:['L’import est réservé au profil analyste.','Import is reserved for the analyst profile.','الاستيراد مخصص للمحلل.'],
    published_only:['Seules les versions publiées sont accessibles à ce profil.','Only published versions are available to this profile.','النسخ المنشورة فقط متاحة لهذا الحساب.'],
    company_inactive:['Cette société est désactivée. La direction doit la réactiver pour autoriser les écritures.','This company is inactive. A director must reactivate it before edits.','هذه الشركة معطلة. يجب أن تعيد الإدارة تفعيلها قبل التعديل.'],
    director_only:['Cette opération est réservée à la direction.','This operation is reserved for directors.','هذا الإجراء مخصص للإدارة.'],
    item_forbidden:['Ce profil ne peut pas modifier les éléments internes.','This profile cannot edit internal items.','لا يمكن لهذا الحساب تعديل العناصر الداخلية.'],
    items_locked:['Les éléments sont verrouillés après soumission.','Items are locked after submission.','تُقفل العناصر بعد الإرسال.'],
    company_identity_locked:['L’identité est verrouillée après soumission de l’analyse.','Company identity is locked after analysis submission.','تُقفل هوية الشركة بعد إرسال التحليل.'],
    reason_required:['Un motif est obligatoire.','A reason is required.','السبب إلزامي.'],
    invalid_company:['Vérifiez le code, le nom et l’exercice de la société.','Check the company code, name and fiscal year.','تحقق من رمز الشركة واسمها والسنة المالية.'],
    duplicate_company:['Ce code existe déjà dans cette organisation, y compris dans la corbeille.','This code already exists in this organization, including trash.','هذا الرمز موجود في المؤسسة، بما في ذلك سلة المحذوفات.'],
    invalid_item:['Vérifiez le titre et la description de l’élément.','Check the item title and description.','تحقق من عنوان العنصر ووصفه.'],
    invalid_rows:['La structure des lignes est invalide. Le lot précédent est conservé.','The row structure is invalid. The previous batch was preserved.','بنية السطور غير صالحة. تم الاحتفاظ بالدفعة السابقة.'],
    invalid_members:['Un membre choisi n’appartient pas à cette organisation.','A selected member does not belong to this organization.','عضو محدد لا ينتمي لهذه المؤسسة.'],
    forbidden:['Vous n’avez pas accès à cette ressource.','You do not have access to this resource.','ليس لديك صلاحية الوصول إلى هذا المورد.'],
  };
  if(messages[key])return tr(locale,messages[key]);
  if(error instanceof ApiError&&error.message&&error.message!==key)return error.message;
  return tr(locale,['La connexion n’a pas abouti. Vérifiez le backend puis réessayez.','The connection failed. Check the backend and try again.','تعذر الاتصال. تحقّق من الخادم ثم أعد المحاولة.']);
}

function Shell(){
  const {locale:rawLocale}=useParams();const locale:Locale=rawLocale==='ar'?'ar':rawLocale==='en'?'en':'fr';
  const navigate=useNavigate(),location=useLocation();
  const [session,setSession]=useState<Session|null>(null),sessionRef=useRef<Session|null>(null);
  const [companies,setCompanies]=useState<Company[]>([]),[analyses,setAnalyses]=useState<Record<string,Analysis|null>>({}),[analysisErrors,setAnalysisErrors]=useState<Record<string,string>>({});
  const [loading,setLoading]=useState(true),[busy,setBusy]=useState(false),[authError,setAuthError]=useState<string|null>(null);
  const [theme,setTheme]=useState<'light'|'dark'>(()=>initialPreference('atlas-theme','light')==='dark'?'dark':'light');
  const [toast,setToast]=useState<{message:string;error?:boolean}|null>(null);
  const sequence=useRef(0);
  const copy=(fr:string,en:string,ar:string)=>tr(locale,[fr,en,ar]);
  const companyUrl=(id:string,module='dossier')=>{
    const base=`/${locale}/o/${session?.organization_id??''}/societes/${id}/${module}`;
    const current=location.pathname.match(/\/societes\/([^/]+)\/([^/]+)/);
    if(!current||current[1]!==id)return base;
    const previous=new URLSearchParams(location.search),query=new URLSearchParams();
    if(previous.get('legacy')==='1')query.set('legacy','1');
    else{
      if(previous.has('period_id'))query.set('period_id',previous.get('period_id')??'');
      if(current[2]===module&&previous.has('version_id'))query.set('version_id',previous.get('version_id')??'');
    }
    const suffix=query.toString();return `${base}${suffix?'?'+suffix:''}`;
  };
  async function loadData(s:Session,foreground=true){
    const seq=++sequence.current;if(foreground)setLoading(true);
    try{
      const cs=await client.companies(s.user.role==='director');
      const results=await Promise.all(cs.map(async company=>{if(company.deleted_at)return {id:company.id,analysis:null,error:'deleted'};try{return {id:company.id,analysis:await client.analysis(company.id),error:null};}catch(error){return {id:company.id,analysis:null,error:error instanceof ApiError&&error.status===403?'restricted':'unavailable'};}}));
      if(seq!==sequence.current)return;
      setCompanies(cs);setAnalyses(Object.fromEntries(results.map(r=>[r.id,r.analysis])));setAnalysisErrors(Object.fromEntries(results.filter(r=>r.error).map(r=>[r.id,r.error as string])));setSession(s);sessionRef.current=s;setAuthError(null);
    }catch(error){if(seq===sequence.current)setAuthError(errorText(locale,error));}
    finally{if(seq===sequence.current)setLoading(false);}
  }
  async function bootstrap(){setLoading(true);try{const s=await client.session();await loadData(s);}catch(error){setAuthError(errorText(locale,error));setLoading(false);}}
  async function refresh(){if(sessionRef.current)await loadData(sessionRef.current,false);}
  async function switchPersona(persona:Persona){setBusy(true);++sequence.current;setAnalyses({});setAnalysisErrors({});try{const s=await client.persona(persona);await loadData(s);navigate(`/${locale}`);}catch(error){setAuthError(errorText(locale,error));}finally{setBusy(false);}}
  async function perform(operation:()=>Promise<unknown>,success?:string){setToast(null);setBusy(true);try{await operation();await refresh();if(success)setToast({message:success});return true;}catch(error){setToast({message:errorText(locale,error),error:true});if(error instanceof ApiError&&error.status===409)await refresh();return false;}finally{setBusy(false);}}
  useEffect(()=>{void bootstrap();return()=>{++sequence.current;};},[]);
  useEffect(()=>{document.documentElement.lang=locale;document.documentElement.dir=locale==='ar'?'rtl':'ltr';storePreference('atlas-locale',locale);},[locale]);
  useEffect(()=>{document.documentElement.dataset.theme=theme;storePreference('atlas-theme',theme);},[theme]);
  useEffect(()=>{if(!toast||toast.error)return;const timer=window.setTimeout(()=>setToast(null),5500);return()=>window.clearTimeout(timer);},[toast]);
  if(!['fr','en','ar'].includes(rawLocale??''))return <Navigate to="/fr" replace/>;
  if(!session){return <div className="bootstrap"><div className="bootstrap-card"><div className="brand-mark large">A</div><span className="eyebrow">ATLAS FINANCE</span><h1>{loading?copy('Préparation de votre espace','Preparing your workspace','جارٍ تجهيز مساحة العمل'):copy('Connecter le backend local','Connect the local backend','الاتصال بالخادم المحلي')}</h1>{loading?<LoaderCircle className="spin" size={28}/>:<><p>{authError}</p><p className="muted">{copy('La démonstration utilise des exemples fictifs. Le mode API nécessite le backend de développement.','The demonstration uses fictional examples. API mode requires the development backend.','يستخدم العرض أمثلة افتراضية. يتطلب وضع API خادم التطوير.')}</p>{API_MODE==='live'&&LOCAL_DEVELOPMENT&&<button className="button primary" disabled={busy} onClick={()=>void switchPersona('analyst')}>{copy('Ouvrir une session locale analyste','Open local analyst session','فتح جلسة محلل محلية')}</button>}<button className="button secondary" onClick={()=>void bootstrap()}>{t(locale,'retry')}</button></>}</div></div>;}
  const showPersona=API_MODE==='demo'||LOCAL_DEVELOPMENT;
  const resetDemo=()=>{if(window.confirm(t(locale,'resetConfirm')))void perform(async()=>{await client.reset?.();const next=await client.session();sessionRef.current=next;setSession(next);navigate(`/${locale}`);},copy('Démonstration réinitialisée.','Demo reset.','تمت إعادة ضبط العرض.'));};
  return <AtlasContext.Provider value={{locale,session,companies,analyses,analysisErrors,loading,busy,t:key=>t(locale,key),copy,companyUrl,perform,refresh,notify:message=>setToast({message}),feedback:toast,dismissFeedback:()=>setToast(null)}}>
    <PreferencesProvider key={`${session.organization_id}:${session.user.id}`} scope={`${session.organization_id}:${session.user.id}`} theme={theme} onThemeChange={setTheme}>
      <WorkspaceLayout theme={theme} onThemeChange={setTheme} showPersona={showPersona} onPersonaChange={persona=>void switchPersona(persona)} onReset={resetDemo}>
        {authError&&<div className="notice notice-warning" role="alert">{authError}<button className="text-button" onClick={()=>void refresh()}>{t(locale,'retry')}</button></div>}
        <Routes><Route index element={<Portfolio/>}/><Route path="o/:org/societes/:companyId/:module" element={<CompanyWorkspace/>}/><Route path="o/:org/audit" element={<AuditPage/>}/><Route path="*" element={<Navigate to={`/${locale}`} replace/>}/></Routes>
      </WorkspaceLayout>
      {toast&&<div className={`toast ${toast.error?'toast-error':''}`} role={toast.error?'alert':'status'}>{toast.error?<CircleAlert size={20}/>:<CheckCircle2 size={20}/>}<span>{toast.message}</span><button aria-label={t(locale,'close')} onClick={()=>setToast(null)}><X size={16}/></button></div>}
    </PreferencesProvider>
  </AtlasContext.Provider>;
}

export default function App(){const preferred=initialPreference('atlas-locale','fr');return <BrowserRouter><Routes><Route path="/" element={<Navigate to={`/${['fr','en','ar'].includes(preferred)?preferred:'fr'}`} replace/>}/><Route path="/:locale/*" element={<Shell/>}/></Routes></BrowserRouter>;}
