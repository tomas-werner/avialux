-- ATLAS FINANCE / MODULE 11 : INGENIERIE FINANCIERE
-- PostgreSQL 15+. Migration unique apres le socle et modules 07 et 08.
-- Modules 04, 09, 10 : liens optionnels, documentes par le backend.
-- Aucune donnee financiere fictive ni taux legal predefini. MAD, taux en fractions.
-- Les simulations sont indicatives et ne sont ni offres bancaires ni avis juridiques.
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE fe_axis (
 axis_code text PRIMARY KEY, label text NOT NULL, sort_order int UNIQUE NOT NULL);
CREATE TABLE fe_question (
 question_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES fe_axis,
 label text NOT NULL, sort_order int NOT NULL, priority smallint NOT NULL CHECK(priority BETWEEN 1 AND 3),
 UNIQUE(axis_code,sort_order));
INSERT INTO fe_axis VALUES
('NEED','Besoins de financement',1),
('CAP','Structure du capital',2),
('SELF','Autofinancement',3),
('CCA','Comptes courants associes',4),
('BANK','Financements bancaires',5),
('ALT','Financements alternatifs',6),
('WACC','Cout du capital',7),
('LEV','Effet de levier',8),
('CAPACITY','Capacite endettement',9),
('DEBT','Structuration de la dette',10),
('INV','Evaluation des investissements',11),
('VALUE','Creation de valeur',12),
('VAL','Valorisation entreprises',13),
('DIV','Politique de dividendes',14),
('BFR','Optimisation du BFR',15),
('CASH','Gestion de tresorerie',16),
('RESTRUCT','Restructuration financiere',17),
('GROUP','Ingenierie intragroupe',18),
('SIM','Simulations et arbitrages',19),
('DEC','Decision et mise en oeuvre',20);
INSERT INTO fe_question VALUES
('NEED01','NEED','BFR supplementaire',1,1),
('NEED02','NEED','CAPEX et renouvellement',2,1),
('NEED03','NEED','Croissance et expansion',3,1),
('NEED04','NEED','Refinancement des engagements',4,1),
('NEED05','NEED','Reserve de liquidite',5,2),
('NEED06','NEED','Calendrier des besoins',6,2),
('CAP01','CAP','Capital et reserves',1,1),
('CAP02','CAP','Endettement actuel',2,1),
('CAP03','CAP','CCA et stabilite',3,1),
('CAP04','CAP','Structure cible',4,1),
('CAP05','CAP','Autonomie et gearing',5,2),
('CAP06','CAP','Contraintes des associes',6,2),
('SELF01','SELF','CAF recurrente',1,1),
('SELF02','SELF','Dividendes et retention',2,1),
('SELF03','SELF','Cash disponible',3,1),
('SELF04','SELF','CAPEX de maintenance',4,1),
('SELF05','SELF','Couverture du BFR',5,2),
('SELF06','SELF','Cout opportunite',6,2),
('CCA01','CCA','Soldes par associe',1,1),
('CCA02','CCA','Exigibilite et blocage',2,1),
('CCA03','CCA','Apports et retraits',3,1),
('CCA04','CCA','Remuneration et fiscalite',4,1),
('CCA05','CCA','Conversion en capital',5,2),
('CCA06','CCA','Subordination et conventions',6,2),
('BANK01','BANK','Credits investissement',1,1),
('BANK02','BANK','Credits exploitation',2,1),
('BANK03','BANK','Lignes court terme',3,1),
('BANK04','BANK','Taux et commissions',4,1),
('BANK05','BANK','Garanties et covenants',5,2),
('BANK06','BANK','Comparaison offres documentees',6,2),
('ALT01','ALT','Leasing et credit bail',1,1),
('ALT02','ALT','Factoring et recours',2,1),
('ALT03','ALT','Credit fournisseur',3,1),
('ALT04','ALT','Apports en capital',4,1),
('ALT05','ALT','Subventions et eligibilite',5,2),
('ALT06','ALT','Cession actifs et autres solutions',6,2),
('WACC01','WACC','Cout des fonds propres',1,1),
('WACC02','WACC','Cout marginal dette',2,1),
('WACC03','WACC','Cout economique CCA',3,1),
('WACC04','WACC','Ponderations valeurs economiques',4,1),
('WACC05','WACC','Bouclier fiscal utilisable',5,2),
('WACC06','WACC','Sensibilite WACC',6,2),
('LEV01','LEV','Rentabilite economique',1,1),
('LEV02','LEV','Cout dette apres impot',2,1),
('LEV03','LEV','Levier positif ou negatif',3,1),
('LEV04','LEV','ROE avant et apres',4,1),
('LEV05','LEV','Risque accru des fonds propres',5,2),
('LEV06','LEV','Impact des charges financieres',6,2),
('CAPACITY01','CAPACITY','CFADS central',1,1),
('CAPACITY02','CAPACITY','CFADS prudent',2,1),
('CAPACITY03','CAPACITY','Service dette existante',3,1),
('CAPACITY04','CAPACITY','DSCR cible',4,1),
('CAPACITY05','CAPACITY','Plafond dette et garanties',5,2),
('CAPACITY06','CAPACITY','Capacite prudente',6,2),
('DEBT01','DEBT','Principal et maturite',1,1),
('DEBT02','DEBT','Taux fixe ou variable',2,1),
('DEBT03','DEBT','Amortissement et differes',3,1),
('DEBT04','DEBT','Echeancier et frais',4,1),
('DEBT05','DEBT','Covenants et garanties',5,2),
('DEBT06','DEBT','Refinancement et remboursement anticipe',6,2),
('INV01','INV','Flux incrementaux et scenario sans projet',1,1),
('INV02','INV','Investissement initial et BFR',2,1),
('INV03','INV','VAN et taux actualisation',3,1),
('INV04','INV','TRI et flux non conventionnels',4,1),
('INV05','INV','Payback et valeur residuelle',5,2),
('INV06','INV','Sensibilite et decision',6,2),
('VALUE01','VALUE','NOPAT normalise',1,1),
('VALUE02','VALUE','Capitaux investis moyens',2,1),
('VALUE03','VALUE','ROIC',3,1),
('VALUE04','VALUE','Ecart ROIC WACC',4,1),
('VALUE05','VALUE','EVA',5,2),
('VALUE06','VALUE','Allocation du capital',6,2),
('VAL01','VAL','Normalisation des resultats',1,1),
('VAL02','VAL','DCF FCFF',2,1),
('VAL03','VAL','Valeur terminale',3,1),
('VAL04','VAL','Multiples comparables',4,1),
('VAL05','VAL','Actif net reevalue',5,2),
('VAL06','VAL','Passage valeur entreprise a fonds propres',6,2),
('DIV01','DIV','Benefice distribuable documente',1,1),
('DIV02','DIV','Contraintes juridiques et contractuelles',2,1),
('DIV03','DIV','Reserve tresorerie',3,1),
('DIV04','DIV','Besoins reinvestissement',4,1),
('DIV05','DIV','Comparaison distribution retention',5,2),
('DIV06','DIV','Decision des associes',6,2),
('BFR01','BFR','DSO et recouvrement',1,1),
('BFR02','BFR','DPO et fournisseurs',2,1),
('BFR03','BFR','DIO et stocks',3,1),
('BFR04','BFR','Avances clients et fournisseurs',4,1),
('BFR05','BFR','Effet cash et cout des mesures',5,2),
('BFR06','BFR','Contraintes commerciales et legales',6,2),
('CASH01','CASH','Liquidite disponible non bloquee',1,1),
('CASH02','CASH','Reserve minimale',2,1),
('CASH03','CASH','Budget et echeances',3,1),
('CASH04','CASH','Placement des excedents',4,1),
('CASH05','CASH','Risque de contrepartie',5,2),
('CASH06','CASH','Gestion des deficits',6,2),
('RESTRUCT01','RESTRUCT','Origines du desequilibre',1,1),
('RESTRUCT02','RESTRUCT','Conversion de CCA',2,1),
('RESTRUCT03','RESTRUCT','Recapitalisation',3,1),
('RESTRUCT04','RESTRUCT','Reechelonnement',4,1),
('RESTRUCT05','RESTRUCT','Cession d actifs',5,2),
('RESTRUCT06','RESTRUCT','Scenario de redressement',6,2),
('GROUP01','GROUP','Relations juridiques documentees',1,1),
('GROUP02','GROUP','Flux reciproques',2,1),
('GROUP03','GROUP','Mutualisation et conventions',3,1),
('GROUP04','GROUP','Garanties croisees',4,1),
('GROUP05','GROUP','Risque de contagion',5,2),
('GROUP06','GROUP','Conformite fiscale et gouvernance',6,2),
('SIM01','SIM','Scenario sans changement',1,1),
('SIM02','SIM','Scenario financement interne',2,1),
('SIM03','SIM','Scenario mixte',3,1),
('SIM04','SIM','Scenario dette et stress',4,1),
('SIM05','SIM','Comparaison valeur et liquidite',5,2),
('SIM06','SIM','Hypotheses et limites',6,2),
('DEC01','DEC','Synthese chiffree',1,1),
('DEC02','DEC','Option recommandee et alternatives',2,1),
('DEC03','DEC','Validation des risques',3,1),
('DEC04','DEC','Validation juridique et fiscale',4,1),
('DEC05','DEC','Decision habilitee',5,2),
('DEC06','DEC','Responsables jalons et suivi',6,2);
CREATE TABLE fe_dossier (
 dossier_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year int NOT NULL, version_no int NOT NULL CHECK(version_no>0),
 df_dossier_id bigint NOT NULL, title text NOT NULL CHECK(btrim(title)<>''),
 status review_status NOT NULL DEFAULT 'draft', prepared_by bigint NOT NULL REFERENCES app_user,
 reviewed_by bigint REFERENCES app_user, reviewed_at timestamptz, review_note text,
 decision text CHECK(decision IN ('proceed','conditional','defer','reject','inconclusive')),
 selected_scenario_id bigint, summary text, limitations text, created_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(company_code,dossier_id), UNIQUE(company_code,fiscal_year,version_no),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 FOREIGN KEY(company_code,df_dossier_id) REFERENCES df_dossier(company_code,dossier_id),
 CHECK(reviewed_by IS NULL OR reviewed_by<>prepared_by));
CREATE UNIQUE INDEX fe_one_approved ON fe_dossier(company_code,fiscal_year) WHERE status='approved';
CREATE TABLE fe_answer (
 company_code text NOT NULL, dossier_id bigint NOT NULL, question_code text NOT NULL REFERENCES fe_question,
 status text NOT NULL DEFAULT 'todo' CHECK(status IN ('todo','in_progress','done','na','insufficient')),
 conclusion text, evidence_note text,
 PRIMARY KEY(dossier_id,question_code), FOREIGN KEY(company_code,dossier_id) REFERENCES fe_dossier(company_code,dossier_id),
 CHECK(status NOT IN ('done','na','insufficient') OR nullif(btrim(conclusion),'') IS NOT NULL));
CREATE TABLE fe_evidence (
 company_code text NOT NULL, dossier_id bigint NOT NULL, document_id bigint NOT NULL,
 purpose text NOT NULL, PRIMARY KEY(dossier_id,document_id),
 FOREIGN KEY(company_code,dossier_id) REFERENCES fe_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id));
-- Scenario : un perimetre et une date initiale communes aux alternatives.
CREATE TABLE fe_scenario (
 scenario_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL,dossier_id bigint NOT NULL,
 title text NOT NULL, kind text NOT NULL CHECK(kind IN ('baseline','internal','mixed','external','stress','restructure','custom')),
 valuation_date date NOT NULL, horizon_years int NOT NULL CHECK(horizon_years BETWEEN 1 AND 30),
 scope_note text NOT NULL CHECK(btrim(scope_note)<>''), assumptions text NOT NULL CHECK(btrim(assumptions)<>''),
 opening_free_cash mad NOT NULL, cash_floor mad NOT NULL CHECK(cash_floor>=0),
 initial_existing_debt mad NOT NULL CHECK(initial_existing_debt>=0), debt_ceiling mad CHECK(debt_ceiling>=0),
 dscr_target numeric CHECK(dscr_target>=1),
 UNIQUE(company_code,dossier_id,scenario_id), UNIQUE(dossier_id,title),
 FOREIGN KEY(company_code,dossier_id) REFERENCES fe_dossier(company_code,dossier_id));
CREATE UNIQUE INDEX fe_baseline_unique ON fe_scenario(dossier_id) WHERE kind='baseline';
ALTER TABLE fe_dossier ADD FOREIGN KEY(company_code,dossier_id,selected_scenario_id) REFERENCES fe_scenario(company_code,dossier_id,scenario_id);
-- Emplois et ressources a t0, une seule affectation par flux. Ne pas inclure
-- les flux futurs ni les liquidites deja comptees dans opening_free_cash.
CREATE TABLE fe_funding_line (
 line_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,
 side text NOT NULL CHECK(side IN ('use','source')),
 nature text NOT NULL CHECK(nature IN ('capex','bfr','refinancing','fees','other_use','equity','cca','bank','lease','grant','asset_sale','other_source')),
 amount mad NOT NULL CHECK(amount>=0), label text NOT NULL, source_note text NOT NULL,
 CHECK((side='use' AND nature IN ('capex','bfr','refinancing','fees','other_use')) OR (side='source' AND nature IN ('equity','cca','bank','lease','grant','asset_sale','other_source'))),
 FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fe_scenario(company_code,dossier_id,scenario_id));
-- Comparateur d'offres. Les echeances automatiques concernent uniquement les
-- prets a annuites annuelles constantes, taux fixe, sans differe. Autres offres : devis manuel.
CREATE TABLE fe_offer (
 offer_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,
 funding_id bigint, provider text NOT NULL, instrument text NOT NULL CHECK(instrument IN ('bank','cca','lease','factoring','equity','supplier','grant','other')),
 calculation_method text NOT NULL CHECK(calculation_method IN ('fixed_annual','manual')),
 principal mad NOT NULL CHECK(principal>0), annual_rate numeric CHECK(annual_rate BETWEEN 0 AND 1),
 term_years int CHECK(term_years BETWEEN 1 AND 30), upfront_fees mad CHECK(upfront_fees>=0 AND upfront_fees<principal),
 recurring_annual_fees mad CHECK(recurring_annual_fees>=0), guarantee_note text, covenant_note text,
 manual_total_cost mad, offer_date date, validity_end date, source_note text NOT NULL,
 CHECK(calculation_method<>'fixed_annual' OR (instrument IN ('bank','cca') AND annual_rate IS NOT NULL AND term_years IS NOT NULL AND upfront_fees IS NOT NULL AND recurring_annual_fees IS NOT NULL)),
 CHECK(validity_end IS NULL OR offer_date IS NULL OR validity_end>=offer_date),
 UNIQUE(company_code,dossier_id,offer_id), FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fe_scenario(company_code,dossier_id,scenario_id),
 FOREIGN KEY(company_code,funding_id) REFERENCES funding_option(company_code,funding_id));
-- Flux annuels fournis par le modele previsionnel valide ou par simulation documentee.
-- CFADS : flux apres impots cash, variation BFR et investissements indispensables,
-- avant service de dette. Other_net_cash : flux non inclus dans CFADS, signes.
-- Les nouveaux emprunts annuels sont integres ici seulement, pas a t0.
CREATE TABLE fe_cash_year (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,year_no int NOT NULL CHECK(year_no BETWEEN 1 AND 30),
 cfads mad NOT NULL, existing_service mad NOT NULL CHECK(existing_service>=0), new_service mad NOT NULL CHECK(new_service>=0),
 new_borrowing mad NOT NULL CHECK(new_borrowing>=0), new_equity mad NOT NULL CHECK(new_equity>=0),
 cca_in mad NOT NULL CHECK(cca_in>=0), cca_out mad NOT NULL CHECK(cca_out>=0), dividends mad NOT NULL CHECK(dividends>=0),
 other_net_cash mad NOT NULL, closing_financial_debt mad NOT NULL CHECK(closing_financial_debt>=0), source_note text NOT NULL,
 PRIMARY KEY(scenario_id,year_no), FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fe_scenario(company_code,dossier_id,scenario_id));
-- Capacite de dette : inputs independants, CFADS annuel prudent constant sur horizon.
CREATE TABLE fe_capacity (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint PRIMARY KEY,
 cfads_base mad NOT NULL,cfads_stress mad NOT NULL CHECK(cfads_stress<=cfads_base),
 existing_service mad NOT NULL CHECK(existing_service>=0), annual_rate numeric NOT NULL CHECK(annual_rate BETWEEN 0 AND 1),
 term_years int NOT NULL CHECK(term_years BETWEEN 1 AND 30), dscr_target numeric NOT NULL CHECK(dscr_target>=1),
 existing_debt mad NOT NULL CHECK(existing_debt>=0), debt_ceiling mad NOT NULL CHECK(debt_ceiling>=0),
 annual_fees mad NOT NULL CHECK(annual_fees>=0), assumptions text NOT NULL,
 FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fe_scenario(company_code,dossier_id,scenario_id));
-- WACC : ponderations en valeurs economiques/cibles documentees. CCA distincts
-- de la dette externe et des fonds propres. Taux fiscal EFFECTIF de bouclier,
-- pas un taux legal automatique. Valeur zero explicite si bouclier inutilisable.
CREATE TABLE fe_capital_cost (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint PRIMARY KEY,
 equity_value mad NOT NULL CHECK(equity_value>=0), debt_value mad NOT NULL CHECK(debt_value>=0), cca_value mad NOT NULL CHECK(cca_value>=0),
 equity_cost numeric NOT NULL CHECK(equity_cost>=0), debt_cost numeric NOT NULL CHECK(debt_cost>=0), cca_cost numeric NOT NULL CHECK(cca_cost>=0),
 debt_tax_shield numeric NOT NULL CHECK(debt_tax_shield BETWEEN 0 AND 1), cca_tax_shield numeric NOT NULL CHECK(cca_tax_shield BETWEEN 0 AND 1),
 nopat mad, invested_capital_avg mad CHECK(invested_capital_avg>0), capital_basis text NOT NULL, source_note text NOT NULL,
 CHECK(equity_value+debt_value+cca_value>0), FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fe_scenario(company_code,dossier_id,scenario_id));
-- Projets et flux incrementaux apres impot, hors financement (FCFF projet).
-- Initial_outlay comprend CAPEX et BFR initial. Terminal cash inclut la reprise BFR
-- et valeur residuelle nettes d'impots si applicable; expliciter 0 si aucune.
CREATE TABLE fe_project (
 project_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,
 linked_project_id bigint, title text NOT NULL, horizon_years int NOT NULL CHECK(horizon_years BETWEEN 1 AND 30),
 initial_outlay mad NOT NULL CHECK(initial_outlay>0), discount_rate numeric NOT NULL CHECK(discount_rate>-1),
 terminal_cash mad NOT NULL, incremental_basis text NOT NULL, source_note text NOT NULL,
 UNIQUE(company_code,dossier_id,project_id), FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fe_scenario(company_code,dossier_id,scenario_id),
 FOREIGN KEY(company_code,linked_project_id) REFERENCES investment_project(company_code,project_id));
CREATE TABLE fe_project_flow (
 company_code text NOT NULL,dossier_id bigint NOT NULL,project_id bigint NOT NULL,year_no int NOT NULL CHECK(year_no BETWEEN 1 AND 30),
 incremental_fcff mad NOT NULL, source_note text NOT NULL,
 PRIMARY KEY(project_id,year_no), FOREIGN KEY(company_code,dossier_id,project_id) REFERENCES fe_project(company_code,dossier_id,project_id));
-- Valorisation entreprise par FCFF a fin d'annee. WACC > g obligatoire.
-- Bridge explicite vers fonds propres, CCA deduits si dette financiere non comprise ailleurs.
CREATE TABLE fe_valuation (
 valuation_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,
 title text NOT NULL, horizon_years int NOT NULL CHECK(horizon_years BETWEEN 1 AND 30),
 wacc numeric NOT NULL CHECK(wacc>0), terminal_growth numeric NOT NULL CHECK(terminal_growth>-1 AND terminal_growth<wacc),
 normalized_terminal_fcff mad NOT NULL CHECK(normalized_terminal_fcff>=0),
 free_nonoperating_cash mad NOT NULL CHECK(free_nonoperating_cash>=0), financial_debt mad NOT NULL CHECK(financial_debt>=0),
 cca_debt mad NOT NULL CHECK(cca_debt>=0), other_equity_adjustment mad NOT NULL,
 normalized_ebitda mad, ev_ebitda_multiple numeric CHECK(ev_ebitda_multiple>0), adjusted_net_assets mad,
 source_note text NOT NULL, terminal_basis text NOT NULL,
 UNIQUE(company_code,dossier_id,valuation_id), FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fe_scenario(company_code,dossier_id,scenario_id));
CREATE TABLE fe_valuation_flow (
 company_code text NOT NULL,dossier_id bigint NOT NULL,valuation_id bigint NOT NULL,year_no int NOT NULL CHECK(year_no BETWEEN 1 AND 30),
 fcff mad NOT NULL,source_note text NOT NULL,PRIMARY KEY(valuation_id,year_no),
 FOREIGN KEY(company_code,dossier_id,valuation_id) REFERENCES fe_valuation(company_code,dossier_id,valuation_id));
-- Simulation statique CCA : dettes et cash hors CCA; aucun mouvement automatique en comptabilite.
CREATE TABLE fe_cca_simulation (
 simulation_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,
 title text NOT NULL,opening_equity mad NOT NULL,opening_other_debt mad NOT NULL CHECK(opening_other_debt>=0),
 opening_cca mad NOT NULL CHECK(opening_cca>=0),opening_cash mad NOT NULL,
 injection_cca mad NOT NULL CHECK(injection_cca>=0), repayment_cca mad NOT NULL CHECK(repayment_cca>=0),
 conversion_to_equity mad NOT NULL CHECK(conversion_to_equity>=0), replacement_bank_debt mad NOT NULL CHECK(replacement_bank_debt>=0),
 fees_paid mad NOT NULL CHECK(fees_paid>=0), legal_tax_note text NOT NULL,
 CHECK(repayment_cca+conversion_to_equity<=opening_cca+injection_cca),
 FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fe_scenario(company_code,dossier_id,scenario_id));
-- BFR : convention stable, flux annuels TTC pour clients/fournisseurs; stock HT.
CREATE TABLE fe_bfr_simulation (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint PRIMARY KEY,
 sales_ttc mad NOT NULL CHECK(sales_ttc>=0), purchases_ttc mad NOT NULL CHECK(purchases_ttc>=0), stock_cost_ht mad NOT NULL CHECK(stock_cost_ht>=0),
 days_in_year int NOT NULL CHECK(days_in_year IN (360,365,366)),
 dso_before numeric NOT NULL CHECK(dso_before>=0),dso_after numeric NOT NULL CHECK(dso_after>=0),
 dpo_before numeric NOT NULL CHECK(dpo_before>=0),dpo_after numeric NOT NULL CHECK(dpo_after>=0),
 dio_before numeric NOT NULL CHECK(dio_before>=0),dio_after numeric NOT NULL CHECK(dio_after>=0),
 implementation_cost mad NOT NULL CHECK(implementation_cost>=0), assumptions text NOT NULL,
 FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES fe_scenario(company_code,dossier_id,scenario_id));
CREATE TABLE fe_action (
 action_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 title text NOT NULL, rationale text NOT NULL, owner_id bigint REFERENCES app_user,due_date date,
 budget_mad mad CHECK(budget_mad>=0), expected_impact_mad mad, kpi_code text, target_value numeric,
 status text NOT NULL DEFAULT 'proposed' CHECK(status IN ('proposed','accepted','rejected')),
 FOREIGN KEY(company_code,dossier_id) REFERENCES fe_dossier(company_code,dossier_id));
-- VUES : aucune valeur manquante remplacee par zero sauf sommes de flux
-- d'un registre vide (zero flux saisi, et non preuve d'absence de besoin).
CREATE VIEW v_fe_question_detail WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.dossier_id,a.axis_code,a.label AS axis_label,a.sort_order AS axis_order,
 q.question_code,q.label,q.priority,q.sort_order AS question_order,r.status,r.conclusion,r.evidence_note
FROM fe_dossier d CROSS JOIN fe_question q JOIN fe_axis a USING(axis_code)
LEFT JOIN fe_answer r ON r.dossier_id=d.dossier_id AND r.question_code=q.question_code;
CREATE VIEW v_fe_progress WITH (security_invoker=true) AS
SELECT company_code,fiscal_year,dossier_id,axis_code,axis_label,axis_order,count(*) AS expected,
 count(*) FILTER(WHERE status IN ('done','na','insufficient')) AS treated,
 count(*) FILTER(WHERE priority=1 AND coalesce(status,'todo') IN ('todo','in_progress')) AS p1_pending,
 count(*) FILTER(WHERE priority=1 AND status='insufficient') AS p1_insufficient
FROM v_fe_question_detail GROUP BY company_code,fiscal_year,dossier_id,axis_code,axis_label,axis_order;
CREATE VIEW v_fe_funding_plan WITH (security_invoker=true) AS
WITH a AS (SELECT s.company_code,s.dossier_id,s.scenario_id,s.title,s.opening_free_cash,s.cash_floor,
 count(l.line_id) AS lines,
 coalesce(sum(l.amount) FILTER(WHERE l.side='use'),0) AS uses_mad,
 coalesce(sum(l.amount) FILTER(WHERE l.side='source'),0) AS sources_mad
 FROM fe_scenario s LEFT JOIN fe_funding_line l USING(company_code,dossier_id,scenario_id)
 GROUP BY s.scenario_id)
SELECT a.*,opening_free_cash+sources_mad-uses_mad AS post_initial_cash,
 greatest(0,cash_floor-(opening_free_cash+sources_mad-uses_mad)) AS initial_funding_gap
FROM a;
CREATE VIEW v_fe_offer WITH (security_invoker=true) AS
WITH a AS (SELECT o.*,CASE WHEN calculation_method='fixed_annual' THEN principal/annuity_factor(annual_rate,term_years) END AS annual_payment FROM fe_offer o)
SELECT a.*,annual_payment+recurring_annual_fees AS annual_cash_service,
 CASE WHEN calculation_method='fixed_annual' THEN annual_payment*term_years-principal+upfront_fees+recurring_annual_fees*term_years ELSE manual_total_cost END AS total_nominal_cost,
 CASE WHEN calculation_method='fixed_annual' THEN principal-upfront_fees END AS net_initial_proceeds,
 CASE WHEN calculation_method='fixed_annual' THEN conventional_irr(principal-upfront_fees, array_fill((annual_payment+recurring_annual_fees)::numeric,ARRAY[term_years])) END AS indicative_effective_annual_cost
FROM a;
-- Echeancier non arrondi pour calcul ; afficher 2 decimales, ajuster la derniere
-- echeance selon contrat. Pas de taux variable, differe, ou mensualites ici.
CREATE VIEW v_fe_debt_schedule WITH (security_invoker=true) AS
WITH a AS (SELECT o.*,g.year_no,
 CASE WHEN annual_rate=0 THEN principal-annual_payment*(g.year_no-1)
 ELSE principal*power(1+annual_rate,g.year_no-1)-annual_payment*(power(1+annual_rate,g.year_no-1)-1)/annual_rate END AS opening_principal
 FROM v_fe_offer o CROSS JOIN LATERAL generate_series(1,o.term_years) g(year_no) WHERE calculation_method='fixed_annual')
SELECT company_code,dossier_id,scenario_id,offer_id,year_no,opening_principal,
 opening_principal*annual_rate AS interest,
 CASE WHEN year_no=term_years THEN opening_principal ELSE annual_payment-opening_principal*annual_rate END AS principal_repaid,
 recurring_annual_fees AS fees,
 CASE WHEN year_no=term_years THEN 0 ELSE opening_principal*(1+annual_rate)-annual_payment END AS closing_principal,
 CASE WHEN year_no=term_years THEN opening_principal*(1+annual_rate)+recurring_annual_fees ELSE annual_payment+recurring_annual_fees END AS cash_payment
FROM a;
CREATE VIEW v_fe_cash_year WITH (security_invoker=true) AS
WITH a AS (SELECT y.*,s.horizon_years,s.cash_floor,s.dscr_target,s.debt_ceiling,p.post_initial_cash,
 cfads-existing_service-new_service+new_borrowing+new_equity+cca_in-cca_out-dividends+other_net_cash AS net_flow
 FROM fe_cash_year y JOIN fe_scenario s USING(company_code,dossier_id,scenario_id) JOIN v_fe_funding_plan p USING(company_code,dossier_id,scenario_id)),
b AS (SELECT a.*,post_initial_cash+sum(net_flow) OVER(PARTITION BY scenario_id ORDER BY year_no ROWS UNBOUNDED PRECEDING) AS closing_cash,
 count(*) OVER(PARTITION BY scenario_id ORDER BY year_no ROWS UNBOUNDED PRECEDING)=year_no AS sequence_ok FROM a)
SELECT b.*,CASE WHEN sequence_ok AND year_no<=horizon_years THEN closing_cash-cash_floor END AS cash_headroom,
 CASE WHEN existing_service+new_service>0 THEN cfads/(existing_service+new_service) END AS dscr,
 CASE WHEN debt_ceiling IS NOT NULL THEN closing_financial_debt>debt_ceiling END AS debt_ceiling_breach
FROM b;
CREATE VIEW v_fe_capacity WITH (security_invoker=true) AS
WITH a AS (SELECT c.*,
 greatest(0,cfads_base/dscr_target-existing_service-annual_fees)*annuity_factor(annual_rate,term_years) AS base_capacity,
 greatest(0,cfads_stress/dscr_target-existing_service-annual_fees)*annuity_factor(annual_rate,term_years) AS stress_capacity,
 greatest(0,debt_ceiling-existing_debt) AS ceiling_capacity FROM fe_capacity c)
SELECT a.*,least(base_capacity,stress_capacity,ceiling_capacity) AS prudent_capacity_mad FROM a;
CREATE VIEW v_fe_wacc WITH (security_invoker=true) AS
WITH a AS (SELECT c.*,(equity_value*equity_cost+debt_value*debt_cost*(1-debt_tax_shield)+cca_value*cca_cost*(1-cca_tax_shield))/(equity_value+debt_value+cca_value) AS wacc,
 nopat/nullif(invested_capital_avg,0) AS roic FROM fe_capital_cost c)
SELECT a.*,roic-wacc AS economic_spread,nopat-wacc*invested_capital_avg AS eva_mad FROM a;
-- Payback : premier franchissement, interpolation intra-annuelle lineaire.
-- Si flux non conventionnels, il ne garantit pas une recuperation definitive.
CREATE VIEW v_fe_project_returns WITH (security_invoker=true) AS
WITH f AS (SELECT p.project_id,p.initial_outlay,p.discount_rate,p.horizon_years,x.year_no,
 x.incremental_fcff+CASE WHEN x.year_no=p.horizon_years THEN p.terminal_cash ELSE 0 END AS flow
 FROM fe_project p JOIN fe_project_flow x USING(company_code,dossier_id,project_id) WHERE x.year_no<=p.horizon_years),
g AS (SELECT f.*,flow/power(1+discount_rate,year_no) AS discounted_flow FROM f),
h AS (SELECT g.*,-initial_outlay+sum(flow) OVER(PARTITION BY project_id ORDER BY year_no ROWS UNBOUNDED PRECEDING) AS cumulative,
 -initial_outlay+sum(discounted_flow) OVER(PARTITION BY project_id ORDER BY year_no ROWS UNBOUNDED PRECEDING) AS discounted_cumulative FROM g),
k AS (SELECT project_id,count(*) AS years_count,sum(discounted_flow) AS pv,sum(flow) AS total_flow,array_agg(flow ORDER BY year_no) AS flows,
 min(CASE WHEN flow>0 AND cumulative>=0 AND cumulative-flow<0 THEN year_no-1+(flow-cumulative)/nullif(flow,0) END) AS payback,
 min(CASE WHEN discounted_flow>0 AND discounted_cumulative>=0 AND discounted_cumulative-discounted_flow<0 THEN year_no-1+(discounted_flow-discounted_cumulative)/nullif(discounted_flow,0) END) AS discounted_payback FROM h GROUP BY project_id),
b AS (SELECT p.*,k.years_count,k.pv,k.total_flow,k.flows,k.payback,k.discounted_payback,coalesce(k.years_count=p.horizon_years,false) AND NOT EXISTS(SELECT 1 FROM fe_project_flow x WHERE x.project_id=p.project_id AND x.year_no>p.horizon_years) AS complete FROM fe_project p LEFT JOIN k USING(project_id))
SELECT company_code,dossier_id,scenario_id,project_id,title,horizon_years,initial_outlay,discount_rate,complete,
 CASE WHEN complete THEN pv-initial_outlay END AS npv_mad,
 CASE WHEN complete THEN conventional_irr(initial_outlay,flows) END AS irr,
 CASE WHEN complete THEN pv/initial_outlay END AS profitability_index,
 CASE WHEN complete THEN (total_flow-initial_outlay)/initial_outlay END AS cumulative_roi,
 CASE WHEN complete THEN payback END AS payback_years,
 CASE WHEN complete THEN discounted_payback END AS discounted_payback_years
FROM b;
-- DCF : normalized_terminal_fcff represente FCFF de l'annee N, a faire croitre de g.
CREATE VIEW v_fe_valuation WITH (security_invoker=true) AS
WITH a AS (SELECT v.*,count(f.year_no) FILTER(WHERE f.year_no<=v.horizon_years)=v.horizon_years AND count(f.year_no) FILTER(WHERE f.year_no>v.horizon_years)=0 AS complete,
 sum(f.fcff/power(1+v.wacc,f.year_no)) FILTER(WHERE f.year_no<=v.horizon_years) AS explicit_pv,
 v.normalized_terminal_fcff*(1+v.terminal_growth)/(v.wacc-v.terminal_growth) AS terminal_ev
 FROM fe_valuation v LEFT JOIN fe_valuation_flow f USING(company_code,dossier_id,valuation_id) GROUP BY v.valuation_id),
b AS (SELECT a.*,CASE WHEN complete THEN explicit_pv+terminal_ev/power(1+wacc,horizon_years) END AS dcf_enterprise_value,
 CASE WHEN normalized_ebitda>0 THEN normalized_ebitda*ev_ebitda_multiple END AS multiples_enterprise_value,
 free_nonoperating_cash-financial_debt-cca_debt+other_equity_adjustment AS equity_bridge FROM a)
SELECT b.*,dcf_enterprise_value+equity_bridge AS dcf_equity_value,
 multiples_enterprise_value+equity_bridge AS multiples_equity_value,
 terminal_ev/power(1+wacc,horizon_years)/nullif(dcf_enterprise_value,0) AS terminal_value_fraction
FROM b;
CREATE VIEW v_fe_cca WITH (security_invoker=true) AS
WITH a AS (SELECT s.*,opening_equity+conversion_to_equity-fees_paid AS closing_equity,
 opening_other_debt+replacement_bank_debt AS closing_other_debt,
 opening_cca+injection_cca-repayment_cca-conversion_to_equity AS closing_cca,
 opening_cash+injection_cca-repayment_cca+replacement_bank_debt-fees_paid AS closing_cash FROM fe_cca_simulation s)
SELECT a.*,CASE WHEN opening_equity>0 THEN (opening_other_debt+opening_cca)/opening_equity END AS gearing_before,
 CASE WHEN closing_equity>0 THEN (closing_other_debt+closing_cca)/closing_equity END AS gearing_after,
 closing_cash-opening_cash AS cash_change FROM a;
CREATE VIEW v_fe_bfr WITH (security_invoker=true) AS
WITH a AS (SELECT b.*,sales_ttc*(dso_before-dso_after)/days_in_year AS customer_release,
 purchases_ttc*(dpo_after-dpo_before)/days_in_year AS supplier_release,
 stock_cost_ht*(dio_before-dio_after)/days_in_year AS inventory_release FROM fe_bfr_simulation b)
SELECT a.*,customer_release+supplier_release+inventory_release AS gross_cash_release,
 customer_release+supplier_release+inventory_release-implementation_cost AS net_cash_release FROM a;
CREATE VIEW v_fe_scenario_dashboard WITH (security_invoker=true) AS
WITH c AS (SELECT scenario_id,count(*) AS years_count,bool_and(sequence_ok AND year_no<=horizon_years) AS sequence_ok,
 min(closing_cash) AS minimum_annual_cash,min(cash_headroom) AS minimum_annual_headroom,
 min(dscr) AS minimum_dscr,count(*) FILTER(WHERE dscr<dscr_target) AS dscr_breaches,
 count(*) FILTER(WHERE debt_ceiling_breach) AS debt_breaches,
 max(closing_cash) FILTER(WHERE year_no=horizon_years) AS terminal_cash FROM v_fe_cash_year GROUP BY scenario_id)
SELECT s.company_code,s.dossier_id,s.scenario_id,s.title,s.kind,s.valuation_date,s.horizon_years,s.scope_note,
 p.sources_mad,p.uses_mad,p.post_initial_cash,p.initial_funding_gap,
 coalesce(c.years_count=s.horizon_years AND c.sequence_ok,false) AS complete,
 CASE WHEN c.years_count=s.horizon_years AND c.sequence_ok THEN least(p.post_initial_cash,c.minimum_annual_cash) END AS minimum_cash,
 CASE WHEN c.years_count=s.horizon_years AND c.sequence_ok THEN greatest(p.initial_funding_gap,-c.minimum_annual_headroom,0) END AS maximum_funding_gap,
 CASE WHEN c.years_count=s.horizon_years AND c.sequence_ok THEN c.minimum_dscr END AS minimum_dscr,
 CASE WHEN c.years_count=s.horizon_years AND c.sequence_ok THEN c.terminal_cash END AS terminal_cash,
 c.dscr_breaches,c.debt_breaches,w.wacc,w.roic,w.eva_mad,k.prudent_capacity_mad
FROM fe_scenario s JOIN v_fe_funding_plan p USING(company_code,dossier_id,scenario_id)
LEFT JOIN c USING(scenario_id) LEFT JOIN v_fe_wacc w USING(company_code,dossier_id,scenario_id)
LEFT JOIN v_fe_capacity k USING(company_code,dossier_id,scenario_id);
-- Ecarts versus reference ; comparaison uniquement a perimetre, date et horizon identiques.
CREATE VIEW v_fe_scenario_comparison WITH (security_invoker=true) AS
SELECT a.*,b.scenario_id AS baseline_id,
 CASE WHEN a.complete AND b.complete AND ROW(a.valuation_date,a.horizon_years,a.scope_note)=ROW(b.valuation_date,b.horizon_years,b.scope_note) THEN a.terminal_cash-b.terminal_cash END AS terminal_cash_delta,
 CASE WHEN a.complete AND b.complete AND ROW(a.valuation_date,a.horizon_years,a.scope_note)=ROW(b.valuation_date,b.horizon_years,b.scope_note) THEN a.maximum_funding_gap-b.maximum_funding_gap END AS funding_gap_delta
FROM v_fe_scenario_dashboard a LEFT JOIN v_fe_scenario_dashboard b ON b.dossier_id=a.dossier_id AND b.kind='baseline';
-- Sensibilite DCF illustrative +/- 1 point de WACC et g, sur FCFF explicites constants.
CREATE VIEW v_fe_dcf_sensitivity WITH (security_invoker=true) AS
WITH a AS (SELECT v.*,v.wacc+x.delta AS stressed_wacc,v.terminal_growth+y.delta AS stressed_growth
 FROM v_fe_valuation v CROSS JOIN (VALUES(-0.01::numeric),(0::numeric),(0.01::numeric)) x(delta)
 CROSS JOIN (VALUES(-0.01::numeric),(0::numeric),(0.01::numeric)) y(delta) WHERE v.complete),
b AS (SELECT a.*,CASE WHEN stressed_wacc>0 AND stressed_growth>-1 AND stressed_growth<stressed_wacc THEN
 (SELECT sum(f.fcff/power(1+a.stressed_wacc,f.year_no)) FROM fe_valuation_flow f WHERE f.valuation_id=a.valuation_id)
 +normalized_terminal_fcff*(1+stressed_growth)/nullif(stressed_wacc-stressed_growth,0)/power(1+stressed_wacc,horizon_years) END AS stressed_ev FROM a)
SELECT company_code,dossier_id,scenario_id,valuation_id,stressed_wacc,stressed_growth,stressed_ev,stressed_ev+equity_bridge AS stressed_equity_value FROM b;
CREATE VIEW v_fe_dashboard WITH (security_invoker=true) AS
WITH p AS (SELECT dossier_id,sum(expected) AS expected,sum(treated) AS treated,sum(p1_pending) AS p1_pending,sum(p1_insufficient) AS p1_insufficient FROM v_fe_progress GROUP BY dossier_id),
s AS (SELECT dossier_id,count(*) AS scenario_count,count(*) FILTER(WHERE complete) AS complete_scenarios,count(*) FILTER(WHERE maximum_funding_gap>0) AS deficit_scenarios FROM v_fe_scenario_dashboard GROUP BY dossier_id)
SELECT d.company_code,c.legal_name,c.sector,d.fiscal_year,d.dossier_id,d.version_no,d.status,d.decision,d.selected_scenario_id,d.summary,d.limitations,
 p.expected,p.treated,p.treated::numeric/nullif(p.expected,0) AS progress_fraction,p.p1_pending,p.p1_insufficient,
 coalesce(s.scenario_count,0) AS scenario_count,coalesce(s.complete_scenarios,0) AS complete_scenarios,coalesce(s.deficit_scenarios,0) AS deficit_scenarios
FROM fe_dossier d JOIN company c USING(company_code) LEFT JOIN p USING(dossier_id) LEFT JOIN s USING(dossier_id);
CREATE VIEW v_fe_portfolio WITH (security_invoker=true) AS SELECT * FROM v_fe_dashboard WHERE status='approved';
-- WORKFLOW, habilitations et audit. Les catalogues sont en lecture seule pour l'API.
CREATE FUNCTION fe_guard_dossier() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Dossier non supprimable'; END IF;
 IF NOT can_write_company(NEW.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 IF TG_OP='INSERT' THEN
  IF NEW.status<>'draft' OR NEW.prepared_by IS DISTINCT FROM actor_id() OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL OR NEW.selected_scenario_id IS NOT NULL THEN RAISE EXCEPTION 'Creation en brouillon par preparateur'; END IF;
 ELSE
  IF ROW(NEW.company_code,NEW.dossier_id,NEW.fiscal_year,NEW.version_no,NEW.df_dossier_id,NEW.prepared_by,NEW.created_at) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id,OLD.fiscal_year,OLD.version_no,OLD.df_dossier_id,OLD.prepared_by,OLD.created_at) THEN RAISE EXCEPTION 'Identite et source immuables'; END IF;
  IF OLD.status='approved' AND NEW.status='superseded' AND fa_is_reviewer(NEW.company_code) AND (to_jsonb(NEW)-'status')=(to_jsonb(OLD)-'status') THEN RETURN NEW; END IF;
  IF OLD.status IN ('approved','rejected','superseded') THEN RAISE EXCEPTION 'Dossier final immuable'; END IF;
  IF OLD.status='submitted' THEN
   IF NEW.status NOT IN ('approved','rejected') OR NOT fa_is_reviewer(NEW.company_code) OR actor_id() IS NOT DISTINCT FROM OLD.prepared_by THEN RAISE EXCEPTION 'Validation independante obligatoire'; END IF;
   IF (to_jsonb(NEW)-ARRAY['status','reviewed_by','reviewed_at','review_note']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','reviewed_by','reviewed_at','review_note']) THEN RAISE EXCEPTION 'Dossier soumis fige'; END IF;
   IF nullif(btrim(NEW.review_note),'') IS NULL THEN RAISE EXCEPTION 'Motif de revue obligatoire'; END IF;
   NEW.reviewed_by:=actor_id(); NEW.reviewed_at:=clock_timestamp();
   IF NEW.status='rejected' THEN RETURN NEW; END IF;
  ELSE
   IF actor_id() IS DISTINCT FROM OLD.prepared_by OR NEW.status NOT IN ('draft','submitted') OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Transition invalide'; END IF;
  END IF;
 END IF;
 PERFORM 1 FROM df_dossier WHERE dossier_id=NEW.df_dossier_id AND company_code=NEW.company_code AND fiscal_year=NEW.fiscal_year AND status='approved' FOR SHARE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Diagnostic approuve du meme exercice obligatoire'; END IF;
 IF NEW.status IN ('submitted','approved') THEN
  IF NEW.decision IS NULL OR nullif(btrim(NEW.summary),'') IS NULL OR nullif(btrim(NEW.limitations),'') IS NULL THEN RAISE EXCEPTION 'Decision, synthese et limites requises'; END IF;
  IF EXISTS(SELECT 1 FROM v_fe_question_detail WHERE dossier_id=NEW.dossier_id AND priority=1 AND status='done' AND nullif(btrim(evidence_note),'') IS NULL) THEN RAISE EXCEPTION 'Source ou justificatif P1 obligatoire'; END IF;
  IF EXISTS(SELECT 1 FROM v_fe_progress WHERE dossier_id=NEW.dossier_id AND p1_pending>0) THEN RAISE EXCEPTION 'P1 non traites'; END IF;
  IF NEW.decision IN ('proceed','conditional') THEN
   IF EXISTS(SELECT 1 FROM v_fe_progress WHERE dossier_id=NEW.dossier_id AND p1_insufficient>0) THEN RAISE EXCEPTION 'P1 insuffisants'; END IF;
   IF NOT EXISTS(SELECT 1 FROM fe_scenario WHERE dossier_id=NEW.dossier_id AND kind='baseline') OR NOT EXISTS(SELECT 1 FROM fe_scenario WHERE dossier_id=NEW.dossier_id AND kind NOT IN ('baseline','stress')) THEN RAISE EXCEPTION 'Scenario de reference et alternative requis'; END IF;
   IF NEW.selected_scenario_id IS NULL OR NOT EXISTS(SELECT 1 FROM fe_scenario WHERE scenario_id=NEW.selected_scenario_id AND dossier_id=NEW.dossier_id AND kind NOT IN ('baseline','stress')) THEN RAISE EXCEPTION 'Alternative retenue obligatoire'; END IF;
   IF NEW.decision='proceed' AND EXISTS(SELECT 1 FROM v_fe_scenario_dashboard WHERE scenario_id=NEW.selected_scenario_id AND (maximum_funding_gap>0 OR dscr_breaches>0 OR debt_breaches>0)) THEN RAISE EXCEPTION 'Alternative en tension : decision conditionnelle ou revision requise'; END IF;
   IF EXISTS(SELECT 1 FROM v_fe_scenario_dashboard WHERE dossier_id=NEW.dossier_id AND NOT complete) THEN RAISE EXCEPTION 'Scenario incomplet'; END IF;
   IF EXISTS(SELECT 1 FROM v_fe_project_returns WHERE dossier_id=NEW.dossier_id AND NOT complete) OR EXISTS(SELECT 1 FROM v_fe_valuation WHERE dossier_id=NEW.dossier_id AND NOT complete) THEN RAISE EXCEPTION 'Flux projet ou valorisation incomplets'; END IF;
   IF EXISTS(SELECT 1 FROM fe_scenario s JOIN fe_scenario b ON b.dossier_id=s.dossier_id AND b.kind='baseline' WHERE s.dossier_id=NEW.dossier_id AND ROW(s.valuation_date,s.horizon_years,s.scope_note) IS DISTINCT FROM ROW(b.valuation_date,b.horizon_years,b.scope_note)) THEN RAISE EXCEPTION 'Perimetres, dates ou horizons non comparables'; END IF;
   IF NOT EXISTS(SELECT 1 FROM fe_action WHERE dossier_id=NEW.dossier_id AND owner_id IS NOT NULL AND due_date IS NOT NULL) THEN RAISE EXCEPTION 'Plan action requis'; END IF;
  END IF;
  IF EXISTS(SELECT 1 FROM fe_evidence e JOIN document doc USING(company_code,document_id) WHERE e.dossier_id=NEW.dossier_id AND (doc.review<>'approved' OR doc.scan_status<>'clean')) THEN RAISE EXCEPTION 'Justificatif non valide'; END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE FUNCTION fe_seed() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 INSERT INTO fe_answer(company_code,dossier_id,question_code) SELECT NEW.company_code,NEW.dossier_id,question_code FROM fe_question;
 RETURN NEW;
END $$;
CREATE FUNCTION fe_guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE c text; did bigint; p record;
BEGIN
 IF TG_OP='DELETE' THEN c:=OLD.company_code; did:=OLD.dossier_id; ELSE c:=NEW.company_code; did:=NEW.dossier_id; END IF;
 IF TG_OP='UPDATE' AND ROW(NEW.company_code,NEW.dossier_id) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id) THEN RAISE EXCEPTION 'Dossier enfant immuable'; END IF;
 IF NOT can_write_company(c) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 SELECT status,prepared_by INTO p FROM fe_dossier WHERE company_code=c AND dossier_id=did FOR UPDATE;
 IF NOT FOUND OR p.status<>'draft' OR p.prepared_by IS DISTINCT FROM actor_id() THEN RAISE EXCEPTION 'Modification reservee au preparateur du brouillon'; END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END $$;
CREATE TRIGGER fe_dossier_guard BEFORE INSERT OR UPDATE OR DELETE ON fe_dossier FOR EACH ROW EXECUTE FUNCTION fe_guard_dossier();
CREATE TRIGGER fe_dossier_seed AFTER INSERT ON fe_dossier FOR EACH ROW EXECUTE FUNCTION fe_seed();
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['fe_dossier','fe_answer','fe_evidence','fe_scenario','fe_funding_line','fe_offer','fe_cash_year','fe_capacity','fe_capital_cost','fe_project','fe_project_flow','fe_valuation','fe_valuation_flow','fe_cca_simulation','fe_bfr_simulation','fe_action'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY fe_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY fe_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE POLICY fe_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  IF t NOT IN ('fe_dossier','fe_answer') THEN EXECUTE format('CREATE POLICY fe_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t); END IF;
  IF t<>'fe_dossier' THEN EXECUTE format('CREATE TRIGGER fe_child_guard BEFORE INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.fe_guard_child()',t); END IF;
  EXECUTE format('CREATE TRIGGER fe_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
  EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code,dossier_id)','ix_'||t||'_scope',t);
 END LOOP;
END $$;
INSERT INTO schema_version(version,description) VALUES('1.10-financial-engineering','Ingenierie financiere : 20 axes, 120 points, financement, WACC, projets et valorisation');
COMMIT;

/* CAHIER DE RECETTE ET INTEGRATION :
1. Installation en base de test PostgreSQL 15+, transaction unique ; modules socle, 07, 08 requis.
2. 20 axes / 120 questions ; dossier initialise par utilisateur habilite ; source DF approuvee meme exercice.
3. Tester RLS avec deux societes et roles non proprietaires sans BYPASSRLS ; aucun acces SQL direct navigateur.
4. Backend de confiance SET LOCAL atlas.user_id apres authentification ; privilèges minimaux sur tables/vues/sequences.
5. Test de validation independante, refus autovalidation, dossier final immuable, version suivante.
6. Pret taux zero : annuite=principal/n ; pret 6% 5 ans : verifier annuite, principal et solde final.
7. Offres leasing/factoring : cout manuel, aucun echeancier automatique fictif.
8. Tester plan initial : liquidite initiale + sources - emplois, seuil de cash. Pas de double comptage autofinancement.
9. Flux annuels incomplets ou hors horizon : scenario non complet ; verifier DSCR sans service = NULL.
10. Capacite prudente = min(central,stress,plafond), frais recurrents pris en compte.
11. WACC avec CCA et sans bouclier ; ROIC/EVA NULL si inputs manquants.
12. VAN / TRI / Payback : flux incrementaux, terminal inclus une seule fois, TRI NULL si flux non conventionnels.
13. DCF : g<WACC ; tester bridge de valeur et flux incomplets ; multiples non pertinents si EBITDA <=0.
14. CCA : conversion sans cash, remboursement avec cash, frais supposes charges immediates hors effet fiscal.
15. BFR : reduction DSO et DIO, augmentation DPO liberent cash toutes choses egales par ailleurs.
16. Comparaison alternatives avec meme date, horizon et perimetre ; conserver les justificatifs.
17. Ne pas valider une decision d'investissement sur seul score : examiner VAN, stress, seuil de cash, dette, droit et fiscalite.
18. Le dossier est une revue analytique, pas une autorisation juridique de contracter ou distribuer des fonds.
API cible (a developper) : GET/POST /engineering/dossiers ; PATCH /engineering/dossiers/{id}/answers ;
 POST /engineering/dossiers/{id}/scenarios ; POST /engineering/scenarios/{id}/offers ;
 GET /engineering/scenarios/{id}/schedule ; PUT /engineering/scenarios/{id}/cash-years ;
 PUT /engineering/scenarios/{id}/capital-cost ; POST /engineering/scenarios/{id}/projects ;
 POST /engineering/scenarios/{id}/valuations ; PUT /engineering/scenarios/{id}/capacity ;
 POST /engineering/dossiers/{id}/submit ; POST /engineering/dossiers/{id}/review ; GET /engineering/portfolio.
UI : 20 axes, plan financement, offres, echeanciers, WACC/EVA, projets, valorisation, CCA, BFR,
 comparaison des scenarios, documents et validation. Afficher NULL comme non calculable, taux x100 en %.
Limites : projections annuelles manuelles, pas de synchronisation automatique BP/risques/compliance.
 Comparaison des offres nominales et cout actuariel annuel indicatif pour prets simples ; pas de TEG/TAEG legal. Pas de calcul fiscal automatique.
 Le cash annuel peut masquer un deficit intra-annuel : verifier budget mensuel du module BP/RM.
 Pas de lien automatique entre une offre et les flux annuels : rapprocher service dette et echeancier.
 Pas de consolidation intersocietes, pas de modelisation dynamique du levier, ni optimisation mathematique.
 Rapprocher les dettes projetées avec leur echeancier, CCA et flux avec la comptabilite, avant decision.
 Valorisation indicative, a corroborer par expert, sensibilite WACC/g illustrative (+/- 1 point) a completer par des hypotheses sectorielles et des multiples.
 Revue des conditions legales, fiscales et contractuelles marocaines a la date de decision obligatoire.
*/
