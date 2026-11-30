import type {IntegrationClient} from './integration/types';
export type Locale = 'fr' | 'en' | 'ar';
export type Persona = 'analyst' | 'reviewer' | 'director' | 'associate';
export type Status = 'draft' | 'submitted' | 'reviewed' | 'approved' | 'published';
export type Transition = 'submit' | 'review' | 'approve' | 'publish' | 'request_changes';
export type Category = 'fixed_assets' | 'inventory' | 'receivables' | 'cash' | 'equity' | 'stable_cca' | 'payables' | 'revenue' | 'expenses';
export interface Company { id:string; organization_id:string; code:string; name:string; sector:string; city:string; currency:'MAD'; fiscal_year:number;revision:number;is_active:boolean;deleted_at:string|null;updated_at:string }
export interface Member {user_id:string;name:string;role:Persona}
export interface CompanyCreate {code:string;name:string;sector:string;city:string;fiscal_year:number;member_ids:string[]}
export interface CompanyUpdate {expected_revision:number;name?:string;sector?:string;city?:string;is_active?:boolean}
export type ItemKind='note'|'task'|'assumption';
export type ItemStatus='todo'|'in_progress'|'done';
export interface DossierItem {id:string;organization_id:string;company_id:string;module_id:string;title:string;description:string;kind:ItemKind;status:ItemStatus;is_active:boolean;revision:number;deleted_at:string|null;created_by:string;updated_by:string;created_at:string;updated_at:string}
export interface ItemCreate {title:string;description:string;kind:ItemKind;status:ItemStatus;is_active:boolean}
export type ItemUpdate=Partial<ItemCreate>&{expected_revision:number};
export interface Session { user:{id:string;name:string;role:Persona}; organization_id:string; csrf_token:string }
export interface BalanceRow { account:string; label:string; category:Category; debit:string; credit:string }
export interface Check { code:string; label:string; severity:'blocking'|'info'; passed:boolean; detail:string }
export interface HistoryEvent { id:string; at:string; actor:string; action:string; comment:string }
export interface Metrics { revenue:string; expenses:string; result:string; total_assets:string; equity:string; stable_cca:string; frng:string; bfr:string; net_cash:string; net_margin:string|null }
export interface Analysis { id:string;company_id:string;status:Status;revision:number;prepared_by:string;reviewed_by:string|null;approved_by:string|null;updated_at:string;source:{filename:string;sha256:string}; rows:BalanceRow[];checks:Check[];metrics:Metrics;history:HistoryEvent[] }
export interface AuditEvent { id:string; at?:string; created_at?:string; actor?:string; actor_id?:string; action:string; company_id?:string|null; organization_id?:string; detail?:string; comment?:string; [key:string]:unknown }
export interface FinanceClient {
  integration:IntegrationClient;
  session():Promise<Session>; persona(role:Persona):Promise<Session>;
  companies(includeDeleted?:boolean):Promise<Company[]>; members():Promise<Member[]>;
  createCompany(body:CompanyCreate):Promise<Company>;updateCompany(companyId:string,body:CompanyUpdate):Promise<Company>;
  deleteCompany(companyId:string,revision:number,reason:string):Promise<Company>;restoreCompany(companyId:string,revision:number):Promise<Company>;
  analysis(companyId:string):Promise<Analysis|null>;
  example(companyId:string,expectedRevision?:number):Promise<Analysis>; upload(companyId:string,file:File,expectedRevision?:number):Promise<Analysis>;
  updateRows(companyId:string,revision:number,rows:BalanceRow[],comment:string):Promise<Analysis>;
  items(companyId:string,moduleId:string,includeDeleted?:boolean):Promise<DossierItem[]>;
  createItem(companyId:string,moduleId:string,body:ItemCreate):Promise<DossierItem>;
  updateItem(companyId:string,moduleId:string,itemId:string,body:ItemUpdate):Promise<DossierItem>;
  deleteItem(companyId:string,moduleId:string,itemId:string,revision:number,reason:string):Promise<DossierItem>;
  restoreItem(companyId:string,moduleId:string,itemId:string,revision:number):Promise<DossierItem>;
  transition(companyId:string,action:Transition,revision:number,comment:string):Promise<Analysis>;
  exportCsv(companyId:string):Promise<Blob>; audit():Promise<AuditEvent[]>; reset?():Promise<void>;
}
