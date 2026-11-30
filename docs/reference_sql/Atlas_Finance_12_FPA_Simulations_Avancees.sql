-- ATLAS FINANCE / MODULE 12 : FP&A ET SIMULATIONS AVANCEES
-- PostgreSQL 15+. Migration unique après socle, modules 04 et 07.
-- Montants MAD, taux en fractions. Aucun taux fiscal ni données financières inventées.
-- Le backend authentifié établit SET LOCAL atlas.user_id ; pas d'accès SQL direct aux utilisateurs.
-- Modèle mensuel condensé : flux directs et agrégats comptables saisis/importés, pas un moteur CGNC complet.
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE fp_axis (axis_code text PRIMARY KEY, label text NOT NULL, sort_order int NOT NULL UNIQUE);
CREATE TABLE fp_question (question_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES fp_axis,
 label text NOT NULL, sort_order int NOT NULL, priority int NOT NULL CHECK(priority BETWEEN 1 AND 3), UNIQUE(axis_code,sort_order));
INSERT INTO fp_axis VALUES
('PLAN','Planification financière',1),
('BUDGET','Budgétisation annuelle',2),
('DRIVER','Driver-Based Planning',3),
('ROLL','Rolling Forecast',4),
('SALES','Prévisions commerciales',5),
('COST','Prévisions des charges',6),
('HR','Prévisions RH',7),
('CAPEX','Prévisions investissements',8),
('BFR','Prévisions BFR',9),
('CASH','Cash Flow Forecasting',10),
('STAT','États financiers intégrés',11),
('VAR','Analyse des écarts',12),
('SCEN','Scénarios financiers',13),
('SENS','Analyse de sensibilité',14),
('STRESS','Stress tests avancés',15),
('PROB','Simulation probabiliste',16),
('PORT','Pilotage portefeuille',17),
('REPORT','Reporting et décisions',18);
INSERT INTO fp_question VALUES
('PLAN01','PLAN','Objectifs CA et marges',1,1),
('PLAN02','PLAN','Objectifs liquidité et solvabilité',2,1),
('PLAN03','PLAN','Horizon et périmètre',3,1),
('PLAN04','PLAN','Objectifs CAPEX',4,1),
('PLAN05','PLAN','Politique financement CCA',5,2),
('PLAN06','PLAN','Responsabilités et calendrier',6,2),
('BUDGET01','BUDGET','Budget commercial',1,1),
('BUDGET02','BUDGET','Budget achats et production',2,1),
('BUDGET03','BUDGET','Budget charges et RH',3,1),
('BUDGET04','BUDGET','Budget CAPEX et fiscalité',4,1),
('BUDGET05','BUDGET','Budget financement et trésorerie',5,2),
('BUDGET06','BUDGET','Validation et gel du budget',6,2),
('DRIVER01','DRIVER','Prix et volumes',1,1),
('DRIVER02','DRIVER','Coûts unitaires',2,1),
('DRIVER03','DRIVER','Effectifs et rémunérations',3,1),
('DRIVER04','DRIVER','Délais et stocks',4,1),
('DRIVER05','DRIVER','Sources des hypothèses',5,2),
('DRIVER06','DRIVER','Contrôle des drivers',6,2),
('ROLL01','ROLL','Date arrêté réel',1,1),
('ROLL02','ROLL','Horizon glissant 12 à 18 mois',2,1),
('ROLL03','ROLL','Reprise des périodes réalisées',3,1),
('ROLL04','ROLL','Révision des hypothèses',4,1),
('ROLL05','ROLL','Versions comparables',5,2),
('ROLL06','ROLL','Explication des révisions',6,2),
('SALES01','SALES','Segmentation produit et client',1,1),
('SALES02','SALES','Prix et quantités',2,1),
('SALES03','SALES','Saisonnalité',3,1),
('SALES04','SALES','Carnet commandes et conversion',4,1),
('SALES05','SALES','Encaissements clients',5,2),
('SALES06','SALES','Marge par activité',6,2),
('COST01','COST','Charges fixes',1,1),
('COST02','COST','Charges variables',2,1),
('COST03','COST','Charges semi-variables',3,1),
('COST04','COST','Achats et sous-traitance',4,1),
('COST05','COST','Inflation et économies',5,2),
('COST06','COST','Coûts directs et indirects',6,2),
('HR01','HR','Effectif initial',1,1),
('HR02','HR','Recrutements et départs',2,1),
('HR03','HR','Salaire moyen',3,1),
('HR04','HR','Charges sociales applicables',4,1),
('HR05','HR','Formation primes et avantages',5,2),
('HR06','HR','Productivité',6,2),
('CAPEX01','CAPEX','Maintenance et croissance',1,1),
('CAPEX02','CAPEX','Calendrier décaissements',2,1),
('CAPEX03','CAPEX','Mise en service',3,1),
('CAPEX04','CAPEX','Amortissements et cessions',4,1),
('CAPEX05','CAPEX','Financements',5,2),
('CAPEX06','CAPEX','Projets immobiliers le cas échéant',6,2),
('BFR01','BFR','Créances clients TTC',1,1),
('BFR02','BFR','Dettes fournisseurs TTC',2,1),
('BFR03','BFR','Stocks et travaux en cours',3,1),
('BFR04','BFR','Avances clients et fournisseurs',4,1),
('BFR05','BFR','Délais DSO DPO DIO',5,2),
('BFR06','BFR','Variation BFR et financement',6,2),
('CASH01','CASH','Trésorerie ouverture libre',1,1),
('CASH02','CASH','Encaissements et décaissements',2,1),
('CASH03','CASH','Fiscalité et TVA',3,1),
('CASH04','CASH','CCA et service dette',4,1),
('CASH05','CASH','Réserve minimale et gap',5,2),
('CASH06','CASH','Prévisions hebdomadaires 13 semaines',6,2),
('STAT01','STAT','CPC mensuel et annuel',1,1),
('STAT02','STAT','Bilan condensé',2,1),
('STAT03','STAT','Flux opérationnels investissement financement',3,1),
('STAT04','STAT','Continuité des soldes',4,1),
('STAT05','STAT','Contrôle équilibre',5,2),
('STAT06','STAT','Rapprochement Business Plan',6,2),
('VAR01','VAR','Réalisé versus budget',1,1),
('VAR02','VAR','Réalisé versus forecast',2,1),
('VAR03','VAR','Écarts absolus relatifs',3,1),
('VAR04','VAR','Effets prix et volume',4,1),
('VAR05','VAR','Explication des écarts',5,2),
('VAR06','VAR','Actions et responsables',6,2),
('SCEN01','SCEN','Scénario central',1,1),
('SCEN02','SCEN','Scénario prudent',2,1),
('SCEN03','SCEN','Scénario favorable',3,1),
('SCEN04','SCEN','Hypothèses communes et différences',4,1),
('SCEN05','SCEN','Comparaison liquidité et rentabilité',5,2),
('SCEN06','SCEN','Décision et limites',6,2),
('SENS01','SENS','Choc ventes',1,1),
('SENS02','SENS','Choc coûts variables',2,1),
('SENS03','SENS','Variation BFR',3,1),
('SENS04','SENS','Variation taux et financement',4,1),
('SENS05','SENS','Matrice à deux facteurs',5,2),
('SENS06','SENS','Limites et non-linéarités',6,2),
('STRESS01','STRESS','Retard encaissements',1,1),
('STRESS02','STRESS','Retrait CCA',2,1),
('STRESS03','STRESS','Perte client et hausse coûts',3,1),
('STRESS04','STRESS','Chocs combinés',4,1),
('STRESS05','STRESS','Reverse stress test',5,2),
('STRESS06','STRESS','Mesures de mitigation',6,2),
('PROB01','PROB','Scénarios mutuellement exclusifs',1,1),
('PROB02','PROB','Probabilités justifiées',2,1),
('PROB03','PROB','Espérance et distribution',3,1),
('PROB04','PROB','Probabilité déficit',4,1),
('PROB05','PROB','Quantiles et risque extrême',5,2),
('PROB06','PROB','Monte Carlo et corrélations à documenter',6,2),
('PORT01','PORT','Comparabilité des périodes',1,1),
('PORT02','PORT','Comparaison CA et EBE',2,1),
('PORT03','PORT','Cash et gaps par entité',3,1),
('PORT04','PORT','Expositions interentreprises',4,1),
('PORT05','PORT','Éliminations avant consolidation',5,2),
('PORT06','PORT','Priorisation des ressources',6,2),
('REPORT01','REPORT','Executive summary',1,1),
('REPORT02','REPORT','KPI et alertes',2,1),
('REPORT03','REPORT','Plan actions correctives',3,1),
('REPORT04','REPORT','Responsables et échéances',4,1),
('REPORT05','REPORT','Validation indépendante',5,2),
('REPORT06','REPORT','Export BI et archivage',6,2);
-- Version d'un budget, réalisé, rolling forecast ou simulation. Périodes calendaires mensuelles.
CREATE TABLE fp_dossier (
 dossier_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year int NOT NULL, version_no int NOT NULL CHECK(version_no>0),
 kind text NOT NULL CHECK(kind IN ('budget','actual','forecast','simulation')),
 title text NOT NULL CHECK(btrim(title)<>''), scope_note text NOT NULL CHECK(btrim(scope_note)<>''),
 first_month date NOT NULL, horizon_months int NOT NULL CHECK(horizon_months BETWEEN 1 AND 60),
 actual_through date, as_of_date date NOT NULL, base_version_id bigint NOT NULL,
 budget_dossier_id bigint, actual_dossier_id bigint, bp_dossier_id bigint,
 status review_status NOT NULL DEFAULT 'draft', prepared_by bigint NOT NULL REFERENCES app_user,
 reviewed_by bigint REFERENCES app_user, reviewed_at timestamptz, review_note text,
 summary text, limitations text, created_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(company_code,dossier_id), UNIQUE(company_code,fiscal_year,kind,version_no),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 FOREIGN KEY(company_code,base_version_id) REFERENCES financial_version(company_code,version_id),
 FOREIGN KEY(company_code,budget_dossier_id) REFERENCES fp_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,actual_dossier_id) REFERENCES fp_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,bp_dossier_id) REFERENCES bp_dossier(company_code,dossier_id),
 CHECK(extract(day FROM first_month)=1),
 CHECK(actual_through IS NULL OR (extract(day FROM actual_through)=1 AND actual_through>=first_month
   AND actual_through<first_month+make_interval(months=>horizon_months) AND actual_through+interval '1 month'<=as_of_date+1)),
 CHECK(kind<>'budget' OR (horizon_months=12 AND actual_through IS NULL)),
 CHECK(kind<>'actual' OR actual_through=(first_month+make_interval(months=>horizon_months-1))::date),
 CHECK(kind<>'actual' OR actual_through IS NOT NULL),
 CHECK(kind<>'forecast' OR horizon_months BETWEEN 12 AND 60),
 CHECK(kind IN ('actual','forecast') OR actual_through IS NULL),
 CHECK(kind<>'forecast' OR actual_through IS NULL OR actual_dossier_id IS NOT NULL),
 CHECK(reviewed_by IS NULL OR reviewed_by<>prepared_by));
CREATE UNIQUE INDEX fp_one_approved_budget ON fp_dossier(company_code,fiscal_year) WHERE kind='budget' AND status='approved';
CREATE TABLE fp_answer (
 company_code text NOT NULL,dossier_id bigint NOT NULL,question_code text NOT NULL REFERENCES fp_question,
 status text NOT NULL DEFAULT 'todo' CHECK(status IN ('todo','done','na','insufficient')),
 conclusion text,source_note text, PRIMARY KEY(dossier_id,question_code),
 FOREIGN KEY(company_code,dossier_id) REFERENCES fp_dossier(company_code,dossier_id),
 CHECK(status='todo' OR nullif(btrim(conclusion),'') IS NOT NULL));
CREATE TABLE fp_evidence (
 company_code text NOT NULL,dossier_id bigint NOT NULL,document_id bigint NOT NULL,purpose text NOT NULL,
 PRIMARY KEY(dossier_id,document_id), FOREIGN KEY(company_code,dossier_id) REFERENCES fp_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id));
CREATE TABLE fp_scenario (
 scenario_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL,dossier_id bigint NOT NULL,title text NOT NULL,
 kind text NOT NULL CHECK(kind IN ('central','prudent','favorable','stress','custom')),
 probability numeric CHECK(probability BETWEEN 0 AND 1), probability_note text,
 opening_cash mad NOT NULL, opening_fixed_assets mad NOT NULL CHECK(opening_fixed_assets>=0),
 opening_bfr mad NOT NULL, opening_other_net_assets mad NOT NULL, opening_equity mad NOT NULL,
 opening_debt mad NOT NULL CHECK(opening_debt>=0), opening_cca mad NOT NULL CHECK(opening_cca>=0),
 dscr_floor numeric NOT NULL CHECK(dscr_floor>0), assumption_note text NOT NULL CHECK(btrim(assumption_note)<>''),
 UNIQUE(company_code,dossier_id,scenario_id), UNIQUE(dossier_id,title),
 FOREIGN KEY(company_code,dossier_id) REFERENCES fp_dossier(company_code,dossier_id),
 CHECK(probability IS NULL OR nullif(btrim(probability_note),'') IS NOT NULL));
CREATE UNIQUE INDEX fp_scenario_main ON fp_scenario(dossier_id,kind) WHERE kind IN ('central','prudent','favorable');
CREATE TABLE fp_assumption (
 assumption_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,
 month_start date, driver_code text NOT NULL, value_numeric numeric NOT NULL,unit text NOT NULL,
 source_note text NOT NULL CHECK(btrim(source_note)<>''), source_id bigint REFERENCES source_reference,
 confidence text CHECK(confidence IN ('low','medium','high')), owner_id bigint REFERENCES app_user,
 UNIQUE NULLS NOT DISTINCT(scenario_id,month_start,driver_code),
 FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fp_scenario(company_code,dossier_id,scenario_id),
 CHECK(month_start IS NULL OR extract(day FROM month_start)=1));
-- Tous les postes monétaires sont explicitement renseignés ; 0 = absence de flux confirmée.
-- Convention cash net : négatif = besoin non financé, pas une disponibilité négative au bilan publié.
-- BFR : exploitation, autres actifs nets : hors exploitation ; pas de double comptage dette/CCA/cash.
CREATE TABLE fp_month (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,month_start date NOT NULL,
 revenue_ht mad NOT NULL CHECK(revenue_ht>=0),variable_cost mad NOT NULL CHECK(variable_cost>=0),
 fixed_cost mad NOT NULL CHECK(fixed_cost>=0),other_operating_net mad NOT NULL,
 depreciation mad NOT NULL CHECK(depreciation>=0),other_accrual_net mad NOT NULL,
 financial_result mad NOT NULL,noncurrent_result mad NOT NULL,tax_expense mad NOT NULL CHECK(tax_expense>=0),
 inventory mad NOT NULL CHECK(inventory>=0),receivables mad NOT NULL CHECK(receivables>=0),
 payables mad NOT NULL CHECK(payables>=0),other_net_assets mad NOT NULL,
 receipts mad NOT NULL CHECK(receipts>=0),operating_payments mad NOT NULL CHECK(operating_payments>=0),
 cash_taxes mad NOT NULL CHECK(cash_taxes>=0),other_operating_cash mad NOT NULL,
 capex_accrual mad NOT NULL CHECK(capex_accrual>=0),capex_paid mad NOT NULL CHECK(capex_paid>=0),
 maintenance_capex_paid mad NOT NULL CHECK(maintenance_capex_paid BETWEEN 0 AND capex_paid),
 disposal_book mad NOT NULL CHECK(disposal_book>=0),disposal_cash mad NOT NULL CHECK(disposal_cash>=0),other_fixed_move mad NOT NULL,
 other_investing_cash mad NOT NULL,
 equity_injection mad NOT NULL CHECK(equity_injection>=0),dividends_paid mad NOT NULL CHECK(dividends_paid>=0),
 dividends_recognized mad NOT NULL CHECK(dividends_recognized>=0),other_equity_move mad NOT NULL,
 debt_draw mad NOT NULL CHECK(debt_draw>=0),debt_principal mad NOT NULL CHECK(debt_principal>=0),debt_interest_fees mad NOT NULL CHECK(debt_interest_fees>=0),
 cca_draw mad NOT NULL CHECK(cca_draw>=0),cca_principal mad NOT NULL CHECK(cca_principal>=0),cca_interest mad NOT NULL CHECK(cca_interest>=0),
 cca_conversion mad NOT NULL CHECK(cca_conversion>=0),other_financing_cash mad NOT NULL,
 cash_floor mad NOT NULL CHECK(cash_floor>=0),notes text NOT NULL CHECK(btrim(notes)<>''),
 PRIMARY KEY(scenario_id,month_start), UNIQUE(company_code,dossier_id,scenario_id,month_start),
 FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fp_scenario(company_code,dossier_id,scenario_id),
 CHECK(extract(day FROM month_start)=1));
CREATE TABLE fp_sales_driver (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,month_start date NOT NULL,
 segment_key text NOT NULL,quantity numeric NOT NULL CHECK(quantity>=0),unit_price_ht numeric NOT NULL CHECK(unit_price_ht>=0),
 prior_quantity numeric CHECK(prior_quantity>=0),prior_price_ht numeric CHECK(prior_price_ht>=0),source_note text NOT NULL,
 PRIMARY KEY(scenario_id,month_start,segment_key),
 FOREIGN KEY(company_code,dossier_id,scenario_id,month_start) REFERENCES fp_month(company_code,dossier_id,scenario_id,month_start));
CREATE TABLE fp_week (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,
 week_no int NOT NULL CHECK(week_no BETWEEN 1 AND 13),week_start date NOT NULL,
 opening_cash mad NOT NULL,receipts mad NOT NULL CHECK(receipts>=0),payments mad NOT NULL CHECK(payments>=0),
 net_financing_cash mad NOT NULL,cash_floor mad NOT NULL CHECK(cash_floor>=0),source_note text NOT NULL,
 PRIMARY KEY(scenario_id,week_no),UNIQUE(scenario_id,week_start),
 FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fp_scenario(company_code,dossier_id,scenario_id));
-- Stress incrémental par mois : chocs de recettes, coûts, BFR supplémentaire (flux net), CCA et CAPEX.
-- Les effets d'un retard clients ne doivent pas être simultanément saisis en recettes et BFR.
CREATE TABLE fp_stress (
 stress_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,title text NOT NULL,
 description text NOT NULL, UNIQUE(company_code,dossier_id,scenario_id,stress_id),
 FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fp_scenario(company_code,dossier_id,scenario_id));
CREATE TABLE fp_stress_month (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,stress_id bigint NOT NULL,month_start date NOT NULL,
 receipt_loss_fraction numeric NOT NULL CHECK(receipt_loss_fraction BETWEEN 0 AND 1),
 extra_operating_payment mad NOT NULL CHECK(extra_operating_payment>=0),extra_bfr_outflow mad NOT NULL,
 extra_cca_repayment mad NOT NULL CHECK(extra_cca_repayment>=0),extra_capex mad NOT NULL CHECK(extra_capex>=0),
 extra_financing_cash mad NOT NULL, notes text NOT NULL,
 PRIMARY KEY(stress_id,month_start),
 FOREIGN KEY(company_code,dossier_id,scenario_id,stress_id) REFERENCES fp_stress(company_code,dossier_id,scenario_id,stress_id),
 FOREIGN KEY(company_code,dossier_id,scenario_id,month_start) REFERENCES fp_month(company_code,dossier_id,scenario_id,month_start));
CREATE TABLE fp_action (
 action_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 title text NOT NULL, finding text NOT NULL,owner_id bigint NOT NULL REFERENCES app_user,due_date date NOT NULL,
 metric_code text,baseline_value numeric,target_value numeric,estimated_impact_mad mad,
 FOREIGN KEY(company_code,dossier_id) REFERENCES fp_dossier(company_code,dossier_id));

-- 1. Projections intégrées, avec contrôle de bilan condensé et rapprochement cash indirect/direct.
CREATE VIEW v_fp_month WITH (security_invoker=true) AS
WITH m AS (
 SELECT x.*,d.kind AS dossier_kind,d.actual_through,d.fiscal_year,s.kind AS scenario_kind,s.title AS scenario_title,
 s.opening_cash AS initial_cash,s.opening_bfr AS initial_bfr,s.opening_fixed_assets AS initial_fixed_assets,
 s.opening_equity AS initial_equity,s.opening_debt AS initial_debt,s.opening_cca AS initial_cca,
 s.opening_other_net_assets AS initial_other_net_assets,s.dscr_floor,
 revenue_ht-variable_cost AS contribution,
 revenue_ht-variable_cost-fixed_cost+other_operating_net AS ebitda_proxy,
 inventory+receivables-payables AS bfr,
 receipts-operating_payments-cash_taxes+other_operating_cash AS operating_cash_before_interest,
 -capex_paid+disposal_cash+other_investing_cash AS investing_cash,
 debt_principal+debt_interest_fees AS bank_service,cca_principal+cca_interest AS cca_service,
 equity_injection-dividends_paid+debt_draw-debt_principal-debt_interest_fees+cca_draw-cca_principal-cca_interest+other_financing_cash AS financing_cash
 FROM fp_month x JOIN fp_scenario s USING(company_code,dossier_id,scenario_id) JOIN fp_dossier d USING(company_code,dossier_id)
), n AS (
 SELECT m.*,ebitda_proxy-depreciation+other_accrual_net AS ebit,
 ebitda_proxy-depreciation+other_accrual_net+financial_result+noncurrent_result-tax_expense AS net_income,
 operating_cash_before_interest+investing_cash+financing_cash AS net_cash_flow,
 operating_cash_before_interest-maintenance_capex_paid AS cfads_proxy
 FROM m), b AS (
 SELECT n.*,
 initial_cash+sum(net_cash_flow) OVER w AS closing_cash,
 initial_fixed_assets+sum(capex_accrual-depreciation-disposal_book+other_fixed_move) OVER w AS closing_fixed_assets,
 initial_equity+sum(net_income+equity_injection-dividends_recognized+cca_conversion+other_equity_move) OVER w AS closing_equity,
 initial_debt+sum(debt_draw-debt_principal) OVER w AS closing_debt,
 initial_cca+sum(cca_draw-cca_principal-cca_conversion) OVER w AS closing_cca,
 bfr-lag(bfr,1,initial_bfr) OVER w AS change_bfr
 FROM n WINDOW w AS (PARTITION BY scenario_id ORDER BY month_start ROWS UNBOUNDED PRECEDING))
SELECT b.*, CASE WHEN actual_through IS NOT NULL AND month_start<=actual_through THEN 'actual' ELSE 'forecast' END AS data_kind,
 closing_cash-net_cash_flow AS opening_cash, closing_cash-cash_floor AS cash_headroom,
 greatest(0,cash_floor-closing_cash) AS funding_gap,
 ebitda_proxy/NULLIF(revenue_ht,0) AS ebitda_margin, net_income/NULLIF(revenue_ht,0) AS net_margin,
 cfads_proxy/NULLIF(bank_service,0) AS dscr_bank_proxy,cfads_proxy/NULLIF(bank_service+cca_service,0) AS dscr_all_proxy,
 operating_cash_before_interest-capex_paid AS fcf_before_financing,
 closing_fixed_assets+bfr+other_net_assets+closing_cash-closing_equity-closing_debt-closing_cca AS balance_gap,
 initial_fixed_assets+initial_bfr+initial_other_net_assets+initial_cash-initial_equity-initial_debt-initial_cca AS opening_balance_gap
FROM b;
-- 2. Drivers commerciaux : écarts prix/volume, méthode exacte à périmètre constant.
CREATE VIEW v_fp_sales_driver WITH (security_invoker=true) AS
SELECT x.*,quantity*unit_price_ht AS driver_revenue,
 prior_quantity*prior_price_ht AS prior_revenue,
 (quantity-prior_quantity)*prior_price_ht AS volume_effect,
 quantity*(unit_price_ht-prior_price_ht) AS price_effect
FROM fp_sales_driver x;
-- 3. Contrôles par mois, y compris concordance des périodes réelles recopiées depuis un dossier figé.
CREATE VIEW v_fp_month_control WITH (security_invoker=true) AS
WITH dr AS (SELECT scenario_id,month_start,sum(driver_revenue) AS driver_revenue FROM v_fp_sales_driver GROUP BY 1,2)
SELECT m.company_code,m.dossier_id,m.scenario_id,m.month_start,m.data_kind,m.balance_gap,m.opening_balance_gap,
 m.revenue_ht-dr.driver_revenue AS revenue_driver_gap,
 (m.month_start>=d.first_month AND m.month_start<d.first_month+make_interval(months=>d.horizon_months)) AS period_ok,
 CASE WHEN d.kind='forecast' AND m.data_kind='actual' THEN
   coalesce(a.month_start IS NOT NULL AND
     (to_jsonb(raw)-ARRAY['company_code','dossier_id','scenario_id','notes'])=(to_jsonb(a)-ARRAY['company_code','dossier_id','scenario_id','notes']),false)
 ELSE true END AS actual_match,
 abs(m.balance_gap)<=0.01 AND abs(m.opening_balance_gap)<=0.01
 AND m.closing_fixed_assets>=0 AND m.closing_debt>=0 AND m.closing_cca>=0
 AND (dr.driver_revenue IS NULL OR abs(m.revenue_ht-dr.driver_revenue)<=0.01) AS arithmetic_ok
FROM v_fp_month m JOIN fp_dossier d USING(company_code,dossier_id)
JOIN fp_month raw USING(company_code,dossier_id,scenario_id,month_start)
LEFT JOIN fp_scenario ac ON ac.company_code=d.company_code AND ac.dossier_id=d.actual_dossier_id AND ac.kind='central'
LEFT JOIN fp_month a ON a.scenario_id=ac.scenario_id AND a.month_start=m.month_start
LEFT JOIN dr ON dr.scenario_id=m.scenario_id AND dr.month_start=m.month_start;
-- 4. Résumé scénarios, complet seulement si toutes les périodes et contrôles sont présents.
CREATE VIEW v_fp_scenario WITH (security_invoker=true) AS
SELECT s.company_code,s.dossier_id,s.scenario_id,s.title,s.kind,s.probability,d.fiscal_year,d.kind AS dossier_kind,
 d.first_month,d.horizon_months,count(m.month_start) AS months_entered,
 sum(m.revenue_ht) AS total_revenue,sum(m.ebitda_proxy) AS total_ebitda,sum(m.net_income) AS total_net_income,
 sum(m.fcf_before_financing) AS total_fcf,min(m.closing_cash) AS minimum_cash,min(m.cash_headroom) AS minimum_headroom,
 max(m.funding_gap) AS maximum_funding_gap,min(m.month_start) FILTER(WHERE m.funding_gap>0) AS first_breach_month,
 (array_agg(m.closing_cash ORDER BY m.month_start DESC) FILTER(WHERE m.month_start IS NOT NULL))[1] AS terminal_cash,
 sum(m.cfads_proxy)/NULLIF(sum(m.bank_service),0) AS horizon_dscr_proxy,
 count(*) FILTER(WHERE m.dscr_bank_proxy<m.dscr_floor) AS monthly_dscr_breaches,
 count(m.month_start)=d.horizon_months AND coalesce(bool_and(c.period_ok AND c.actual_match AND c.arithmetic_ok),false) AS complete
FROM fp_scenario s JOIN fp_dossier d USING(company_code,dossier_id)
LEFT JOIN v_fp_month m USING(company_code,dossier_id,scenario_id)
LEFT JOIN v_fp_month_control c USING(company_code,dossier_id,scenario_id,month_start)
GROUP BY s.company_code,s.dossier_id,s.scenario_id,s.title,s.kind,s.probability,d.fiscal_year,d.kind,d.first_month,d.horizon_months;
-- 5. Agrégats calendaires annuels : mois couverts explicitement, soldes de fin de période non additionnés.
CREATE VIEW v_fp_annual WITH (security_invoker=true) AS
SELECT company_code,dossier_id,scenario_id,extract(year FROM month_start)::int AS calendar_year,count(*) AS months_covered,
 sum(revenue_ht) AS revenue_ht,sum(ebitda_proxy) AS ebitda_proxy,sum(ebit) AS ebit,sum(net_income) AS net_income,
 sum(operating_cash_before_interest) AS operating_cash,sum(investing_cash) AS investing_cash,sum(financing_cash) AS financing_cash,
 sum(capex_paid) AS capex_paid,sum(cfads_proxy)/NULLIF(sum(bank_service),0) AS dscr_bank_proxy,
 (array_agg(closing_cash ORDER BY month_start DESC))[1] AS closing_cash,
 (array_agg(bfr ORDER BY month_start DESC))[1] AS closing_bfr,
 (array_agg(closing_fixed_assets ORDER BY month_start DESC))[1] AS closing_fixed_assets,
 (array_agg(closing_equity ORDER BY month_start DESC))[1] AS closing_equity,
 (array_agg(closing_debt ORDER BY month_start DESC))[1] AS closing_debt,
 (array_agg(closing_cca ORDER BY month_start DESC))[1] AS closing_cca
FROM v_fp_month GROUP BY company_code,dossier_id,scenario_id,extract(year FROM month_start);
-- 6. Comparaison du réalisé avec budget ou forecast référencé ; pas d'écart relatif sur base <=0.
CREATE VIEW v_fp_variance WITH (security_invoker=true) AS
SELECT d.company_code,d.dossier_id,a.month_start, ref.dossier_id AS reference_dossier_id,ref.kind AS reference_kind,
 k.metric_code,k.actual_value,k.reference_value,k.actual_value-k.reference_value AS variance_mad,
 CASE WHEN k.reference_value>0 THEN (k.actual_value-k.reference_value)/k.reference_value END AS variance_fraction,
 CASE WHEN k.actual_value IS NULL OR k.reference_value IS NULL THEN 'missing'
 WHEN k.actual_value=k.reference_value THEN 'equal'
 WHEN (k.actual_value>k.reference_value)=k.higher_is_better THEN 'favorable' ELSE 'unfavorable' END AS direction
FROM fp_dossier d JOIN v_fp_month a ON a.dossier_id=d.actual_dossier_id AND a.company_code=d.company_code AND a.scenario_kind='central'
JOIN fp_dossier ref ON ref.company_code=d.company_code AND ref.dossier_id IN(d.budget_dossier_id,d.dossier_id)
LEFT JOIN v_fp_month b ON b.dossier_id=ref.dossier_id AND b.scenario_kind='central' AND b.month_start=a.month_start
CROSS JOIN LATERAL (VALUES ('revenue',a.revenue_ht,b.revenue_ht,true),('variable_cost',a.variable_cost,b.variable_cost,false),
 ('fixed_cost',a.fixed_cost,b.fixed_cost,false),('ebitda',a.ebitda_proxy,b.ebitda_proxy,true),('net_income',a.net_income,b.net_income,true),
 ('cash',a.closing_cash,b.closing_cash,true),('bfr',a.bfr,b.bfr,false)) k(metric_code,actual_value,reference_value,higher_is_better)
WHERE ref.kind IN ('budget','forecast','simulation') AND ref.scope_note=d.scope_note;
-- 7. Prévision 13 semaines : indépendante du modèle mensuel, à rapprocher par le backend.
CREATE VIEW v_fp_week WITH (security_invoker=true) AS
WITH w AS (SELECT x.*,opening_cash+receipts-payments+net_financing_cash AS closing_cash FROM fp_week x)
SELECT w.*,greatest(0,cash_floor-closing_cash) AS funding_gap,
 opening_cash-lag(closing_cash) OVER(PARTITION BY scenario_id ORDER BY week_no) AS continuity_gap,
 week_start-lag(week_start) OVER(PARTITION BY scenario_id ORDER BY week_no) AS day_gap
FROM w;
-- 8. Stress cash : chaque mois doit être renseigné explicitement, y compris les chocs nuls.
CREATE VIEW v_fp_stress_cash WITH (security_invoker=true) AS
WITH q AS (SELECT t.company_code,t.dossier_id,t.scenario_id,t.stress_id,t.title,m.month_start,m.closing_cash,m.cash_floor,m.receipts,
 x.month_start IS NOT NULL AS shock_entered,
 -m.receipts*x.receipt_loss_fraction-x.extra_operating_payment-x.extra_bfr_outflow-x.extra_cca_repayment-x.extra_capex+x.extra_financing_cash AS delta_cash
 FROM fp_stress t JOIN v_fp_month m USING(company_code,dossier_id,scenario_id)
 LEFT JOIN fp_stress_month x USING(company_code,dossier_id,scenario_id,stress_id,month_start)),
 r AS (SELECT q.*,sum(delta_cash) OVER w AS cumulative_delta,sum(receipts) OVER w AS cumulative_receipts,
 count(*) FILTER(WHERE NOT shock_entered) OVER w AS missing_shocks
 FROM q WINDOW w AS (PARTITION BY stress_id ORDER BY month_start ROWS UNBOUNDED PRECEDING))
SELECT r.*,CASE WHEN missing_shocks=0 THEN closing_cash+cumulative_delta END AS stressed_cash,
 CASE WHEN missing_shocks=0 THEN greatest(0,cash_floor-closing_cash-cumulative_delta) END AS stressed_gap,
 CASE WHEN closing_cash<cash_floor THEN 0 WHEN cumulative_receipts>0 THEN (closing_cash-cash_floor)/cumulative_receipts END AS reverse_receipt_shock
FROM r;
CREATE VIEW v_fp_stress_summary WITH (security_invoker=true) AS
SELECT t.company_code,t.dossier_id,t.scenario_id,t.stress_id,t.title,
 s.complete AND count(x.month_start)=s.horizon_months AND coalesce(bool_and(x.shock_entered),false) AS complete,
 CASE WHEN s.complete AND count(x.month_start)=s.horizon_months AND coalesce(bool_and(x.shock_entered),false) THEN min(x.stressed_cash) END AS minimum_stressed_cash,
 CASE WHEN s.complete AND count(x.month_start)=s.horizon_months AND coalesce(bool_and(x.shock_entered),false) THEN max(x.stressed_gap) END AS maximum_stressed_gap,
 CASE WHEN s.complete AND count(x.month_start)=s.horizon_months AND coalesce(bool_and(x.shock_entered),false) THEN min(x.month_start) FILTER(WHERE x.stressed_gap>0) END AS first_breach_month,
 CASE WHEN s.complete THEN min(x.reverse_receipt_shock) END AS reverse_receipt_shock_fraction
FROM fp_stress t JOIN v_fp_scenario s USING(company_code,dossier_id,scenario_id)
LEFT JOIN v_fp_stress_cash x USING(company_code,dossier_id,scenario_id,stress_id)
GROUP BY t.company_code,t.dossier_id,t.scenario_id,t.stress_id,t.title,s.complete,s.horizon_months;
-- 9. Sensibilité à deux facteurs : coûts variables proportionnels au volume, charges fixes inchangées.
-- Choc coûts appliqué au coût variable après variation volume. Hors cash, fiscalité et effets non linéaires.
CREATE VIEW v_fp_sensitivity WITH (security_invoker=true) AS
WITH base AS (SELECT s.company_code,s.dossier_id,s.scenario_id,sum(m.revenue_ht) AS revenue,sum(m.variable_cost) AS variable_cost,
 sum(m.fixed_cost) AS fixed_cost,sum(m.other_operating_net) AS other_net FROM v_fp_scenario s JOIN v_fp_month m USING(company_code,dossier_id,scenario_id)
 WHERE s.complete AND s.kind='central' GROUP BY 1,2,3)
SELECT b.*,v.shock AS volume_shock,c.shock AS variable_unit_cost_shock,
 revenue*(1+v.shock)-variable_cost*(1+v.shock)*(1+c.shock)-fixed_cost+other_net AS stressed_ebitda,
 revenue*(1+v.shock)-variable_cost*(1+v.shock)*(1+c.shock)-fixed_cost+other_net-(revenue-variable_cost-fixed_cost+other_net) AS ebitda_delta
FROM base b CROSS JOIN (VALUES (-0.20::numeric),(-0.10),(0),(0.10),(0.20)) v(shock)
 CROSS JOIN (VALUES (-0.10::numeric),(0),(0.10),(0.20),(0.30)) c(shock);
-- 10. Distribution discrète pondérée (pas Monte Carlo). Probabilités exhaustives, mutuellement exclusives, documentées.
CREATE VIEW v_fp_probability WITH (security_invoker=true) AS
WITH g AS (SELECT company_code,dossier_id,count(*) AS scenarios,
 count(probability)=count(*) AND abs(sum(probability)-1)<=0.000000001 AND bool_and(complete) AS ready,
 sum(probability*terminal_cash) AS expected_cash,sum(probability*total_net_income) AS expected_income,
 sum(probability) FILTER(WHERE maximum_funding_gap>0) AS breach_probability
 FROM v_fp_scenario GROUP BY 1,2),
 q AS (SELECT company_code,dossier_id,terminal_cash,probability,
 sum(probability) OVER(PARTITION BY dossier_id ORDER BY terminal_cash,scenario_id ROWS UNBOUNDED PRECEDING) AS cumulative_probability
 FROM v_fp_scenario WHERE probability IS NOT NULL AND probability>0),
 p AS (SELECT company_code,dossier_id,min(terminal_cash) FILTER(WHERE cumulative_probability>=0.05) AS cash_p05,
 min(terminal_cash) FILTER(WHERE cumulative_probability>=0.50) AS cash_p50,
 min(terminal_cash) FILTER(WHERE cumulative_probability>=0.95) AS cash_p95 FROM q GROUP BY 1,2)
SELECT g.company_code,g.dossier_id,g.scenarios,g.ready,
 CASE WHEN ready THEN expected_cash END AS expected_terminal_cash,CASE WHEN ready THEN expected_income END AS expected_net_income,
 CASE WHEN ready THEN coalesce(breach_probability,0) END AS probability_funding_gap,
 CASE WHEN ready THEN p.cash_p05 END AS cash_p05,CASE WHEN ready THEN p.cash_p50 END AS cash_p50,CASE WHEN ready THEN p.cash_p95 END AS cash_p95
FROM g LEFT JOIN p USING(company_code,dossier_id);
-- 11. Checklist et dashboard de pilotage.
CREATE VIEW v_fp_progress WITH (security_invoker=true) AS
SELECT d.company_code,d.dossier_id,a.axis_code,a.label,a.sort_order,count(q.question_code) AS expected,
 count(*) FILTER(WHERE r.status IN('done','na','insufficient')) AS treated,
 count(*) FILTER(WHERE q.priority=1 AND coalesce(r.status,'todo')='todo') AS p1_pending,
 count(*) FILTER(WHERE q.priority=1 AND r.status='insufficient') AS p1_insufficient
FROM fp_dossier d CROSS JOIN fp_axis a JOIN fp_question q USING(axis_code)
LEFT JOIN fp_answer r ON r.dossier_id=d.dossier_id AND r.question_code=q.question_code
GROUP BY d.company_code,d.dossier_id,a.axis_code,a.label,a.sort_order;
CREATE VIEW v_fp_dashboard WITH (security_invoker=true) AS
SELECT d.company_code,c.legal_name,c.sector,d.dossier_id,d.fiscal_year,d.kind,d.status,d.version_no,d.first_month,d.horizon_months,d.as_of_date,
 s.scenario_id,s.total_revenue,s.total_ebitda,s.total_net_income,s.minimum_cash,s.maximum_funding_gap,s.terminal_cash,s.horizon_dscr_proxy,s.complete,
 p.progress_fraction,p.p1_pending,p.p1_insufficient,pr.probability_funding_gap
FROM fp_dossier d JOIN company c USING(company_code)
LEFT JOIN v_fp_scenario s ON s.dossier_id=d.dossier_id AND s.kind='central'
LEFT JOIN LATERAL (SELECT sum(treated)::numeric/NULLIF(sum(expected),0) AS progress_fraction,sum(p1_pending) AS p1_pending,sum(p1_insufficient) AS p1_insufficient FROM v_fp_progress x WHERE x.dossier_id=d.dossier_id) p ON true
LEFT JOIN v_fp_probability pr ON pr.dossier_id=d.dossier_id;
-- Comparaison portefeuille (pas consolidation), une dernière version approuvée par type/période.
CREATE VIEW v_fp_portfolio WITH (security_invoker=true) AS
SELECT DISTINCT ON(company_code,fiscal_year,kind) * FROM v_fp_dashboard WHERE status='approved'
ORDER BY company_code,fiscal_year,kind,as_of_date DESC,version_no DESC;

-- Workflow final : dossiers approuves immuables, habilitations du socle.
CREATE FUNCTION fp_guard_dossier() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Dossier non supprimable'; END IF;
 IF NOT can_write_company(NEW.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 IF TG_OP='INSERT' THEN
  IF NEW.status<>'draft' OR NEW.prepared_by IS DISTINCT FROM actor_id() OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Creation en brouillon obligatoire'; END IF;
 ELSE
  IF ROW(NEW.company_code,NEW.dossier_id,NEW.fiscal_year,NEW.version_no,NEW.kind,NEW.prepared_by,NEW.created_at) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id,OLD.fiscal_year,OLD.version_no,OLD.kind,OLD.prepared_by,OLD.created_at) THEN RAISE EXCEPTION 'Identite immuable'; END IF;
  IF OLD.status='approved' AND NEW.status='superseded' AND OLD.kind<>'budget' AND fa_is_reviewer(NEW.company_code) AND (to_jsonb(NEW)-'status')=(to_jsonb(OLD)-'status') THEN RETURN NEW; END IF;
  IF OLD.status IN ('approved','rejected','superseded') THEN RAISE EXCEPTION 'Dossier final immuable'; END IF;
  IF OLD.status='submitted' THEN
   IF NEW.status NOT IN ('approved','rejected') OR NOT fa_is_reviewer(NEW.company_code) OR actor_id() IS NOT DISTINCT FROM OLD.prepared_by OR nullif(btrim(NEW.review_note),'') IS NULL THEN RAISE EXCEPTION 'Validation independante requise'; END IF;
   IF (to_jsonb(NEW)-ARRAY['status','reviewed_by','reviewed_at','review_note']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','reviewed_by','reviewed_at','review_note']) THEN RAISE EXCEPTION 'Dossier soumis fige'; END IF;
   NEW.reviewed_by:=actor_id(); NEW.reviewed_at:=clock_timestamp();
   IF NEW.status='rejected' THEN RETURN NEW; END IF;
  ELSE
   IF actor_id() IS DISTINCT FROM OLD.prepared_by OR NEW.status NOT IN ('draft','submitted') OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Transition invalide'; END IF;
  END IF;
 END IF;
 IF NOT EXISTS(SELECT 1 FROM financial_version WHERE company_code=NEW.company_code AND version_id=NEW.base_version_id AND status='approved') THEN RAISE EXCEPTION 'Source financiere approuvee requise'; END IF;
 IF NEW.budget_dossier_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM fp_dossier WHERE company_code=NEW.company_code AND dossier_id=NEW.budget_dossier_id AND kind='budget' AND status='approved' AND scope_note=NEW.scope_note) THEN RAISE EXCEPTION 'Budget de reference non valide'; END IF;
 IF NEW.actual_dossier_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM fp_dossier WHERE company_code=NEW.company_code AND dossier_id=NEW.actual_dossier_id AND kind='actual' AND status='approved' AND scope_note=NEW.scope_note) THEN RAISE EXCEPTION 'Realise de reference non valide'; END IF;
 IF NEW.status IN ('submitted','approved') THEN
  IF nullif(btrim(NEW.summary),'') IS NULL OR nullif(btrim(NEW.limitations),'') IS NULL THEN RAISE EXCEPTION 'Synthese et limites requises'; END IF;
  IF EXISTS(SELECT 1 FROM v_fp_progress WHERE dossier_id=NEW.dossier_id AND (p1_pending>0 OR p1_insufficient>0)) THEN RAISE EXCEPTION 'P1 incomplets'; END IF;
  IF NOT EXISTS(SELECT 1 FROM v_fp_scenario WHERE dossier_id=NEW.dossier_id AND kind='central' AND complete) OR EXISTS(SELECT 1 FROM v_fp_scenario WHERE dossier_id=NEW.dossier_id AND NOT complete) THEN RAISE EXCEPTION 'Scenarios incomplets'; END IF;
  IF NEW.kind='actual' AND EXISTS(SELECT 1 FROM fp_scenario WHERE dossier_id=NEW.dossier_id AND kind<>'central') THEN RAISE EXCEPTION 'Realise : un scenario central uniquement'; END IF;
  IF EXISTS(SELECT 1 FROM fp_evidence e JOIN document doc USING(company_code,document_id) WHERE e.dossier_id=NEW.dossier_id AND (doc.review<>'approved' OR doc.scan_status<>'clean')) THEN RAISE EXCEPTION 'Justificatif non valide'; END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE FUNCTION fp_seed() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN INSERT INTO fp_answer(company_code,dossier_id,question_code) SELECT NEW.company_code,NEW.dossier_id,question_code FROM fp_question; RETURN NEW; END $$;
CREATE FUNCTION fp_guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE c text; did bigint; p record;
BEGIN
 IF TG_OP='DELETE' THEN c:=OLD.company_code; did:=OLD.dossier_id; ELSE c:=NEW.company_code; did:=NEW.dossier_id; END IF;
 IF TG_OP='UPDATE' AND ROW(NEW.company_code,NEW.dossier_id) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id) THEN RAISE EXCEPTION 'Identite enfant immuable'; END IF;
 IF NOT can_write_company(c) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 SELECT status,prepared_by INTO p FROM fp_dossier WHERE company_code=c AND dossier_id=did FOR UPDATE;
 IF NOT FOUND OR p.status<>'draft' OR p.prepared_by IS DISTINCT FROM actor_id() THEN RAISE EXCEPTION 'Modification reservee au preparateur du brouillon'; END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END $$;
CREATE TRIGGER fp_guard BEFORE INSERT OR UPDATE OR DELETE ON fp_dossier FOR EACH ROW EXECUTE FUNCTION fp_guard_dossier();
CREATE TRIGGER fp_seed_answers AFTER INSERT ON fp_dossier FOR EACH ROW EXECUTE FUNCTION fp_seed();
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['fp_dossier','fp_answer','fp_evidence','fp_scenario','fp_assumption','fp_month','fp_sales_driver','fp_week','fp_stress','fp_stress_month','fp_action'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY fp_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY fp_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE POLICY fp_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  IF t NOT IN ('fp_dossier','fp_answer') THEN EXECUTE format('CREATE POLICY fp_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t); END IF;
  IF t<>'fp_dossier' THEN EXECUTE format('CREATE TRIGGER fp_child_guard BEFORE INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.fp_guard_child()',t); END IF;
  EXECUTE format('CREATE TRIGGER fp_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
 END LOOP;
END $$;
INSERT INTO schema_version(version,description) VALUES('1.11-fpa','FP&A : projections mensuelles, ecarts, stress et scenarios ponderes');
COMMIT;
-- Recette : verifier les 12 mois du budget, rapprochements de bilan, reproduction exacte des mois reels,
-- comparaison a perimetre identique, flux et soldes de fin de periode, probabilites completes, RLS et validation.
-- Les projections sont simplifiees ; Monte Carlo, API, chargements automatiques et tests serveur restent a realiser.
