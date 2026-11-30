import { Banknote, ChartNoAxesCombined, CircleCheck, Landmark, ShieldCheck, TrendingUp, Wallet } from 'lucide-react';
import type { Analysis } from '../types';
import { useAtlas } from '../context';
import { MetricCard, Money, Notice, Panel, SourceLine, WorkflowPanel } from '../components';
import { money, percent } from '../i18n';
import {cents,decimal} from '../domain';

export default function FinancialAnalysis({analysis}:{analysis:Analysis}){
  const {locale,t,copy}=useAtlas();const m=analysis.metrics;
  const assets=[
    {key:'fixed_assets',label:copy('Immobilisations','Fixed assets','أصول ثابتة'),color:'#183e52'},
    {key:'inventory',label:copy('Stocks','Inventory','مخزون'),color:'#259e91'},
    {key:'receivables',label:copy('Créances clients','Receivables','ذمم العملاء'),color:'#84c5b8'},
    {key:'cash',label:copy('Trésorerie','Cash','خزينة'),color:'#ccdbe0'},
  ].map(item=>{const exact=analysis.rows.filter(row=>row.category===item.key).reduce((s,row)=>s+cents(row.debit)-cents(row.credit),0n);return {...item,cents:exact,amount:decimal(exact),value:Number(exact)/100};});
  const exactTotal=assets.reduce((s,a)=>s+a.cents,0n),assetTotal=Number(exactTotal)/100,pieValid=exactTotal>0n&&assets.every(a=>a.cents>=0n);let cursor=0;
  const gradient=assets.map(item=>{const start=cursor;cursor+=assetTotal>0?item.value/assetTotal*100:0;return `${item.color} ${start}% ${cursor}%`;}).join(',');
  const maxIncome=Math.max(Number(m.revenue),Number(m.expenses),Math.abs(Number(m.result)),1);
  return <>
    <SourceLine analysis={analysis}/>
    <div className="metrics-grid financial-metrics">
      <MetricCard label={t('revenue')} value={<Money value={m.revenue} compact/>} icon={<ChartNoAxesCombined size={19}/>} detail={copy('Produits du lot importé','Income in imported batch','إيرادات الدفعة المستوردة')} accent/>
      <MetricCard label={t('result')} value={<Money value={m.result} compact/>} icon={<TrendingUp size={19}/>} detail={copy('Chiffre d’affaires − charges','Revenue − expenses','رقم المعاملات − المصاريف')}/>
      <MetricCard label={t('netCash')} value={<Money value={m.net_cash} compact/>} icon={<Wallet size={19}/>} detail={copy('Liquidité à la date du lot','Liquidity at the batch date','السيولة في تاريخ الدفعة')}/>
      <MetricCard label={t('netMargin')} value={percent(locale,m.net_margin)} unit="" icon={<Landmark size={19}/>} detail={copy('Résultat / chiffre d’affaires positif','Result / positive revenue','النتيجة / رقم معاملات موجب')}/>
    </div>
    <div className="analysis-charts">
      <Panel title={copy('Structure de l’actif','Asset structure','هيكل الأصول')} subtitle={copy('Composition à la date de la balance · MAD','Composition at the trial balance date · MAD','التركيب في تاريخ الميزان · MAD')}>
        <div className="asset-chart">{pieValid?<div className="donut" role="img" aria-label={copy('Répartition de l’actif, détaillée dans la légende.','Asset breakdown, detailed in the legend.','توزيع الأصول المفصّل في المفتاح.')} style={{background:assetTotal>0?`conic-gradient(${gradient})`:'var(--border)'}}><div><span>{t('totalAssets')}</span><strong>{money(locale,m.total_assets,true)}</strong><small>MAD</small></div></div>:<div className="chart-unavailable"><ShieldCheck size={24}/><strong>{copy('Répartition non représentable','Breakdown cannot be represented','لا يمكن تمثيل التوزيع')}</strong><small>{copy('Poste négatif ou total nul. Les montants restent affichés.','Negative item or zero total. Amounts remain visible.','عنصر سالب أو مجموع صفري. تبقى المبالغ معروضة.')}</small></div>}<div className="chart-legend">{assets.map(item=><div key={item.key}><span className="legend-dot" style={{background:item.color}}/><div><span>{item.label}</span><strong>{money(locale,item.amount)}<small> MAD</small></strong></div><span className="legend-percent">{pieValid?`${Math.round(item.value/assetTotal*100)}%`:'—'}</span></div>)}</div></div>
      </Panel>
      <Panel title={copy('Lecture de la performance','Performance overview','قراءة الأداء')} subtitle={copy('Valeurs du lot · aucune série historique simulée','Batch values · no simulated historical series','قيم الدفعة · دون سلسلة تاريخية مصطنعة')}>
        <div className="performance-chart">{[{label:t('revenue'),value:m.revenue,color:'navy'},{label:t('expenses'),value:m.expenses,color:'muted'},{label:t('result'),value:m.result,color:'teal'}].map(item=><div className="performance-row" key={item.label}><div><span>{item.label}</span><strong><Money value={item.value}/> <small>MAD</small></strong></div><div className="bar-track"><span className={`bar-fill bar-${item.color}`} style={{width:`${Math.max(0,Math.min(Math.abs(Number(item.value))/maxIncome*100,100))}%`}}/></div></div>)}<div className="performance-summary"><CircleCheck size={20}/><p>{copy('Le résultat est intégré aux capitaux propres du bilan simplifié.','The result is included in equity in the simplified balance sheet.','تُدرج النتيجة ضمن حقوق الملكية في الميزانية المبسطة.')}</p></div></div>
      </Panel>
    </div>
    <Panel title={copy('L’équilibre du financement','Funding balance','توازن التمويل')} subtitle={copy('Fonds de roulement − besoin en fonds de roulement = trésorerie nette','Working capital − working capital requirement = net cash','رأس المال العامل − احتياجات رأس المال العامل = صافي الخزينة')}>
      <div className="funding-equation"><div><span className="equation-tag">FRNG</span><span>{t('frng')}</span><strong><Money value={m.frng}/><small>MAD</small></strong></div><span className="equation-symbol">−</span><div><span className="equation-tag">BFR</span><span>{t('bfr')}</span><strong><Money value={m.bfr}/><small>MAD</small></strong></div><span className="equation-symbol">=</span><div className="equation-result"><span className="equation-tag">TN</span><span>{t('netCash')}</span><strong><Money value={m.net_cash}/><small>MAD</small></strong></div></div>
      <details className="formula-details"><summary>{copy('Comprendre les calculs et les hypothèses','Understand calculations and assumptions','فهم الحسابات والفرضيات')}</summary><div className="formula-grid"><div><strong>{t('equity')}</strong><p>{copy('Capital et réserves + résultat du lot','Capital and reserves + batch result','رأس المال والاحتياطيات + نتيجة الدفعة')}</p><Money value={m.equity}/></div><div><strong>FRNG</strong><p>{copy('Capitaux propres retraités + CCA stables − immobilisations','Adjusted equity + stable shareholder accounts − fixed assets','حقوق الملكية المعدلة + حسابات شركاء مستقرة − أصول ثابتة')}</p><Money value={m.frng}/></div><div><strong>BFR</strong><p>{copy('Stocks + créances − dettes d’exploitation','Inventory + receivables − operating payables','مخزون + ذمم مدينة − ديون التشغيل')}</p><Money value={m.bfr}/></div></div></details>
    </Panel>
    <Notice><ShieldCheck size={19}/><span>{copy('Périmètre pédagogique simplifié : le classement stable des CCA est une hypothèse fictive. Ces indicateurs ne constituent pas un ESG complet ni un diagnostic final.','Simplified educational scope: stable shareholder accounts are a fictional assumption. These metrics are not a complete statement of intermediate balances or a final diagnosis.','نطاق تعليمي مبسط: استقرار حسابات الشركاء فرضية افتراضية. هذه المؤشرات ليست جدولاً كاملاً للأرصدة الوسيطة أو تشخيصاً نهائياً.')}</span></Notice>
    <WorkflowPanel analysis={analysis}/>
  </>;
}
