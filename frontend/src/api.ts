import type { Analysis, AuditEvent, Company, FinanceClient, Session, Member, DossierItem } from './types';
import { createDemoClient } from './api-demo';
import { ApiError } from './api-errors';
import {createLiveIntegrationClient} from './integration/client';
export { createDemoClient } from './api-demo';
export { ApiError } from './api-errors';

export const API_MODE = import.meta.env.VITE_API_MODE === 'live' ? 'live' : 'demo';
export const LOCAL_DEVELOPMENT = ['localhost','127.0.0.1','::1','[::1]'].includes(window.location.hostname);
export function createLiveClient():FinanceClient {
  let current:Session|null=null;
  async function request<T>(path:string,options:RequestInit={}):Promise<T> {
    const headers=new Headers(options.headers);
    if(options.body&&!(options.body instanceof FormData))headers.set('Content-Type','application/json');
    if(options.method&&options.method!=='GET'&&current)headers.set('X-CSRF-Token',current.csrf_token);
    const response=await fetch(`/api/v1${path}`,{...options,credentials:'same-origin',headers});
    if(!response.ok){let message='';let code='api_error';try{const body=await response.json();const d=body.detail??body;message=typeof d==='string'?d:d.message??d.detail??JSON.stringify(d);code=typeof d==='object'?(d.code??code):code;}catch{}throw new ApiError(response.status,code,message||response.statusText);}
    if(response.status===204)return undefined as T;
    return response.json() as Promise<T>;
  }
  const orgPath=()=>{if(!current)throw new ApiError(401,'sign_in');return `/organizations/${current.organization_id}`;};
  const companyPath=(id:string)=>`${orgPath()}/companies/${encodeURIComponent(id)}`;
  const itemPath=(id:string,module:string,itemId?:string)=>`${companyPath(id)}/modules/${encodeURIComponent(module)}/items${itemId?`/${encodeURIComponent(itemId)}`:''}`;
  return {
    integration:createLiveIntegrationClient(request,orgPath),
    session:async()=>{current=await request<Session>('/me');return current;},
    persona:async(persona)=>{if(!LOCAL_DEVELOPMENT)throw new ApiError(403,'local_only');current=await request<Session>('/auth/dev-session',{method:'POST',body:JSON.stringify({persona})});return current;},
    companies:(includeDeleted=false)=>request<Company[]>(`${orgPath()}/companies?include_deleted=${includeDeleted}`),
    members:()=>request<Member[]>(`${orgPath()}/members`),
    createCompany:(body)=>request<Company>(`${orgPath()}/companies`,{method:'POST',body:JSON.stringify(body)}),
    updateCompany:(id,body)=>request<Company>(companyPath(id),{method:'PATCH',body:JSON.stringify(body)}),
    deleteCompany:(id,expected_revision,reason)=>request<Company>(companyPath(id),{method:'DELETE',body:JSON.stringify({expected_revision,reason})}),
    restoreCompany:(id,expected_revision)=>request<Company>(`${companyPath(id)}/restore`,{method:'POST',body:JSON.stringify({expected_revision})}),
    items:(id,module,includeDeleted=false)=>request<DossierItem[]>(`${itemPath(id,module)}?include_deleted=${includeDeleted}`),
    createItem:(id,module,body)=>request<DossierItem>(itemPath(id,module),{method:'POST',body:JSON.stringify(body)}),
    updateItem:(id,module,itemId,body)=>request<DossierItem>(itemPath(id,module,itemId),{method:'PATCH',body:JSON.stringify(body)}),
    deleteItem:(id,module,itemId,expected_revision,reason)=>request<DossierItem>(itemPath(id,module,itemId),{method:'DELETE',body:JSON.stringify({expected_revision,reason})}),
    restoreItem:(id,module,itemId,expected_revision)=>request<DossierItem>(`${itemPath(id,module,itemId)}/restore`,{method:'POST',body:JSON.stringify({expected_revision})}),
    updateRows:(id,expected_revision,rows,comment)=>request<Analysis>(`${companyPath(id)}/analysis/rows`,{method:'PUT',body:JSON.stringify({expected_revision,rows,comment})}),
    analysis:async(id)=>{try{return await request<Analysis>(`${companyPath(id)}/analysis`);}catch(error){if(error instanceof ApiError&&error.status===404)return null;throw error;}},
    example:(id,expected_revision)=>request<Analysis>(`${companyPath(id)}/imports/example`,{method:'POST',body:JSON.stringify({expected_revision})}),
    upload:(id,file,expectedRevision)=>{const body=new FormData();body.append('file',file);if(expectedRevision!==undefined)body.append('expected_revision',String(expectedRevision));return request<Analysis>(`${companyPath(id)}/imports`,{method:'POST',body});},
    transition:(id,action,expected_revision,comment)=>request<Analysis>(`${companyPath(id)}/analysis/transitions`,{method:'POST',body:JSON.stringify({action,expected_revision,comment})}),
    exportCsv:async(id)=>{const res=await fetch(`/api/v1${companyPath(id)}/analysis/export.csv`,{credentials:'same-origin'});if(!res.ok)throw new ApiError(res.status,'export_failed');return res.blob();},
    audit:()=>request<AuditEvent[]>(`${orgPath()}/audit`),
  };
}
export const client=API_MODE==='live'?createLiveClient():createDemoClient();
