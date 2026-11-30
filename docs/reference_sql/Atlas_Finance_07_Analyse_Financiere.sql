/* ATLAS FINANCE - Migration 07 : Analyse financière (PostgreSQL 15+, UTF-8).
   Dépend du socle 01 et du module 03. Le module 06 de retraitement dédié n'est
   pas requis : les versions financières approuvées du socle servent de source.
   Aucun chiffre fictif. Montants MAD, ratios en fractions (0.15 = 15%).
   NULL = non disponible/non calculable; zéro = valeur mesurée. Ne pas confondre.
   La présentation du socle est en valeurs nettes retraitées; ne pas la mélanger
   avec un bilan fonctionnel en valeurs brutes. Les compléments sont saisis par
   dossier et sourcés. Les comparaisons ne sont pas des consolidations de groupe.
*/
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE fa_axis (
 axis_code text PRIMARY KEY, label text NOT NULL, sort_order int NOT NULL UNIQUE
);
CREATE TABLE fa_question (
 question_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES fa_axis,
 sort_order int NOT NULL, label text NOT NULL, priority smallint NOT NULL CHECK(priority BETWEEN 1 AND 3),
 UNIQUE(axis_code,sort_order)
);
INSERT INTO fa_axis VALUES
('HIST','Analyse historique et comparative',1),
('ACT','Activité',2),
('SIG','Soldes intermédiaires de gestion',3),
('STRUCT','Structure financière',4),
('BFR','Cycle d’exploitation',5),
('CASH','Trésorerie',6),
('LIQ','Liquidité',7),
('SOLV','Solvabilité',8),
('RENT','Rentabilité',9),
('CAF','Autofinancement',10),
('FLOW','Flux de trésorerie',11),
('COST','Charges et coûts',12),
('CAPEX','Investissements',13),
('FUND','Financement et CCA',14),
('SYN','Benchmark et synthèse',15);
INSERT INTO fa_question VALUES
('HIST-01','HIST',1,'Périmètre et durée comparables',1),
('HIST-02','HIST',2,'Historique des versions validées',1),
('HIST-03','HIST',3,'Analyse horizontale bilan',1),
('HIST-04','HIST',4,'Analyse horizontale CPC',1),
('HIST-05','HIST',5,'Analyse verticale bilan',2),
('HIST-06','HIST',6,'Analyse verticale CPC',2),
('HIST-07','HIST',7,'Indices base 100',2),
('HIST-08','HIST',8,'CAGR et ruptures de tendance',2),
('ACT-01','ACT',1,'Chiffre d’affaires HT',1),
('ACT-02','ACT',2,'Croissance du CA',1),
('ACT-03','ACT',3,'Production de l’exercice',1),
('ACT-04','ACT',4,'Marge commerciale',1),
('ACT-05','ACT',5,'Effets prix volume mix',2),
('ACT-06','ACT',6,'CA par activité et client',2),
('ACT-07','ACT',7,'Saisonnalité',2),
('ACT-08','ACT',8,'Productivité par salarié',2),
('SIG-01','SIG',1,'Marge brute sur ventes en l’état',1),
('SIG-02','SIG',2,'Production et consommation',1),
('SIG-03','SIG',3,'Valeur ajoutée',1),
('SIG-04','SIG',4,'EBE',1),
('SIG-05','SIG',5,'Résultat d’exploitation',2),
('SIG-06','SIG',6,'Résultat financier',2),
('SIG-07','SIG',7,'Résultat courant et non courant',2),
('SIG-08','SIG',8,'Résultat net et cohérence du CPC',2),
('STRUCT-01','STRUCT',1,'Actifs immobilisés',1),
('STRUCT-02','STRUCT',2,'Ressources stables',1),
('STRUCT-03','STRUCT',3,'FRNG',1),
('STRUCT-04','STRUCT',4,'BFRE',1),
('STRUCT-05','STRUCT',5,'BFR hors exploitation',2),
('STRUCT-06','STRUCT',6,'BFR global',2),
('STRUCT-07','STRUCT',7,'Identité de trésorerie',2),
('STRUCT-08','STRUCT',8,'Couverture des emplois stables',2),
('BFR-01','BFR',1,'DSO',1),
('BFR-02','BFR',2,'DPO',1),
('BFR-03','BFR',3,'DIO',1),
('BFR-04','BFR',4,'Cycle de conversion',1),
('BFR-05','BFR',5,'BFR en jours de CA',2),
('BFR-06','BFR',6,'Variation du BFR',2),
('BFR-07','BFR',7,'Créances échues et douteuses',2),
('BFR-08','BFR',8,'Stocks et avances par projet',2),
('CASH-01','CASH',1,'Trésorerie brute',1),
('CASH-02','CASH',2,'Trésorerie nette',1),
('CASH-03','CASH',3,'Disponibilités bloquées',1),
('CASH-04','CASH',4,'Trésorerie libre',1),
('CASH-05','CASH',5,'Saisonnalité mensuelle',2),
('CASH-06','CASH',6,'Seuil de sécurité',2),
('CASH-07','CASH',7,'Cash burn et runway',2),
('CASH-08','CASH',8,'Excédent ou déficit de trésorerie',2),
('LIQ-01','LIQ',1,'Échéancier actif et passif à 12 mois',1),
('LIQ-02','LIQ',2,'Liquidité générale',1),
('LIQ-03','LIQ',3,'Liquidité réduite',1),
('LIQ-04','LIQ',4,'Liquidité immédiate',1),
('LIQ-05','LIQ',5,'Échéances à 30 jours',2),
('LIQ-06','LIQ',6,'Échéances à 90 jours',2),
('LIQ-07','LIQ',7,'Gap de liquidité',2),
('LIQ-08','LIQ',8,'Concentration des échéances',2),
('SOLV-01','SOLV',1,'Autonomie financière',1),
('SOLV-02','SOLV',2,'Endettement global',1),
('SOLV-03','SOLV',3,'Gearing hors CCA',1),
('SOLV-04','SOLV',4,'Gearing avec CCA',1),
('SOLV-05','SOLV',5,'Dette nette',2),
('SOLV-06','SOLV',6,'Dette nette sur EBE',2),
('SOLV-07','SOLV',7,'Couverture des intérêts',2),
('SOLV-08','SOLV',8,'Dette nette sur CAF',2),
('RENT-01','RENT',1,'Marge EBE',1),
('RENT-02','RENT',2,'Marge opérationnelle',1),
('RENT-03','RENT',3,'Marge nette',1),
('RENT-04','RENT',4,'ROE moyen',1),
('RENT-05','RENT',5,'ROA exploitation',2),
('RENT-06','RENT',6,'ROIC et NOPAT',2),
('RENT-07','RENT',7,'Rotation des actifs',2),
('RENT-08','RENT',8,'Décomposition DuPont et levier',2),
('CAF-01','CAF',1,'CAF et méthode de calcul',1),
('CAF-02','CAF',2,'Rapprochement CAF source',1),
('CAF-03','CAF',3,'CAF sur CA',1),
('CAF-04','CAF',4,'Dividendes',1),
('CAF-05','CAF',5,'Autofinancement après dividendes',2),
('CAF-06','CAF',6,'Taux de distribution',2),
('CAF-07','CAF',7,'Couverture CAPEX par CAF',2),
('CAF-08','CAF',8,'Durabilité de la CAF',2),
('FLOW-01','FLOW',1,'Flux opérationnels',1),
('FLOW-02','FLOW',2,'Flux d’investissement',1),
('FLOW-03','FLOW',3,'Flux de financement',1),
('FLOW-04','FLOW',4,'Variation nette de trésorerie',1),
('FLOW-05','FLOW',5,'Rapprochement ouverture clôture',2),
('FLOW-06','FLOW',6,'Free cash flow',2),
('FLOW-07','FLOW',7,'Conversion EBE en cash',2),
('FLOW-08','FLOW',8,'Flux récurrents et exceptionnels',2),
('COST-01','COST',1,'Achats consommés',1),
('COST-02','COST',2,'Charges externes',1),
('COST-03','COST',3,'Charges de personnel',1),
('COST-04','COST',4,'Charges fixes',1),
('COST-05','COST',5,'Charges variables',2),
('COST-06','COST',6,'Marge contributive',2),
('COST-07','COST',7,'Seuil de rentabilité',2),
('COST-08','COST',8,'Marge de sécurité',2),
('CAPEX-01','CAPEX',1,'CAPEX historique',1),
('CAPEX-02','CAPEX',2,'CAPEX sur CA',1),
('CAPEX-03','CAPEX',3,'CAPEX de maintenance',1),
('CAPEX-04','CAPEX',4,'CAPEX de croissance',1),
('CAPEX-05','CAPEX',5,'Dotations aux amortissements',2),
('CAPEX-06','CAPEX',6,'Couverture des investissements',2),
('CAPEX-07','CAPEX',7,'Évolution des actifs productifs',2),
('CAPEX-08','CAPEX',8,'Rentabilité des projets',2),
('FUND-01','FUND',1,'Dette bancaire et autres dettes financières',1),
('FUND-02','FUND',2,'CCA stables et exigibles',1),
('FUND-03','FUND',3,'Conventions et blocages CCA',1),
('FUND-04','FUND',4,'Apports et remboursements CCA',1),
('FUND-05','FUND',5,'Financements intragroupe',2),
('FUND-06','FUND',6,'Échéancier de dette',2),
('FUND-07','FUND',7,'DSCR historique',2),
('FUND-08','FUND',8,'Coût et dépendance du financement',2),
('SYN-01','SYN',1,'Comparables de même secteur',1),
('SYN-02','SYN',2,'Périmètre et unités du benchmark',1),
('SYN-03','SYN',3,'Écarts de croissance',1),
('SYN-04','SYN',4,'Écarts de rentabilité',1),
('SYN-05','SYN',5,'Écarts de liquidité et structure',2),
('SYN-06','SYN',6,'Signaux d’alerte',2),
('SYN-07','SYN',7,'Limites et réserves',2),
('SYN-08','SYN',8,'Synthèse chiffrée pour le diagnostic',2);

CREATE TABLE fa_dossier (
 dossier_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year int NOT NULL, version_no int NOT NULL CHECK(version_no>0),
 financial_version_id bigint NOT NULL, accounting_review_id bigint NOT NULL,
 prior_financial_version_id bigint, comparison_note text,
 status review_status NOT NULL DEFAULT 'draft', prepared_by bigint NOT NULL REFERENCES app_user,
 reviewed_by bigint REFERENCES app_user, reviewed_at timestamptz, review_note text,
 conclusion text, created_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(company_code,dossier_id), UNIQUE(company_code,fiscal_year,version_no),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 FOREIGN KEY(company_code,financial_version_id) REFERENCES financial_version(company_code,version_id),
 FOREIGN KEY(company_code,prior_financial_version_id) REFERENCES financial_version(company_code,version_id),
 FOREIGN KEY(company_code,fiscal_year,accounting_review_id) REFERENCES accounting_review(company_code,fiscal_year,review_id),
 CHECK(reviewed_by IS NULL OR reviewed_by<>prepared_by)
);
CREATE UNIQUE INDEX fa_one_approved ON fa_dossier(company_code,fiscal_year) WHERE status='approved';
CREATE TABLE fa_answer (
 company_code text NOT NULL, dossier_id bigint NOT NULL, question_code text NOT NULL REFERENCES fa_question,
 status text NOT NULL DEFAULT 'todo' CHECK(status IN ('todo','in_progress','answered','na')),
 finding text, source_note text, recommendation text,
 PRIMARY KEY(dossier_id,question_code), FOREIGN KEY(company_code,dossier_id) REFERENCES fa_dossier(company_code,dossier_id),
 CHECK(status NOT IN ('answered','na') OR nullif(btrim(finding),'') IS NOT NULL),
 CHECK(status<>'answered' OR nullif(btrim(source_note),'') IS NOT NULL)
);
-- Valeurs supplémentaires distinctes des agrégats du socle. Unités documentées.
CREATE TABLE fa_input_catalog (
 input_code text PRIMARY KEY, label text NOT NULL, unit text NOT NULL CHECK(unit IN ('MAD','count','fraction')),
 nonnegative boolean NOT NULL DEFAULT true
);
INSERT INTO fa_input_catalog VALUES
('merch_sales','Ventes de marchandises HT','MAD',true),
('merch_cost','Coût marchandises revendues HT','MAD',true),
('avg_staff','Effectif moyen','count',true),
('blocked_cash','Disponibilités bloquées incluses dans cash_assets','MAD',true),
('cash_floor','Trésorerie libre minimale','MAD',true),
('monthly_burn','Consommation nette mensuelle moyenne positive','MAD',true),
('short_assets','Actifs mobilisables à 12 mois y compris stocks réalisables, hors disponibilités bloquées','MAD',true),
('short_quick','Actifs mobilisables à 12 mois hors stocks','MAD',true),
('short_debt','Dettes exigibles à 12 mois dont CCA exigibles','MAD',true),
('inflow30','Encaissements attendus 30 jours hors trésorerie initiale','MAD',true),
('outflow30','Décaissements exigibles 30 jours','MAD',true),
('inflow90','Encaissements attendus 90 jours hors trésorerie initiale','MAD',true),
('outflow90','Décaissements exigibles 90 jours','MAD',true),
('overdue_ar','Créances clients échues TTC périmètre identique','MAD',true),
('doubtful_ar','Créances douteuses TTC périmètre identique','MAD',true),
('variable_cost','Charges variables selon périmètre analytique','MAD',true),
('fixed_cost','Charges fixes selon même périmètre','MAD',true),
('depreciation','Dotations aux amortissements','MAD',true),
('capex_maintenance','CAPEX maintenance inclus dans CAPEX total','MAD',true),
('capex_growth','CAPEX croissance inclus dans CAPEX total','MAD',true),
('nopat','Résultat opérationnel après impôt normalisé','MAD',false),
('avg_invested_capital','Capitaux investis moyens selon convention','MAD',true),
('cfads','Flux disponible pour service dette bancaire hors service dette','MAD',false),
('bank_principal','Principal bancaire payé sur période','MAD',true),
('bank_interest_paid','Intérêts bancaires payés sur période','MAD',true),
('cca_in','Apports CCA sur période','MAD',true),
('cca_out','Remboursements CCA sur période','MAD',true),
('cash_bank_debt','Dette bancaire incluse dans dette financière du socle','MAD',true),
('caf_reconstructed','CAF reconstituée selon ESG','MAD',false);
CREATE TABLE fa_input (
 company_code text NOT NULL, dossier_id bigint NOT NULL, input_code text NOT NULL REFERENCES fa_input_catalog,
 value numeric(24,8) NOT NULL, source_note text NOT NULL CHECK(length(btrim(source_note))>0),
 document_id bigint, PRIMARY KEY(dossier_id,input_code),
 FOREIGN KEY(company_code,dossier_id) REFERENCES fa_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE fa_evidence (
 company_code text NOT NULL, dossier_id bigint NOT NULL, question_code text NOT NULL,
 document_id bigint NOT NULL, note text,
 PRIMARY KEY(dossier_id,question_code,document_id),
 FOREIGN KEY(company_code,dossier_id) REFERENCES fa_dossier(company_code,dossier_id),
 FOREIGN KEY(dossier_id,question_code) REFERENCES fa_answer(dossier_id,question_code),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE fa_month_cash (
 company_code text NOT NULL, dossier_id bigint NOT NULL, month_start date NOT NULL CHECK(extract(day FROM month_start)=1),
 opening_cash numeric(20,2) NOT NULL, inflows numeric(20,2) NOT NULL CHECK(inflows>=0),
 outflows numeric(20,2) NOT NULL CHECK(outflows>=0), actual_closing_cash numeric(20,2) NOT NULL,
 source_note text NOT NULL CHECK(length(btrim(source_note))>0), PRIMARY KEY(dossier_id,month_start),
 FOREIGN KEY(company_code,dossier_id) REFERENCES fa_dossier(company_code,dossier_id)
);
CREATE TABLE fa_metric_catalog (
 metric_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES fa_axis,
 label text NOT NULL, unit text NOT NULL, formula_note text NOT NULL,
 higher_better boolean, sort_order int NOT NULL UNIQUE
);
CREATE TABLE fa_benchmark (
 company_code text NOT NULL, dossier_id bigint NOT NULL, metric_code text NOT NULL REFERENCES fa_metric_catalog,
 comparator text NOT NULL, peer_value numeric NOT NULL, unit text NOT NULL,
 reference_date date NOT NULL, comparison_basis text NOT NULL CHECK(length(btrim(comparison_basis))>0),
 source_id bigint NOT NULL REFERENCES source_reference, sample_size int CHECK(sample_size>0),
 comparable boolean NOT NULL DEFAULT false, PRIMARY KEY(dossier_id,metric_code,comparator),
 FOREIGN KEY(company_code,dossier_id) REFERENCES fa_dossier(company_code,dossier_id)
);
CREATE FUNCTION fa_div(n numeric,d numeric) RETURNS numeric LANGUAGE sql IMMUTABLE STRICT AS $$
 SELECT CASE WHEN d>0 THEN n/d END
$$;
CREATE VIEW v_fa_base WITH (security_invoker=true) AS
SELECT d.dossier_id,d.accounting_review_id,d.version_no AS dossier_version,d.status AS analysis_status,
 k.*,v.basis,p.start_date,p.end_date, i.*
FROM fa_dossier d JOIN v_financial_kpis k ON k.company_code=d.company_code AND k.version_id=d.financial_version_id
JOIN financial_version v ON v.version_id=k.version_id
JOIN fiscal_period p ON p.company_code=d.company_code AND p.fiscal_year=d.fiscal_year
LEFT JOIN LATERAL (SELECT
 max(value) FILTER(WHERE input_code='merch_sales') AS merch_sales,
 max(value) FILTER(WHERE input_code='merch_cost') AS merch_cost,
 max(value) FILTER(WHERE input_code='avg_staff') AS avg_staff,
 max(value) FILTER(WHERE input_code='blocked_cash') AS blocked_cash,
 max(value) FILTER(WHERE input_code='cash_floor') AS cash_floor,
 max(value) FILTER(WHERE input_code='monthly_burn') AS monthly_burn,
 max(value) FILTER(WHERE input_code='short_assets') AS short_assets,
 max(value) FILTER(WHERE input_code='short_quick') AS short_quick,
 max(value) FILTER(WHERE input_code='short_debt') AS short_debt,
 max(value) FILTER(WHERE input_code='inflow30') AS inflow30,
 max(value) FILTER(WHERE input_code='outflow30') AS outflow30,
 max(value) FILTER(WHERE input_code='inflow90') AS inflow90,
 max(value) FILTER(WHERE input_code='outflow90') AS outflow90,
 max(value) FILTER(WHERE input_code='overdue_ar') AS overdue_ar,
 max(value) FILTER(WHERE input_code='doubtful_ar') AS doubtful_ar,
 max(value) FILTER(WHERE input_code='variable_cost') AS variable_cost,
 max(value) FILTER(WHERE input_code='fixed_cost') AS fixed_cost,
 max(value) FILTER(WHERE input_code='depreciation') AS depreciation,
 max(value) FILTER(WHERE input_code='capex_maintenance') AS capex_maintenance,
 max(value) FILTER(WHERE input_code='capex_growth') AS capex_growth,
 max(value) FILTER(WHERE input_code='nopat') AS nopat,
 max(value) FILTER(WHERE input_code='avg_invested_capital') AS avg_invested_capital,
 max(value) FILTER(WHERE input_code='cfads') AS cfads,
 max(value) FILTER(WHERE input_code='bank_principal') AS bank_principal,
 max(value) FILTER(WHERE input_code='bank_interest_paid') AS bank_interest_paid,
 max(value) FILTER(WHERE input_code='cca_in') AS cca_in,
 max(value) FILTER(WHERE input_code='cca_out') AS cca_out,
 max(value) FILTER(WHERE input_code='cash_bank_debt') AS cash_bank_debt,
 max(value) FILTER(WHERE input_code='caf_reconstructed') AS caf_reconstructed
 FROM fa_input WHERE dossier_id=d.dossier_id) i ON true;
INSERT INTO fa_metric_catalog VALUES
('revenue','ACT','Chiffre d’affaires HT','MAD','revenue_ht',NULL,1),
('production','ACT','Production','MAD','production',NULL,2),
('trade_margin','ACT','Marge commerciale','MAD','trade_margin',NULL,3),
('trade_markup','ACT','Taux de marge commerciale','fraction','fa_div(trade_margin,merch_cost)',NULL,4),
('trade_margin_rate','ACT','Taux de marque','fraction','fa_div(trade_margin,merch_sales)',NULL,5),
('revenue_staff','ACT','CA par salarié','MAD/salarié','fa_div(revenue_ht,avg_staff)',NULL,6),
('va_staff','ACT','VA par salarié','MAD/salarié','fa_div(value_added,avg_staff)',NULL,7),
('external_consumption','SIG','Consommation externe','MAD','external_consumption',NULL,8),
('va','SIG','Valeur ajoutée','MAD','value_added',NULL,9),
('ebe','SIG','EBE','MAD','ebe',NULL,10),
('operating_income','SIG','Résultat exploitation','MAD','operating_income',NULL,11),
('financial_income','SIG','Résultat financier','MAD','financial_income',NULL,12),
('current_income','SIG','Résultat courant','MAD','operating_income+financial_income',NULL,13),
('noncurrent_income','SIG','Résultat non courant','MAD','noncurrent_income',NULL,14),
('pretax_income','SIG','Résultat avant impôt','MAD','operating_income+financial_income+noncurrent_income',NULL,15),
('net_income','SIG','Résultat net','MAD','net_income',NULL,16),
('total_assets','STRUCT','Total actif','MAD','total_assets',NULL,17),
('total_liabilities','STRUCT','Total passif','MAD','total_liabilities',NULL,18),
('equity','STRUCT','Capitaux propres','MAD','equity',NULL,19),
('stable_resources','STRUCT','Ressources stables','MAD','equity+stable_financial_debt+stable_cca+other_stable_liabilities',NULL,20),
('fixed_assets','STRUCT','Emplois stables nets','MAD','fixed_assets_net',NULL,21),
('frng','STRUCT','FRNG','MAD','frng',NULL,22),
('bfre','STRUCT','BFRE','MAD','bfr_operating',NULL,23),
('bfrhe','STRUCT','BFR hors exploitation','MAD','bfr_nonoperating',NULL,24),
('bfr','STRUCT','BFR global','MAD','bfr_total',NULL,25),
('stable_coverage','STRUCT','Couverture emplois stables','fraction','fa_div(equity+stable_financial_debt+stable_cca+other_stable_liabilities,fixed_assets_net)',true,26),
('dso','BFR','DSO','days','dso_days',NULL,27),
('dpo','BFR','DPO','days','dpo_days',NULL,28),
('dio','BFR','DIO (proxy achats consommés)','days','dio_days',NULL,29),
('ccc','BFR','Cycle conversion cash','days','cash_conversion_days',NULL,30),
('bfr_days','BFR','BFR en jours de CA','days','fa_div(bfr_total*period_days,revenue_ht)',NULL,31),
('stock_turnover','BFR','Rotation des stocks (proxy)','fraction','fa_div(purchases_consumed_ht,(opening_inventory+inventory)/2)',NULL,32),
('overdue_rate','BFR','Taux de créances échues','fraction','fa_div(overdue_ar,customer_receivables_ttc)',false,33),
('doubtful_rate','BFR','Taux de créances douteuses','fraction','fa_div(doubtful_ar,customer_receivables_ttc)',false,34),
('cash_gross','CASH','Trésorerie brute','MAD','cash_assets',NULL,35),
('cash_net','CASH','Trésorerie nette','MAD','net_cash',NULL,36),
('cash_free','CASH','Trésorerie libre','MAD','cash_assets-blocked_cash',NULL,37),
('cash_headroom','CASH','Marge au-dessus du seuil cash','MAD','cash_assets-blocked_cash-cash_floor',NULL,38),
('runway','CASH','Autonomie en mois','months','fa_div(cash_assets-blocked_cash,monthly_burn)',NULL,39),
('current_ratio','LIQ','Liquidité générale à 12 mois','fraction','fa_div(short_assets,short_debt)',true,40),
('quick_ratio','LIQ','Liquidité réduite à 12 mois','fraction','fa_div(short_quick,short_debt)',true,41),
('cash_ratio','LIQ','Liquidité immédiate','fraction','fa_div(cash_assets-blocked_cash,short_debt)',true,42),
('current_ratio_proxy','LIQ','Liquidité fonctionnelle indicative','fraction','fa_div(current_assets,current_liabilities)',true,43),
('gap30','LIQ','Gap de liquidité 30 jours','MAD','cash_assets-blocked_cash+inflow30-outflow30',NULL,44),
('gap90','LIQ','Gap de liquidité 90 jours','MAD','cash_assets-blocked_cash+inflow90-outflow90',NULL,45),
('autonomy','SOLV','Autonomie financière','fraction','autonomy',true,46),
('debt_total_ratio','SOLV','Dettes totales / actif','fraction','fa_div(total_liabilities-equity,total_assets)',false,47),
('gearing_excl_cca','SOLV','Gearing hors CCA','fraction','gearing_excl_cca',false,48),
('gearing_incl_cca','SOLV','Gearing avec CCA','fraction','gearing_incl_cca',false,49),
('interest_coverage','SOLV','Couverture intérêts','fraction','interest_coverage',true,50),
('netdebt_ebe','SOLV','Dette nette hors CCA / EBE','fraction','fa_div(financial_debt_excl_cca-(cash_assets-blocked_cash),ebe)',false,51),
('netdebt_caf','SOLV','Dette nette hors CCA / CAF','fraction','CASE WHEN financial_debt_excl_cca-(cash_assets-blocked_cash)>=0 THEN fa_div(financial_debt_excl_cca-(cash_assets-blocked_cash),caf) END',false,52),
('netdebt','SOLV','Dette nette hors CCA','MAD','financial_debt_excl_cca-(cash_assets-blocked_cash)',NULL,53),
('ebe_margin','RENT','Marge EBE','fraction','ebe_margin',true,54),
('operating_margin','RENT','Marge opérationnelle','fraction','operating_margin',true,55),
('net_margin','RENT','Marge nette','fraction','net_margin',true,56),
('roe','RENT','ROE moyen','fraction','roe_avg',true,57),
('roa','RENT','ROA exploitation','fraction','roa_operating_avg',true,58),
('roic','RENT','ROIC','fraction','fa_div(nopat,avg_invested_capital)',true,59),
('asset_turnover','RENT','Rotation actif','fraction','fa_div(revenue_ht,(opening_total_assets+total_assets)/2)',true,60),
('equity_multiplier','RENT','Multiplicateur capitaux propres','fraction','fa_div((opening_total_assets+total_assets)/2,(opening_equity+equity)/2)',NULL,61),
('dupont_roe','RENT','ROE DuPont','fraction','net_margin*fa_div(revenue_ht,(opening_total_assets+total_assets)/2)*fa_div((opening_total_assets+total_assets)/2,(opening_equity+equity)/2)',true,62),
('caf','CAF','CAF','MAD','caf',NULL,63),
('dividends','CAF','Dividendes','MAD','dividends',NULL,64),
('retained_caf','CAF','Autofinancement après dividendes','MAD','retained_caf',NULL,65),
('caf_margin','CAF','CAF / CA','fraction','fa_div(caf,revenue_ht)',NULL,66),
('payout','CAF','Dividendes / résultat net','fraction','fa_div(dividends,net_income)',NULL,67),
('caf_capex','CAF','CAF / CAPEX','fraction','fa_div(caf,capex)',NULL,68),
('ocf','FLOW','Flux opérationnels','MAD','operating_cashflow',NULL,69),
('icf','FLOW','Flux investissement','MAD','investing_cashflow',NULL,70),
('fin_cf','FLOW','Flux financement','MAD','financing_cashflow',NULL,71),
('cash_change','FLOW','Variation de trésorerie','MAD','operating_cashflow+investing_cashflow+financing_cashflow',NULL,72),
('fcf','FLOW','FCF simplifié','MAD','free_cashflow_proxy',NULL,73),
('cash_ebe','FLOW','Conversion EBE en cash','fraction','fa_div(operating_cashflow,ebe)',NULL,74),
('purchases','COST','Achats consommés','MAD','purchases_consumed_ht',NULL,75),
('personnel','COST','Charges personnel','MAD','personnel_costs',NULL,76),
('personnel_rate','COST','Personnel / CA','fraction','fa_div(personnel_costs,revenue_ht)',NULL,77),
('purchases_rate','COST','Achats / CA','fraction','fa_div(purchases_consumed_ht,revenue_ht)',NULL,78),
('fixed_cost','COST','Charges fixes','MAD','fixed_cost',NULL,79),
('variable_cost','COST','Charges variables','MAD','variable_cost',NULL,80),
('contribution','COST','Marge contributive','MAD','revenue_ht-variable_cost',NULL,81),
('contribution_rate','COST','Taux de marge contributive','fraction','fa_div(revenue_ht-variable_cost,revenue_ht)',NULL,82),
('breakeven','COST','Seuil de rentabilité','MAD','fa_div(fixed_cost,fa_div(revenue_ht-variable_cost,revenue_ht))',NULL,83),
('safety_margin','COST','Marge de sécurité','fraction','fa_div(revenue_ht-fa_div(fixed_cost,fa_div(revenue_ht-variable_cost,revenue_ht)),revenue_ht)',NULL,84),
('capex','CAPEX','CAPEX','MAD','capex',NULL,85),
('capex_rate','CAPEX','CAPEX / CA','fraction','fa_div(capex,revenue_ht)',NULL,86),
('capex_maintenance','CAPEX','CAPEX maintenance','MAD','capex_maintenance',NULL,87),
('capex_growth','CAPEX','CAPEX croissance','MAD','capex_growth',NULL,88),
('depreciation','CAPEX','Amortissements','MAD','depreciation',NULL,89),
('capex_depr','CAPEX','CAPEX / amortissements','fraction','fa_div(capex,depreciation)',NULL,90),
('debt_excl_cca','FUND','Dette financière hors CCA','MAD','financial_debt_excl_cca',NULL,91),
('debt_incl_cca','FUND','Dette financière avec CCA','MAD','financing_debt_incl_cca',NULL,92),
('bank_debt','FUND','Dette bancaire documentée','MAD','cash_bank_debt',NULL,93),
('cca_total','FUND','CCA total','MAD','stable_cca+callable_cca',NULL,94),
('cca_stable','FUND','CCA stable','MAD','stable_cca',NULL,95),
('cca_callable','FUND','CCA exigible','MAD','callable_cca',NULL,96),
('cca_dependency','FUND','CCA / total passif','fraction','fa_div(stable_cca+callable_cca,total_liabilities)',NULL,97),
('cca_in','FUND','Apports CCA','MAD','cca_in',NULL,98),
('cca_out','FUND','Remboursements CCA','MAD','cca_out',NULL,99),
('dscr','FUND','DSCR bancaire historique','fraction','fa_div(cfads,bank_principal+bank_interest_paid)',NULL,100);
CREATE VIEW v_fa_metrics WITH (security_invoker=true) AS
SELECT b.company_code,b.fiscal_year,b.dossier_id,b.version_id,b.analysis_status,
 m.metric_code,c.axis_code,c.label,c.unit,c.sort_order,m.value,
 CASE WHEN m.value IS NULL THEN 'not_calculable' ELSE 'available' END AS availability
FROM v_fa_base b CROSS JOIN LATERAL (VALUES
 ('revenue',(revenue_ht)::numeric),
 ('production',(production)::numeric),
 ('trade_margin',(trade_margin)::numeric),
 ('trade_markup',(fa_div(trade_margin,merch_cost))::numeric),
 ('trade_margin_rate',(fa_div(trade_margin,merch_sales))::numeric),
 ('revenue_staff',(fa_div(revenue_ht,avg_staff))::numeric),
 ('va_staff',(fa_div(value_added,avg_staff))::numeric),
 ('external_consumption',(external_consumption)::numeric),
 ('va',(value_added)::numeric),
 ('ebe',(ebe)::numeric),
 ('operating_income',(operating_income)::numeric),
 ('financial_income',(financial_income)::numeric),
 ('current_income',(operating_income+financial_income)::numeric),
 ('noncurrent_income',(noncurrent_income)::numeric),
 ('pretax_income',(operating_income+financial_income+noncurrent_income)::numeric),
 ('net_income',(net_income)::numeric),
 ('total_assets',(total_assets)::numeric),
 ('total_liabilities',(total_liabilities)::numeric),
 ('equity',(equity)::numeric),
 ('stable_resources',(equity+stable_financial_debt+stable_cca+other_stable_liabilities)::numeric),
 ('fixed_assets',(fixed_assets_net)::numeric),
 ('frng',(frng)::numeric),
 ('bfre',(bfr_operating)::numeric),
 ('bfrhe',(bfr_nonoperating)::numeric),
 ('bfr',(bfr_total)::numeric),
 ('stable_coverage',(fa_div(equity+stable_financial_debt+stable_cca+other_stable_liabilities,fixed_assets_net))::numeric),
 ('dso',(dso_days)::numeric),
 ('dpo',(dpo_days)::numeric),
 ('dio',(dio_days)::numeric),
 ('ccc',(cash_conversion_days)::numeric),
 ('bfr_days',(fa_div(bfr_total*period_days,revenue_ht))::numeric),
 ('stock_turnover',(fa_div(purchases_consumed_ht,(opening_inventory+inventory)/2))::numeric),
 ('overdue_rate',(fa_div(overdue_ar,customer_receivables_ttc))::numeric),
 ('doubtful_rate',(fa_div(doubtful_ar,customer_receivables_ttc))::numeric),
 ('cash_gross',(cash_assets)::numeric),
 ('cash_net',(net_cash)::numeric),
 ('cash_free',(cash_assets-blocked_cash)::numeric),
 ('cash_headroom',(cash_assets-blocked_cash-cash_floor)::numeric),
 ('runway',(fa_div(cash_assets-blocked_cash,monthly_burn))::numeric),
 ('current_ratio',(fa_div(short_assets,short_debt))::numeric),
 ('quick_ratio',(fa_div(short_quick,short_debt))::numeric),
 ('cash_ratio',(fa_div(cash_assets-blocked_cash,short_debt))::numeric),
 ('current_ratio_proxy',(fa_div(current_assets,current_liabilities))::numeric),
 ('gap30',(cash_assets-blocked_cash+inflow30-outflow30)::numeric),
 ('gap90',(cash_assets-blocked_cash+inflow90-outflow90)::numeric),
 ('autonomy',(autonomy)::numeric),
 ('debt_total_ratio',(fa_div(total_liabilities-equity,total_assets))::numeric),
 ('gearing_excl_cca',(gearing_excl_cca)::numeric),
 ('gearing_incl_cca',(gearing_incl_cca)::numeric),
 ('interest_coverage',(interest_coverage)::numeric),
 ('netdebt_ebe',(fa_div(financial_debt_excl_cca-(cash_assets-blocked_cash),ebe))::numeric),
 ('netdebt_caf',(CASE WHEN financial_debt_excl_cca-(cash_assets-blocked_cash)>=0 THEN fa_div(financial_debt_excl_cca-(cash_assets-blocked_cash),caf) END)::numeric),
 ('netdebt',(financial_debt_excl_cca-(cash_assets-blocked_cash))::numeric),
 ('ebe_margin',(ebe_margin)::numeric),
 ('operating_margin',(operating_margin)::numeric),
 ('net_margin',(net_margin)::numeric),
 ('roe',(roe_avg)::numeric),
 ('roa',(roa_operating_avg)::numeric),
 ('roic',(fa_div(nopat,avg_invested_capital))::numeric),
 ('asset_turnover',(fa_div(revenue_ht,(opening_total_assets+total_assets)/2))::numeric),
 ('equity_multiplier',(fa_div((opening_total_assets+total_assets)/2,(opening_equity+equity)/2))::numeric),
 ('dupont_roe',(net_margin*fa_div(revenue_ht,(opening_total_assets+total_assets)/2)*fa_div((opening_total_assets+total_assets)/2,(opening_equity+equity)/2))::numeric),
 ('caf',(caf)::numeric),
 ('dividends',(dividends)::numeric),
 ('retained_caf',(retained_caf)::numeric),
 ('caf_margin',(fa_div(caf,revenue_ht))::numeric),
 ('payout',(fa_div(dividends,net_income))::numeric),
 ('caf_capex',(fa_div(caf,capex))::numeric),
 ('ocf',(operating_cashflow)::numeric),
 ('icf',(investing_cashflow)::numeric),
 ('fin_cf',(financing_cashflow)::numeric),
 ('cash_change',(operating_cashflow+investing_cashflow+financing_cashflow)::numeric),
 ('fcf',(free_cashflow_proxy)::numeric),
 ('cash_ebe',(fa_div(operating_cashflow,ebe))::numeric),
 ('purchases',(purchases_consumed_ht)::numeric),
 ('personnel',(personnel_costs)::numeric),
 ('personnel_rate',(fa_div(personnel_costs,revenue_ht))::numeric),
 ('purchases_rate',(fa_div(purchases_consumed_ht,revenue_ht))::numeric),
 ('fixed_cost',(fixed_cost)::numeric),
 ('variable_cost',(variable_cost)::numeric),
 ('contribution',(revenue_ht-variable_cost)::numeric),
 ('contribution_rate',(fa_div(revenue_ht-variable_cost,revenue_ht))::numeric),
 ('breakeven',(fa_div(fixed_cost,fa_div(revenue_ht-variable_cost,revenue_ht)))::numeric),
 ('safety_margin',(fa_div(revenue_ht-fa_div(fixed_cost,fa_div(revenue_ht-variable_cost,revenue_ht)),revenue_ht))::numeric),
 ('capex',(capex)::numeric),
 ('capex_rate',(fa_div(capex,revenue_ht))::numeric),
 ('capex_maintenance',(capex_maintenance)::numeric),
 ('capex_growth',(capex_growth)::numeric),
 ('depreciation',(depreciation)::numeric),
 ('capex_depr',(fa_div(capex,depreciation))::numeric),
 ('debt_excl_cca',(financial_debt_excl_cca)::numeric),
 ('debt_incl_cca',(financing_debt_incl_cca)::numeric),
 ('bank_debt',(cash_bank_debt)::numeric),
 ('cca_total',(stable_cca+callable_cca)::numeric),
 ('cca_stable',(stable_cca)::numeric),
 ('cca_callable',(callable_cca)::numeric),
 ('cca_dependency',(fa_div(stable_cca+callable_cca,total_liabilities))::numeric),
 ('cca_in',(cca_in)::numeric),
 ('cca_out',(cca_out)::numeric),
 ('dscr',(fa_div(cfads,bank_principal+bank_interest_paid))::numeric)
) m(metric_code,value) JOIN fa_metric_catalog c USING(metric_code);

-- Analyse verticale et horizontale sur les agrégats du socle. Le comparatif
-- utilise une version antérieure explicitement choisie; pas de mélange de versions.
CREATE VIEW v_fa_trends WITH (security_invoker=true) AS
SELECT b.company_code,b.fiscal_year,b.dossier_id,b.version_id,old.version_id AS prior_version_id,
 x.metric_code,x.current_value,x.prior_value,
 CASE WHEN cmp.ok THEN x.current_value-x.prior_value END AS change_mad,
 CASE WHEN cmp.ok THEN fa_div(x.current_value-x.prior_value,x.prior_value) END AS growth_fraction,
 CASE WHEN cmp.ok THEN 100*fa_div(x.current_value,x.prior_value) END AS index_base_100,
 cmp.ok AS comparable
FROM v_fa_base b JOIN fa_dossier d USING(dossier_id)
LEFT JOIN v_financial_kpis old ON old.version_id=d.prior_financial_version_id AND old.company_code=b.company_code
LEFT JOIN financial_version ov ON ov.version_id=old.version_id
LEFT JOIN fiscal_period op ON op.company_code=old.company_code AND op.fiscal_year=old.fiscal_year
CROSS JOIN LATERAL (SELECT coalesce(old.fiscal_year=b.fiscal_year-1 AND ov.basis=b.basis
 AND old.period_status='closed' AND b.period_status='closed'
 AND b.start_date=(op.start_date+interval '1 year')::date
 AND b.end_date=(op.end_date+interval '1 year')::date,false) AS ok) cmp
CROSS JOIN LATERAL (VALUES
 ('revenue',b.revenue_ht,old.revenue_ht),('production',b.production,old.production),
 ('va',b.value_added,old.value_added),('ebe',b.ebe,old.ebe),('operating_income',b.operating_income,old.operating_income),
 ('net_income',b.net_income,old.net_income),('caf',b.caf,old.caf),('frng',b.frng,old.frng),
 ('bfr',b.bfr_total,old.bfr_total),('cash_net',b.net_cash,old.net_cash),('total_assets',b.total_assets,old.total_assets),
 ('equity',b.equity,old.equity),('capex',b.capex,old.capex),('cca_total',b.stable_cca+b.callable_cca,old.stable_cca+old.callable_cca)
) x(metric_code,current_value,prior_value);
CREATE VIEW v_fa_common_size WITH (security_invoker=true) AS
SELECT b.company_code,b.fiscal_year,b.dossier_id,x.statement,x.line_code,x.amount,x.denominator,
 fa_div(x.amount,x.denominator) AS share_fraction
FROM v_fa_base b CROSS JOIN LATERAL (VALUES
 ('BILAN_ACTIF','fixed_assets',b.fixed_assets_net,b.total_assets),('BILAN_ACTIF','inventory',b.inventory,b.total_assets),
 ('BILAN_ACTIF','operating_receivables',b.operating_receivables,b.total_assets),('BILAN_ACTIF','nonoperating_assets',b.nonoperating_assets,b.total_assets),
 ('BILAN_ACTIF','cash_assets',b.cash_assets,b.total_assets),('BILAN_PASSIF','equity',b.equity,b.total_assets),
 ('BILAN_PASSIF','stable_debt',b.stable_financial_debt,b.total_assets),('BILAN_PASSIF','stable_cca',b.stable_cca,b.total_assets),
 ('BILAN_PASSIF','other_stable_liabilities',b.other_stable_liabilities,b.total_assets),('BILAN_PASSIF','operating_payables',b.operating_payables,b.total_assets),
 ('BILAN_PASSIF','nonoperating_liabilities',b.nonoperating_liabilities,b.total_assets),('BILAN_PASSIF','callable_cca',b.callable_cca,b.total_assets),
 ('BILAN_PASSIF','cash_liabilities',b.cash_liabilities,b.total_assets),('CPC','revenue',b.revenue_ht,b.revenue_ht),
 ('CPC','purchases',b.purchases_consumed_ht,b.revenue_ht),('CPC','personnel',b.personnel_costs,b.revenue_ht),
 ('CPC','va',b.value_added,b.revenue_ht),('CPC','ebe',b.ebe,b.revenue_ht),('CPC','operating_income',b.operating_income,b.revenue_ht),
 ('CPC','financial_income',b.financial_income,b.revenue_ht),('CPC','net_income',b.net_income,b.revenue_ht)
) x(statement,line_code,amount,denominator);
CREATE VIEW v_fa_monthly_cash WITH (security_invoker=true) AS
WITH x AS (SELECT m.*,lag(actual_closing_cash) OVER(PARTITION BY dossier_id ORDER BY month_start) AS prior_closing,
 lag(month_start) OVER(PARTITION BY dossier_id ORDER BY month_start) AS prior_month FROM fa_month_cash m)
SELECT x.*,opening_cash+inflows-outflows AS computed_closing,
 opening_cash+inflows-outflows-actual_closing_cash AS balance_gap,
 CASE WHEN prior_month+interval '1 month'=month_start THEN opening_cash-prior_closing END AS continuity_gap
FROM x;
CREATE VIEW v_fa_controls WITH (security_invoker=true) AS
SELECT b.company_code,b.fiscal_year,b.dossier_id,x.control_code,x.gap,x.blocking,
 CASE WHEN x.gap IS NULL THEN 'not_available' WHEN abs(x.gap)<=0.01 THEN 'pass' ELSE 'fail' END AS result
FROM v_fa_base b CROSS JOIN LATERAL (VALUES
 ('BALANCE',b.balance_gap,true),('CASH_IDENTITY',b.cash_identity_gap,true),
 ('SOURCE_ASSET',b.assets_source_gap,true),('SOURCE_LIABILITY',b.liabilities_source_gap,true),('SOURCE_INCOME',b.income_source_gap,true),
 ('CPC_INCOME',b.operating_income+b.financial_income+b.noncurrent_income-b.income_tax-b.net_income,true),
 ('SIG_VA',b.trade_margin+b.production-b.external_consumption-b.value_added,false),
 ('SIG_EBE',b.value_added+b.operating_subsidies-b.operating_taxes-b.personnel_costs-b.ebe,false),
 ('CASHFLOW',b.cashflow_reconciliation_gap,false),('CAF',b.caf_reconstructed-b.caf,false),
 ('CAPEX_SPLIT',b.capex_maintenance+b.capex_growth-b.capex,false),
 ('BLOCKED_CASH',CASE WHEN b.blocked_cash IS NOT NULL AND b.cash_assets IS NOT NULL THEN greatest(b.blocked_cash-b.cash_assets,0) END,true),
 ('QUICK_ASSETS',CASE WHEN b.short_quick IS NOT NULL AND b.short_assets IS NOT NULL THEN greatest(b.short_quick-b.short_assets,0) END,true),
 ('BANK_DEBT',CASE WHEN b.cash_bank_debt IS NOT NULL AND b.financial_debt_excl_cca IS NOT NULL THEN greatest(b.cash_bank_debt-b.financial_debt_excl_cca,0) END,true),
 ('OVERDUE_AR',CASE WHEN b.overdue_ar IS NOT NULL AND b.customer_receivables_ttc IS NOT NULL THEN greatest(b.overdue_ar-b.customer_receivables_ttc,0) END,true),
 ('DOUBTFUL_AR',CASE WHEN b.doubtful_ar IS NOT NULL AND b.customer_receivables_ttc IS NOT NULL THEN greatest(b.doubtful_ar-b.customer_receivables_ttc,0) END,true)
) x(control_code,gap,blocking);
CREATE VIEW v_fa_benchmark_gap WITH (security_invoker=true) AS
SELECT b.*,m.value AS company_value,c.higher_better,
 CASE WHEN b.comparable AND b.unit=c.unit THEN m.value-b.peer_value END AS absolute_gap,
 CASE WHEN b.comparable AND b.unit=c.unit THEN fa_div(m.value-b.peer_value,abs(b.peer_value)) END AS relative_gap,
 CASE WHEN NOT b.comparable OR b.unit<>c.unit OR m.value IS NULL OR c.higher_better IS NULL THEN 'not_assessed'
 WHEN m.value=b.peer_value THEN 'equal'
 WHEN (m.value>b.peer_value)=c.higher_better THEN 'favorable' ELSE 'unfavorable' END AS assessment
FROM fa_benchmark b JOIN fa_metric_catalog c USING(metric_code)
LEFT JOIN v_fa_metrics m ON m.dossier_id=b.dossier_id AND m.metric_code=b.metric_code;
CREATE VIEW v_fa_question_detail WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.dossier_id,a.axis_code,a.label AS axis_label,a.sort_order AS axis_order,
 q.question_code,q.label,q.priority,q.sort_order AS question_order,r.status,r.finding,r.source_note,r.recommendation
FROM fa_dossier d CROSS JOIN fa_question q JOIN fa_axis a USING(axis_code)
LEFT JOIN fa_answer r ON r.dossier_id=d.dossier_id AND r.question_code=q.question_code;
CREATE VIEW v_fa_axis_progress WITH (security_invoker=true) AS
SELECT company_code,fiscal_year,dossier_id,axis_code,axis_label,axis_order,count(*) AS expected,
 count(*) FILTER(WHERE status='answered') AS answered,count(*) FILTER(WHERE status='na') AS not_applicable,
 count(*) FILTER(WHERE priority=1 AND coalesce(status,'todo') NOT IN ('answered','na')) AS p1_pending,
 round(100.0*count(*) FILTER(WHERE status IN ('answered','na'))/nullif(count(*),0),2) AS progress_pct
FROM v_fa_question_detail GROUP BY company_code,fiscal_year,dossier_id,axis_code,axis_label,axis_order;
CREATE VIEW v_fa_dashboard WITH (security_invoker=true) AS
SELECT b.company_code,b.fiscal_year,b.dossier_id,b.version_id,b.dossier_version,b.analysis_status,b.period_status,
 b.status AS source_status,b.revenue_ht,b.ebe,b.net_income,b.caf,b.frng,b.bfr_total,b.net_cash,b.autonomy,
 b.roe_avg,b.ebe_margin,b.net_margin,b.gearing_incl_cca,b.stable_cca+b.callable_cca AS cca_total,
 b.cash_conversion_days,q.expected,q.answered,q.not_applicable,q.p1_pending,q.progress_pct,
 k.available_metrics,k.missing_metrics,c.failed_controls,c.blocking_failures,c.missing_core_controls
FROM v_fa_base b
LEFT JOIN LATERAL (SELECT sum(expected) AS expected,sum(answered) AS answered,sum(not_applicable) AS not_applicable,
 sum(p1_pending) AS p1_pending,round(100.0*sum(answered+not_applicable)/nullif(sum(expected),0),2) AS progress_pct
 FROM v_fa_axis_progress WHERE dossier_id=b.dossier_id) q ON true
LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE value IS NOT NULL) AS available_metrics,count(*) FILTER(WHERE value IS NULL) AS missing_metrics
 FROM v_fa_metrics WHERE dossier_id=b.dossier_id) k ON true
LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE result='fail') AS failed_controls,
 count(*) FILTER(WHERE blocking AND result='fail') AS blocking_failures,
 count(*) FILTER(WHERE control_code IN ('BALANCE','CASH_IDENTITY','SOURCE_ASSET','SOURCE_LIABILITY','SOURCE_INCOME','CPC_INCOME') AND result='not_available') AS missing_core_controls
 FROM v_fa_controls WHERE dossier_id=b.dossier_id) c ON true;
CREATE VIEW v_fa_portfolio WITH (security_invoker=true) AS
SELECT d.*,c.legal_name,c.sector FROM v_fa_dashboard d JOIN company c USING(company_code)
WHERE d.analysis_status='approved' AND d.source_status='approved';

-- Workflow : garde parent/enfants et RLS reprennent les fonctions du socle.
CREATE FUNCTION fa_is_reviewer(code text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=atlas,pg_catalog AS $$
 SELECT EXISTS(SELECT 1 FROM company_access a JOIN app_user u USING(user_id) WHERE a.company_code=code AND a.user_id=actor_id() AND u.active AND a.role IN ('reviewer','admin'))
$$;
CREATE FUNCTION fa_guard_dossier() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE v record; ar record; pv record;
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Dossier non supprimable'; END IF;
 IF NOT can_write_company(NEW.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 IF TG_OP='INSERT' THEN
  IF NEW.status<>'draft' OR NEW.prepared_by IS DISTINCT FROM actor_id() OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Creation en brouillon par preparateur'; END IF;
 ELSE
  IF ROW(NEW.company_code,NEW.dossier_id,NEW.fiscal_year,NEW.version_no,NEW.prepared_by) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id,OLD.fiscal_year,OLD.version_no,OLD.prepared_by) THEN RAISE EXCEPTION 'Identite dossier immuable'; END IF;
  IF OLD.status IN ('approved','superseded','rejected') THEN
   IF OLD.status='approved' AND NEW.status='superseded' AND fa_is_reviewer(OLD.company_code) AND (to_jsonb(NEW)-'status')=(to_jsonb(OLD)-'status') THEN RETURN NEW; END IF;
   RAISE EXCEPTION 'Dossier final immuable';
  ELSIF OLD.status='submitted' THEN
   IF NEW.status NOT IN ('approved','rejected') OR NOT fa_is_reviewer(NEW.company_code) OR actor_id() IS NOT DISTINCT FROM OLD.prepared_by THEN RAISE EXCEPTION 'Validation independante obligatoire'; END IF;
   IF (to_jsonb(NEW)-ARRAY['status','reviewed_by','reviewed_at','review_note'])<>(to_jsonb(OLD)-ARRAY['status','reviewed_by','reviewed_at','review_note']) THEN RAISE EXCEPTION 'Dossier soumis fige'; END IF;
   IF nullif(btrim(NEW.review_note),'') IS NULL THEN RAISE EXCEPTION 'Motif de revue obligatoire'; END IF;
   NEW.reviewed_by:=actor_id(); NEW.reviewed_at:=clock_timestamp();
   IF NEW.status='rejected' THEN RETURN NEW; END IF;
  ELSE
   IF actor_id() IS DISTINCT FROM OLD.prepared_by OR NEW.status NOT IN ('draft','submitted') OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Transition invalide'; END IF;
  END IF;
 END IF;
 SELECT * INTO v FROM financial_version WHERE version_id=NEW.financial_version_id AND company_code=NEW.company_code AND fiscal_year=NEW.fiscal_year;
 IF NOT FOUND OR v.status<>'approved' THEN RAISE EXCEPTION 'Version financiere approuvee de meme exercice obligatoire'; END IF;
 SELECT * INTO ar FROM accounting_review WHERE review_id=NEW.accounting_review_id AND company_code=NEW.company_code AND fiscal_year=NEW.fiscal_year;
 IF NOT FOUND OR ar.status NOT IN ('approved','approved_with_reservations') THEN RAISE EXCEPTION 'Fiabilisation approuvee obligatoire'; END IF;
 IF ar.status='approved_with_reservations' AND nullif(btrim(NEW.comparison_note),'') IS NULL THEN RAISE EXCEPTION 'Documenter les reserves comptables'; END IF;
 IF NEW.prior_financial_version_id IS NOT NULL THEN
  SELECT * INTO pv FROM financial_version WHERE version_id=NEW.prior_financial_version_id AND company_code=NEW.company_code AND fiscal_year=NEW.fiscal_year-1;
  IF NOT FOUND OR pv.status NOT IN ('approved','superseded') THEN RAISE EXCEPTION 'Version historique N-1 validee requise'; END IF;
 END IF;
 IF NEW.status IN ('submitted','approved') THEN
  IF nullif(btrim(NEW.conclusion),'') IS NULL THEN RAISE EXCEPTION 'Synthese chiffree requise'; END IF;
  -- Les vues lisent OLD dans BEFORE UPDATE. Interdire de changer les sources
  -- au moment de soumettre; enregistrer d'abord les modifications en brouillon.
  IF TG_OP='UPDATE' AND ROW(NEW.financial_version_id,NEW.accounting_review_id,NEW.prior_financial_version_id) IS DISTINCT FROM ROW(OLD.financial_version_id,OLD.accounting_review_id,OLD.prior_financial_version_id) THEN RAISE EXCEPTION 'Enregistrer sources avant soumission'; END IF;
  IF EXISTS(SELECT 1 FROM v_fa_question_detail WHERE dossier_id=NEW.dossier_id AND priority=1 AND coalesce(status,'todo') NOT IN ('answered','na')) THEN RAISE EXCEPTION 'Questions P1 non traitees'; END IF;
  IF EXISTS(SELECT 1 FROM v_fa_controls WHERE dossier_id=NEW.dossier_id AND (blocking AND result='fail' OR control_code IN ('BALANCE','CASH_IDENTITY','SOURCE_ASSET','SOURCE_LIABILITY','SOURCE_INCOME','CPC_INCOME') AND result<>'pass')) THEN RAISE EXCEPTION 'Controles financiers bloquants'; END IF;
  IF EXISTS(SELECT 1 FROM v_fa_monthly_cash WHERE dossier_id=NEW.dossier_id AND (abs(balance_gap)>0.01 OR abs(continuity_gap)>0.01)) THEN RAISE EXCEPTION 'Rapprochement mensuel non conforme'; END IF;
  IF EXISTS(SELECT 1 FROM fa_evidence e JOIN document doc USING(document_id,company_code) WHERE e.dossier_id=NEW.dossier_id AND (doc.scan_status<>'clean' OR doc.review<>'approved')) OR
     EXISTS(SELECT 1 FROM fa_input i JOIN document doc USING(document_id,company_code) WHERE i.dossier_id=NEW.dossier_id AND (doc.scan_status<>'clean' OR doc.review<>'approved')) THEN RAISE EXCEPTION 'Justificatif non valide'; END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE FUNCTION fa_seed() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 INSERT INTO fa_answer(company_code,dossier_id,question_code) SELECT NEW.company_code,NEW.dossier_id,question_code FROM fa_question;
 RETURN NEW;
END $$;
CREATE FUNCTION fa_guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE r jsonb; d record; oldr jsonb; nn boolean; fy int;
BEGIN
 IF TG_OP='DELETE' THEN r:=to_jsonb(OLD); ELSE r:=to_jsonb(NEW); END IF;
 IF TG_OP='UPDATE' THEN oldr:=to_jsonb(OLD); IF ROW(r->>'company_code',r->>'dossier_id') IS DISTINCT FROM ROW(oldr->>'company_code',oldr->>'dossier_id') THEN RAISE EXCEPTION 'Changement de dossier interdit'; END IF; END IF;
 SELECT * INTO d FROM fa_dossier WHERE dossier_id=(r->>'dossier_id')::bigint AND company_code=r->>'company_code' FOR UPDATE;
 IF NOT FOUND OR d.status<>'draft' OR d.prepared_by IS DISTINCT FROM actor_id() OR NOT can_write_company(d.company_code) THEN RAISE EXCEPTION 'Modification reservee au preparateur en brouillon'; END IF;
 IF TG_TABLE_NAME='fa_answer' THEN
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Utiliser N/A justifie'; END IF;
  IF TG_OP='UPDATE' AND r->>'question_code' IS DISTINCT FROM oldr->>'question_code' THEN RAISE EXCEPTION 'Question immuable'; END IF;
 END IF;
 IF TG_OP<>'DELETE' AND TG_TABLE_NAME='fa_input' THEN
  SELECT nonnegative INTO nn FROM fa_input_catalog WHERE input_code=r->>'input_code';
  IF nn AND (r->>'value')::numeric<0 THEN RAISE EXCEPTION 'Valeur negative interdite'; END IF;
 END IF;
 IF TG_OP<>'DELETE' AND TG_TABLE_NAME IN ('fa_input','fa_evidence') AND r->>'document_id' IS NOT NULL THEN
  SELECT fiscal_year INTO fy FROM document WHERE company_code=d.company_code AND document_id=(r->>'document_id')::bigint;
  IF NOT FOUND OR (fy IS NOT NULL AND fy<>d.fiscal_year) THEN RAISE EXCEPTION 'Justificatif hors perimetre'; END IF;
 END IF;
 IF TG_OP<>'DELETE' AND TG_TABLE_NAME='fa_month_cash' AND NOT EXISTS(SELECT 1 FROM fiscal_period p WHERE p.company_code=d.company_code AND p.fiscal_year=d.fiscal_year AND (r->>'month_start')::date BETWEEN p.start_date AND p.end_date) THEN RAISE EXCEPTION 'Mois hors exercice'; END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER fa_dossier_guard BEFORE INSERT OR UPDATE OR DELETE ON fa_dossier FOR EACH ROW EXECUTE FUNCTION fa_guard_dossier();
CREATE TRIGGER fa_dossier_seed AFTER INSERT ON fa_dossier FOR EACH ROW EXECUTE FUNCTION fa_seed();
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['fa_dossier','fa_answer','fa_input','fa_evidence','fa_month_cash','fa_benchmark'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY fa_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY fa_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE POLICY fa_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  IF t NOT IN ('fa_dossier','fa_answer') THEN EXECUTE format('CREATE POLICY fa_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t); END IF;
  IF t<>'fa_dossier' THEN EXECUTE format('CREATE TRIGGER fa_child_guard BEFORE INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.fa_guard_child()',t); END IF;
  EXECUTE format('CREATE TRIGGER fa_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
  EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code,dossier_id)','ix_'||t||'_scope',t);
 END LOOP;
END $$;
INSERT INTO schema_version(version,description) VALUES('1.6-financial-analysis','Analyse financiere: 15 axes, 120 questions, 100 indicateurs');
COMMIT;

/* RECETTE ET INTEGRATION FRONTEND / API / POWER BI
 1. Installer sur copie de test du socle et du module 03; le module 06 futur
    peut alimenter financial_snapshot mais ne doit pas doubler les données.
 2. Créer un dossier avec versions financières et revue comptable approuvées.
    Contrôler 120 réponses initialisées; aucune donnée financière inventée.
    Vérifier que les deux sources désignent le même arrêté et les mêmes lots
    (rapprochement documentaire manuel; pas de lien de filiation dans le socle).
 3. Tester une version d'une autre société ou d'un autre exercice: refus.
 4. Tester NULL, zéro, dénominateurs négatifs; aucune division par zéro.
    Dette nette négative = excédent net; ne pas interpréter comme durée négative.
 5. Tester FRNG/BFR/TN, actif/passif, CPC et CAF sur jeu de référence vérifié.
 6. Tester N/N-1, année bissextile et période provisoire: comparatif prudent.
    CAGR et pont prix-volume-mix restent des analyses manuelles documentées;
    aucun CAGR automatique multiannuel dans cette migration.
 7. Vérifier le périmètre HT/TTC des délais, moyennes d'ouverture/clôture,
    DIO proxy à adapter au secteur, et nomenclature des charges fixes/variables.
 8. Vérifier dette bancaire incluse dans la dette financière; CCA distincts;
    aucune requalification automatique des CCA en capitaux propres.
 9. Tester cash bloqué, échéances, DSCR sans dette (NULL, pas zéro), ROIC
    et coût du capital (NOPAT et capitaux investis sourcés, WACC hors module).
 10. Tester contrôle des mois et rapprochement; la couverture annuelle et le
    rapprochement du cash mensuel aux états annuels restent manuels.
 11. Benchmark: vérifier source, échantillon, date, unité et comparabilité.
 12. Tester soumission P1, refus auto-validation, dossiers figés, supersession,
    justificatifs, audit, accès inter-sociétés et accès BI en lecture seule.
 13. API indicative: GET/POST /companies/{code}/financial-analyses;
    PATCH /financial-analyses/{id}/answers/{code}; PUT /financial-analyses/{id}/inputs;
    GET /financial-analyses/{id}/metrics; GET /financial-analyses/{id}/controls;
    POST /financial-analyses/{id}/submit; POST /financial-analyses/{id}/review.
 14. Backend: authentification vérifiée, SET LOCAL atlas.user_id dans transaction,
    rôle non propriétaire sans BYPASSRLS; GRANT SELECT catalogues/vues, droits
    DML limités aux tables de travail et USAGE séquences. Aucun SQL exposé au client.
    Les fonctions de garde utilisent les permissions du socle. Les droits exacts
    et les tests concurrentiels doivent être définis avant production.
 15. BI: modèle en étoile company / fiscal_period / fa_metric_catalog / v_fa_metrics.
    Filtrer dossiers courants approuvés via v_fa_portfolio. Ne pas additionner ratios,
    ne pas agréger les 17 SARL comme un groupe consolidé sans éliminations.
    Les états, périodes et pièces sources doivent être archivés/versionnés; les
    références documentaires et périodes restent modifiables dans le socle.
    Les P1, seuil 0.01 MAD et règles de contrôle sont conventions internes.
    Aucun seuil sectoriel ou fiscal légal codé en dur; pas d'avis d'audit légal.
*/
-- SELECT * FROM atlas.v_fa_dashboard WHERE company_code='S01' AND fiscal_year=2025;
-- SELECT metric_code,label,value,unit FROM atlas.v_fa_metrics WHERE dossier_id=1 ORDER BY sort_order;
-- SELECT * FROM atlas.v_fa_controls WHERE result<>'pass';
-- SELECT * FROM atlas.v_fa_trends WHERE company_code='S01' AND comparable;
-- SELECT * FROM atlas.v_fa_portfolio WHERE fiscal_year=2025;
