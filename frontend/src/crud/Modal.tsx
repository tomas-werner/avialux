import {useEffect,useId,useRef,useState,type ReactNode} from 'react';
import {createPortal} from 'react-dom';
import {X,Trash2,RotateCcw,Maximize2,Minimize2,CircleAlert} from 'lucide-react';
import {useAtlas} from '../context';
import {usePreferences,type UIPreferences} from '../preferences';

export function Modal({title,children,onClose,wide=false,presentation}:{title:string;children:ReactNode;onClose:()=>void;wide?:boolean;presentation?:UIPreferences['formPresentation']}){
  const ref=useRef<HTMLDialogElement>(null),id=useId();const {t,copy,busy,feedback,dismissFeedback}=useAtlas();
  const {preferences}=usePreferences();const [expanded,setExpanded]=useState(false);
  const layout=presentation??preferences.formPresentation;
  const expandLabel=expanded?copy('Rétablir la fenêtre','Restore window size','استعادة حجم النافذة'):copy('Agrandir la fenêtre','Expand window','تكبير النافذة');
  useEffect(()=>{
    const dialog=ref.current,opener=document.activeElement;
    if(dialog&&!dialog.open)dialog.showModal();
    return()=>{dialog?.close();if(opener instanceof HTMLElement&&opener.isConnected)opener.focus({preventScroll:true});};
  },[]);
  return createPortal(<dialog ref={ref} className={`crud-modal ${wide?'crud-modal-wide':''} ${expanded?'is-fullscreen':`is-${layout}`}`} aria-labelledby={id} aria-modal="true" aria-busy={busy} onCancel={e=>{e.preventDefault();if(!busy)onClose();}}>
    <div className="crud-modal-header"><h2 id={id}>{title}</h2><div className="modal-window-actions"><button className="icon-button modal-expand-button" type="button" aria-label={expandLabel} title={expandLabel} aria-pressed={expanded} disabled={busy} onClick={()=>setExpanded(value=>!value)}>{expanded?<Minimize2 size={18}/>:<Maximize2 size={18}/>}</button><button className="icon-button" type="button" aria-label={t('close')} title={t('close')} disabled={busy} onClick={onClose}><X size={20}/></button></div></div>
    {feedback?.error&&<div className="modal-inline-error" role="alert"><CircleAlert size={19}/><span>{feedback.message}</span><button type="button" className="icon-button" aria-label={t('close')} onClick={dismissFeedback}><X size={16}/></button></div>}
    <div className="crud-modal-body">{children}</div>
  </dialog>,document.body);
}
export function ConfirmDialog({title,description,confirmLabel,requireReason=false,danger=false,onClose,onConfirm}:{title:string;description:string;confirmLabel:string;requireReason?:boolean;danger?:boolean;onClose:()=>void;onConfirm:(reason:string)=>Promise<boolean>}){
  const {copy,t,busy}=useAtlas();const [reason,setReason]=useState('');
  return <Modal title={title} onClose={onClose}><form onSubmit={e=>{e.preventDefault();void onConfirm(reason.trim()).then(ok=>{if(ok)onClose();});}}><div className={`confirmation-icon ${danger?'danger':''}`}>{danger?<Trash2 size={26}/>:<RotateCcw size={26}/>}</div><p className="form-intro">{description}</p>{requireReason&&<label className="form-field"><span>{copy('Motif de suppression','Deletion reason','سبب الحذف')} <span className="required-mark">*</span></span><textarea value={reason} onChange={e=>setReason(e.target.value)} required maxLength={2000} minLength={1} rows={3} autoFocus data-testid="delete-reason"/><small>{copy('Ce motif sera conservé dans le journal d’audit.','This reason will be retained in the audit trail.','سيُحفظ هذا السبب في سجل التدقيق.')}</small></label>}<div className="modal-actions"><button className="button secondary" type="button" disabled={busy} onClick={onClose}>{t('cancel')}</button><button className={`button ${danger?'danger':'primary'}`} type="submit" disabled={busy||(requireReason&&!reason.trim())} data-testid="confirm-action">{busy?t('saving'):confirmLabel}</button></div></form></Modal>;
}
