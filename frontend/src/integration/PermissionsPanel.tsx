import {useEffect,useRef,useState} from 'react';
import {Check,CircleAlert,LockKeyhole,RefreshCw,Save,ShieldCheck,Users} from 'lucide-react';
import {client,ApiError} from '../api';
import {useAtlas} from '../context';
import {ConfirmDialog,Modal} from '../crud/Modal';
import {roleName,tr} from '../i18n';
import type {Member} from '../types';
import type {ModuleAccess,ModuleAction,ModuleId,ModulePermission} from './types';
import {actionLabels,integrationError,roleActions} from './ui-helpers';

interface Props {companyId:string;companyName:string;initialModuleId:ModuleId;onClose:()=>void;onChanged:()=>void}
export default function PermissionsPanel({companyId,companyName,initialModuleId,onClose,onChanged}:Props){
  const {session,locale,copy,t,busy,perform}=useAtlas();
  const [members,setMembers]=useState<Member[]>([]),[modules,setModules]=useState<ModuleAccess[]>([]),[permissions,setPermissions]=useState<ModulePermission[]>([]);
  const [moduleId,setModuleId]=useState<ModuleId>(initialModuleId),[memberId,setMemberId]=useState(''),[selected,setSelected]=useState<ModuleAction[]>([]);
  const [loading,setLoading]=useState(true),[error,setError]=useState<string|null>(null),[conflict,setConflict]=useState(false),[disableTarget,setDisableTarget]=useState<ModuleAccess|null>(null);
  const [permissionEpoch,setPermissionEpoch]=useState(0),generation=useRef(0),alive=useRef(true);
  const selectedModule=modules.find(item=>item.module_id===moduleId),selectedMember=members.find(item=>item.user_id===memberId);
  const permitted=selectedMember?(selectedMember.role==='associate'&&moduleId!=='reporting'?[]:roleActions[selectedMember.role]):[];
  const missingRead=selected.some(action=>action!=='read'&&permitted.includes(action))&&!selected.includes('read');
  const moduleLabel=(item:ModuleAccess)=>locale==='ar'?item.label_ar:locale==='en'?item.label_en:item.label_fr;
  async function load(){
    const request=++generation.current;setLoading(true);setError(null);
    try{
      const [people,access,rights]=await Promise.all([client.integration.members(companyId),client.integration.modules(companyId),client.integration.permissions(companyId)]);
      if(!alive.current||request!==generation.current)return;
      setMembers(people);setModules(access);setPermissions(rights);setMemberId(previous=>people.some(p=>p.user_id===previous)?previous:people[0]?.user_id??'');setPermissionEpoch(value=>value+1);setConflict(false);
    }catch(e){if(alive.current&&request===generation.current)setError(integrationError(e,copy));}
    finally{if(alive.current&&request===generation.current)setLoading(false);}
  }
  useEffect(()=>{alive.current=true;if(session.user.role==='director')void load();else setLoading(false);return()=>{alive.current=false;++generation.current;};},[companyId,session.organization_id,session.user.id]);
  useEffect(()=>{setSelected(permissions.filter(p=>p.user_id===memberId&&p.module_id===moduleId&&p.active).map(p=>p.action));setConflict(false);},[memberId,moduleId,permissionEpoch]);
  async function toggleModule(target:ModuleAccess,enabled:boolean){
    setError(null);
    const ok=await perform(async()=>{
      try{await client.integration.setModule(target.module_id,{expected_revision:target.revision,enabled});const refreshed=await client.integration.modules(companyId);if(alive.current)setModules(refreshed);}catch(e){if(alive.current)setError(integrationError(e,copy));throw e;}
    },enabled?copy('Module activé pour l’organisation.','Module enabled for the organization.','تم تفعيل الوحدة للمؤسسة.'):copy('Module désactivé pour l’organisation.','Module disabled for the organization.','تم تعطيل الوحدة للمؤسسة.'));
    if(ok&&alive.current)onChanged();return ok;
  }
  async function save(){
    if(!selectedMember||busy||conflict||missingRead)return;setError(null);
    const expected_revisions=Object.fromEntries(permissions.filter(p=>p.user_id===memberId&&p.module_id===moduleId).map(p=>[p.id,p.revision]));
    const actions=selected.filter(action=>permitted.includes(action));
    const ok=await perform(async()=>{try{
      await client.integration.setPermissions(companyId,{user_id:memberId,module_id:moduleId,actions,expected_revisions});
      const rows=await client.integration.permissions(companyId);if(alive.current){setPermissions(rows);setPermissionEpoch(value=>value+1);}
    }catch(e){if(alive.current){setError(integrationError(e,copy));if(e instanceof ApiError&&e.status===409)setConflict(true);}throw e;}},copy('Droits du membre enregistrés.','Member permissions saved.','تم حفظ صلاحيات العضو.'));
    if(ok&&alive.current)onChanged();
  }
  if(session.user.role!=='director')return <Modal title={copy('Accès aux modules','Module access','الوصول إلى الوحدات')} onClose={onClose}><p>{copy('Cette gestion est réservée à la direction.','This administration is reserved for directors.','هذه الإدارة مخصصة للإدارة فقط.')}</p></Modal>;
  return <Modal title={copy('Accès aux modules','Module access','الوصول إلى الوحدات')} onClose={onClose} wide>
    <div className="integration-permissions">
      <p className="form-intro">{copy('Activez les modules pour l’organisation, puis attribuez des actions précises aux personnes déjà affectées à cette société.','Enable modules for the organization, then assign specific actions to people already assigned to this company.','فعّل الوحدات للمؤسسة ثم عيّن إجراءات محددة للأشخاص المكلّفين بهذه الشركة.')}</p>
      <div className="integration-permission-company"><Users size={18}/><strong>{companyName}</strong></div>
      {error&&<div className="integration-error" role="alert"><CircleAlert size={18}/><span>{error}</span></div>}
      {loading?<div className="integration-loading">{t('loading')}</div>:<>
        <label className="form-field"><span>{copy('Module à configurer','Module to configure','الوحدة المراد إعدادها')}</span><select value={moduleId} disabled={busy} onChange={event=>setModuleId(event.target.value as ModuleId)}>{modules.map(item=><option key={item.module_id} value={item.module_id}>{moduleLabel(item)}</option>)}</select></label>
        {selectedModule&&<section className="integration-permission-activation"><div><strong>{copy('Activation dans l’organisation','Organization activation','التفعيل في المؤسسة')}</strong><p>{copy('L’activation concerne toutes les sociétés. Les droits de chaque membre restent nécessaires.','Activation applies across companies. Each member still needs individual permissions.','ينطبق التفعيل على الشركات كلها وتبقى صلاحيات كل عضو ضرورية.')}</p></div><button className={`integration-toggle ${selectedModule.enabled?'is-on':''}`} type="button" role="switch" aria-checked={selectedModule.enabled} aria-label={copy('Activer le module dans l’organisation','Enable this module in the organization','تفعيل الوحدة في المؤسسة')} disabled={busy} onClick={()=>selectedModule.enabled?setDisableTarget(selectedModule):void toggleModule(selectedModule,true)}><span/></button></section>}
        <section className="integration-permission-member"><h3><ShieldCheck size={18}/>{copy('Droits sur cette société','Permissions for this company','الصلاحيات على هذه الشركة')}</h3>
          <label className="form-field"><span>{copy('Personne affectée','Assigned person','الشخص المكلّف')}</span><select value={memberId} disabled={busy||!members.length} onChange={event=>setMemberId(event.target.value)}><option value="" disabled>{copy('Choisir une personne','Choose a person','اختر شخصاً')}</option>{members.map(member=><option key={member.user_id} value={member.user_id}>{member.name} · {roleName(locale,member.role)}</option>)}</select></label>
          {!members.length?<p className="integration-permission-note">{copy('Aucune personne affectée n’est disponible. Les affectations se gèrent lors de la création de la société.','No assigned person is available. Assignments are managed when creating the company.','لا يوجد شخص مكلّف متاح. تُدار التعيينات عند إنشاء الشركة.')}</p>:selectedMember&&<><p className="integration-permission-note"><LockKeyhole size={15}/>{copy('Seules les actions compatibles avec son rôle peuvent être attribuées.','Only actions compatible with this person’s role can be assigned.','يمكن تعيين الإجراءات المتوافقة مع دور هذا الشخص فقط.')}</p><div className="integration-permission-actions">{(Object.keys(actionLabels) as ModuleAction[]).map(action=><label className={!permitted.includes(action)?'unavailable':''} key={action}><input type="checkbox" disabled={busy||!permitted.includes(action)} checked={selected.includes(action)&&permitted.includes(action)} onChange={event=>setSelected(previous=>event.target.checked?[...previous,action]:previous.filter(item=>item!==action))}/><span>{tr(locale,actionLabels[action])}</span>{selected.includes(action)&&permitted.includes(action)&&<Check size={15}/>}</label>)}</div>{selectedMember.role==='associate'&&moduleId!=='reporting'&&<p className="integration-permission-note">{copy('Le profil associé consulte le reporting publié uniquement.','The shareholder profile accesses published reporting only.','يطلع حساب الشريك على التقارير المنشورة فقط.')}</p>}</>}
        </section>
        {missingRead&&<p className="integration-permission-note" role="status">{copy('Ajoutez le droit « Consulter » avant d’attribuer les autres actions.','Add the Read permission before assigning other actions.','أضف صلاحية العرض قبل تعيين إجراءات أخرى.')}</p>}
        {conflict&&<div className="integration-reload-note"><p>{copy('Le rechargement remplace votre sélection par les droits actuellement enregistrés.','Reloading replaces your selection with the currently saved permissions.','يستبدل التحديث اختيارك بالصلاحيات المحفوظة حالياً.')}</p><button type="button" className="button secondary" disabled={busy} onClick={()=>void load()}><RefreshCw size={15}/>{copy('Recharger les droits','Reload permissions','إعادة تحميل الصلاحيات')}</button></div>}
        <div className="modal-actions"><button className="button secondary" disabled={busy} onClick={onClose}>{copy('Terminé','Done','تم')}</button><button className="button primary" disabled={busy||!selectedMember||!selectedModule||conflict||missingRead} onClick={()=>void save()}><Save size={16}/>{busy?t('saving'):copy('Enregistrer les droits','Save permissions','حفظ الصلاحيات')}</button></div>
      </>}
    </div>
    {disableTarget&&<ConfirmDialog title={copy('Désactiver ce module ?','Disable this module?','تعطيل هذه الوحدة؟')} description={copy('Cette action désactive le module pour l’organisation. Les données et les droits attribués sont conservés ; le module pourra être réactivé.','This disables the module for the organization. Data and assigned permissions are retained; the module can be enabled again.','سيُعطّل هذا الإجراء الوحدة للمؤسسة. تُحفظ البيانات والصلاحيات ويمكن إعادة تفعيل الوحدة.')} confirmLabel={copy('Désactiver','Disable','تعطيل')} onClose={()=>setDisableTarget(null)} onConfirm={()=>toggleModule(disableTarget,false)}/>} 
  </Modal>;
}
