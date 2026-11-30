import type {Locale, Member, Status} from '../types';
import type {UIPreferences} from '../preferences-model';

export type ModuleId='dossier'|'collecte'|'fiabilisation'|'modele_plan'|'strategie'|'retraitements'|'analyse_financiere'|'diagnostic'|'risques'|'juridique_fiscal'|'ingenierie'|'fpa'|'reporting';
export type ModuleAction='read'|'write'|'submit'|'review'|'approve'|'publish'|'export';
export interface FiscalPeriod {id:string;organization_id:string;company_id:string;label:string;start_date:string;end_date:string;kind:'annual'|'interim'|'forecast';currency:string;status:'open'|'closed';revision:number}
export interface PeriodCreate {label:string;start_date:string;end_date:string;kind:FiscalPeriod['kind'];currency:string}
export interface ModuleAccess {module_id:ModuleId;label_fr:string;label_en:string;label_ar:string;maturity:'initial'|'planned';enabled:boolean;revision:number;actions:ModuleAction[]}
export interface ModulePermission {id:string;organization_id:string;company_id:string;user_id:string;module_id:ModuleId;action:ModuleAction;active:boolean;revision:number}
export interface PermissionSet {user_id:string;module_id:ModuleId;actions:ModuleAction[];expected_revisions:Record<string,number>}
export interface ModuleVersion {id:string;organization_id:string;company_id:string;period_id:string;module_id:ModuleId;title:string;version_no:number;revision:number;content_revision:number;schema_version:number;status:Status;prepared_by:string;reviewed_by:string|null;approved_by:string|null;parent_version_id:string|null;content_sha256:string|null;created_at:string;updated_at:string;reviewed_at:string|null;approved_at:string|null;published_at:string|null}
export type ResourceName='sections'|'metrics'|'checks'|'balance'|'risks'|'obligations'|'funding'|'scenarios'|'scenario_values';
export type JsonValue=string|number|boolean|null|JsonValue[]|{[key:string]:JsonValue};
export type RecordData=Record<string,JsonValue>;
export interface WorkspaceRecord {id:string;revision:number;is_active:boolean;[key:string]:JsonValue}
export interface VersionEvent {id:string;revision:number;content_revision:number;event_kind:'created'|'edited'|'state_changed';from_status:Status|null;to_status:Status;actor_id:string;actor_role:string;occurred_at:string;comment:string;content_sha256:string|null}
export interface Dependency {id:string;revision:number;is_active:boolean;source_period_id:string;source_module_id:ModuleId;source_version_id:string;purpose:string;[key:string]:JsonValue}
export interface SourceDocument {id:string;original_name:string;sha256:string;size_bytes:number;media_type:string;source_kind:string;source_reference:string;[key:string]:JsonValue}
export interface CalculationRun {id:string;engine_name:string;engine_version:string;input_content_revision:number;input_sha256:string;status:'succeeded'|'failed';started_at:string;finished_at:string;[key:string]:JsonValue}
export type TransitionTarget='draft'|'submitted'|'reviewed'|'approved'|'published';
export interface VersionDetail {version:ModuleVersion;records:Record<ResourceName,WorkspaceRecord[]>;dependencies:Dependency[];sources:SourceDocument[];runs:CalculationRun[];events:VersionEvent[];can_edit:boolean;available_transitions:TransitionTarget[]}
export interface PreferenceDocument {id:string;organization_id:string;user_id:string;schema_version:number;revision:number;preferences:UIPreferences;theme:'light'|'dark'|'system';locale:Locale}
export interface PreferenceSave {expected_revision:number|null;preferences:UIPreferences;theme:PreferenceDocument['theme'];locale:Locale}
export interface RecordCreate {expected_revision:number;data:RecordData}
export interface RecordUpdate extends RecordCreate {expected_record_revision:number}
export interface DependencyCreate {expected_revision:number;source_period_id:string;source_module_id:ModuleId;source_version_id:string;purpose:string}

export interface IntegrationClient {
  members(companyId:string):Promise<Member[]>;
  periods(companyId:string):Promise<FiscalPeriod[]>;
  createPeriod(companyId:string,body:PeriodCreate):Promise<FiscalPeriod>;
  updatePeriod(companyId:string,periodId:string,body:{expected_revision:number;label?:string;status?:FiscalPeriod['status']}):Promise<FiscalPeriod>;
  modules(companyId:string):Promise<ModuleAccess[]>;
  permissions(companyId:string):Promise<ModulePermission[]>;
  setPermissions(companyId:string,body:PermissionSet):Promise<ModulePermission[]>;
  setModule(moduleId:ModuleId,body:{expected_revision:number;enabled:boolean}):Promise<void>;
  versions(companyId:string,periodId:string,moduleId:ModuleId):Promise<ModuleVersion[]>;
  createVersion(companyId:string,periodId:string,moduleId:ModuleId,body:{title:string;parent_version_id?:string|null}):Promise<VersionDetail>;
  version(companyId:string,periodId:string,moduleId:ModuleId,versionId:string):Promise<VersionDetail>;
  updateVersion(companyId:string,periodId:string,moduleId:ModuleId,versionId:string,body:{expected_revision:number;title:string}):Promise<VersionDetail>;
  createRecord(companyId:string,periodId:string,moduleId:ModuleId,versionId:string,resource:ResourceName,body:RecordCreate):Promise<VersionDetail>;
  updateRecord(companyId:string,periodId:string,moduleId:ModuleId,versionId:string,resource:ResourceName,recordId:string,body:RecordUpdate):Promise<VersionDetail>;
  deleteRecord(companyId:string,periodId:string,moduleId:ModuleId,versionId:string,resource:ResourceName,recordId:string,body:{expected_revision:number;expected_record_revision:number;reason:string}):Promise<VersionDetail>;
  transition(companyId:string,periodId:string,moduleId:ModuleId,versionId:string,body:{expected_revision:number;target:TransitionTarget;comment:string}):Promise<VersionDetail>;
  addDependency(companyId:string,periodId:string,moduleId:ModuleId,versionId:string,body:DependencyCreate):Promise<VersionDetail>;
  importExample(companyId:string,periodId:string,moduleId:ModuleId,versionId:string,expected_revision:number):Promise<VersionDetail>;
  importLegacy(companyId:string,periodId:string,moduleId:ModuleId,versionId:string,expected_revision:number):Promise<VersionDetail>;
  importFile(companyId:string,periodId:string,moduleId:ModuleId,versionId:string,file:File,expected_revision:number):Promise<VersionDetail>;
  recalculateVersion(companyId:string,periodId:string,moduleId:ModuleId,versionId:string,expected_revision:number):Promise<VersionDetail>;
  exportCsv(companyId:string,periodId:string,moduleId:ModuleId,versionId:string):Promise<Blob>;
  preferences():Promise<PreferenceDocument|null>;
  savePreferences(body:PreferenceSave):Promise<PreferenceDocument>;
}
