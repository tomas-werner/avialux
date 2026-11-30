/* ATLAS FINANCE - Migration 06 - Retraitements financiers
 PostgreSQL 15+ UTF-8. Executer apres 01, 03; ordre normal 01-06.
 Convention nette CGNC_retreated_net du socle. Ne modifie ni balance ni grand livre.
 Les bases sont saisies ou importees par API avec documentation; pas de mapping
 CGNC automatique. Tous les montants en MAD; signe economique du champ cible.
 Les reclassements conservent les totaux sources et le resultat net (module 07).
 Les ajustements economiques modifiant ces totaux restent en simulation uniquement.
 Ne jamais remplacer une valeur inconnue par zero. N/A justifie pour zero explicite.
 */
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE rf_axis(axis_code text PRIMARY KEY,label text NOT NULL,sort_order int UNIQUE NOT NULL);
CREATE TABLE rf_question(question_code text PRIMARY KEY,axis_code text NOT NULL REFERENCES rf_axis,label text NOT NULL,sort_order int NOT NULL,UNIQUE(axis_code,sort_order));
CREATE TABLE rf_metric(metric_code text PRIMARY KEY,label text NOT NULL,required boolean NOT NULL,metric_group text NOT NULL CHECK(metric_group IN ('asset','liability','pnl','reported','other')));
INSERT INTO rf_axis VALUES
('RF01','Mapping comptable',1),
('RF02','Bilan',2),
('RF03','CPC',3),
('RF04','Immobilisations',4),
('RF05','Crédit-bail',5),
('RF06','Stocks',6),
('RF07','Créances clients',7),
('RF08','Dettes fournisseurs',8),
('RF09','Trésorerie',9),
('RF10','Capitaux propres',10),
('RF11','CCA',11),
('RF12','Dettes financières',12),
('RF13','Provisions',13),
('RF14','Non récurrents',14),
('RF15','Intragroupe',15),
('RF16','Bilan fonctionnel',16),
('RF17','CAF et flux',17),
('RF18','Validation',18);
INSERT INTO rf_question VALUES
('RF01-01','RF01','Périmètre et exercice',1),
('RF01-02','RF01','Plan de comptes',2),
('RF01-03','RF01','Mapping et signe',3),
('RF01-04','RF01','Justification des agrégats',4),
('RF01-05','RF01','Contrôle des doublons',5),
('RF01-06','RF01','Montants non mappés',6),
('RF02-01','RF02','Actif net',1),
('RF02-02','RF02','Passif complet',2),
('RF02-03','RF02','Classement par nature',3),
('RF02-04','RF02','Échéances',4),
('RF02-05','RF02','Total actif source',5),
('RF02-06','RF02','Total passif source',6),
('RF03-01','RF03','CA HT',1),
('RF03-02','RF03','Charges et produits',2),
('RF03-03','RF03','SIG',3),
('RF03-04','RF03','Résultat financier',4),
('RF03-05','RF03','Résultat non courant',5),
('RF03-06','RF03','Résultat net source',6),
('RF04-01','RF04','Registre des actifs',1),
('RF04-02','RF04','Actifs hors exploitation',2),
('RF04-03','RF04','Amortissements',3),
('RF04-04','RF04','Dépréciations',4),
('RF04-05','RF04','Cessions',5),
('RF04-06','RF04','Immobilisations en cours',6),
('RF05-01','RF05','Contrats',1),
('RF05-02','RF05','Capital restant dû',2),
('RF05-03','RF05','Actifs concernés',3),
('RF05-04','RF05','Charges et intérêts',4),
('RF05-05','RF05','Éviter double comptage',5),
('RF05-06','RF05','Simulation économique',6),
('RF06-01','RF06','Inventaire',1),
('RF06-02','RF06','Valorisation',2),
('RF06-03','RF06','Stocks dormants',3),
('RF06-04','RF06','Dépréciations',4),
('RF06-05','RF06','Travaux en cours',5),
('RF06-06','RF06','Programmes immobiliers',6),
('RF07-01','RF07','Balance âgée',1),
('RF07-02','RF07','Créances échues',2),
('RF07-03','RF07','Créances douteuses',3),
('RF07-04','RF07','Provisions',4),
('RF07-05','RF07','Avances versées',5),
('RF07-06','RF07','Montants TTC',6),
('RF08-01','RF08','Balance fournisseurs',1),
('RF08-02','RF08','Factures non parvenues',2),
('RF08-03','RF08','Avances',3),
('RF08-04','RF08','Échéances',4),
('RF08-05','RF08','Exploitation hors exploitation',5),
('RF08-06','RF08','Montants TTC',6),
('RF09-01','RF09','Rapprochements bancaires',1),
('RF09-02','RF09','Fonds bloqués',2),
('RF09-03','RF09','Caisse',3),
('RF09-04','RF09','Concours bancaires',4),
('RF09-05','RF09','Chèques en circulation',5),
('RF09-06','RF09','Trésorerie nette',6),
('RF10-01','RF10','Capital',1),
('RF10-02','RF10','Réserves',2),
('RF10-03','RF10','Report à nouveau',3),
('RF10-04','RF10','Résultat',4),
('RF10-05','RF10','Dividendes',5),
('RF10-06','RF10','Pertes cumulées',6),
('RF11-01','RF11','Conventions',1),
('RF11-02','RF11','Exigibilité',2),
('RF11-03','RF11','Blocage',3),
('RF11-04','RF11','Rémunération',4),
('RF11-05','RF11','Rapprochement par associé',5),
('RF11-06','RF11','Reclassement sans assimilation au capital',6),
('RF12-01','RF12','Échéancier',1),
('RF12-02','RF12','Dette stable',2),
('RF12-03','RF12','Dette court terme',3),
('RF12-04','RF12','Intérêts',4),
('RF12-05','RF12','Garanties',5),
('RF12-06','RF12','Engagements hors bilan',6),
('RF13-01','RF13','Risques et charges',1),
('RF13-02','RF13','Dépréciations',2),
('RF13-03','RF13','Litiges',3),
('RF13-04','RF13','Justification',4),
('RF13-05','RF13','Échéance probable',5),
('RF13-06','RF13','Absence de double comptage',6),
('RF14-01','RF14','Produits exceptionnels',1),
('RF14-02','RF14','Charges exceptionnelles',2),
('RF14-03','RF14','Récurrence',3),
('RF14-04','RF14','Impact résultat',4),
('RF14-05','RF14','Impact impôt',5),
('RF14-06','RF14','Performance normalisée distincte',6),
('RF15-01','RF15','Créances liées',1),
('RF15-02','RF15','Dettes liées',2),
('RF15-03','RF15','CCA et avances',3),
('RF15-04','RF15','Garanties croisées',4),
('RF15-05','RF15','Transactions internes',5),
('RF15-06','RF15','Pas élimination en individuel',6),
('RF16-01','RF16','Convention nette',1),
('RF16-02','RF16','Ressources stables',2),
('RF16-03','RF16','Emplois stables',3),
('RF16-04','RF16','BFRE',4),
('RF16-05','RF16','BFRHE',5),
('RF16-06','RF16','Identité trésorerie',6),
('RF17-01','RF17','CAF additive',1),
('RF17-02','RF17','CAF soustractive',2),
('RF17-03','RF17','Flux exploitation',3),
('RF17-04','RF17','Flux investissement',4),
('RF17-05','RF17','Flux financement',5),
('RF17-06','RF17','Rapprochement trésorerie',6),
('RF18-01','RF18','Pièces justificatives',1),
('RF18-02','RF18','Équilibre bilan',2),
('RF18-03','RF18','Concordance résultat',3),
('RF18-04','RF18','Revue des ajustements',4),
('RF18-05','RF18','Réserves et limites',5),
('RF18-06','RF18','Validation indépendante',6);
INSERT INTO rf_metric VALUES
('fixed_assets_net','Immobilisations nettes',true,'asset'),
('inventory','Stocks',true,'asset'),
('operating_receivables','Créances exploitation',true,'asset'),
('nonoperating_assets','Actifs hors exploitation',true,'asset'),
('cash_assets','Trésorerie actif',true,'asset'),
('equity','Capitaux propres',true,'liability'),
('stable_financial_debt','Dettes financières stables',true,'liability'),
('stable_cca','CCA stables',true,'liability'),
('other_stable_liabilities','Autres ressources stables',true,'liability'),
('operating_payables','Dettes exploitation',true,'liability'),
('nonoperating_liabilities','Dettes hors exploitation',true,'liability'),
('callable_cca','CCA exigibles',true,'liability'),
('cash_liabilities','Trésorerie passif',true,'liability'),
('revenue_ht','Chiffre affaires HT',true,'pnl'),
('purchases_consumed_ht','purchases_consumed_ht',false,'other'),
('personnel_costs','personnel_costs',true,'pnl'),
('trade_margin','trade_margin',true,'pnl'),
('production','production',true,'pnl'),
('external_consumption','external_consumption',true,'pnl'),
('value_added','Valeur ajoutée',true,'pnl'),
('operating_subsidies','operating_subsidies',true,'pnl'),
('operating_taxes','operating_taxes',true,'pnl'),
('ebe','EBE',true,'pnl'),
('operating_income','operating_income',true,'pnl'),
('financial_income','Résultat financier net',true,'pnl'),
('noncurrent_income','Résultat non courant net',true,'pnl'),
('interest_expense','interest_expense',false,'other'),
('income_tax','Impôt sur les résultats',true,'pnl'),
('net_income','Résultat net',true,'pnl'),
('caf','Capacité autofinancement',false,'other'),
('dividends','dividends',false,'other'),
('customer_receivables_ttc','customer_receivables_ttc',false,'other'),
('supplier_payables_ttc','supplier_payables_ttc',false,'other'),
('sales_ttc','sales_ttc',false,'other'),
('purchases_ttc','purchases_ttc',false,'other'),
('opening_customer_receivables_ttc','opening_customer_receivables_ttc',false,'other'),
('opening_supplier_payables_ttc','opening_supplier_payables_ttc',false,'other'),
('opening_inventory','opening_inventory',false,'other'),
('opening_total_assets','opening_total_assets',false,'other'),
('opening_equity','opening_equity',false,'other'),
('capex','capex',false,'other'),
('operating_cashflow','operating_cashflow',false,'other'),
('investing_cashflow','investing_cashflow',false,'other'),
('financing_cashflow','financing_cashflow',false,'other'),
('opening_cash_net','opening_cash_net',false,'other'),
('reported_assets','Total actif source',true,'reported'),
('reported_liabilities','Total passif source',true,'reported'),
('reported_net_income','Résultat net source',true,'reported');

CREATE TABLE rf_dossier (
 version_id bigint PRIMARY KEY, company_code text NOT NULL, fiscal_year int NOT NULL,
 accounting_review_id bigint NOT NULL, scope_note text NOT NULL CHECK(length(btrim(scope_note))>0),
 UNIQUE(company_code,version_id),
 FOREIGN KEY(company_code,version_id) REFERENCES financial_version(company_code,version_id),
 FOREIGN KEY(company_code,fiscal_year,accounting_review_id) REFERENCES accounting_review(company_code,fiscal_year,review_id)
);
CREATE TABLE rf_answer (
 company_code text NOT NULL, version_id bigint NOT NULL, question_code text NOT NULL REFERENCES rf_question,
 status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','done','na')),
 note text, PRIMARY KEY(version_id,question_code),
 FOREIGN KEY(company_code,version_id) REFERENCES rf_dossier(company_code,version_id),
 CHECK(status='pending' OR nullif(btrim(note),'') IS NOT NULL)
);
CREATE TABLE rf_base_amount (
 company_code text NOT NULL, version_id bigint NOT NULL, metric_code text NOT NULL REFERENCES rf_metric,
 amount mad NOT NULL, source_note text NOT NULL CHECK(length(btrim(source_note))>0),
 document_id bigint NOT NULL, PRIMARY KEY(version_id,metric_code),
 FOREIGN KEY(company_code,version_id) REFERENCES rf_dossier(company_code,version_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE rf_adjustment (
 adjustment_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, version_id bigint NOT NULL,
 axis_code text NOT NULL REFERENCES rf_axis, title text NOT NULL CHECK(length(btrim(title))>0),
 kind text NOT NULL CHECK(kind IN ('reclassification','economic_simulation')),
 rationale text NOT NULL CHECK(length(btrim(rationale))>0), document_id bigint NOT NULL,
 UNIQUE(company_code,version_id,adjustment_id),
 FOREIGN KEY(company_code,version_id) REFERENCES rf_dossier(company_code,version_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE rf_adjustment_line (
 company_code text NOT NULL, version_id bigint NOT NULL, adjustment_id bigint NOT NULL,
 metric_code text NOT NULL REFERENCES rf_metric, delta mad NOT NULL CHECK(delta<>0),
 PRIMARY KEY(adjustment_id,metric_code),
 FOREIGN KEY(company_code,version_id,adjustment_id) REFERENCES rf_adjustment(company_code,version_id,adjustment_id),
 FOREIGN KEY(version_id,metric_code) REFERENCES rf_base_amount(version_id,metric_code)
);
CREATE VIEW v_rf_detail WITH (security_invoker=true) AS
WITH x AS (SELECT l.version_id,l.metric_code,
 sum(l.delta) FILTER(WHERE a.kind='reclassification') AS reclass_delta,
 sum(l.delta) FILTER(WHERE a.kind='economic_simulation') AS simulation_delta
 FROM rf_adjustment_line l JOIN rf_adjustment a USING(company_code,version_id,adjustment_id) GROUP BY l.version_id,l.metric_code)
SELECT d.company_code,d.fiscal_year,d.version_id,m.metric_code,m.label,m.metric_group,m.required,b.amount AS base_amount,
 coalesce(x.reclass_delta,0) AS reclass_delta,coalesce(x.simulation_delta,0) AS simulation_delta,
 b.amount+coalesce(x.reclass_delta,0) AS financial_amount,
 b.amount+coalesce(x.reclass_delta,0)+coalesce(x.simulation_delta,0) AS simulated_amount,
 b.source_note,b.document_id
FROM rf_dossier d CROSS JOIN rf_metric m LEFT JOIN rf_base_amount b ON b.version_id=d.version_id AND b.metric_code=m.metric_code
LEFT JOIN x ON x.version_id=d.version_id AND x.metric_code=m.metric_code;
CREATE VIEW v_rf_adjustment_control WITH (security_invoker=true) AS
SELECT a.company_code,a.version_id,a.adjustment_id,a.title,a.kind,count(l.metric_code) AS line_count,
 coalesce(sum(l.delta) FILTER(WHERE m.metric_group='asset'),0) AS asset_delta,
 coalesce(sum(l.delta) FILTER(WHERE m.metric_group='liability'),0) AS liability_delta,
 coalesce(sum(l.delta) FILTER(WHERE l.metric_code='net_income'),0) AS income_delta,
 CASE WHEN count(l.metric_code)=0 THEN 'empty'
 WHEN count(l.metric_code) FILTER(WHERE m.metric_group='reported')>0 THEN 'invalid_source'
 WHEN a.kind='reclassification' AND (coalesce(sum(l.delta) FILTER(WHERE m.metric_group='asset'),0)<>0 OR coalesce(sum(l.delta) FILTER(WHERE m.metric_group='liability'),0)<>0 OR coalesce(sum(l.delta) FILTER(WHERE l.metric_code='net_income'),0)<>0) THEN 'invalid_reclass'
 WHEN a.kind='economic_simulation' AND coalesce(sum(l.delta) FILTER(WHERE m.metric_group='asset'),0)<>coalesce(sum(l.delta) FILTER(WHERE m.metric_group='liability'),0) THEN 'unbalanced_simulation'
 ELSE 'pass' END AS result
FROM rf_adjustment a LEFT JOIN rf_adjustment_line l USING(company_code,version_id,adjustment_id)
LEFT JOIN rf_metric m USING(metric_code) GROUP BY a.company_code,a.version_id,a.adjustment_id,a.title,a.kind;
CREATE VIEW v_rf_progress WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.version_id,x.axis_code,x.label,count(q.question_code) AS expected,
 count(*) FILTER(WHERE a.status IN ('done','na')) AS treated
FROM rf_dossier d CROSS JOIN rf_axis x JOIN rf_question q USING(axis_code)
LEFT JOIN rf_answer a ON a.version_id=d.version_id AND a.question_code=q.question_code
GROUP BY d.company_code,d.fiscal_year,d.version_id,x.axis_code,x.label;
CREATE VIEW v_rf_values WITH (security_invoker=true) AS
SELECT company_code,fiscal_year,version_id,
 jsonb_object_agg(metric_code,to_jsonb(base_amount)) AS source_values,
 jsonb_object_agg(metric_code,to_jsonb(financial_amount)) AS financial_values,
 jsonb_object_agg(metric_code,to_jsonb(simulated_amount)) AS simulated_values,
 count(*) FILTER(WHERE required AND base_amount IS NULL) AS missing_required
FROM v_rf_detail GROUP BY company_code,fiscal_year,version_id;
CREATE VIEW v_rf_controls WITH (security_invoker=true) AS
WITH b AS (SELECT v.company_code,v.fiscal_year,v.version_id,v.missing_required,
 jsonb_populate_record(NULL::financial_snapshot,v.source_values) AS src,
 jsonb_populate_record(NULL::financial_snapshot,v.financial_values) AS fin,
 jsonb_populate_record(NULL::financial_snapshot,v.simulated_values) AS sim FROM v_rf_values v),
c AS (SELECT b.*,
 (src).fixed_assets_net+(src).inventory+(src).operating_receivables+(src).nonoperating_assets+(src).cash_assets AS source_assets,
 (src).equity+(src).stable_financial_debt+(src).stable_cca+(src).other_stable_liabilities+(src).operating_payables+(src).nonoperating_liabilities+(src).callable_cca+(src).cash_liabilities AS source_liabilities,
 (fin).fixed_assets_net+(fin).inventory+(fin).operating_receivables+(fin).nonoperating_assets+(fin).cash_assets AS financial_assets,
 (fin).equity+(fin).stable_financial_debt+(fin).stable_cca+(fin).other_stable_liabilities+(fin).operating_payables+(fin).nonoperating_liabilities+(fin).callable_cca+(fin).cash_liabilities AS financial_liabilities FROM b)
SELECT c.company_code,c.fiscal_year,c.version_id,x.control_code,x.gap,x.blocking,
 CASE WHEN x.gap IS NULL THEN 'missing' WHEN abs(x.gap)<=0.01 THEN 'pass' ELSE 'fail' END AS result
FROM c CROSS JOIN LATERAL (VALUES
 ('REQUIRED',missing_required::numeric,true),('SOURCE_BALANCE',source_assets-source_liabilities,true),
 ('SOURCE_ASSET',source_assets-(src).reported_assets,true),('SOURCE_LIABILITY',source_liabilities-(src).reported_liabilities,true),
 ('SOURCE_INCOME',(src).net_income-(src).reported_net_income,true),
 ('FIN_ASSET',financial_assets-(src).reported_assets,true),('FIN_LIABILITY',financial_liabilities-(src).reported_liabilities,true),
 ('FIN_INCOME',(fin).net_income-(src).reported_net_income,true),('FIN_BALANCE',financial_assets-financial_liabilities,true),
 ('CPC',(fin).operating_income+(fin).financial_income+(fin).noncurrent_income-(fin).income_tax-(fin).net_income,true),
 ('VA',(fin).trade_margin+(fin).production-(fin).external_consumption-(fin).value_added,true),
 ('EBE',(fin).value_added+(fin).operating_subsidies-(fin).operating_taxes-(fin).personnel_costs-(fin).ebe,true),
 ('CASHFLOW',(fin).opening_cash_net+(fin).operating_cashflow+(fin).investing_cashflow+(fin).financing_cashflow-((fin).cash_assets-(fin).cash_liabilities),false)
 ) x(control_code,gap,blocking);
CREATE VIEW v_rf_dashboard WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.version_id,f.status,d.accounting_review_id,v.missing_required,
 (SELECT count(*) FROM v_rf_controls c WHERE c.version_id=d.version_id AND c.blocking AND c.result<>'pass') AS blocking_controls,
 (SELECT count(*) FROM v_rf_adjustment_control c WHERE c.version_id=d.version_id AND c.result<>'pass') AS invalid_adjustments,
 (SELECT count(*) FROM rf_adjustment a WHERE a.version_id=d.version_id AND a.kind='economic_simulation') AS simulations,
 (SELECT sum(expected-treated) FROM v_rf_progress p WHERE p.version_id=d.version_id) AS pending_questions
FROM rf_dossier d JOIN financial_version f USING(company_code,version_id) JOIN v_rf_values v USING(company_code,version_id);
CREATE FUNCTION rf_is_reviewer(code text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=atlas,pg_catalog AS $$
 SELECT EXISTS(SELECT 1 FROM company_access a JOIN app_user u USING(user_id) WHERE a.company_code=code AND a.user_id=actor_id() AND u.active AND a.role IN ('reviewer','admin'))
$$;
CREATE FUNCTION rf_guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE vid bigint; cc text; st review_status;
BEGIN
 IF TG_OP='DELETE' THEN vid:=OLD.version_id;cc:=OLD.company_code; ELSE vid:=NEW.version_id;cc:=NEW.company_code; END IF;
 IF TG_OP='UPDATE' AND (NEW.version_id,NEW.company_code) IS DISTINCT FROM (OLD.version_id,OLD.company_code) THEN RAISE EXCEPTION 'Identite immuable'; END IF;
 IF NOT can_write_company(cc) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 SELECT status INTO st FROM financial_version WHERE version_id=vid AND company_code=cc FOR UPDATE;
 IF NOT FOUND OR st<>'draft' THEN RAISE EXCEPTION 'Version non modifiable'; END IF;
 IF TG_TABLE_NAME='rf_dossier' THEN
  IF TG_OP<>'INSERT' THEN RAISE EXCEPTION 'Lien de dossier immuable'; END IF;
  IF NOT EXISTS(SELECT 1 FROM financial_version f JOIN accounting_review a ON a.company_code=f.company_code AND a.fiscal_year=f.fiscal_year WHERE f.version_id=vid AND f.fiscal_year=NEW.fiscal_year AND a.review_id=NEW.accounting_review_id AND a.status IN ('approved','approved_with_reservations') AND f.basis='CGNC_retreated_net' AND f.prepared_by=actor_id()) THEN RAISE EXCEPTION 'Source comptable validee et preparateur requis'; END IF;
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END $$;
CREATE FUNCTION rf_seed() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN INSERT INTO rf_answer(company_code,version_id,question_code) SELECT NEW.company_code,NEW.version_id,question_code FROM rf_question; RETURN NEW; END $$;
CREATE TRIGGER rf_seed AFTER INSERT ON rf_dossier FOR EACH ROW EXECUTE FUNCTION rf_seed();
CREATE FUNCTION rf_assert_ready(vid bigint) RETURNS void LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE d rf_dossier%ROWTYPE; a accounting_review%ROWTYPE;
BEGIN
 SELECT * INTO STRICT d FROM rf_dossier WHERE version_id=vid;
 IF NOT can_write_company(d.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 SELECT * INTO STRICT a FROM accounting_review WHERE review_id=d.accounting_review_id AND company_code=d.company_code AND fiscal_year=d.fiscal_year;
 IF a.status NOT IN ('approved','approved_with_reservations') THEN RAISE EXCEPTION 'Source comptable non validee'; END IF;
 IF EXISTS(SELECT 1 FROM v_rf_progress WHERE version_id=vid AND expected<>treated) THEN RAISE EXCEPTION 'Checklist incomplete'; END IF;
 IF EXISTS(SELECT 1 FROM v_rf_adjustment_control WHERE version_id=vid AND result<>'pass') THEN RAISE EXCEPTION 'Ajustement invalide'; END IF;
 IF EXISTS(SELECT 1 FROM v_rf_controls WHERE version_id=vid AND blocking AND result<>'pass') THEN RAISE EXCEPTION 'Controle financier bloquant'; END IF;
 IF EXISTS(SELECT 1 FROM (SELECT document_id,company_code FROM rf_base_amount WHERE version_id=vid UNION SELECT document_id,company_code FROM rf_adjustment WHERE version_id=vid) e JOIN document doc USING(document_id,company_code) WHERE doc.scan_status<>'clean' OR doc.review<>'approved' OR (doc.fiscal_year IS NOT NULL AND doc.fiscal_year<>d.fiscal_year)) THEN RAISE EXCEPTION 'Document non valide ou exercice incompatible'; END IF;
END $$;
CREATE FUNCTION rf_build_snapshot(vid bigint) RETURNS void LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE v financial_version%ROWTYPE; j jsonb; x numeric;
BEGIN
 SELECT * INTO STRICT v FROM financial_version WHERE version_id=vid FOR UPDATE;
 IF v.status<>'draft' OR v.prepared_by IS DISTINCT FROM actor_id() OR NOT can_write_company(v.company_code) THEN RAISE EXCEPTION 'Preparateur en brouillon requis'; END IF;
 PERFORM rf_assert_ready(vid);
 SELECT financial_values INTO STRICT j FROM v_rf_values WHERE version_id=vid;
 DELETE FROM financial_snapshot WHERE version_id=vid;
 INSERT INTO financial_snapshot SELECT (jsonb_populate_record(NULL::financial_snapshot,j||jsonb_build_object('version_id',vid,'company_code',v.company_code,'source_note','Module 06 : reclassements documentes, simulations exclues'))).*;
 DELETE FROM reconciliation WHERE version_id=vid AND control_code='SOURCE_BALANCE';
 SELECT gap INTO STRICT x FROM v_rf_controls WHERE version_id=vid AND control_code='SOURCE_BALANCE';
 INSERT INTO reconciliation(company_code,version_id,control_code,source_amount,calculated_amount,tolerance,status,explanation)
 VALUES(v.company_code,vid,'SOURCE_BALANCE',0,x,0.01,'pass','Ecart actif-passif source; controles RF detailles disponibles');
END $$;
CREATE FUNCTION rf_guard_version() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE j jsonb; actual jsonb; d rf_dossier%ROWTYPE;
BEGIN
 SELECT * INTO d FROM rf_dossier WHERE version_id=OLD.version_id;
 IF NOT FOUND THEN RETURN NEW; END IF;
 IF (NEW.company_code,NEW.fiscal_year,NEW.version_id,NEW.basis,NEW.prepared_by,NEW.version_no) IS DISTINCT FROM (OLD.company_code,OLD.fiscal_year,OLD.version_id,OLD.basis,OLD.prepared_by,OLD.version_no) THEN RAISE EXCEPTION 'Identite de version immuable'; END IF;
 IF NOT can_write_company(OLD.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 IF NEW.status IS DISTINCT FROM OLD.status THEN
  IF OLD.status='draft' AND NEW.status='submitted' THEN
   IF actor_id() IS DISTINCT FROM OLD.prepared_by THEN RAISE EXCEPTION 'Soumission par preparateur'; END IF;
  ELSIF OLD.status='submitted' AND NEW.status IN ('approved','rejected') THEN
   IF NOT rf_is_reviewer(OLD.company_code) OR actor_id() IS NOT DISTINCT FROM OLD.prepared_by OR NEW.reviewed_by IS DISTINCT FROM actor_id() OR NEW.reviewed_at IS NULL OR nullif(btrim(NEW.review_comment),'') IS NULL THEN RAISE EXCEPTION 'Revue independante requise'; END IF;
  ELSIF OLD.status='approved' AND NEW.status='superseded' AND rf_is_reviewer(OLD.company_code) THEN NULL;
  ELSE RAISE EXCEPTION 'Transition interdite'; END IF;
 END IF;
 IF NEW.status IN ('submitted','approved') AND OLD.status NOT IN ('approved','superseded') THEN
  PERFORM rf_assert_ready(OLD.version_id);
  SELECT financial_values INTO STRICT j FROM v_rf_values WHERE version_id=OLD.version_id;
  SELECT to_jsonb(s)-'version_id'-'company_code'-'source_note' INTO actual FROM financial_snapshot s WHERE s.version_id=OLD.version_id;
  IF actual IS DISTINCT FROM j THEN RAISE EXCEPTION 'Snapshot absent ou obsolete; regenerer en brouillon'; END IF;
  IF EXISTS(SELECT 1 FROM adjustment WHERE version_id=OLD.version_id) THEN RAISE EXCEPTION 'Retraitements historiques non admis dans un dossier RF'; END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER rf_guard_version BEFORE UPDATE ON financial_version FOR EACH ROW EXECUTE FUNCTION rf_guard_version();
-- Verrouillage complementaire des tables du socle pour les versions liees au module 06.
CREATE FUNCTION rf_guard_snapshot() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE vid bigint; cc text; st review_status;
BEGIN
 IF TG_OP='DELETE' THEN vid:=OLD.version_id;cc:=OLD.company_code; ELSE vid:=NEW.version_id;cc:=NEW.company_code; END IF;
 IF TG_OP='UPDATE' AND (NEW.version_id,NEW.company_code) IS DISTINCT FROM (OLD.version_id,OLD.company_code) THEN RAISE EXCEPTION 'Identite immuable'; END IF;
 IF EXISTS(SELECT 1 FROM rf_dossier WHERE version_id=vid) THEN
  SELECT status INTO st FROM financial_version WHERE version_id=vid AND company_code=cc FOR UPDATE;
  IF st<>'draft' OR NOT can_write_company(cc) THEN RAISE EXCEPTION 'Donnees soumises ou validees figees'; END IF;
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END $$;
CREATE TRIGGER rf_snapshot_guard BEFORE INSERT OR UPDATE OR DELETE ON financial_snapshot FOR EACH ROW EXECUTE FUNCTION rf_guard_snapshot();
CREATE TRIGGER rf_reconciliation_guard BEFORE INSERT OR UPDATE OR DELETE ON reconciliation FOR EACH ROW EXECUTE FUNCTION rf_guard_snapshot();
CREATE TRIGGER rf_adjustment_legacy_guard BEFORE INSERT OR UPDATE OR DELETE ON adjustment FOR EACH ROW EXECUTE FUNCTION rf_guard_snapshot();
CREATE TRIGGER rf_maturity_guard BEFORE INSERT OR UPDATE OR DELETE ON maturity_exposure FOR EACH ROW EXECUTE FUNCTION rf_guard_snapshot();
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['rf_dossier','rf_answer','rf_base_amount','rf_adjustment','rf_adjustment_line'] LOOP
 EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
 EXECUTE format('CREATE POLICY rf_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
 EXECUTE format('CREATE POLICY rf_write ON atlas.%I FOR ALL USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
 EXECUTE format('CREATE TRIGGER rf_guard BEFORE INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.rf_guard_child()',t);
 EXECUTE format('CREATE TRIGGER rf_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
 EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code,version_id)','ix_'||t||'_company_version',t);
 END LOOP;
END $$;
INSERT INTO schema_version(version,description) VALUES('1.5-financial-restatement','Retraitements : 18 axes, 108 controles, base et reclassements, simulations distinctes');
COMMIT;
/* RECETTE (a executer sur base de test):
 1. Creer utilisateurs analyste/reviewer distincts et droits par societe.
 2. Creer financial_version draft, basis CGNC_retreated_net, puis rf_dossier lie a revue comptable validee de meme exercice.
 3. Renseigner les 108 reponses (done/na et justification), montants sources et documents approuves; zero explicite si inexistant.
 4. Reclasser 100 MAD de callable_cca vers stable_cca (-100,+100), verifier total passif et TN constants.
 5. Tester total source absent, ecart CPC, VA, EBE, ajustement sur total source, document refuse: blocage.
 6. Ajouter simulation economique equilibree; verifier qu'elle est exclue du snapshot.
 7. SELECT atlas.rf_build_snapshot(<version_id>); puis UPDATE financial_version SET status='submitted' WHERE version_id=...;
 8. En session reviewer: UPDATE financial_version SET status='approved',reviewed_by=atlas.actor_id(),reviewed_at=now(),review_comment='...' WHERE version_id=...;
 9. Tester auto-validation, modification apres soumission, acces intersocietes, revue obsolete, snapshot non regenere et ancienne version approuvee.
 10. Creer fa_dossier lie a la meme revue et version approuvee; tester les controles module 07.
 11. Le socle n'autorise qu'une version approuvee par exercice: superseder dans transaction avec validation de la nouvelle version.
 12. Tester concurrence et roles non proprietaires; aucun GRANT applicatif automatique.
 Limites: pas de mapping automatique ni moteur de normalisation fiscale, pas de publication des simulations economiques,
 les lignes de base sont des agregats documentes et non une reconstitution automatique de balance;
 les documents et les periodes sources ne sont pas rendus immuables par ce module. Les anciens chemins de creation de version
 sans rf_dossier sont conserves; imposer le workflow RF dans l'API et limiter les privileges directs.
*/
