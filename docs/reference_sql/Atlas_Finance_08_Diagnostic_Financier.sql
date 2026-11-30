-- ATLAS FINANCE / MODULE 08 : DIAGNOSTIC FINANCIER
-- PostgreSQL 15+. Migration unique, a executer apres le socle, 03 et 07.
-- Ne remplace pas atlas.diagnostic (registre historique du socle).
-- Le present module porte un dossier versionne lie a une analyse financiere approuvee.
-- Montants MAD, taux en fractions (0.15 = 15%), notes de 1 a 5.
-- Les seuils et ponderations sont internes, pas des normes bancaires ou legales.
-- Ne pas utiliser le score seul pour conclure sur la continuite d'exploitation.
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE df_axis (
 axis_code text PRIMARY KEY, label text NOT NULL, sort_order int UNIQUE NOT NULL,
 default_weight numeric NOT NULL CHECK(default_weight BETWEEN 0 AND 100)
);
CREATE TABLE df_question (
 question_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES df_axis,
 label text NOT NULL, priority int NOT NULL CHECK(priority BETWEEN 1 AND 3),
 sort_order int NOT NULL, UNIQUE(axis_code,sort_order)
);
INSERT INTO df_axis VALUES
('QUALITY','Qualité de l’information',1,5),
('ACTIVITY','Activité et croissance',2,8),
('PROFIT','Rentabilité',3,12),
('STRUCT','Structure financière',4,10),
('WC','Cycle d’exploitation',5,8),
('CASH','Trésorerie',6,10),
('LIQ','Liquidité',7,10),
('SOLV','Solvabilité',8,9),
('SELF','Autofinancement',9,6),
('COST','Coûts et investissements',10,5),
('CCA','CCA et financement',11,7),
('DEBT','Capacité d’endettement',12,4),
('RESILIENCE','Continuité et résilience',13,6),
('SUMMARY','Synthèse et recommandations',14,0);
INSERT INTO df_question VALUES
('QUALITY01','QUALITY','Valider les versions des états financiers et la revue comptable',1,1),
('QUALITY02','QUALITY','Évaluer les données manquantes et leur matérialité',1,2),
('QUALITY03','QUALITY','Examiner les écarts de bilan, CPC et trésorerie',1,3),
('QUALITY04','QUALITY','Justifier les retraitements et conventions',1,4),
('QUALITY05','QUALITY','Vérifier la comparabilité historique',1,5),
('QUALITY06','QUALITY','Quantifier les réserves et limites du diagnostic',1,6),
('ACTIVITY01','ACTIVITY','Interpréter la croissance du chiffre d’affaires',1,1),
('ACTIVITY02','ACTIVITY','Identifier les moteurs prix, volume et mix',1,2),
('ACTIVITY03','ACTIVITY','Évaluer la production et les capacités',2,3),
('ACTIVITY04','ACTIVITY','Examiner la saisonnalité',2,4),
('ACTIVITY05','ACTIVITY','Mesurer la concentration commerciale',2,5),
('ACTIVITY06','ACTIVITY','Comparer la dynamique au marché',1,6),
('PROFIT01','PROFIT','Interpréter la marge commerciale',1,1),
('PROFIT02','PROFIT','Analyser la création de valeur ajoutée',1,2),
('PROFIT03','PROFIT','Évaluer la marge EBE et sa durabilité',2,3),
('PROFIT04','PROFIT','Expliquer les écarts de résultat d’exploitation et net',2,4),
('PROFIT05','PROFIT','Neutraliser les éléments non récurrents dans l’interprétation',2,5),
('PROFIT06','PROFIT','Apprécier ROE, ROA, ROIC et effet de levier',1,6),
('STRUCT01','STRUCT','Interpréter le FRNG et sa trajectoire',1,1),
('STRUCT02','STRUCT','Interpréter BFRE et BFRHE',1,2),
('STRUCT03','STRUCT','Évaluer la couverture des emplois stables',2,3),
('STRUCT04','STRUCT','Expliquer le signe et la variation de la trésorerie nette',2,4),
('STRUCT05','STRUCT','Apprécier la qualité et la stabilité des ressources',2,5),
('STRUCT06','STRUCT','Identifier les déséquilibres structurels',1,6),
('WC01','WC','Expliquer le niveau et la variation du BFR',1,1),
('WC02','WC','Diagnostiquer les délais clients et impayés',1,2),
('WC03','WC','Diagnostiquer les délais fournisseurs',2,3),
('WC04','WC','Évaluer stocks, travaux en cours et rotation',2,4),
('WC05','WC','Interpréter le cycle de conversion de trésorerie',2,5),
('WC06','WC','Évaluer les actions de réduction du BFR',1,6),
('CASH01','CASH','Évaluer trésorerie brute, nette et libre',1,1),
('CASH02','CASH','Examiner la génération de cash opérationnel',1,2),
('CASH03','CASH','Analyser saisonnalité et creux de trésorerie',2,3),
('CASH04','CASH','Comparer le cash disponible au seuil minimal',2,4),
('CASH05','CASH','Identifier l’origine des apports de liquidité',2,5),
('CASH06','CASH','Évaluer les déficits de trésorerie prévisibles',1,6),
('LIQ01','LIQ','Évaluer la liquidité générale à 12 mois',1,1),
('LIQ02','LIQ','Évaluer la liquidité réduite et immédiate',1,2),
('LIQ03','LIQ','Analyser le gap de liquidité à 30 jours',2,3),
('LIQ04','LIQ','Analyser le gap de liquidité à 90 jours',2,4),
('LIQ05','LIQ','Examiner le calendrier réel des échéances',2,5),
('LIQ06','LIQ','Évaluer les mesures de couverture des tensions',1,6),
('SOLV01','SOLV','Apprécier le niveau des capitaux propres',1,1),
('SOLV02','SOLV','Interpréter autonomie et endettement global',1,2),
('SOLV03','SOLV','Comparer gearing avec et sans CCA',2,3),
('SOLV04','SOLV','Analyser la dette nette rapportée aux flux',2,4),
('SOLV05','SOLV','Examiner les garanties et engagements hors bilan',2,5),
('SOLV06','SOLV','Évaluer la qualité des actifs et les pertes potentielles',1,6),
('SELF01','SELF','Évaluer le niveau et la durabilité de la CAF',1,1),
('SELF02','SELF','Examiner l’autofinancement après distributions',1,2),
('SELF03','SELF','Mesurer la couverture des investissements',2,3),
('SELF04','SELF','Comparer CAF et flux de trésorerie opérationnels',2,4),
('SELF05','SELF','Évaluer la soutenabilité des dividendes',2,5),
('SELF06','SELF','Interpréter le free cash flow',1,6),
('COST01','COST','Identifier les charges et coûts excessifs',1,1),
('COST02','COST','Évaluer les marges contributives par activité',1,2),
('COST03','COST','Interpréter le seuil de rentabilité',2,3),
('COST04','COST','Évaluer la marge de sécurité et les coûts fixes',2,4),
('COST05','COST','Examiner le renouvellement des immobilisations',2,5),
('COST06','COST','Apprécier la pertinence des investissements passés',1,6),
('CCA01','CCA','Mesurer la dépendance aux comptes courants d’associés',1,1),
('CCA02','CCA','Vérifier les conventions et la stabilité des CCA',1,2),
('CCA03','CCA','Évaluer les CCA exigibles et leur risque de retrait',2,3),
('CCA04','CCA','Analyser les apports et remboursements',2,4),
('CCA05','CCA','Identifier les dépendances et financements intragroupe',2,5),
('CCA06','CCA','Évaluer la diversification des sources de financement',1,6),
('DEBT01','DEBT','Évaluer les flux disponibles pour le service de la dette',1,1),
('DEBT02','DEBT','Recenser le service de dette existant et engagements assimilés',1,2),
('DEBT03','DEBT','Justifier le taux, la durée et le DSCR cible',2,3),
('DEBT04','DEBT','Calculer la capacité de remboursement en scénario central',2,4),
('DEBT05','DEBT','Calculer la capacité sous stress et la limite d’endettement',2,5),
('DEBT06','DEBT','Conclure sur la capacité prudente et ses conditions',1,6),
('RESILIENCE01','RESILIENCE','Évaluer l’impact d’une baisse des ventes',1,1),
('RESILIENCE02','RESILIENCE','Évaluer une hausse des coûts',1,2),
('RESILIENCE03','RESILIENCE','Évaluer un retard d’encaissement',2,3),
('RESILIENCE04','RESILIENCE','Évaluer le retrait des CCA',2,4),
('RESILIENCE05','RESILIENCE','Examiner les risques intragroupe et événements imprévus',2,5),
('RESILIENCE06','RESILIENCE','Identifier les mesures de continuité d’exploitation',1,6),
('SUMMARY01','SUMMARY','Formuler les forces financières chiffrées',1,1),
('SUMMARY02','SUMMARY','Formuler les faiblesses et déséquilibres chiffrés',1,2),
('SUMMARY03','SUMMARY','Identifier les causes et conséquences prioritaires',1,3),
('SUMMARY04','SUMMARY','Hiérarchiser les risques et mesures correctives',1,4),
('SUMMARY05','SUMMARY','Définir les recommandations et responsables',1,5),
('SUMMARY06','SUMMARY','Établir un avis global argumenté avec limites',1,6);

CREATE TABLE df_dossier (
 dossier_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year int NOT NULL, version_no int NOT NULL CHECK(version_no>0),
 fa_dossier_id bigint NOT NULL, status review_status NOT NULL DEFAULT 'draft',
 prepared_by bigint NOT NULL REFERENCES app_user, reviewed_by bigint REFERENCES app_user,
 reviewed_at timestamptz, review_note text, created_at timestamptz NOT NULL DEFAULT now(),
 verdict text CHECK(verdict IN ('healthy','watch','fragile','critical','inconclusive')),
 confidence text CHECK(confidence IN ('high','moderate','low')),
 summary text, limitations text, outlook text,
 UNIQUE(company_code,dossier_id), UNIQUE(company_code,fiscal_year,version_no),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 FOREIGN KEY(company_code,fa_dossier_id) REFERENCES fa_dossier(company_code,dossier_id),
 CHECK(reviewed_by IS NULL OR reviewed_by<>prepared_by)
);
CREATE UNIQUE INDEX df_one_approved ON df_dossier(company_code,fiscal_year) WHERE status='approved';
CREATE TABLE df_answer (
 company_code text NOT NULL, dossier_id bigint NOT NULL, question_code text NOT NULL REFERENCES df_question,
 status text NOT NULL DEFAULT 'todo' CHECK(status IN ('todo','in_progress','answered','na','insufficient')),
 conclusion text, evidence_note text,
 PRIMARY KEY(dossier_id,question_code), FOREIGN KEY(company_code,dossier_id) REFERENCES df_dossier(company_code,dossier_id),
 CHECK(status NOT IN ('answered','na','insufficient') OR nullif(btrim(conclusion),'') IS NOT NULL),
 CHECK(status<>'answered' OR nullif(btrim(evidence_note),'') IS NOT NULL)
);
CREATE TABLE df_axis_rating (
 company_code text NOT NULL, dossier_id bigint NOT NULL, axis_code text NOT NULL REFERENCES df_axis,
 weight numeric NOT NULL CHECK(weight BETWEEN 0 AND 100),
 rating smallint CHECK(rating BETWEEN 1 AND 5), rationale text,
 PRIMARY KEY(dossier_id,axis_code), FOREIGN KEY(company_code,dossier_id) REFERENCES df_dossier(company_code,dossier_id),
 CHECK(rating IS NULL OR nullif(btrim(rationale),'') IS NOT NULL)
);
CREATE TABLE df_finding (
 finding_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, dossier_id bigint NOT NULL,
 axis_code text NOT NULL REFERENCES df_axis, metric_code text REFERENCES fa_metric_catalog,
 nature text NOT NULL CHECK(nature IN ('strength','weakness','risk','opportunity','limitation')),
 title text NOT NULL, finding text NOT NULL, cause text, consequence text,
 severity severity, impact_mad mad, impact_basis text, evidence_note text NOT NULL,
 recommendation text, material boolean NOT NULL DEFAULT false,
 UNIQUE(company_code,dossier_id,finding_id), FOREIGN KEY(company_code,dossier_id) REFERENCES df_dossier(company_code,dossier_id),
 CHECK(impact_mad IS NULL OR nullif(btrim(impact_basis),'') IS NOT NULL),
 CHECK(NOT material OR (nullif(btrim(consequence),'') IS NOT NULL AND nullif(btrim(recommendation),'') IS NOT NULL AND severity IS NOT NULL))
);
CREATE TABLE df_evidence (
 company_code text NOT NULL, dossier_id bigint NOT NULL, finding_id bigint NOT NULL, document_id bigint NOT NULL,
 locator text NOT NULL, PRIMARY KEY(finding_id,document_id),
 FOREIGN KEY(company_code,dossier_id,finding_id) REFERENCES df_finding(company_code,dossier_id,finding_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE df_threshold (
 company_code text NOT NULL, dossier_id bigint NOT NULL, metric_code text NOT NULL REFERENCES fa_metric_catalog,
 direction text NOT NULL CHECK(direction IN ('higher','lower')),
 warning_value numeric NOT NULL, critical_value numeric NOT NULL, justification text NOT NULL,
 PRIMARY KEY(dossier_id,metric_code), FOREIGN KEY(company_code,dossier_id) REFERENCES df_dossier(company_code,dossier_id),
 CHECK((direction='higher' AND critical_value<warning_value) OR (direction='lower' AND critical_value>warning_value))
);
CREATE TABLE df_capacity (
 company_code text NOT NULL, dossier_id bigint PRIMARY KEY,
 applicable boolean NOT NULL DEFAULT true, applicability_note text,
 cfads_base mad, cfads_stress mad, existing_annual_service mad CHECK(existing_annual_service>=0),
 annual_rate ratio CHECK(annual_rate>=0 AND annual_rate<=1), term_years int CHECK(term_years BETWEEN 1 AND 30),
 dscr_target ratio CHECK(dscr_target>=1), existing_debt mad CHECK(existing_debt>=0), debt_ceiling mad CHECK(debt_ceiling>=0),
 assumptions_note text, FOREIGN KEY(company_code,dossier_id) REFERENCES df_dossier(company_code,dossier_id),
 CHECK(cfads_stress IS NULL OR cfads_base IS NULL OR cfads_stress<=cfads_base),
 CHECK(applicable OR nullif(btrim(applicability_note),'') IS NOT NULL)
);
CREATE TABLE df_recommendation (
 recommendation_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, dossier_id bigint NOT NULL,
 finding_id bigint NOT NULL, title text NOT NULL, recommendation text NOT NULL,
 priority severity NOT NULL, owner_id bigint REFERENCES app_user, due_date date,
 metric_code text REFERENCES fa_metric_catalog, target_value numeric, estimated_impact_mad mad,
 estimate_basis text, FOREIGN KEY(company_code,dossier_id,finding_id) REFERENCES df_finding(company_code,dossier_id,finding_id),
 CHECK(target_value IS NULL OR metric_code IS NOT NULL),
 CHECK(estimated_impact_mad IS NULL OR nullif(btrim(estimate_basis),'') IS NOT NULL)
);
-- Les actions operationnelles ulterieures restent dans atlas.action_plan.
-- Les seuils par dossier sont exprimes dans l'unite du catalogue fa_metric_catalog.
CREATE VIEW v_df_metrics WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.dossier_id,m.metric_code,m.label,m.unit,m.value,m.availability,
 t.direction,t.warning_value,t.critical_value,t.justification,
 CASE WHEN m.value IS NULL THEN 'not_available' WHEN t.metric_code IS NULL THEN 'not_configured'
 WHEN t.direction='higher' AND m.value<=t.critical_value OR t.direction='lower' AND m.value>=t.critical_value THEN 'critical'
 WHEN t.direction='higher' AND m.value<=t.warning_value OR t.direction='lower' AND m.value>=t.warning_value THEN 'warning'
 ELSE 'within_threshold' END AS signal
FROM df_dossier d JOIN v_fa_metrics m ON m.dossier_id=d.fa_dossier_id AND m.company_code=d.company_code
LEFT JOIN df_threshold t ON t.dossier_id=d.dossier_id AND t.metric_code=m.metric_code;
CREATE VIEW v_df_equilibrium WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.dossier_id,b.frng,b.bfr_total,b.net_cash,b.cash_identity_gap,
 CASE WHEN b.frng IS NULL OR b.bfr_total IS NULL OR b.net_cash IS NULL OR b.cash_identity_gap IS NULL THEN 'not_available'
 WHEN abs(b.cash_identity_gap)>0.01 THEN 'inconsistent'
 WHEN b.frng<0 AND b.bfr_total>=0 THEN 'structural_shortfall'
 WHEN b.frng<0 AND b.net_cash<0 THEN 'structural_and_cash_shortfall'
 WHEN b.frng<0 AND b.net_cash>=0 THEN 'dependent_on_operating_resources'
 WHEN b.net_cash<0 THEN 'working_capital_shortfall'
 WHEN b.net_cash=0 THEN 'no_net_cash_buffer'
 ELSE 'positive_net_cash' END AS pattern
FROM df_dossier d JOIN v_fa_base b ON b.dossier_id=d.fa_dossier_id AND b.company_code=d.company_code;
CREATE VIEW v_df_question_detail WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.dossier_id,q.question_code,q.axis_code,a.label AS axis_label,q.label,q.priority,
 a.sort_order AS axis_order,q.sort_order AS question_order,r.status,r.conclusion,r.evidence_note
FROM df_dossier d CROSS JOIN df_question q JOIN df_axis a USING(axis_code)
LEFT JOIN df_answer r ON r.dossier_id=d.dossier_id AND r.question_code=q.question_code;
CREATE VIEW v_df_axis_progress WITH (security_invoker=true) AS
SELECT company_code,fiscal_year,dossier_id,axis_code,axis_label,axis_order,count(*) AS expected,
 count(*) FILTER(WHERE status IN ('answered','na','insufficient')) AS treated,
 count(*) FILTER(WHERE status='insufficient') AS insufficient,
 count(*) FILTER(WHERE priority=1 AND coalesce(status,'todo') NOT IN ('answered','na','insufficient')) AS p1_pending,
 count(*) FILTER(WHERE priority=1 AND status='insufficient') AS p1_insufficient
FROM v_df_question_detail GROUP BY company_code,fiscal_year,dossier_id,axis_code,axis_label,axis_order;
CREATE VIEW v_df_score WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.dossier_id,sum(r.weight) AS total_weight,
 coalesce(sum(r.weight) FILTER(WHERE r.rating IS NOT NULL),0) AS covered_weight,
 CASE WHEN sum(r.weight)=100 AND sum(r.weight) FILTER(WHERE r.rating IS NOT NULL)=100
 THEN round(sum(r.weight*(r.rating-1)/4),2) END AS score_pct
FROM df_dossier d LEFT JOIN df_axis_rating r USING(dossier_id,company_code)
GROUP BY d.company_code,d.fiscal_year,d.dossier_id;
-- Hypotheses : annuites constantes annuelles, taux fixe, pas de frais ni ballon.
-- Dette plafond et dette existante doivent partager le meme perimetre.
CREATE VIEW v_df_capacity WITH (security_invoker=true) AS
WITH x AS (SELECT d.fiscal_year,c.*,annuity_factor(c.annual_rate,c.term_years) AS factor
 FROM df_capacity c JOIN df_dossier d USING(company_code,dossier_id)),
y AS (SELECT x.*,
 CASE WHEN applicable AND cfads_base IS NOT NULL AND existing_annual_service IS NOT NULL AND dscr_target IS NOT NULL AND factor IS NOT NULL
 THEN greatest(0,cfads_base/dscr_target-existing_annual_service)*factor END AS base_capacity,
 CASE WHEN applicable AND cfads_stress IS NOT NULL AND existing_annual_service IS NOT NULL AND dscr_target IS NOT NULL AND factor IS NOT NULL
 THEN greatest(0,cfads_stress/dscr_target-existing_annual_service)*factor END AS stress_capacity,
 CASE WHEN applicable AND existing_debt IS NOT NULL AND debt_ceiling IS NOT NULL THEN greatest(0,debt_ceiling-existing_debt) END AS ceiling_capacity
 FROM x)
SELECT y.*,CASE WHEN base_capacity IS NOT NULL AND stress_capacity IS NOT NULL AND ceiling_capacity IS NOT NULL
 AND nullif(btrim(assumptions_note),'') IS NOT NULL THEN round(least(base_capacity,stress_capacity,ceiling_capacity),2) END AS prudent_capacity_mad
FROM y;
CREATE VIEW v_df_findings WITH (security_invoker=true) AS
SELECT d.fiscal_year,f.*,m.value AS metric_value,m.unit AS metric_unit
FROM df_finding f JOIN df_dossier d USING(company_code,dossier_id)
LEFT JOIN v_df_metrics m ON m.dossier_id=f.dossier_id AND m.metric_code=f.metric_code;
CREATE VIEW v_df_dashboard WITH (security_invoker=true) AS
SELECT d.*,a.status AS analysis_status,v.status AS financial_source_status,s.score_pct,s.covered_weight,
 p.expected,p.treated,p.p1_pending,p.p1_insufficient,round(100.0*p.treated/nullif(p.expected,0),2) AS progress_pct,
 f.material_findings,f.critical_findings,m.warning_signals,m.critical_signals,m.missing_metrics,
 e.frng,e.bfr_total,e.net_cash,e.pattern,c.prudent_capacity_mad,
 (a.status='approved' AND v.status='approved') AS source_current
FROM df_dossier d JOIN fa_dossier a ON a.dossier_id=d.fa_dossier_id AND a.company_code=d.company_code
JOIN financial_version v ON v.version_id=a.financial_version_id AND v.company_code=a.company_code
JOIN v_df_score s ON s.dossier_id=d.dossier_id AND s.company_code=d.company_code AND s.fiscal_year=d.fiscal_year
JOIN v_df_equilibrium e ON e.dossier_id=d.dossier_id AND e.company_code=d.company_code AND e.fiscal_year=d.fiscal_year
LEFT JOIN v_df_capacity c ON c.dossier_id=d.dossier_id AND c.company_code=d.company_code AND c.fiscal_year=d.fiscal_year
LEFT JOIN LATERAL (SELECT sum(expected) expected,sum(treated) treated,sum(p1_pending) p1_pending,sum(p1_insufficient) p1_insufficient FROM v_df_axis_progress WHERE dossier_id=d.dossier_id) p ON true
LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE material) material_findings,count(*) FILTER(WHERE severity='critical') critical_findings FROM df_finding WHERE dossier_id=d.dossier_id) f ON true
LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE signal='warning') warning_signals,count(*) FILTER(WHERE signal='critical') critical_signals,count(*) FILTER(WHERE value IS NULL) missing_metrics FROM v_df_metrics WHERE dossier_id=d.dossier_id) m ON true;
CREATE VIEW v_df_portfolio WITH (security_invoker=true) AS
SELECT d.*,c.legal_name,c.sector FROM v_df_dashboard d JOIN company c USING(company_code)
WHERE d.status='approved' AND d.source_current;

-- Gouvernance : le preparateur seul modifie le brouillon, le validateur est distinct.
CREATE FUNCTION df_guard_dossier() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE src record;
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Dossier non supprimable'; END IF;
 IF NOT can_write_company(NEW.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 IF TG_OP='INSERT' THEN
  IF NEW.status<>'draft' OR NEW.prepared_by IS DISTINCT FROM actor_id() OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Creation en brouillon par preparateur'; END IF;
 ELSE
  IF ROW(NEW.company_code,NEW.dossier_id,NEW.fiscal_year,NEW.version_no,NEW.prepared_by,NEW.fa_dossier_id,NEW.created_at) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id,OLD.fiscal_year,OLD.version_no,OLD.prepared_by,OLD.fa_dossier_id,OLD.created_at) THEN RAISE EXCEPTION 'Identite et source immuables'; END IF;
  IF OLD.status IN ('approved','superseded','rejected') THEN
   IF OLD.status='approved' AND NEW.status='superseded' AND fa_is_reviewer(OLD.company_code) AND (to_jsonb(NEW)-'status')=(to_jsonb(OLD)-'status') THEN RETURN NEW; END IF;
   RAISE EXCEPTION 'Dossier final immuable';
  ELSIF OLD.status='submitted' THEN
   IF NEW.status NOT IN ('approved','rejected') OR NOT fa_is_reviewer(NEW.company_code) OR actor_id() IS NOT DISTINCT FROM OLD.prepared_by THEN RAISE EXCEPTION 'Validation independante obligatoire'; END IF;
   IF (to_jsonb(NEW)-ARRAY['status','reviewed_by','reviewed_at','review_note']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','reviewed_by','reviewed_at','review_note']) THEN RAISE EXCEPTION 'Dossier soumis fige'; END IF;
   IF nullif(btrim(NEW.review_note),'') IS NULL THEN RAISE EXCEPTION 'Motif de revue obligatoire'; END IF;
   NEW.reviewed_by:=actor_id(); NEW.reviewed_at:=clock_timestamp();
   IF NEW.status='rejected' THEN RETURN NEW; END IF;
  ELSE
   IF actor_id() IS DISTINCT FROM OLD.prepared_by OR NEW.status NOT IN ('draft','submitted') OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Transition invalide'; END IF;
  END IF;
 END IF;
 SELECT a.status AS analysis_status,v.status AS source_status INTO src FROM fa_dossier a JOIN financial_version v ON v.version_id=a.financial_version_id AND v.company_code=a.company_code
 WHERE a.dossier_id=NEW.fa_dossier_id AND a.company_code=NEW.company_code AND a.fiscal_year=NEW.fiscal_year FOR SHARE OF a,v;
 IF NOT FOUND OR src.analysis_status<>'approved' OR src.source_status<>'approved' THEN RAISE EXCEPTION 'Analyse et source approuvees du meme exercice obligatoires'; END IF;
 IF NEW.status IN ('submitted','approved') THEN
  IF NEW.verdict IS NULL OR NEW.confidence IS NULL OR nullif(btrim(NEW.summary),'') IS NULL OR nullif(btrim(NEW.limitations),'') IS NULL THEN RAISE EXCEPTION 'Avis, confiance, synthese et limites requis'; END IF;
  IF EXISTS(SELECT 1 FROM v_df_axis_progress WHERE dossier_id=NEW.dossier_id AND p1_pending>0) THEN RAISE EXCEPTION 'Points P1 non traites'; END IF;
  IF EXISTS(SELECT 1 FROM v_df_axis_progress WHERE dossier_id=NEW.dossier_id AND p1_insufficient>0) AND (NEW.verdict<>'inconclusive' OR NEW.confidence<>'low') THEN RAISE EXCEPTION 'P1 insuffisant : avis non conclusif et confiance faible requis'; END IF;
  IF EXISTS(SELECT 1 FROM v_df_score WHERE dossier_id=NEW.dossier_id AND total_weight IS DISTINCT FROM 100::numeric) THEN RAISE EXCEPTION 'Ponderations attendues : 100'; END IF;
  IF EXISTS(SELECT 1 FROM v_fa_controls WHERE dossier_id=NEW.fa_dossier_id AND (blocking AND result='fail' OR control_code IN ('BALANCE','CASH_IDENTITY','SOURCE_ASSET','SOURCE_LIABILITY','SOURCE_INCOME','CPC_INCOME') AND result<>'pass')) THEN RAISE EXCEPTION 'Controle source bloquant'; END IF;
  IF EXISTS(SELECT 1 FROM df_finding f WHERE f.dossier_id=NEW.dossier_id AND f.material AND NOT EXISTS(SELECT 1 FROM df_recommendation r WHERE r.finding_id=f.finding_id AND r.dossier_id=f.dossier_id AND r.owner_id IS NOT NULL AND r.due_date IS NOT NULL)) THEN RAISE EXCEPTION 'Constat significatif sans action, responsable ou echeance'; END IF;
  IF EXISTS(SELECT 1 FROM df_evidence e JOIN document doc USING(company_code,document_id) WHERE e.dossier_id=NEW.dossier_id AND (doc.scan_status<>'clean' OR doc.review<>'approved')) THEN RAISE EXCEPTION 'Justificatif non valide'; END IF;
  IF EXISTS(SELECT 1 FROM v_df_metrics m WHERE m.dossier_id=NEW.dossier_id AND m.signal='critical' AND NOT EXISTS(SELECT 1 FROM df_finding f WHERE f.dossier_id=m.dossier_id AND f.metric_code=m.metric_code)) THEN RAISE EXCEPTION 'Alerte critique sans constat documente'; END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE FUNCTION df_seed() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 INSERT INTO df_answer(company_code,dossier_id,question_code) SELECT NEW.company_code,NEW.dossier_id,question_code FROM df_question;
 INSERT INTO df_axis_rating(company_code,dossier_id,axis_code,weight) SELECT NEW.company_code,NEW.dossier_id,axis_code,default_weight FROM df_axis;
 RETURN NEW;
END $$;
CREATE FUNCTION df_guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE c text; did bigint; p record;
BEGIN
 IF TG_OP='DELETE' THEN c:=OLD.company_code; did:=OLD.dossier_id; ELSE c:=NEW.company_code; did:=NEW.dossier_id; END IF;
 IF TG_OP='UPDATE' AND ROW(NEW.company_code,NEW.dossier_id) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id) THEN RAISE EXCEPTION 'Dossier enfant immuable'; END IF;
 IF NOT can_write_company(c) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 SELECT status,prepared_by INTO p FROM df_dossier WHERE company_code=c AND dossier_id=did FOR UPDATE;
 IF NOT FOUND OR p.status<>'draft' OR p.prepared_by IS DISTINCT FROM actor_id() THEN RAISE EXCEPTION 'Modification reservee au preparateur du brouillon'; END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END $$;
CREATE TRIGGER df_dossier_guard BEFORE INSERT OR UPDATE OR DELETE ON df_dossier FOR EACH ROW EXECUTE FUNCTION df_guard_dossier();
CREATE TRIGGER df_dossier_seed AFTER INSERT ON df_dossier FOR EACH ROW EXECUTE FUNCTION df_seed();
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['df_dossier','df_answer','df_axis_rating','df_finding','df_evidence','df_threshold','df_capacity','df_recommendation'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY df_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY df_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE POLICY df_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  IF t NOT IN ('df_dossier','df_answer','df_axis_rating') THEN EXECUTE format('CREATE POLICY df_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t); END IF;
  IF t<>'df_dossier' THEN EXECUTE format('CREATE TRIGGER df_child_guard BEFORE INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.df_guard_child()',t); END IF;
  EXECUTE format('CREATE TRIGGER df_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
  EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code,dossier_id)','ix_'||t||'_scope',t);
 END LOOP;
END $$;
INSERT INTO schema_version(version,description) VALUES('1.7-financial-diagnostic','Diagnostic financier: 14 axes, 84 points, avis et capacite indicative');
COMMIT;

/* INTEGRATION / RECETTE (a executer sur base de test)
- API : GET /diagnostics?company=&year= ; POST /diagnostics ; PATCH /diagnostics/{id}/answers
  POST /diagnostics/{id}/findings ; PUT /diagnostics/{id}/ratings ; PUT /diagnostics/{id}/thresholds
  PUT /diagnostics/{id}/capacity ; POST /diagnostics/{id}/submit ; POST /diagnostics/{id}/review
  GET /diagnostics/{id}/report ; GET /portfolio/diagnostics (uniquement dossiers approuves et sources courantes).
- Le backend authentifie l'utilisateur et utilise SET LOCAL atlas.user_id dans une transaction.
  Ne jamais exposer une connexion SQL directe au navigateur. Role non proprietaire, sans BYPASSRLS,
  privileges minimaux et SELECT des vues/tables sources necessaires. Les catalogues sont en lecture seule.
  Les administrateurs SQL peuvent contourner les gardes : limiter les droits et tester les politiques.
- UI : synthese, axes, constats, seuils, score, capacite, recommandations, validation, export PDF/BI.
- Seuils : configurer par societe/exercice/indicateur avec justification sectorielle. Aucune norme par defaut.
- Score : poids total 100, 1=defavorable, 5=favorable. Note 0-100 si couverture ponderee 100.
  Un axe non note ne vaut pas zero. Le score ne produit pas automatiquement l'avis.
- Capacite : CFADS annuel net des besoins, fiscalite et CAPEX necessaires selon convention documentee.
  Inclure les engagements financiers et CCA exigibles selon perimetre ; saisir zero seulement si confirme.
  Revoir la liquidite, les maturites, les garanties et les conditions de financement avant toute decision.
- Les constats restent historiques. Si une source devient superseded, retirer le dossier de la publication,
  ouvrir une nouvelle version. Les vues sources ne sont pas des snapshots autonomes : figer les referentiels
  et documents approuves dans le socle, ou exporter une archive horodatee avant publication.
- Le suivi apres validation utilise action_plan avec un lien conserve par le backend vers recommendation_id.
- Recette : 1) seed 84 questions/14 notes ; 2) refus source non approuvee ou autre exercice ;
  3) refus autre societe ; 4) blocage P1 non traite ; 5) insuffisance P1 -> avis non conclusif ;
  6) pas d'autovalidation ; 7) score absent si note manquante ; 8) seuils dans le bon sens ;
  9) capacite NULL si un parametre manque ; 10) capacite nulle si flux insuffisants ;
  11) alerte critique sans constat refusee ; 12) constat significatif sans action refuse ;
  13) ecriture enfant refusee apres soumission ; 14) source remplacee exclue du portefeuille ;
  15) acces croise et audit ; 16) revue de concurrence et privileges.
*/
-- Exemples lecture (decommenter apres creation des dossiers)
-- SELECT * FROM atlas.v_df_dashboard WHERE company_code='S01' AND fiscal_year=2025;
-- SELECT * FROM atlas.v_df_metrics WHERE signal IN ('critical','warning');
-- SELECT * FROM atlas.v_df_findings WHERE material;
-- SELECT * FROM atlas.v_df_capacity WHERE company_code='S01';
-- SELECT * FROM atlas.v_df_portfolio WHERE fiscal_year=2025;
