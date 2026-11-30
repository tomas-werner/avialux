import {createContext,useCallback,useContext,useEffect,useLayoutEffect,useMemo,useRef,useState,type ReactNode} from 'react';
import {loadPreferences,parseStoredPreferences,preferencesStorageKey,removeStoredPreferences,sanitizePreferences,savePreferences,type PreferencesStorage,type UIPreferences} from './preferences-model';
import {useLocation,useNavigate} from 'react-router-dom';
import {API_MODE,ApiError,client} from './api';
import {useAtlas} from './context';
import './ui/preferences.css';
export type {UIPreferences,PortfolioColumn} from './preferences-model';

type SyncStatus='local'|'loading'|'dirty'|'saving'|'saved'|'conflict'|'error';
interface PreferencesContextValue {preferences:UIPreferences;setPreferences:(patch:Partial<UIPreferences>)=>void;resetPreferences:()=>void;storageAvailable:boolean;syncStatus:SyncStatus;syncError:string;canSaveRemote:boolean;saveRemotePreferences:()=>Promise<void>;reloadRemotePreferences:()=>Promise<void>}
const PreferencesContext=createContext<PreferencesContextValue|null>(null);
function browserStorage():PreferencesStorage|null {try{return typeof window==='undefined'?null:window.localStorage;}catch{return null;}}

/** An internal key also protects callers that change scope without a React key. */
interface ProviderProps {scope:string;children:ReactNode;theme:'light'|'dark';onThemeChange:(theme:'light'|'dark')=>void}
export function PreferencesProvider(props:ProviderProps){
  return <ScopedPreferencesProvider key={props.scope} {...props}/>;
}
function ScopedPreferencesProvider({scope,children,theme,onThemeChange}:ProviderProps){
  const {locale,copy}=useAtlas();const navigate=useNavigate(),location=useLocation();
  const [initial]=useState(()=>loadPreferences(browserStorage(),scope));
  const [preferences,setState]=useState<UIPreferences>(initial.preferences);
  const [storageAvailable,setStorageAvailable]=useState(initial.storageAvailable);
  const latest=useRef(initial.preferences);
  const [remoteState,setRemoteState]=useState<'loading'|'ready'|'saving'|'conflict'|'error'>(API_MODE==='live'?'loading':'ready');
  const [syncError,setSyncError]=useState(''),[remoteKnown,setRemoteKnown]=useState(false),[baseline,setBaseline]=useState<string|null>(null);
  const remoteRevision=useRef<number|null>(null),requestSequence=useRef(0),mounted=useRef(true);
  const fingerprint=JSON.stringify({preferences,theme,locale});
  const current=useRef({fingerprint,preferences,theme,locale,location,onThemeChange});
  current.current={fingerprint,preferences,theme,locale,location,onThemeChange};
  const reloadRemotePreferences=useCallback(async()=>{
    if(API_MODE!=='live')return;
    const sequence=++requestSequence.current,starting=current.current.fingerprint;
    setRemoteState('loading');setSyncError('');
    try{
      const document=await client.integration.preferences();
      if(!mounted.current||sequence!==requestSequence.current)return;
      remoteRevision.current=document?.revision??null;setRemoteKnown(true);
      if(current.current.fingerprint!==starting){
        setRemoteState('conflict');setSyncError(copy('Vos choix ont changé pendant le chargement. Ils sont conservés ; rechargez le profil pour appliquer la version du serveur.','Your choices changed while loading. They were kept; reload to apply the server profile.','تغيرت اختياراتك أثناء التحميل. تم الاحتفاظ بها؛ أعد التحميل لتطبيق ملف الخادم.'));return;
      }
      if(document){
        const next=sanitizePreferences(document.preferences),nextTheme=document.theme==='system'?(window.matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light'):document.theme;
        latest.current=next;setState(next);setStorageAvailable(savePreferences(browserStorage(),scope,next));
        current.current.onThemeChange(nextTheme);
        if(document.locale!==current.current.locale){const path=current.current.location;navigate(path.pathname.replace(/^\/(fr|en|ar)(?=\/|$)/,`/${document.locale}`)+path.search+path.hash,{replace:true});}
        setBaseline(JSON.stringify({preferences:next,theme:nextTheme,locale:document.locale}));
      }else setBaseline(null);
      setRemoteState('ready');
    }catch(error){
      if(!mounted.current||sequence!==requestSequence.current)return;
      setRemoteState('error');setSyncError(error instanceof ApiError?error.message:copy('Le profil serveur est inaccessible. Vos choix locaux sont conservés.','The server profile is unavailable. Local choices were kept.','ملف الخادم غير متاح. تم الاحتفاظ بالاختيارات المحلية.'));
    }
  },[scope,navigate]);
  const saveRemotePreferences=useCallback(async()=>{
    if(API_MODE!=='live'||!remoteKnown||remoteState==='loading'||remoteState==='saving')return;
    const sequence=++requestSequence.current,snapshot=current.current;
    setRemoteState('saving');setSyncError('');
    try{
      const document=await client.integration.savePreferences({expected_revision:remoteRevision.current,preferences:snapshot.preferences,theme:snapshot.theme,locale:snapshot.locale});
      if(!mounted.current||sequence!==requestSequence.current)return;
      remoteRevision.current=document.revision;setBaseline(snapshot.fingerprint);setRemoteState('ready');
    }catch(error){
      if(!mounted.current||sequence!==requestSequence.current)return;
      setRemoteState(error instanceof ApiError&&error.status===409?'conflict':'error');
      setSyncError(error instanceof ApiError&&error.status===409?copy('Ce profil a été modifié dans une autre session. Vos choix sont conservés. Rechargez le profil du serveur avant de l’enregistrer.','This profile changed in another session. Your choices were kept. Reload the server profile before saving.','تم تعديل الملف في جلسة أخرى. تم الاحتفاظ باختياراتك. أعد تحميل ملف الخادم قبل الحفظ.'):copy('L’enregistrement n’a pas abouti. Vos choix restent appliqués dans ce navigateur.','Saving failed. Your choices still apply in this browser.','لم يكتمل الحفظ. تبقى اختياراتك مطبقة في هذا المتصفح.'));
    }
  },[remoteKnown,remoteState]);
  useEffect(()=>{mounted.current=true;void reloadRemotePreferences();return()=>{mounted.current=false;++requestSequence.current;};},[scope]);
  const setPreferences=useCallback((patch:Partial<UIPreferences>)=>{
    const next=sanitizePreferences(patch,latest.current);latest.current=next;setState(next);
    setStorageAvailable(savePreferences(browserStorage(),scope,next));
  },[scope]);
  const resetPreferences=useCallback(()=>{
    const next=parseStoredPreferences(null);latest.current=next;setState(next);
    setStorageAvailable(removeStoredPreferences(browserStorage(),scope));
  },[scope]);
  useLayoutEffect(()=>{
    const html=document.documentElement,previousDensity=html.dataset.density,previousAccent=html.dataset.accent;
    html.dataset.density=preferences.density;html.dataset.accent=preferences.accent;
    return()=>{if(previousDensity===undefined)delete html.dataset.density;else html.dataset.density=previousDensity;if(previousAccent===undefined)delete html.dataset.accent;else html.dataset.accent=previousAccent;};
  },[preferences.density,preferences.accent]);
  useEffect(()=>{
    let key:string;try{key=preferencesStorageKey(scope);}catch{return;}
    const handleStorage=(event:StorageEvent)=>{
      if(event.storageArea!==browserStorage()||(event.key!==key&&event.key!==null))return;
      const next=parseStoredPreferences(event.key===null?null:event.newValue);latest.current=next;setState(next);setStorageAvailable(true);
    };
    window.addEventListener('storage',handleStorage);return()=>window.removeEventListener('storage',handleStorage);
  },[scope]);
  const syncStatus:SyncStatus=API_MODE!=='live'?'local':remoteState==='ready'?(baseline===fingerprint?'saved':'dirty'):remoteState;
  const canSaveRemote=API_MODE==='live'&&remoteKnown&&!['loading','saving','conflict'].includes(syncStatus)&&baseline!==fingerprint;
  const value=useMemo(()=>({preferences,setPreferences,resetPreferences,storageAvailable,syncStatus,syncError,canSaveRemote,saveRemotePreferences,reloadRemotePreferences}),[preferences,setPreferences,resetPreferences,storageAvailable,syncStatus,syncError,canSaveRemote,saveRemotePreferences,reloadRemotePreferences]);
  return <PreferencesContext.Provider value={value}>{children}</PreferencesContext.Provider>;
}
export function usePreferences():PreferencesContextValue {
  const value=useContext(PreferencesContext);if(!value)throw new Error('PreferencesProvider is required');return value;
}
