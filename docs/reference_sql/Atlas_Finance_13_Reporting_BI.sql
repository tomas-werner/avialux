-- ATLAS FINANCE / MODULE 13 : REPORTING & BUSINESS INTELLIGENCE
-- PostgreSQL 15+. Migration unique après socle et modules 02,03,04,05,07,08,09,10,11,12.
-- Les vues vivent sur les données existantes ; aucune donnée financière fictive.
-- Les faits annuels et mensuels ont des grains distincts. Les ratios sont des fractions sauf indication.
-- Aucune consolidation légale : le portefeuille est un périmètre de comparaison.
-- Sécurité : backend authentifié, SET LOCAL atlas.user_id ; pas d'accès SQL direct aux utilisateurs.
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE bi_axis (axis_code text PRIMARY KEY, label text NOT NULL, sort_order int NOT NULL UNIQUE);
CREATE TABLE bi_requirement (requirement_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES bi_axis,
 label text NOT NULL, sort_order int NOT NULL, UNIQUE(axis_code,sort_order));
INSERT INTO bi_axis VALUES
('EXEC','Executive Dashboard',1),
('ACC','Reporting comptable',2),
('FIN','Reporting financier',3),
('SALES','Reporting commercial',4),
('COST','Reporting des coûts',5),
('CASH','Reporting trésorerie',6),
('BFR','Reporting BFR',7),
('CAPEX','Reporting investissements',8),
('FUND','Reporting financements',9),
('STR','Reporting stratégique',10),
('RISK','Reporting risques',11),
('TAX','Reporting juridique et fiscal',12),
('FPA','Reporting FP&A',13),
('PORT','Reporting portefeuille',14),
('DW','Data Warehouse',15),
('ETL','Power Query et ETL',16),
('DAX','Power BI et DAX',17),
('GOV','Qualité et gouvernance',18),
('PUB','Publication automatisée',19),
('ACTION','Reporting décisions',20);
INSERT INTO bi_requirement VALUES
('EXEC01','EXEC','KPI de direction',1),
('EXEC02','EXEC','Synthèse financière',2),
('EXEC03','EXEC','Alertes critiques',3),
('EXEC04','EXEC','Comparatif N-1',4),
('EXEC05','EXEC','Prévisions et écarts',5),
('EXEC06','EXEC','Note de décision',6),
('ACC01','ACC','Collecte et validation',1),
('ACC02','ACC','Contrôles de balance',2),
('ACC03','ACC','Anomalies bloquantes',3),
('ACC04','ACC','Corrections',4),
('ACC05','ACC','Rapprochements bancaires',5),
('ACC06','ACC','Statut de clôture',6),
('FIN01','FIN','SIG et marges',1),
('FIN02','FIN','FRNG et BFR',2),
('FIN03','FIN','Liquidité',3),
('FIN04','FIN','Solvabilité',4),
('FIN05','FIN','Rentabilité',5),
('FIN06','FIN','CAF et flux',6),
('SALES01','SALES','Ventes par client',1),
('SALES02','SALES','Produits et services',2),
('SALES03','SALES','Régions et canaux',3),
('SALES04','SALES','Prix et volumes',4),
('SALES05','SALES','Concentration',5),
('SALES06','SALES','Carnet de commandes',6),
('COST01','COST','Centres de coûts',1),
('COST02','COST','Coûts fixes et variables',2),
('COST03','COST','Marge contributive',3),
('COST04','COST','Coût de revient',4),
('COST05','COST','Seuil de rentabilité',5),
('COST06','COST','Économies réalisées',6),
('CASH01','CASH','Soldes disponibles',1),
('CASH02','CASH','Encaissements',2),
('CASH03','CASH','Décaissements',3),
('CASH04','CASH','Prévisions 13 semaines',4),
('CASH05','CASH','Seuil minimum',5),
('CASH06','CASH','Besoins de financement',6),
('BFR01','BFR','DSO',1),
('BFR02','BFR','DPO',2),
('BFR03','BFR','DIO',3),
('BFR04','BFR','Créances échues',4),
('BFR05','BFR','Stocks et avances',5),
('BFR06','BFR','Cycle de conversion',6),
('CAPEX01','CAPEX','CAPEX budget et réalisé',1),
('CAPEX02','CAPEX','Échéances projets',2),
('CAPEX03','CAPEX','VAN et TRI',3),
('CAPEX04','CAPEX','Payback',4),
('CAPEX05','CAPEX','ROIC',5),
('CAPEX06','CAPEX','Gains constatés',6),
('FUND01','FUND','Capital et réserves',1),
('FUND02','FUND','CCA exigibles et stables',2),
('FUND03','FUND','Échéanciers',3),
('FUND04','FUND','Dette bancaire',4),
('FUND05','FUND','WACC et DSCR',5),
('FUND06','FUND','Capacité supplémentaire',6),
('STR01','STR','Objectifs financiers',1),
('STR02','STR','Objectifs clients',2),
('STR03','STR','Processus internes',3),
('STR04','STR','Compétences',4),
('STR05','STR','Écarts aux cibles',5),
('STR06','STR','Choix stratégiques',6),
('RISK01','RISK','Cartographie',1),
('RISK02','RISK','Risque résiduel',2),
('RISK03','RISK','KRI',3),
('RISK04','RISK','Appétence',4),
('RISK05','RISK','Stress tests',5),
('RISK06','RISK','Plans de traitement',6),
('TAX01','TAX','IS et TVA',1),
('TAX02','TAX','IR et CNSS',2),
('TAX03','TAX','Échéances',3),
('TAX04','TAX','Contrats',4),
('TAX05','TAX','Contentieux',5),
('TAX06','TAX','Plans de régularisation',6),
('FPA01','FPA','Réalisé contre budget',1),
('FPA02','FPA','Réalisé contre N-1',2),
('FPA03','FPA','Rolling forecast',3),
('FPA04','FPA','Écarts favorables',4),
('FPA05','FPA','Scénarios',5),
('FPA06','FPA','Sensibilité',6),
('PORT01','PORT','Périmètre autorisé',1),
('PORT02','PORT','Comparabilité',2),
('PORT03','PORT','Classement sectoriel',3),
('PORT04','PORT','Ratios pondérés',4),
('PORT05','PORT','Expositions intersociétés',5),
('PORT06','PORT','Absence de consolidation implicite',6),
('DW01','DW','Dimensions société',1),
('DW02','DW','Dimensions périodes',2),
('DW03','DW','Dimensions KPI',3),
('DW04','DW','Grain des faits',4),
('DW05','DW','Clés stables',5),
('DW06','DW','Historique des versions',6),
('ETL01','ETL','Sources identifiées',1),
('ETL02','ETL','Contrôle des types',2),
('ETL03','ETL','Déduplication',3),
('ETL04','ETL','Réconciliation',4),
('ETL05','ETL','Journal de chargement',5),
('ETL06','ETL','Gestion des erreurs',6),
('DAX01','DAX','Modèle en étoile',1),
('DAX02','DAX','Mesures explicites',2),
('DAX03','DAX','Ratios non additifs',3),
('DAX04','DAX','Filtres temporels',4),
('DAX05','DAX','Drill-through',5),
('DAX06','DAX','Actualisation',6),
('GOV01','GOV','Habilitations',1),
('GOV02','GOV','Traçabilité',2),
('GOV03','GOV','Protection des données',3),
('GOV04','GOV','Données manquantes',4),
('GOV05','GOV','Contrôles de qualité',5),
('GOV06','GOV','Validation indépendante',6),
('PUB01','PUB','Catalogue des rapports',1),
('PUB02','PUB','Fréquences',2),
('PUB03','PUB','Destinataires habilités',3),
('PUB04','PUB','Gel des chiffres',4),
('PUB05','PUB','Export PDF et CSV',5),
('PUB06','PUB','Historique de publication',6),
('ACTION01','ACTION','Constats',1),
('ACTION02','ACTION','Recommandations',2),
('ACTION03','ACTION','Responsables',3),
('ACTION04','ACTION','Échéances',4),
('ACTION05','ACTION','Impact attendu et réalisé',5),
('ACTION06','ACTION','Décisions des associés',6);

-- 1. Référentiels et faits de publication
CREATE TABLE bi_report_type (
 report_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES bi_axis,
 label text NOT NULL, frequency text NOT NULL CHECK(frequency IN ('daily','weekly','monthly','quarterly','annual','on_demand')),
 definition_note text NOT NULL);
INSERT INTO bi_report_type VALUES
 ('EXEC','EXEC','Synthèse direction','monthly','Indicateurs validés et limites de couverture'),
 ('FIN','FIN','Analyse financière','annual','Historique et ratios financiers'),
 ('RISK','RISK','Rapport risques','quarterly','Risques et alertes'),
 ('TAX','TAX','Rapport conformité','monthly','Obligations et anomalies'),
 ('FPA','FPA','Budget et prévisions','monthly','Versions et scénarios'),
 ('PORT','PORT','Comparatif portefeuille','quarterly','Pas de consolidation légale'),
 ('ACTION','ACTION','Plan des décisions','monthly','Actions et échéances');
CREATE TABLE bi_publication (
 publication_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL,fiscal_year int NOT NULL,report_code text NOT NULL REFERENCES bi_report_type,
 version_no int NOT NULL CHECK(version_no>0), title text NOT NULL CHECK(btrim(title)<>''),
 status review_status NOT NULL DEFAULT 'draft',prepared_by bigint NOT NULL REFERENCES app_user,
 reviewed_by bigint REFERENCES app_user,reviewed_at timestamptz,review_note text,
 captured_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 financial_dossier_id bigint NOT NULL, financial_version_id bigint NOT NULL,
 executive_snapshot jsonb NOT NULL CHECK(jsonb_typeof(executive_snapshot)='object'),
 metric_snapshot jsonb NOT NULL CHECK(jsonb_typeof(metric_snapshot)='array'),
 commentary text NOT NULL CHECK(btrim(commentary)<>''),limitations text NOT NULL CHECK(btrim(limitations)<>''),
 UNIQUE(company_code,publication_id),UNIQUE(company_code,fiscal_year,report_code,version_no),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 FOREIGN KEY(company_code,financial_dossier_id) REFERENCES fa_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,financial_version_id) REFERENCES financial_version(company_code,version_id),
 CHECK(reviewed_by IS NULL OR reviewed_by<>prepared_by));
-- Publication : instantané financier exécutif uniquement ; les rapports spécialisés étendus
-- nécessitent des instantanés complémentaires dans le backend. Les vues spécialisées restent dynamiques.
CREATE TABLE bi_delivery (
 delivery_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,
 publication_id bigint NOT NULL,recipient_id bigint NOT NULL REFERENCES app_user,
 format text NOT NULL CHECK(format IN ('PDF','XLSX','CSV','JSON','PPTX','HTML')),
 status text NOT NULL DEFAULT 'queued' CHECK(status IN ('queued','running','ready','failed','cancelled')),
 requested_at timestamptz NOT NULL DEFAULT now(),document_id bigint,error_note text,
 FOREIGN KEY(company_code,publication_id) REFERENCES bi_publication(company_code,publication_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id));
CREATE TABLE bi_refresh_log (
 refresh_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL REFERENCES company,
 dataset_code text NOT NULL,source_ref text NOT NULL,started_at timestamptz NOT NULL DEFAULT now(),ended_at timestamptz,
 status text NOT NULL DEFAULT 'running' CHECK(status IN ('running','success','failed')),
 rows_read bigint CHECK(rows_read>=0),rows_loaded bigint CHECK(rows_loaded>=0),rows_rejected bigint CHECK(rows_rejected>=0),
 error_note text, CHECK(ended_at IS NULL OR ended_at>=started_at),
 CHECK(status='running' OR ended_at IS NOT NULL), CHECK(status<>'failed' OR nullif(btrim(error_note),'') IS NOT NULL));
CREATE TABLE bi_quality_issue (
 issue_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,fiscal_year int NOT NULL,
 dataset_code text NOT NULL,rule_code text NOT NULL,description text NOT NULL,severity severity NOT NULL,
 status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','in_progress','resolved')),
 owner_id bigint REFERENCES app_user,detected_at timestamptz NOT NULL DEFAULT now(),resolved_at timestamptz,
 resolution_note text, FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 CHECK(status<>'resolved' OR (resolved_at IS NOT NULL AND nullif(btrim(resolution_note),'') IS NOT NULL)));
CREATE TABLE bi_requirement_review (
 company_code text NOT NULL,fiscal_year int NOT NULL,requirement_code text NOT NULL REFERENCES bi_requirement,
 status text NOT NULL DEFAULT 'todo' CHECK(status IN ('todo','in_progress','done','na')),
 evidence_note text,owner_id bigint REFERENCES app_user,reviewed_at timestamptz,
 PRIMARY KEY(company_code,fiscal_year,requirement_code),FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 CHECK(status NOT IN ('done','na') OR nullif(btrim(evidence_note),'') IS NOT NULL));

-- 2. Dimensions et faits : sources financières approuvées, une version par société/exercice.
CREATE VIEW v_bi_dim_company WITH (security_invoker=true) AS
 SELECT company_code,legal_name,sector,activity,legal_form,city,country,currency,active FROM company
 WHERE can_read_company(company_code);
CREATE VIEW v_bi_dim_period WITH (security_invoker=true) AS
 SELECT company_code,fiscal_year,start_date,end_date,status,end_date-start_date+1 AS period_days
 FROM fiscal_period WHERE can_read_company(company_code);
CREATE VIEW v_bi_dim_metric WITH (security_invoker=true) AS
 SELECT metric_code,axis_code,label,unit,sort_order FROM fa_metric_catalog;
CREATE VIEW v_bi_financial_latest WITH (security_invoker=true) AS
 SELECT DISTINCT ON(company_code,fiscal_year) * FROM v_fa_portfolio
 ORDER BY company_code,fiscal_year,dossier_version DESC,dossier_id DESC;
CREATE VIEW v_bi_fact_financial WITH (security_invoker=true) AS
 SELECT m.company_code,m.fiscal_year,m.dossier_id,m.version_id,p.start_date,p.end_date,p.status AS period_status,
 m.metric_code,m.value,m.availability
 FROM v_fa_metrics m JOIN v_bi_financial_latest d USING(company_code,fiscal_year,dossier_id,version_id)
 JOIN v_bi_dim_period p USING(company_code,fiscal_year);
CREATE VIEW v_bi_fact_trends WITH (security_invoker=true) AS
 SELECT t.* FROM v_fa_trends t JOIN v_bi_financial_latest d USING(company_code,fiscal_year,dossier_id);
CREATE VIEW v_bi_fact_statement WITH (security_invoker=true) AS
 SELECT t.* FROM v_fa_common_size t JOIN v_bi_financial_latest d USING(company_code,fiscal_year,dossier_id);
-- FP&A : une version approuvée par type de dossier, conserver scénario et mois dans la clé.
CREATE VIEW v_bi_fact_fpa_month WITH (security_invoker=true) AS
 SELECT m.company_code,m.fiscal_year,m.dossier_id,m.scenario_id,d.kind AS plan_kind,d.version_no,d.as_of_date,
 m.scenario_kind,m.month_start,m.data_kind,m.revenue_ht,m.variable_cost,m.fixed_cost,m.ebitda_proxy,m.net_income,
 m.bfr,m.closing_cash,m.closing_cca,m.closing_debt,m.capex_paid,m.bank_service,m.cfads_proxy,m.funding_gap,
 m.operating_cash_before_interest,m.investing_cash,m.financing_cash,m.dscr_bank_proxy
 FROM v_fp_month m JOIN v_fp_portfolio d USING(company_code,fiscal_year,dossier_id)
 JOIN v_fp_scenario s ON s.company_code=m.company_code AND s.dossier_id=m.dossier_id AND s.scenario_id=m.scenario_id
 WHERE s.complete;
CREATE VIEW v_bi_fact_variance WITH (security_invoker=true) AS
 SELECT v.* FROM v_fp_variance v JOIN v_fp_portfolio d USING(company_code,dossier_id)
 JOIN fp_dossier ref ON ref.dossier_id=v.reference_dossier_id AND ref.company_code=v.company_code AND ref.status='approved';
-- Les données réelles mensuelles sont celles des dossiers actual approuvés. Pas de somme de plusieurs scénarios.
CREATE VIEW v_bi_fact_actual_month WITH (security_invoker=true) AS
 SELECT * FROM v_bi_fact_fpa_month WHERE plan_kind='actual' AND scenario_kind='central' AND data_kind='actual';

-- 3. Sources de synthèse : liens DF/FA et RM/DF vérifiés, périmètres société uniquement pour stratégie/BM.
CREATE VIEW v_bi_executive WITH (security_invoker=true) AS
SELECT p.company_code,c.legal_name,c.sector,c.currency,p.fiscal_year,p.start_date,p.end_date,p.status AS period_status,
 f.dossier_id AS financial_dossier_id,f.version_id AS financial_version_id,
 f.revenue_ht,f.ebe,f.net_income,f.caf,f.frng,f.bfr_total,f.net_cash,f.cca_total,f.autonomy,f.roe_avg,f.ebe_margin,f.net_margin,
 f.available_metrics,f.missing_metrics,f.blocking_failures,
 df.dossier_id AS diagnostic_id,df.score_pct,df.verdict,df.confidence,df.prudent_capacity_mad,
 rm.dossier_id AS risk_dossier_id,rm.critical_risks,rm.kri_alerts,rm.appetite_breaches,rm.worst_test_gap_mad,
 lf.dossier_id AS legal_dossier_id,lf.overdue_filings,lf.overdue_payments,lf.outstanding_mad,lf.open_cases,
 co.validation_pct,co.p1_validation_pct,co.blocking_anomalies,
 ar.review_id AS accounting_review_id,ar.progress_pct AS accounting_progress_pct,ar.blocking_findings,
 bm.dossier_id AS business_model_id,bm.completion_pct AS business_model_completion_pct,
 st.dossier_id AS strategy_id,st.objectives_met,st.objectives_count,
 fe.dossier_id AS engineering_id,fe.decision AS engineering_decision,
 fp.dossier_id AS forecast_id,fp.as_of_date AS forecast_as_of,fp.minimum_cash AS forecast_minimum_cash,fp.maximum_funding_gap,
 ac.open_actions,ac.overdue_actions,
 (f.dossier_id IS NOT NULL) AS finance_available,
 (df.dossier_id IS NOT NULL) AS diagnostic_available,
 (rm.dossier_id IS NOT NULL) AS risk_available,
 (lf.dossier_id IS NOT NULL) AS compliance_available,
 (fp.dossier_id IS NOT NULL) AS forecast_available
FROM fiscal_period p JOIN company c USING(company_code)
LEFT JOIN v_bi_financial_latest f USING(company_code,fiscal_year)
LEFT JOIN LATERAL (SELECT x.* FROM v_df_portfolio x WHERE x.company_code=p.company_code AND x.fiscal_year=p.fiscal_year AND x.fa_dossier_id=f.dossier_id ORDER BY x.version_no DESC LIMIT 1) df ON true
LEFT JOIN LATERAL (SELECT x.* FROM v_rm_portfolio x JOIN rm_dossier d USING(company_code,dossier_id) WHERE x.company_code=p.company_code AND x.fiscal_year=p.fiscal_year AND d.df_dossier_id=df.dossier_id ORDER BY d.version_no DESC LIMIT 1) rm ON true
LEFT JOIN LATERAL (SELECT x.* FROM v_lf_portfolio x WHERE x.company_code=p.company_code AND x.fiscal_year=p.fiscal_year ORDER BY x.version_no DESC LIMIT 1) lf ON true
LEFT JOIN v_collection_dashboard co ON co.company_code=p.company_code AND co.fiscal_year=p.fiscal_year
LEFT JOIN LATERAL (SELECT x.* FROM v_accounting_review_dashboard x WHERE x.company_code=p.company_code AND x.fiscal_year=p.fiscal_year ORDER BY x.version_no DESC LIMIT 1) ar ON true
LEFT JOIN LATERAL (SELECT x.* FROM v_bp_dossier_dashboard x WHERE x.company_code=p.company_code AND x.fiscal_year=p.fiscal_year AND x.kind='BM' AND x.scope_key='company' AND x.status='approved' ORDER BY x.version_no DESC LIMIT 1) bm ON true
LEFT JOIN LATERAL (SELECT x.* FROM v_st_dashboard x WHERE x.company_code=p.company_code AND x.fiscal_year=p.fiscal_year AND x.scope_key='company' AND x.status='approved' AND x.financial_source_current IS DISTINCT FROM false AND x.bm_source_current IS DISTINCT FROM false ORDER BY x.version_no DESC LIMIT 1) st ON true
LEFT JOIN LATERAL (SELECT x.* FROM v_fe_portfolio x JOIN fe_dossier d USING(company_code,dossier_id) WHERE x.company_code=p.company_code AND x.fiscal_year=p.fiscal_year AND d.df_dossier_id=df.dossier_id ORDER BY d.version_no DESC LIMIT 1) fe ON true
LEFT JOIN LATERAL (SELECT x.* FROM v_fp_portfolio x JOIN fp_dossier d USING(company_code,dossier_id) WHERE x.company_code=p.company_code AND x.fiscal_year=p.fiscal_year AND x.kind='forecast' AND x.complete AND d.base_version_id=f.version_id ORDER BY x.as_of_date DESC,x.version_no DESC LIMIT 1) fp ON true
LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE status NOT IN ('done','not_applicable')) AS open_actions,
 count(*) FILTER(WHERE status NOT IN ('done','not_applicable') AND due_date<CURRENT_DATE) AS overdue_actions
 FROM action_plan a WHERE a.company_code=p.company_code AND a.fiscal_year=p.fiscal_year) ac ON true
WHERE can_read_company(p.company_code);

-- 4. Portefeuille : agrégats de comparaison, uniquement exercices fermés et mêmes dates/devise.
-- Sommes partielles interdites pour les KPI de synthèse si une société du périmètre est manquante.
CREATE VIEW v_bi_portfolio WITH (security_invoker=true) AS
 SELECT fiscal_year,start_date,end_date,currency,sector,count(*) AS companies_in_scope,
 count(financial_dossier_id) AS companies_financial_available,
 count(revenue_ht) AS companies_revenue_available,
 CASE WHEN count(revenue_ht)=count(*) THEN sum(revenue_ht) END AS revenue_sum_unconsolidated,
 CASE WHEN count(ebe)=count(*) THEN sum(ebe) END AS ebe_sum_unconsolidated,
 CASE WHEN count(net_income)=count(*) THEN sum(net_income) END AS net_income_sum_unconsolidated,
 CASE WHEN count(net_cash)=count(*) THEN sum(net_cash) END AS cash_sum_unconsolidated,
 CASE WHEN count(ebe)=count(*) AND count(revenue_ht)=count(*) AND sum(revenue_ht)>0 THEN sum(ebe)/sum(revenue_ht) END AS weighted_ebe_margin,
 CASE WHEN count(critical_risks)=count(*) THEN sum(critical_risks) END AS critical_risks_sum,
 'visible_companies_only_not_consolidated'::text AS perimeter_note
 FROM v_bi_executive WHERE period_status='closed' GROUP BY fiscal_year,start_date,end_date,currency,sector;
CREATE VIEW v_bi_data_coverage WITH (security_invoker=true) AS
 SELECT company_code,fiscal_year,financial_dossier_id,finance_available,diagnostic_available,risk_available,compliance_available,forecast_available,
 available_metrics,missing_metrics,blocking_failures,p1_validation_pct,blocking_anomalies,
 CASE WHEN NOT finance_available THEN 'missing_financial_source' WHEN blocking_failures>0 THEN 'blocking_control' WHEN missing_metrics>0 THEN 'partial_metrics' ELSE 'available' END AS quality_status
 FROM v_bi_executive;
CREATE VIEW v_bi_actions WITH (security_invoker=true) AS
 SELECT company_code,fiscal_year,action_id,title,recommendation,priority,owner_id,due_date,status,success_metric,target_value,actual_value,estimated_impact,estimated_cost,
 (status NOT IN ('done','not_applicable') AND due_date<CURRENT_DATE) AS overdue
 FROM action_plan WHERE can_read_company(company_code);
CREATE VIEW v_bi_requirements WITH (security_invoker=true) AS
 SELECT p.company_code,p.fiscal_year,a.axis_code,a.label AS axis_label,a.sort_order AS axis_order,r.requirement_code,r.label,r.sort_order,
 coalesce(x.status,'todo') AS status,x.evidence_note,x.owner_id,x.reviewed_at
 FROM fiscal_period p CROSS JOIN bi_axis a JOIN bi_requirement r USING(axis_code)
 LEFT JOIN bi_requirement_review x ON x.company_code=p.company_code AND x.fiscal_year=p.fiscal_year AND x.requirement_code=r.requirement_code
 WHERE can_read_company(p.company_code);
CREATE VIEW v_bi_progress WITH (security_invoker=true) AS
 SELECT company_code,fiscal_year,axis_code,axis_label,count(*) AS expected,count(*) FILTER(WHERE status='done') AS done,
 count(*) FILTER(WHERE status='na') AS not_applicable,
 count(*) FILTER(WHERE status='done')::numeric/nullif(count(*) FILTER(WHERE status<>'na'),0) AS completion_fraction
 FROM v_bi_requirements GROUP BY company_code,fiscal_year,axis_code,axis_label;
CREATE VIEW v_bi_refresh_latest WITH (security_invoker=true) AS
 SELECT DISTINCT ON(company_code,dataset_code) * FROM bi_refresh_log ORDER BY company_code,dataset_code,started_at DESC,refresh_id DESC;

-- 5. Publication : capture automatique lors de la création ; validation indépendante ; gel définitif.
-- Seuls EXEC/FIN ont un instantané complet dans cette migration. Autres types : catalogue de besoins.
CREATE FUNCTION bi_guard_publication() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE e record; metrics jsonb;
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Publication non supprimable'; END IF;
 IF NOT can_write_company(NEW.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 IF TG_OP='INSERT' THEN
  IF NEW.report_code NOT IN ('EXEC','FIN') THEN RAISE EXCEPTION 'Instantane specialise non implemente'; END IF;
  IF NEW.status<>'draft' OR NEW.prepared_by IS DISTINCT FROM actor_id() OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Brouillon par preparateur obligatoire'; END IF;
  SELECT * INTO e FROM v_bi_executive WHERE company_code=NEW.company_code AND fiscal_year=NEW.fiscal_year;
  IF NOT FOUND OR e.financial_dossier_id IS NULL OR coalesce(e.blocking_failures,1)>0 THEN RAISE EXCEPTION 'Source financiere validee et sans blocage requise'; END IF;
  SELECT jsonb_agg(jsonb_build_object('metric_code',f.metric_code,'label',m.label,'unit',m.unit,'value',f.value,'availability',f.availability) ORDER BY m.sort_order)
   INTO metrics FROM v_bi_fact_financial f JOIN v_bi_dim_metric m USING(metric_code)
   WHERE f.company_code=NEW.company_code AND f.fiscal_year=NEW.fiscal_year AND f.dossier_id=e.financial_dossier_id;
  IF metrics IS NULL THEN RAISE EXCEPTION 'Aucun indicateur source'; END IF;
  NEW.financial_dossier_id:=e.financial_dossier_id; NEW.financial_version_id:=e.financial_version_id;
  NEW.executive_snapshot:=to_jsonb(e); NEW.metric_snapshot:=metrics; NEW.captured_at:=clock_timestamp();
  RETURN NEW;
 END IF;
 IF OLD.status IN ('approved','rejected','superseded') THEN RAISE EXCEPTION 'Publication finale immuable'; END IF;
 IF (to_jsonb(NEW)-ARRAY['status','commentary','limitations','reviewed_by','reviewed_at','review_note']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','commentary','limitations','reviewed_by','reviewed_at','review_note']) THEN RAISE EXCEPTION 'Instantane et identite immuables'; END IF;
 IF OLD.status='draft' THEN
  IF actor_id() IS DISTINCT FROM OLD.prepared_by OR NEW.status NOT IN ('draft','submitted') OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL OR NEW.review_note IS NOT NULL THEN RAISE EXCEPTION 'Transition invalide'; END IF;
 ELSE
  IF NEW.status NOT IN ('approved','rejected') OR NOT fa_is_reviewer(NEW.company_code) OR actor_id() IS NOT DISTINCT FROM OLD.prepared_by OR nullif(btrim(NEW.review_note),'') IS NULL THEN RAISE EXCEPTION 'Validation independante requise'; END IF;
  IF ROW(NEW.commentary,NEW.limitations) IS DISTINCT FROM ROW(OLD.commentary,OLD.limitations) THEN RAISE EXCEPTION 'Publication soumise figee'; END IF;
  NEW.reviewed_by:=actor_id(); NEW.reviewed_at:=clock_timestamp();
 END IF;
 IF NEW.status IN ('submitted','approved') AND NOT EXISTS(SELECT 1 FROM v_bi_financial_latest f WHERE f.company_code=NEW.company_code AND f.fiscal_year=NEW.fiscal_year AND f.dossier_id=NEW.financial_dossier_id AND f.version_id=NEW.financial_version_id) THEN RAISE EXCEPTION 'Source remplacee : creer une nouvelle publication'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER bi_publication_guard BEFORE INSERT OR UPDATE OR DELETE ON bi_publication FOR EACH ROW EXECUTE FUNCTION bi_guard_publication();
CREATE VIEW v_bi_published_metrics WITH (security_invoker=true) AS
 SELECT p.company_code,p.fiscal_year,p.publication_id,p.report_code,p.version_no,p.captured_at,p.reviewed_at,p.financial_version_id,
 m.metric_code,m.label,m.unit,m.value,m.availability
 FROM bi_publication p CROSS JOIN LATERAL jsonb_to_recordset(p.metric_snapshot) AS m(metric_code text,label text,unit text,value numeric,availability text)
 WHERE p.status='approved';
CREATE VIEW v_bi_publication_latest WITH (security_invoker=true) AS
 SELECT DISTINCT ON(company_code,fiscal_year,report_code) * FROM bi_publication WHERE status='approved'
 ORDER BY company_code,fiscal_year,report_code,version_no DESC;
-- Livraison : aucune transmission automatique ; le worker doit revalider les droits et destinataires avant envoi.
CREATE FUNCTION bi_guard_delivery() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path=atlas,pg_catalog AS $$
BEGIN
 IF NOT can_write_company(NEW.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 IF NOT EXISTS(SELECT 1 FROM bi_publication p WHERE p.company_code=NEW.company_code AND p.publication_id=NEW.publication_id AND p.status='approved') THEN RAISE EXCEPTION 'Publication approuvee requise'; END IF;
 IF NOT EXISTS(SELECT 1 FROM company_access a JOIN app_user u USING(user_id) WHERE a.company_code=NEW.company_code AND a.user_id=NEW.recipient_id AND u.active) THEN RAISE EXCEPTION 'Destinataire non habilite'; END IF;
 IF NEW.status='ready' AND NOT EXISTS(SELECT 1 FROM document d WHERE d.company_code=NEW.company_code AND d.document_id=NEW.document_id AND d.review='approved' AND d.scan_status='clean') THEN RAISE EXCEPTION 'Document exporte valide requis'; END IF;
 IF NEW.status='failed' AND nullif(btrim(NEW.error_note),'') IS NULL THEN RAISE EXCEPTION 'Erreur a documenter'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER bi_delivery_guard BEFORE INSERT OR UPDATE ON bi_delivery FOR EACH ROW EXECUTE FUNCTION bi_guard_delivery();
-- 6. Isolation société, audit. Le rôle de service n'est ni propriétaire ni BYPASSRLS.
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['bi_publication','bi_delivery','bi_refresh_log','bi_quality_issue','bi_requirement_review'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY bi_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY bi_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE POLICY bi_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE TRIGGER bi_audit AFTER INSERT OR UPDATE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
  EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code)','ix_'||t||'_company',t);
 END LOOP;
END $$;
-- Les destinataires ne doivent pas accéder à la file entière : filtrer côté API et limiter les grants.
REVOKE ALL ON FUNCTION bi_guard_delivery() FROM PUBLIC;
INSERT INTO schema_version(version,description) VALUES('1.12-reporting-bi','Reporting BI : faits annuels et mensuels, synthese, publication EXEC/FIN et qualite');
COMMIT;

/* CONTRAT D'INTEGRATION / CAHIER DES CHARGES
- Vues spécialisées existantes à brancher en drill-through (filtrer par identifiant source du dashboard) :
  collecte v_collection_detail ; comptabilité v_accounting_control_detail ; finance v_fa_metrics/v_fa_trends ;
  modèle v_bp_model_kpis ; stratégie v_st_objective_progress ; risques v_rm_risk/v_rm_kri/v_rm_heatmap ;
  conformité v_lf_obligations/v_lf_deadlines ; financement v_fe_debt_schedule/v_fe_project_returns ;
  FP&A v_fp_week/v_fp_stress_summary/v_fp_probability.
- Grain annuel : société, exercice, KPI ; grain FP&A : société, dossier, scénario, mois.
  Dans Power BI : dimensions société, date, KPI, version et scénario ; relations 1:n, sens unique.
  Créer une dimension date continue dans Power BI et utiliser les dates de clôture pour le fait annuel.
  Clé de période société-exercice à construire côté ETL ; pas de relation fait-à-fait.
  Séparer réalisé, budget et forecast ; ne pas sommer les soldes de trésorerie entre mois.
- DAX : CA = CALCULATE(SUM(Financial[value]), Financial[metric_code] = "revenue") ;
  EBE = CALCULATE(SUM(Financial[value]), Financial[metric_code] = "ebe") ;
  Marge EBE = DIVIDE([EBE], [CA]). Ces exemples exigent un périmètre complet, une période homogène
  et des données non manquantes. Pour les KPI portefeuille utiliser v_bi_portfolio, qui contrôle la couverture.
  ROE/ROIC/DSO ne sont pas additifs ; recalculer avec numérateurs/dénominateurs compatibles.
- Power Query : charger les vues, typer les colonnes, préserver NULL, contrôler unicité et montants,
  journaliser les imports, planifier les refresh et contrôler les doublons à chaque grain.
  Une importation Power BI n'hérite PAS automatiquement de la RLS PostgreSQL : RLS Power BI à configurer,
  identités vérifiées, test des exports et rôles par société ; aucun mot de passe dans les fichiers.
- UI : sélection société/exercice/scénario, date de source, badges provisoire/validé, filtres sectoriels,
  drill-through, tableaux sources, écart et explication, provenance, export, version et approbation.
- API (spécification, non implémentée) : GET /bi/executive ; GET /bi/portfolio ; GET /bi/financial ;
  GET /bi/fpa ; GET /bi/variance ; GET /bi/coverage ; GET /bi/actions ; POST /bi/publications ;
  POST /bi/publications/{id}/submit ; POST /bi/publications/{id}/review ; POST /bi/deliveries.
- Publication exemple (utilisateur analyste habilité ; IDs et JSON remplis par trigger) :
  Utiliser une transaction REPEATABLE READ pour garantir une capture cohérente des vues sources.
  INSERT INTO atlas.bi_publication(company_code,fiscal_year,report_code,version_no,title,prepared_by,commentary,limitations)
  VALUES ('S01',2025,'EXEC',1,'Synthese annuelle',atlas.actor_id(),'Constats documentes','Perimetre et reserves documentes');
  Soumettre puis approuver via un autre utilisateur habilité ; les champs financiers sont figés à la capture.
- Recette : tester (1) installation complète (2) absence de doublon société/exercice/KPI (3) sélection des versions approuvées
  (4) absence de fausse valeur zéro (5) périmètre incomplet => somme NULL (6) ratios pondérés (7) exercices différents non agrégés
  (8) scénarios distincts (9) soldes mensuels non sommés (10) correspondance des sources DF/FA/RM (11) RLS deux sociétés
  (12) autovalidation refusée (13) instantané immuable (14) source financière remplacée (15) destinataire non autorisé refusé
  (16) restauration et refresh Power BI (17) écart réconcilié au dossier source (18) export confidentiel.
- Limites : pas de moteur ETL, ni connecteur Power BI, ni génération PDF ou envoi automatisé dans SQL.
  Le reporting commercial transactionnel, les centres de coûts, les programmes immobiliers et la consolidation nécessitent
  des faits analytiques détaillés supplémentaires. Les rapports spécialisés sont des vues dynamiques ; seules les synthèses
  EXEC/FIN sont figées ici. Les politiques RLS sont à compléter avec des grants minimaux et un backend de confiance.
*/
