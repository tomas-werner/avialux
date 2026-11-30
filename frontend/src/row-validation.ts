import type {BalanceRow,Category} from './types';
import {cents,decimal} from './domain';
export const CATEGORIES:Category[]=['fixed_assets','inventory','receivables','cash','equity','stable_cca','payables','revenue','expenses'];
export interface RowIssue {code:'row_count'|'account'|'label'|'duplicate'|'category'|'amount'|'both_sides'|'missing_categories';row?:number;field?:string;categories?:Category[]}
export function validateRows(rows:BalanceRow[]):{rows:BalanceRow[]|null;issues:RowIssue[]}{
  const issues:RowIssue[]=[];const seen=new Set<string>();const categories=new Set<Category>();const normalized:BalanceRow[]=[];
  if(rows.length<1||rows.length>2000)issues.push({code:'row_count'});
  rows.forEach((source,index)=>{
    const row=index+1,account=source.account.trim(),label=source.label.trim();
    if(!account||account.length>40||/[\u0000-\u001f\u007f]/.test(account))issues.push({code:'account',row,field:'account'});
    if(!label||label.length>200||/[\u0000-\u001f\u007f]/.test(label))issues.push({code:'label',row,field:'label'});
    if(seen.has(account))issues.push({code:'duplicate',row,field:'account'});seen.add(account);
    if(!CATEGORIES.includes(source.category))issues.push({code:'category',row,field:'category'});else categories.add(source.category);
    const valid=(value:string)=>/^[0-9]{1,14}(?:\.[0-9]{1,2})?$/.test(value.trim());
    const debit=source.debit.trim(),credit=source.credit.trim();
    if(!valid(debit))issues.push({code:'amount',row,field:'debit'});
    if(!valid(credit))issues.push({code:'amount',row,field:'credit'});
    if(valid(debit)&&valid(credit)&&cents(debit)>0n&&cents(credit)>0n)issues.push({code:'both_sides',row});
    normalized.push({account,label,category:source.category,debit:valid(debit)?decimal(cents(debit)):debit,credit:valid(credit)?decimal(cents(credit)):credit});
  });
  const missing=CATEGORIES.filter(category=>!categories.has(category));if(missing.length)issues.push({code:'missing_categories',categories:missing});
  return {rows:issues.length?null:normalized,issues};
}
export function normalizedCsv(rows:BalanceRow[]):string {
  const cell=(v:string)=>/[;"\r\n]/.test(v)?`"${v.replaceAll('"','""')}"`:v;
  return 'account;label;category;debit;credit\r\n'+rows.map(row=>[row.account,row.label,row.category,row.debit,row.credit].map(cell).join(';')).join('\r\n')+'\r\n';
}
