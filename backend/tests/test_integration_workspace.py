"""HTTP business/integration tests on SQLite; no claim of PostgreSQL RLS coverage."""
from decimal import Decimal
import pytest
from sqlalchemy import select

from atlas.fixtures import COMPANY_A, COMPANY_B, COMPANY_C, ORG_A, ORG_B, PERSONAS
from atlas.integration_models import LegacyAnalysisBinding, ModuleVersion, VersionEvent
from atlas.models import Analysis, DossierItem

BASE=f'/api/v1/organizations/{ORG_A}'
COMPANY=f'{BASE}/companies/{COMPANY_A}'
PREFERENCES={'density':'comfortable','accent':'blue','formPresentation':'drawer','sidebarCollapsed':False,
             'portfolioView':'list','portfolioColumns':['sector','city','year','status','source'],'showKpis':True}


def login(client,role='analyst'):
    response=client.post('/api/v1/auth/dev-session',json={'persona':role})
    assert response.status_code==200,response.text
    return {'X-CSRF-Token':response.json()['csrf_token']}


def create(client,headers,module='strategie',title='Version de travail'):
    periods=client.get(COMPANY+'/periods')
    assert periods.status_code==200,periods.text
    period=periods.json()[0]['id']
    path=COMPANY+f'/periods/{period}/modules/{module}/versions'
    response=client.post(path,headers=headers,json={'title':title})
    assert response.status_code==201,response.text
    detail=response.json()
    return path+'/'+detail['version']['id'],detail


def record(client,headers,path,detail,resource,data):
    response=client.post(path+'/records/'+resource,headers=headers,json={'expected_revision':detail['version']['revision'],'data':data})
    assert response.status_code==201,response.text
    return response.json()


def transition(client,headers,path,detail,target):
    response=client.post(path+'/transitions',headers=headers,json={'expected_revision':detail['version']['revision'],'target':target,'comment':'Décision de recette.'})
    assert response.status_code==200,response.text
    return response.json()


def publish(client,path,detail,headers):
    detail=transition(client,headers,path,detail,'submitted')
    headers=login(client,'reviewer');detail=transition(client,headers,path,detail,'reviewed')
    headers=login(client,'director');detail=transition(client,headers,path,detail,'approved')
    return transition(client,headers,path,detail,'published')


def test_catalog_periods_and_effective_permissions(client):
    login(client)
    modules=client.get(COMPANY+'/modules').json()
    assert len(modules)==13
    assert next(m for m in modules if m['module_id']=='collecte')['actions']==['export','read','submit','write']
    assert client.get(COMPANY+'/periods').json()[0]['currency']=='MAD'
    login(client,'associate')
    modules=client.get(COMPANY+'/modules').json()
    assert all(not m['actions'] for m in modules if m['module_id']!='reporting')
    assert next(m for m in modules if m['module_id']=='reporting')['actions']==['export','read']


def test_company_tenant_and_role_boundaries(client):
    h=login(client,'associate')
    assert client.get(f'{BASE}/companies/{COMPANY_B}/periods').status_code==404
    assert client.get(f'/api/v1/organizations/{ORG_B}/companies/{COMPANY_C}/periods').status_code==404
    assert client.get(COMPANY+'/module-permissions').status_code==403
    period=client.get(COMPANY+'/periods').json()[0]['id']
    assert client.get(COMPANY+f'/periods/{period}/modules/strategie/versions').status_code==403
    assert client.post(COMPANY+'/periods',headers=h,json={'label':'2026','start_date':'2026-01-01','end_date':'2026-12-31','kind':'annual','currency':'MAD'}).status_code==403


def test_preferences_are_strict_scoped_and_revision_checked(client):
    h=login(client)
    path=BASE+'/me/ui-preferences'
    assert client.get(path).json() is None
    payload={'expected_revision':None,'preferences':PREFERENCES,'theme':'dark','locale':'ar'}
    created=client.put(path,headers=h,json=payload)
    assert created.status_code==200,created.text
    assert created.json()['revision']==1
    changed=client.put(path,headers=h,json={**payload,'expected_revision':1,'theme':'light'})
    assert changed.status_code==200 and changed.json()['revision']==2
    assert client.put(path,headers=h,json={**payload,'expected_revision':1}).status_code==409
    assert client.put(path,headers=h,json={**payload,'expected_revision':2,'preferences':{**PREFERENCES,'financial_data':'forbidden'}}).status_code==422
    assert client.put(path,headers=h,json={**payload,'expected_revision':2,'preferences':{**PREFERENCES,'portfolioColumns':['city','city']}}).status_code==422
    login(client,'reviewer')
    assert client.get(path).json() is None


def test_csrf_and_scope_fields_cannot_be_bypassed(client):
    h=login(client);path,d=create(client,h)
    assert client.post(path+'/records/sections',json={'expected_revision':1,'data':{'section_code':'S'}}).status_code==403
    response=client.post(path+'/records/sections',headers=h,json={'expected_revision':1,'data':{'section_code':'S','organization_id':ORG_B}})
    assert response.status_code==422
    assert response.json()['detail']['code']=='immutable_or_unknown_field'
    assert client.get(path).json()['version']['revision']==1


def test_sections_edit_deactivate_restore_and_canonical_events(client):
    h=login(client);path,d=create(client,h)
    d=record(client,h,path,d,'sections',{'section_code':'SWOT','title':'Forces','narrative':'Analyse documentée.'})
    item=d['records']['sections'][0]
    changed=client.patch(path+'/records/sections/'+item['id'],headers=h,json={'expected_revision':d['version']['revision'],
        'expected_record_revision':item['revision'],'data':{'narrative':'Constat corrigé.'}})
    assert changed.status_code==200,changed.text
    d=changed.json();item=d['records']['sections'][0]
    deleted=client.request('DELETE',path+'/records/sections/'+item['id'],headers=h,json={'expected_revision':d['version']['revision'],
        'expected_record_revision':item['revision'],'reason':'Doublon à retirer.'})
    assert deleted.status_code==200,deleted.text
    d=deleted.json();item=d['records']['sections'][0]
    assert not item['is_active']
    restored=client.patch(path+'/records/sections/'+item['id'],headers=h,json={'expected_revision':d['version']['revision'],
        'expected_record_revision':item['revision'],'data':{'is_active':True}})
    assert restored.status_code==200,restored.text
    d=restored.json()
    assert d['records']['sections'][0]['is_active']
    assert [e['revision'] for e in d['events']]==list(range(1,d['version']['revision']+1))
    assert d['version']['content_revision']==4


def test_stale_revision_and_record_revision_preserve_data(client):
    h=login(client);path,d=create(client,h)
    d=record(client,h,path,d,'sections',{'section_code':'S','title':'Original'})
    item=d['records']['sections'][0]
    assert client.patch(path,headers=h,json={'expected_revision':1,'title':'Stale'}).status_code==409
    assert client.patch(path+'/records/sections/'+item['id'],headers=h,json={'expected_revision':d['version']['revision'],
        'expected_record_revision':999,'data':{'title':'Stale'}}).status_code==409
    assert client.get(path).json()['records']['sections'][0]['title']=='Original'


def test_three_people_workflow_freezes_published_payload_and_clone_is_draft(client):
    h=login(client);path,d=create(client,h,'reporting')
    d=record(client,h,path,d,'sections',{'section_code':'PUBLIC','title':'Synthèse','visibility':'published'})
    d=record(client,h,path,d,'sections',{'section_code':'PRIVATE','narrative':'Note interne','visibility':'internal'})
    d=record(client,h,path,d,'metrics',{'metric_code':'=SUM(1,2)','value':'12.34567890','unit':'amount','as_of':'2025-12-31'})
    d=transition(client,h,path,d,'submitted')
    assert client.post(path+'/transitions',headers=h,json={'expected_revision':d['version']['revision'],'target':'reviewed','comment':'Auto revue'}).status_code==403
    h=login(client,'reviewer');d=transition(client,h,path,d,'reviewed')
    h=login(client,'director');d=transition(client,h,path,d,'approved')
    assert client.patch(path,headers=h,json={'expected_revision':d['version']['revision'],'title':'Mutation'}).status_code==409
    d=transition(client,h,path,d,'published')
    assert len(d['version']['content_sha256'])==64
    login(client,'associate')
    visible=client.get(path).json()
    assert len(visible['records']['sections'])==1 and visible['events']==[] and visible['runs']==[]
    exported=client.get(path+'/export.csv')
    assert exported.status_code==200 and "'=SUM(1,2)" in exported.text
    h=login(client)
    clone=client.post(path.rsplit('/',1)[0],headers=h,json={'title':'Édition suivante','parent_version_id':d['version']['id']})
    assert clone.status_code==201,clone.text
    c=clone.json()
    assert c['version']['version_no']==2 and c['version']['status']=='draft'
    assert c['version']['reviewed_by'] is None and c['version']['approved_by'] is None
    assert c['runs']==[] and len(c['records']['sections'])==2
    assert {r['id'] for r in c['records']['sections']}.isdisjoint(r['id'] for r in d['records']['sections'])


def test_empty_or_blocking_version_cannot_be_submitted(client):
    h=login(client);path,d=create(client,h)
    request={'expected_revision':1,'target':'submitted','comment':'Revue'}
    assert client.post(path+'/transitions',headers=h,json=request).status_code==422
    d=record(client,h,path,d,'sections',{'section_code':'S'})
    d=record(client,h,path,d,'checks',{'check_code':'DOC','severity':'blocking','status':'failed'})
    response=client.post(path+'/transitions',headers=h,json={**request,'expected_revision':d['version']['revision']})
    assert response.status_code==422 and response.json()['detail']['code']=='blocking_checks'


def test_import_recalculate_and_invalid_import_preserve_prior_snapshot(client):
    h=login(client);path,d=create(client,h,'collecte')
    imported=client.post(path+'/imports/example',headers=h,json={'expected_revision':d['version']['revision']})
    assert imported.status_code==200,imported.text
    d=imported.json()
    assert len(d['records']['balance'])==9 and len(d['records']['checks'])==5
    assert Decimal(next(m for m in d['records']['metrics'] if m['metric_code']=='net_cash')['value'])==Decimal('350000')
    assert d['sources'][0]['source_reference'].startswith('CSV normalisé')
    bad=client.post(path+'/imports',headers=h,data={'expected_revision':str(d['version']['revision'])},files={'file':('bad.csv',b'bad;csv\n1;2','text/csv')})
    assert bad.status_code==422
    assert client.get(path).json()['version']['revision']==d['version']['revision']
    bank=next(r for r in d['records']['balance'] if r['account_code']=='A04')
    changed=client.patch(path+'/records/balance/'+bank['id'],headers=h,json={'expected_revision':d['version']['revision'],
        'expected_record_revision':bank['revision'],'data':{'debit':'350001.00'}})
    assert changed.status_code==200,changed.text
    d=changed.json()
    blocked=client.post(path+'/transitions',headers=h,json={'expected_revision':d['version']['revision'],'target':'submitted','comment':'Contrôle'})
    assert blocked.status_code==422
    recalculated=client.post(path+'/calculations',headers=h,json={'expected_revision':d['version']['revision']})
    assert recalculated.status_code==200,recalculated.text
    d=recalculated.json()
    assert any(c['is_active'] and c['status']=='failed' for c in d['records']['checks'])
    assert len(d['runs'])==2


@pytest.mark.parametrize('value',['NaN','Infinity','1e3','0.000000001','100000000000000000000','-Infinity',1.5])
def test_decimal_contract_rejects_nonfinite_out_of_range_and_numeric_json(client,value):
    h=login(client);path,d=create(client,h,'analyse_financiere')
    response=client.post(path+'/records/metrics',headers=h,json={'expected_revision':1,
        'data':{'metric_code':'KPI','value':value,'unit':'amount','as_of':'2025-12-31'}})
    assert response.status_code==422,response.text
    assert client.get(path).json()['version']['revision']==1


def test_decimal_precision_is_preserved_and_calculated_origin_is_not_user_supplied(client):
    h=login(client);path,d=create(client,h,'analyse_financiere')
    d=record(client,h,path,d,'metrics',{'metric_code':'KPI','value':'12345678901234567890.12345678','unit':'amount','as_of':'2025-12-31'})
    assert d['records']['metrics'][0]['value']=='12345678901234567890.12345678'
    response=client.post(path+'/records/metrics',headers=h,json={'expected_revision':d['version']['revision'],
        'data':{'metric_code':'FAKE','value':'1','unit':'amount','as_of':'2025-12-31','origin':'calculated','run_id':'fake'}})
    assert response.status_code==422


def test_quality_revision_is_server_owned(client):
    h=login(client);path,d=create(client,h)
    assert client.post(path+'/records/checks',headers=h,json={'expected_revision':1,'data':{'check_code':'C','severity':'blocking','status':'passed','checked_content_revision':999}}).status_code==422
    d=record(client,h,path,d,'sections',{'section_code':'S'})
    d=record(client,h,path,d,'checks',{'check_code':'C','severity':'blocking','status':'passed'})
    assert d['records']['checks'][0]['checked_content_revision']==d['version']['content_revision']
    d=record(client,h,path,d,'sections',{'section_code':'S2'})
    assert client.post(path+'/transitions',headers=h,json={'expected_revision':d['version']['revision'],'target':'submitted','comment':'Revue'}).status_code==422


def test_permissions_revocation_and_optimistic_update(client):
    h=login(client,'director')
    members=client.get(COMPANY+'/module-members')
    assert members.status_code==200 and len(members.json())==4
    perms=client.get(COMPANY+'/module-permissions').json()
    target=[p for p in perms if p['user_id']==PERSONAS['analyst'][0] and p['module_id']=='strategie']
    body={'user_id':PERSONAS['analyst'][0],'module_id':'strategie','actions':[],
          'expected_revisions':{p['id']:p['revision'] for p in target}}
    assert client.put(COMPANY+'/module-permissions',headers=h,json=body).status_code==200
    assert client.put(COMPANY+'/module-permissions',headers=h,json=body).status_code==409
    h=login(client)
    period=client.get(COMPANY+'/periods').json()[0]['id']
    assert client.get(COMPANY+f'/periods/{period}/modules/strategie/versions').status_code==403


def test_period_close_and_module_disable_block_work_without_destroying_data(client):
    h=login(client);path,d=create(client,h)
    d=record(client,h,path,d,'sections',{'section_code':'S'})
    h=login(client,'director')
    period=next(p for p in client.get(COMPANY+'/periods').json() if p['id']==d['version']['period_id'])
    closed=client.patch(COMPANY+'/periods/'+period['id'],headers=h,json={'expected_revision':period['revision'],'status':'closed'})
    assert closed.status_code==200
    h=login(client)
    assert client.patch(path,headers=h,json={'expected_revision':d['version']['revision'],'title':'Edit'}).status_code==409
    assert client.get(path).json()['records']['sections'][0]['section_code']=='S'
    h=login(client,'director')
    module=next(m for m in client.get(COMPANY+'/modules').json() if m['module_id']=='strategie')
    assert client.patch(BASE+'/modules/strategie',headers=h,json={'expected_revision':module['revision'],'enabled':False}).status_code==200
    assert client.get(path).status_code==403


def test_domain_records_and_foreign_scenario_are_scoped(client):
    h=login(client);path,d=create(client,h,'risques')
    d=record(client,h,path,d,'risks',{'risk_code':'CLIENT','probability':'0.25','impact_amount':'15000.00','inherent_score':12,'residual_score':6})
    assert d['records']['risks'][0]['currency']=='MAD'
    assert client.post(path+'/records/funding',headers=h,json={'expected_revision':d['version']['revision'],'data':{'option_code':'L','kind':'bank_loan','amount':'10'}}).status_code==422
    fpa,f=create(client,h,'fpa')
    f=record(client,h,fpa,f,'scenarios',{'code':'BASE','kind':'baseline'})
    scenario=f['records']['scenarios'][0]
    f=record(client,h,fpa,f,'scenario_values',{'scenario_id':scenario['id'],'value_code':'CA','bucket_date':'2025-12-31','value':'100.00','unit':'amount','value_kind':'forecast'})
    assert f['records']['scenario_values'][0]['scenario_id']==scenario['id']
    assert client.post(fpa+'/calculations',headers=h,json={'expected_revision':f['version']['revision']}).status_code==422


def test_frozen_dependency_drives_calculation_and_missing_source_access_blocks_it(client):
    h=login(client);source,s=create(client,h,'collecte')
    s=client.post(source+'/imports/example',headers=h,json={'expected_revision':s['version']['revision']}).json()
    target,t=create(client,h,'analyse_financiere')
    body={'expected_revision':t['version']['revision'],'source_period_id':s['version']['period_id'],
          'source_module_id':'collecte','source_version_id':s['version']['id'],'purpose':'Balance validée.'}
    assert client.post(target+'/dependencies',headers=h,json=body).status_code==409
    s=publish(client,source,s,h);h=login(client)
    linked=client.post(target+'/dependencies',headers=h,json=body)
    assert linked.status_code==201,linked.text
    t=linked.json()
    computed=client.post(target+'/calculations',headers=h,json={'expected_revision':t['version']['revision']})
    assert computed.status_code==200,computed.text
    t=computed.json()
    assert t['records']['balance']==[]
    assert t['runs'][0]['parameters']['source_version_id']==s['version']['id']
    assert Decimal(next(m['value'] for m in t['records']['metrics'] if m['metric_code']=='result'))==Decimal('500000')
    h=login(client,'director')
    perms=client.get(COMPANY+'/module-permissions').json()
    acl=[p for p in perms if p['user_id']==PERSONAS['analyst'][0] and p['module_id']=='collecte']
    revoked=client.put(COMPANY+'/module-permissions',headers=h,json={'user_id':PERSONAS['analyst'][0],
        'module_id':'collecte','actions':[],'expected_revisions':{p['id']:p['revision'] for p in acl}})
    assert revoked.status_code==200
    h=login(client)
    assert client.post(target+'/calculations',headers=h,json={'expected_revision':t['version']['revision']}).status_code==403
    assert client.get(target).json()['version']['revision']==t['version']['revision']


def test_collecte_clone_requires_explicit_fresh_calculation(client):
    h=login(client);path,d=create(client,h,'collecte')
    response=client.post(path+'/imports/example',headers=h,json={'expected_revision':1})
    assert response.status_code==200,response.text
    d=publish(client,path,response.json(),h);h=login(client)
    response=client.post(path.rsplit('/',1)[0],headers=h,json={'title':'Copie à réévaluer','parent_version_id':d['version']['id']})
    assert response.status_code==201,response.text
    clone=response.json();clone_path=path.rsplit('/',1)[0]+'/'+clone['version']['id']
    assert len(clone['records']['balance'])==9 and len(clone['records']['checks'])==5
    assert clone['runs']==[] and clone['records']['metrics']==[]
    assert all(c['status']=='pending' and c['checked_content_revision'] is None for c in clone['records']['checks'])
    assert client.post(clone_path+'/transitions',headers=h,json={'expected_revision':clone['version']['revision'],
        'target':'submitted','comment':'Trop tôt'}).status_code==422
    calculated=client.post(clone_path+'/calculations',headers=h,json={'expected_revision':clone['version']['revision']})
    assert calculated.status_code==200,calculated.text
    c=calculated.json()
    assert len(c['runs'])==1 and all(check['status']=='passed' for check in c['records']['checks'] if check['is_active'])
    assert client.get(path).json()['version']==d['version']


def test_scenario_deactivation_cascades_and_clone_remaps_its_values(client):
    h=login(client);path,d=create(client,h,'fpa')
    d=record(client,h,path,d,'scenarios',{'code':'BASE','kind':'baseline'})
    first=d['records']['scenarios'][0]
    d=record(client,h,path,d,'scenario_values',{'scenario_id':first['id'],'value_code':'CA','bucket_date':'2025-12-31',
        'value':'45000.00','unit':'amount','value_kind':'forecast'})
    response=client.patch(path+'/records/scenarios/'+first['id'],headers=h,json={'expected_revision':d['version']['revision'],
        'expected_record_revision':first['revision'],'data':{'is_active':False}})
    assert response.status_code==200,response.text
    d=response.json()
    assert not d['records']['scenario_values'][0]['is_active']
    d=record(client,h,path,d,'scenarios',{'code':'CURRENT','kind':'stress'})
    current=next(s for s in d['records']['scenarios'] if s['is_active'])
    d=record(client,h,path,d,'scenario_values',{'scenario_id':current['id'],'value_code':'CA','bucket_date':'2025-12-31',
        'value':'35000.00','unit':'amount','value_kind':'forecast'})
    d=publish(client,path,d,h);h=login(client)
    response=client.post(path.rsplit('/',1)[0],headers=h,json={'title':'Nouveau plan','parent_version_id':d['version']['id']})
    assert response.status_code==201,response.text
    clone=response.json()
    assert len(clone['records']['scenarios'])==len(clone['records']['scenario_values'])==1
    cloned=clone['records']['scenarios'][0]
    assert cloned['id']!=current['id'] and clone['records']['scenario_values'][0]['scenario_id']==cloned['id']
    assert clone['runs']==[]


def test_legacy_copy_requires_frozen_source_and_never_changes_old_analysis(client,engine):
    h=login(client);path,d=create(client,h,'collecte')
    legacy=client.post(COMPANY+'/imports/example',headers=h)
    assert legacy.status_code==200,legacy.text
    expected={'expected_revision':d['version']['revision']}
    assert client.post(path+'/imports/legacy',headers=h,json=expected).status_code==409
    old=legacy.json()
    for role,action in [('analyst','submit'),('reviewer','review'),('director','approve')]:
        h=login(client,role)
        response=client.post(COMPANY+'/analysis/transitions',headers=h,json={
            'expected_revision':old['revision'],'action':action,'comment':'Décision historique.'})
        assert response.status_code==200,response.text
        old=response.json()
    h=login(client)
    response=client.post(path+'/imports/legacy',headers=h,json=expected)
    assert response.status_code==200,response.text
    copied=response.json()
    assert copied['version']['status']=='draft' and copied['version']['reviewed_by'] is None
    assert len(copied['records']['balance'])==9
    with engine.connect() as connection:
        historical=connection.execute(select(Analysis.__table__).where(Analysis.id==old['id'])).mappings().one()
        binding=connection.execute(select(LegacyAnalysisBinding.__table__)).mappings().one()
    assert historical['revision']==old['revision'] and historical['status']=='approved'
    assert binding['legacy_analysis_id']==old['id'] and binding['legacy_revision']==old['revision']


def test_published_child_mutation_forbidden_and_source_run_restoration_is_freshness_checked(client):
    h=login(client);path,d=create(client,h,'collecte')
    d=client.post(path+'/imports/example',headers=h,json={'expected_revision':1}).json()
    metric=d['records']['metrics'][0]
    response=client.patch(path+'/records/metrics/'+metric['id'],headers=h,json={'expected_revision':d['version']['revision'],
        'expected_record_revision':metric['revision'],'data':{'is_active':False}})
    assert response.status_code==200,response.text
    d=response.json();metric=next(r for r in d['records']['metrics'] if r['id']==metric['id'])
    d=record(client,h,path,d,'sections',{'section_code':'AFTER','narrative':'Nouvelle hypothèse.'})
    response=client.patch(path+'/records/metrics/'+metric['id'],headers=h,json={'expected_revision':d['version']['revision'],
        'expected_record_revision':metric['revision'],'data':{'is_active':True}})
    assert response.status_code==409 and response.json()['detail']['code']=='stale_calculation'
    d=client.post(path+'/calculations',headers=h,json={'expected_revision':d['version']['revision']}).json()
    d=publish(client,path,d,h);h=login(client)
    row=d['records']['balance'][0]
    response=client.patch(path+'/records/balance/'+row['id'],headers=h,json={'expected_revision':d['version']['revision'],
        'expected_record_revision':row['revision'],'data':{'debit':'1.00'}})
    assert response.status_code==409
    assert client.get(path).json()['version']['revision']==d['version']['revision']


def change_analyst_permissions(client,module,actions):
    h=login(client,'director')
    rows=[p for p in client.get(COMPANY+'/module-permissions').json()
          if p['user_id']==PERSONAS['analyst'][0] and p['module_id']==module]
    response=client.put(COMPANY+'/module-permissions',headers=h,json={
        'user_id':PERSONAS['analyst'][0],'module_id':module,'actions':actions,
        'expected_revisions':{p['id']:p['revision'] for p in rows}})
    assert response.status_code==200,response.text
    assert client.get(COMPANY+'/module-permissions').status_code==200
    return login(client)


def test_revoking_collecte_acl_protects_historical_read_import_and_rows(client,engine):
    h=login(client)
    imported=client.post(COMPANY+'/imports/example',headers=h)
    assert imported.status_code==200,imported.text
    old=imported.json()
    h=change_analyst_permissions(client,'collecte',[])
    assert client.get(COMPANY+'/analysis').status_code==403
    assert client.post(COMPANY+'/imports/example',headers=h,json={'expected_revision':old['revision']}).status_code==403
    assert client.put(COMPANY+'/analysis/rows',headers=h,json={'expected_revision':old['revision'],
        'rows':old['rows'],'comment':'Modification refusée.'}).status_code==403
    with engine.connect() as connection:
        saved=connection.execute(select(Analysis.__table__).where(Analysis.id==old['id'])).mappings().one()
    assert saved['revision']==old['revision'] and saved['rows']==old['rows']


def test_revoking_strategie_write_keeps_read_but_blocks_historical_item_creation(client,engine):
    h=login(client)
    items=COMPANY+'/modules/strategie/items'
    before=client.get(items)
    assert before.status_code==200
    h=change_analyst_permissions(client,'strategie',['read','export'])
    response=client.post(items,headers=h,json={'title':'Interdit par la nouvelle ACL','kind':'note'})
    assert response.status_code==403,response.text
    assert client.get(items).json()==before.json()
    with engine.connect() as connection:
        found=connection.execute(select(DossierItem.id).where(DossierItem.title=='Interdit par la nouvelle ACL')).all()
    assert found==[]
