import type { Analysis, BalanceRow, Category, Check, Metrics, Persona, Status, Transition } from './types';

export const ORGANIZATION_ID = '10000000-0000-4000-8000-000000000001';
export const COMPANY_A = '20000000-0000-4000-8000-000000000001';
export const COMPANY_B = '20000000-0000-4000-8000-000000000002';
export const EXAMPLE_CSV = 'account;label;category;debit;credit\nA01;Immobilisations nettes;fixed_assets;1250000.00;0.00\nA02;Stocks;inventory;480000.00;0.00\nA03;Créances clients;receivables;720000.00;0.00\nA04;Banque;cash;350000.00;0.00\nP01;Capital et réserves;equity;0.00;800000.00\nP02;CCA stables dans cet exemple;stable_cca;0.00;600000.00\nP03;Dettes exploitation;payables;0.00;900000.00\nR01;Chiffre affaires;revenue;0.00;3200000.00\nR02;Charges du lot;expenses;2700000.00;0.00\n';

export function cents(value:string):bigint {
  if (!/^-?\d+(\.\d{1,2})?$/.test(value)) throw new Error('Invalid decimal');
  const negative=value.startsWith('-');
  const [whole,fraction='']=value.replace('-','').split('.');
  const result=BigInt(whole)*100n+BigInt(fraction.padEnd(2,'0'));
  return negative ? -result : result;
}
export function decimal(value:bigint):string {const sign=value<0n?'-':'';const abs=value<0n?-value:value;return `${sign}${abs/100n}.${String(abs%100n).padStart(2,'0')}`;}
export function sampleRows():BalanceRow[] {return EXAMPLE_CSV.trim().split('\n').slice(1).map(line=>{const [account,label,category,debit,credit]=line.split(';');return {account,label,category:category as Category,debit,credit};});}
export function totals(rows:BalanceRow[]):{debit:string;credit:string} {return {debit:decimal(rows.reduce((s,r)=>s+cents(r.debit),0n)),credit:decimal(rows.reduce((s,r)=>s+cents(r.credit),0n))};}
export function computeMetrics(rows:BalanceRow[]):Metrics {
  const amount=(category:Category,credit=false)=>rows.filter(r=>r.category===category).reduce((s,r)=>s+(credit?cents(r.credit)-cents(r.debit):cents(r.debit)-cents(r.credit)),0n);
  const revenue=amount('revenue',true),expenses=amount('expenses'),result=revenue-expenses;
  const equity=amount('equity',true)+result,stableCca=amount('stable_cca',true);
  const fixed=amount('fixed_assets'),inventory=amount('inventory'),receivables=amount('receivables'),cash=amount('cash'),payables=amount('payables',true);
  return {revenue:decimal(revenue),expenses:decimal(expenses),result:decimal(result),total_assets:decimal(fixed+inventory+receivables+cash),equity:decimal(equity),stable_cca:decimal(stableCca),frng:decimal(equity+stableCca-fixed),bfr:decimal(inventory+receivables-payables),net_cash:decimal(cash),net_margin:revenue<=0n?null:(Number(result)/Number(revenue)).toString()};
}
export function computeChecks(rows:BalanceRow[]):Check[] {
  const sum=totals(rows),m=computeMetrics(rows);
  const debitCategories:Category[]=['fixed_assets','inventory','receivables','cash','expenses'];
  const balances=Object.fromEntries((['fixed_assets','inventory','receivables','cash','equity','stable_cca','payables','revenue','expenses'] as Category[]).map(category=>[category,rows.filter(r=>r.category===category).reduce((total,r)=>total+(debitCategories.includes(category)?cents(r.debit)-cents(r.credit):cents(r.credit)-cents(r.debit)),0n)]));
  return [
    {code:'trial_balance',label:'Équilibre débit / crédit',severity:'blocking',passed:sum.debit===sum.credit,detail:`${sum.debit} / ${sum.credit} MAD`},
    {code:'balance_sheet',label:'Équilibre du bilan simplifié',severity:'blocking',passed:cents(m.total_assets)===cents(m.equity)+cents(m.stable_cca)+balances.payables,detail:'Les capitaux propres incluent le résultat calculé.'},
    {code:'cash_identity',label:'Identité FRNG − BFR = trésorerie nette',severity:'blocking',passed:cents(m.frng)-cents(m.bfr)===cents(m.net_cash),detail:`${m.frng} − ${m.bfr} = ${m.net_cash} MAD`},
    {code:'category_direction',label:'Sens des catégories du modèle',severity:'blocking',passed:Object.entries(balances).every(([key,value])=>key==='equity'||value>=0n),detail:'Les agrégats du modèle doivent être non négatifs, hors capitaux propres.'},
    {code:'declared_mapping',label:'Mapping explicite et périmètre simplifié',severity:'info',passed:true,detail:'Classement pédagogique, hors mapping automatique CGNC et hors ESG complet. CCA stables par hypothèse déclarée.'},
  ];
}
export function permittedTransitions(role:Persona,status:Status):Transition[] {
  if(role==='analyst'&&status==='draft')return ['submit'];
  if(role==='reviewer'&&status==='submitted')return ['review','request_changes'];
  if(role==='director'&&status==='reviewed')return ['approve','request_changes'];
  if(role==='director'&&status==='approved')return ['publish'];
  return [];
}
export function transitionError(analysis:Analysis,role:Persona,actorId:string,action:Transition,revision:number):string|null {
  if(analysis.revision!==revision)return 'revision_conflict';
  if(!permittedTransitions(role,analysis.status).includes(action))return 'transition_forbidden';
  if((action==='review'||action==='approve')&&analysis.prepared_by===actorId)return 'independent_review';
  if(action==='submit'&&analysis.checks.some(c=>c.severity==='blocking'&&!c.passed))return 'blocking_checks';
  return null;
}
export function csvExport(analysis:Analysis,companyCode:string):string {
  const cell=(value:string)=>{const safe=/^[\t\r\n]/.test(value)||/^[=+\-@]/.test(value.trimStart())?`'${value}`:value;return /[;"\r\n]/.test(safe)?`"${safe.replaceAll('"','""')}"`:safe;};
  const header='analysis_id;company_code;revision;status;source_sha256;account;label;category;debit;credit';
  const lines=analysis.rows.map(row=>[analysis.id,companyCode,String(analysis.revision),analysis.status,analysis.source.sha256,row.account,row.label,row.category,row.debit,row.credit].map(cell).join(';'));
  return '\uFEFF'+header+'\r\n'+lines.join('\r\n')+'\r\n';
}
