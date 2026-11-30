import type {IntegrationClient, ModuleId, ResourceName} from './types';
import {ApiError} from '../api-errors';

type Requester=<T>(path:string,options?:RequestInit)=>Promise<T>;
const body=(value:unknown,method='POST'):RequestInit=>({method,body:JSON.stringify(value)});
export function createLiveIntegrationClient(request:Requester,orgPath:()=>string):IntegrationClient {
  const enc=encodeURIComponent;
  const company=(id:string)=>`${orgPath()}/companies/${enc(id)}`;
  const period=(id:string,p:string)=>`${company(id)}/periods/${enc(p)}`;
  const versions=(id:string,p:string,m:ModuleId)=>`${period(id,p)}/modules/${enc(m)}/versions`;
  const version=(id:string,p:string,m:ModuleId,v:string)=>`${versions(id,p,m)}/${enc(v)}`;
  const record=(id:string,p:string,m:ModuleId,v:string,r:ResourceName,item?:string)=>`${version(id,p,m,v)}/records/${enc(r)}${item?`/${enc(item)}`:''}`;
  return {
    members:id=>request(`${company(id)}/module-members`),
    periods:id=>request(`${company(id)}/periods`),
    createPeriod:(id,value)=>request(`${company(id)}/periods`,body(value)),
    updatePeriod:(id,p,value)=>request(period(id,p),body(value,'PATCH')),
    modules:id=>request(`${company(id)}/modules`),
    permissions:id=>request(`${company(id)}/module-permissions`),
    setPermissions:(id,value)=>request(`${company(id)}/module-permissions`,body(value,'PUT')),
    setModule:(m,value)=>request(`${orgPath()}/modules/${enc(m)}`,body(value,'PATCH')),
    versions:(id,p,m)=>request(versions(id,p,m)),
    createVersion:(id,p,m,value)=>request(versions(id,p,m),body(value)),
    version:(id,p,m,v)=>request(version(id,p,m,v)),
    updateVersion:(id,p,m,v,value)=>request(version(id,p,m,v),body(value,'PATCH')),
    createRecord:(id,p,m,v,r,value)=>request(record(id,p,m,v,r),body(value)),
    updateRecord:(id,p,m,v,r,item,value)=>request(record(id,p,m,v,r,item),body(value,'PATCH')),
    deleteRecord:(id,p,m,v,r,item,value)=>request(record(id,p,m,v,r,item),body(value,'DELETE')),
    transition:(id,p,m,v,value)=>request(`${version(id,p,m,v)}/transitions`,body(value)),
    addDependency:(id,p,m,v,value)=>request(`${version(id,p,m,v)}/dependencies`,body(value)),
    importExample:(id,p,m,v,expected_revision)=>request(`${version(id,p,m,v)}/imports/example`,body({expected_revision})),
    importLegacy:(id,p,m,v,expected_revision)=>request(`${version(id,p,m,v)}/imports/legacy`,body({expected_revision})),
    importFile:(id,p,m,v,file,revision)=>{const data=new FormData();data.set('file',file);data.set('expected_revision',String(revision));return request(`${version(id,p,m,v)}/imports`,{method:'POST',body:data});},
    recalculateVersion:(id,p,m,v,expected_revision)=>request(`${version(id,p,m,v)}/calculations`,body({expected_revision})),
    exportCsv:async(id,p,m,v)=>{const result=await fetch(`/api/v1${version(id,p,m,v)}/export.csv`,{credentials:'same-origin'});if(!result.ok)throw new ApiError(result.status,'export_failed');return result.blob();},
    preferences:()=>request(`${orgPath()}/me/ui-preferences`),
    savePreferences:value=>request(`${orgPath()}/me/ui-preferences`,body(value,'PUT')),
  };
}
