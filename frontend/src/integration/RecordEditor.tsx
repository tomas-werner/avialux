import {useEffect,useId,useRef,useState,type FormEvent} from 'react';
import {CircleAlert,Save} from 'lucide-react';
import {client,ApiError} from '../api';
import {useAtlas} from '../context';
import {Modal} from '../crud/Modal';
import {tr} from '../i18n';
import {recordDefaults,resourceDefinition,type FieldDefinition} from './resource-definitions';
import type {FiscalPeriod,JsonValue,ModuleId,RecordData,ResourceName,VersionDetail,WorkspaceRecord} from './types';
import {integrationError,textValue} from './ui-helpers';

interface RecordEditorProps {companyId:string;period:FiscalPeriod;moduleId:ModuleId;detail:VersionDetail;resource:ResourceName;record?:WorkspaceRecord;onClose:()=>void;onChanged:(detail:VersionDetail)=>void}
type FormValues=Record<string,string|boolean>;
function initialValues(resource:ResourceName,period:FiscalPeriod,record?:WorkspaceRecord):FormValues {
  const defaults=recordDefaults(resource,period.end_date,period.currency),values:FormValues={};
  for(const field of resourceDefinition(resource).fields){
    const value=record?.[field.name]??defaults[field.name];
    values[field.name]=field.type==='checkbox'?value===true:field.type==='json'?JSON.stringify(value??{},null,2):textValue(value);
  }
  return values;
}
function maximumLength(name:string,type:FieldDefinition['type']){
  if(name==='currency')return 3;if(name==='jurisdiction')return 2;if(name==='account_code')return 30;
  if(['code','risk_code'].includes(name))return 60;if(name.endsWith('_code'))return 80;
  return type==='textarea'||type==='json'?12000:1000;
}
export default function RecordEditor({companyId,period,moduleId,detail,resource,record,onClose,onChanged}:RecordEditorProps){
  const {locale,copy,t,busy,perform}=useAtlas();const definition=resourceDefinition(resource),id=useId();
  const [values,setValues]=useState<FormValues>(()=>initialValues(resource,period,record));
  const [baseline]=useState(()=>({version:detail.version.revision,record:record?.revision}));
  const [error,setError]=useState<string|null>(null),[conflict,setConflict]=useState(false),[fieldErrors,setFieldErrors]=useState<Record<string,string>>({});
  const alive=useRef(true);useEffect(()=>{alive.current=true;return()=>{alive.current=false;};},[]);
  const stale=conflict||detail.version.revision!==baseline.version;
  const available=resource!=='metrics'||values.value_status==='available';
  const monetary=values.unit==='amount';
  function setValue(name:string,value:string|boolean){setValues(previous=>({...previous,[name]:value}));setFieldErrors(previous=>{const next={...previous};delete next[name];return next;});}
  function collect():RecordData|null {
    const result:RecordData={},errors:Record<string,string>={};
    for(const field of definition.fields){
      let raw=values[field.name]??'';
      if((resource==='metrics'||resource==='scenario_values')&&field.name==='currency'&&!monetary){result.currency=null;continue;}
      if(resource==='metrics'&&field.name==='value'&&!available){result.value=null;continue;}
      const required=field.required||(field.name==='currency'&&((['metrics','scenario_values'].includes(resource)&&monetary)||['risks','obligations','funding'].includes(resource)))||(resource==='metrics'&&field.name==='value'&&available)||(resource==='metrics'&&field.name==='missing_reason'&&!available)||(resource==='checks'&&field.name==='waiver_reason'&&values.status==='waived');
      if(field.type==='checkbox'){result[field.name]=raw===true;continue;}
      raw=String(raw).trim();
      if(required&&!raw){errors[field.name]=copy('Ce champ est obligatoire.','This field is required.','هذا الحقل مطلوب.');continue;}
      if(field.type==='decimal'){
        if(!raw){result[field.name]=null;continue;}
        const normalized=raw.replace(',','.');const scale=field.name==='probability'?6:['debit','credit','impact_amount','tax_base','amount_due','amount','fees'].includes(field.name)?2:8;
        const valid=new RegExp(`^-?\\d{1,${scale===2?22:20}}(?:\\.\\d{1,${scale}})?$`).test(normalized);
        if(!valid){errors[field.name]=copy(`Saisissez un nombre décimal, sans séparateur de milliers, avec au plus ${scale} décimales.`,`Enter a decimal number without thousands separators, with at most ${scale} decimal places.`,`أدخل عدداً عشرياً دون فواصل آلاف وبحد أقصى ${scale} منازل عشرية.`);continue;}
        if(['probability','tax_rate','annual_rate'].includes(field.name)&&(Number(normalized)<0||Number(normalized)>1)){errors[field.name]=copy('La valeur doit être comprise entre 0 et 1.','The value must be between 0 and 1.','يجب أن تكون القيمة بين 0 و1.');continue;}
        if(['debit','credit','impact_amount','amount','fees'].includes(field.name)&&Number(normalized)<0){errors[field.name]=copy('Le montant doit être positif ou nul.','The amount must be zero or positive.','يجب أن يكون المبلغ صفراً أو موجباً.');continue;}
        result[field.name]=normalized;
      }else if(field.type==='integer'){
        if(!raw){result[field.name]=null;continue;}
        const number=Number(raw),score=field.name.endsWith('_score');
        if(!/^\d+$/.test(raw)||!Number.isSafeInteger(number)||number<1||number>(score?25:2147483647)){errors[field.name]=score?copy('Choisissez un entier de 1 à 25.','Choose an integer from 1 to 25.','اختر عدداً صحيحاً من 1 إلى 25.'):copy('Saisissez un entier strictement positif.','Enter a positive integer.','أدخل عدداً صحيحاً موجباً.');continue;}
        result[field.name]=number;
      }else if(field.type==='json'){
        try{const parsed:JsonValue=JSON.parse(raw||'{}');if(!parsed||Array.isArray(parsed)||typeof parsed!=='object')throw new Error();result[field.name]=parsed;}catch{errors[field.name]=copy('Le contenu doit être un objet JSON valide.','Content must be a valid JSON object.','يجب أن يكون المحتوى كائن JSON صالحاً.');}
      }else if(field.type==='date'){result[field.name]=raw||null;
      }else if(field.name==='currency'||field.name==='jurisdiction'){
        const normalized=raw.toUpperCase(),size=field.name==='currency'?3:2;
        if(normalized&&!new RegExp(`^[A-Z]{${size}}$`).test(normalized))errors[field.name]=copy(`Utilisez ${size} lettres.`,`Use ${size} letters.`,`استخدم ${size} أحرف.`);
        result[field.name]=normalized||null;
      }else{result[field.name]=raw;}
    }
    if(resource==='sections')result.payload=record?.payload??{};
    if(resource==='metrics'&&available)result.missing_reason=null;
    if(resource==='checks'&&values.status!=='waived')result.waiver_reason=null;
    if(resource==='obligations'&&values.effective_to&&String(values.effective_to)<String(values.effective_from))errors.effective_to=copy('La date de fin doit suivre la date de début.','The end date must follow the start date.','يجب أن يأتي تاريخ النهاية بعد تاريخ البداية.');
    setFieldErrors(errors);return Object.keys(errors).length?null:result;
  }
  async function submit(event:FormEvent){
    event.preventDefault();if(busy||stale||!detail.can_edit)return;const data=collect();if(!data)return;
    setError(null);let updated:VersionDetail|undefined;
    const ok=await perform(async()=>{try{updated=record?await client.integration.updateRecord(companyId,period.id,moduleId,detail.version.id,resource,record.id,{expected_revision:baseline.version,expected_record_revision:baseline.record!,data}):await client.integration.createRecord(companyId,period.id,moduleId,detail.version.id,resource,{expected_revision:baseline.version,data});}catch(e){if(alive.current){setError(integrationError(e,copy));if(e instanceof ApiError&&e.status===409)setConflict(true);}throw e;}},copy('Élément enregistré.','Record saved.','تم حفظ العنصر.'));
    if(ok&&updated&&alive.current){onChanged(updated);onClose();}
  }
  return <Modal title={`${record?copy('Modifier','Edit','تعديل'):copy('Ajouter','Add','إضافة')} · ${tr(locale,definition.label)}`} onClose={onClose} wide>
    <form className="integration-record-form" onSubmit={event=>void submit(event)}>
      <p className="form-intro">{tr(locale,definition.description)}</p>
      {(error||stale)&&<div className="integration-error" role="alert"><CircleAlert size={19}/><span>{error??copy('Cette version a changé pendant la saisie. Les valeurs ci-dessous sont conservées. Fermez ce formulaire et actualisez le dossier avant de reprendre.','This version changed while you were editing. Your values below are preserved. Close this form and refresh the dossier before continuing.','تغيّرت النسخة أثناء الإدخال. تم الاحتفاظ بالقيم أدناه. أغلق النموذج وحدّث الملف قبل المتابعة.')}</span></div>}
      <div className="form-grid integration-form-grid">{definition.fields.map(field=>{
        const hidden=(field.name==='currency'&&['metrics','scenario_values'].includes(resource)&&!monetary)||(resource==='metrics'&&field.name==='value'&&!available)||(resource==='metrics'&&field.name==='missing_reason'&&available)||(resource==='checks'&&field.name==='waiver_reason'&&values.status!=='waived');
        if(hidden)return null;
        const options=field.name==='scenario_id'?detail.records.scenarios.filter(s=>s.is_active).map(s=>({value:s.id,label:[textValue(s.label)||textValue(s.code),textValue(s.label)||textValue(s.code),textValue(s.label)||textValue(s.code)] as const})):field.options??[];
        const required=field.required||(field.name==='currency')||(resource==='metrics'&&field.name==='value'&&available)||(resource==='metrics'&&field.name==='missing_reason'&&!available)||(field.name==='waiver_reason'&&values.status==='waived');
        const inputId=`${id}-${field.name}`,message=fieldErrors[field.name];
        return <label className={`form-field ${field.type==='textarea'||field.type==='json'?'full-width':''}`} key={field.name} htmlFor={inputId}><span>{tr(locale,field.label)}{required&&<span className="required-mark"> *</span>}</span>{field.type==='textarea'||field.type==='json'?<textarea id={inputId} value={String(values[field.name]??'')} onChange={event=>setValue(field.name,event.target.value)} rows={field.name==='narrative'?6:3} maxLength={maximumLength(field.name,field.type)} required={required} disabled={busy} aria-invalid={!!message} aria-describedby={message?`${inputId}-error`:undefined}/>:field.type==='select'?<select id={inputId} value={String(values[field.name]??'')} onChange={event=>setValue(field.name,event.target.value)} required={required} disabled={busy} aria-invalid={!!message}><option value="">{copy('Choisir…','Choose…','اختر…')}</option>{options.map(option=><option key={option.value} value={option.value}>{tr(locale,option.label)}</option>)}</select>:field.type==='checkbox'?<input id={inputId} type="checkbox" checked={values[field.name]===true} onChange={event=>setValue(field.name,event.target.checked)} disabled={busy}/>:<input id={inputId} type={field.type==='date'?'date':'text'} inputMode={field.type==='decimal'?'decimal':field.type==='integer'?'numeric':undefined} dir={['decimal','integer','date'].includes(field.type)?'ltr':undefined} value={String(values[field.name]??'')} onChange={event=>setValue(field.name,event.target.value)} maxLength={maximumLength(field.name,field.type)} required={required} disabled={busy} aria-invalid={!!message} aria-describedby={message?`${inputId}-error`:undefined}/>} {message&&<small id={`${inputId}-error`} className="field-error">{message}</small>}{field.name==='scenario_id'&&!options.length&&<small>{copy('Créez d’abord un scénario actif.','Create an active scenario first.','أنشئ سيناريو نشطاً أولاً.')}</small>}</label>;
      })}</div>
      <div className="modal-actions"><span className="muted">{copy('Révision chargée','Loaded revision','المراجعة المحملة')} {baseline.version}</span><button className="button secondary" type="button" disabled={busy} onClick={onClose}>{t('cancel')}</button><button className="button primary" type="submit" disabled={busy||stale||!detail.can_edit||(resource==='scenario_values'&&!detail.records.scenarios.some(s=>s.is_active))}><Save size={16}/>{busy?t('saving'):copy('Enregistrer','Save','حفظ')}</button></div>
    </form>
  </Modal>;
}
