import {ApiError} from '../api';
import {money,tr,type Translated} from '../i18n';
import type {Locale,Persona} from '../types';
import type {JsonValue,ModuleAction,ResourceName,WorkspaceRecord} from './types';
import {resourceDefinition} from './resource-definitions';

export type Copy=(fr:string,en:string,ar:string)=>string;
export const roleActions:Record<Persona,ModuleAction[]>={
  analyst:['read','write','submit','export'],
  reviewer:['read','review','export'],
  director:['read','write','submit','approve','publish','export'],
  associate:['read','export'],
};
export const actionLabels:Record<ModuleAction,Translated>={read:['Consulter','Read','عرض'],write:['Renseigner','Write','إدخال'],submit:['Soumettre','Submit','إرسال'],review:['Revoir','Review','مراجعة'],approve:['Approuver','Approve','اعتماد'],publish:['Publier','Publish','نشر'],export:['Exporter','Export','تصدير']};
export function textValue(value:JsonValue|undefined):string {
  if(value===null||value===undefined)return '';
  return typeof value==='object'?JSON.stringify(value):String(value);
}
export function integrationError(error:unknown,copy:Copy):string {
  if(error instanceof ApiError){
    if(error.status===409)return copy('Le dossier a changé ou cette opération n’est plus possible dans son état actuel. Vos saisies sont conservées. Actualisez le contexte avant de recommencer.','The dossier changed or this operation is no longer available in its current state. Your entries are preserved. Refresh the context before retrying.','تغيّر الملف أو لم يعد هذا الإجراء متاحاً في حالته الحالية. تم الاحتفاظ بإدخالاتك. حدّث السياق قبل إعادة المحاولة.');
    if(error.status===403)return copy('Cette action ne fait pas partie de vos droits sur ce dossier.','This action is outside your permissions for this dossier.','هذا الإجراء خارج صلاحياتك على هذا الملف.');
    if(error.status===404)return copy('Cette ressource n’est pas disponible dans votre périmètre.','This resource is not available within your scope.','هذا المورد غير متاح ضمن نطاق صلاحياتك.');
    if(error.status===422)return copy('Vérifiez les champs, les montants et les références sélectionnées. L’enregistrement a été refusé et vos saisies sont conservées.','Check the fields, amounts and selected references. Saving was refused and your entries are preserved.','تحقق من الحقول والمبالغ والمراجع المحددة. رُفض الحفظ مع الاحتفاظ بإدخالاتك.');
  }
  return copy('Le dossier n’a pas pu être chargé ou enregistré. Réessayez lorsque la connexion est disponible.','The dossier could not be loaded or saved. Try again when the connection is available.','تعذر تحميل الملف أو حفظه. أعد المحاولة عند توفر الاتصال.');
}
export function recordTitle(resource:ResourceName,record:WorkspaceRecord):string {
  for(const key of ['title','label','metric_code','check_code','account_code','risk_code','obligation_code','option_code','code','value_code','section_code']){
    const value=textValue(record[key]);if(value)return value;
  }
  return record.id.slice(0,8);
}
export function isComputedRecord(resource:ResourceName,record:WorkspaceRecord):boolean {
  return resource==='metrics'&&record.origin==='calculated'||resource==='checks'&&/^(atlas-demo\/|atlas-normalized-balance)/.test(textValue(record.rule_version));
}
function shiftPercent(value:string):string {
  const match=/^(-?)(\d+)(?:\.(\d+))?$/.exec(value);if(!match)return value;
  const fraction=match[3]??'',digits=match[2]+fraction.padEnd(2,'0'),point=match[2].length+2;
  return `${match[1]}${digits.slice(0,point).replace(/^0+(?=\d)/,'')}${digits.length>point?'.'+digits.slice(point):''}`;
}
export function numericValue(locale:Locale,record:WorkspaceRecord,valueKey='value'):string {
  const value=textValue(record[valueKey]);if(!value)return '—';
  const unit=textValue(record.unit);
  if(unit==='percent')return `${money(locale,shiftPercent(value))} %`;
  const formatted=money(locale,value);
  const suffix=unit==='amount'?textValue(record.currency):unit==='days'?tr(locale,['jours','days','أيام']):'';
  return suffix?`${formatted} ${suffix}`:formatted;
}
export function fieldValueLabel(resource:ResourceName,key:string,value:JsonValue|undefined,locale:Locale):string {
  const field=resourceDefinition(resource).fields.find(item=>item.name===key);
  const option=field?.options?.find(item=>item.value===textValue(value));
  if(option)return tr(locale,option.label);
  if(field?.type==='decimal')return value===null||value===undefined||value===''?'—':money(locale,textValue(value));
  if(field?.type==='checkbox')return tr(locale,value?['Oui','Yes','نعم']:['Non','No','لا']);
  return textValue(value)||'—';
}
