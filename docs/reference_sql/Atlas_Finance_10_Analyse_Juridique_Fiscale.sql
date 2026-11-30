-- ATLAS FINANCE / MODULE 10 : ANALYSE JURIDIQUE, FISCALE ET SOCIALE
-- PostgreSQL 15+ / migration unique apres le socle Atlas_Finance_Cahier_des_charges.sql.
-- Les tables compliance_check, compliance_template, source_reference, company,
-- fiscal_period, document et app_user existantes sont conservees.
-- Catalogue de controles internes, PAS un catalogue exhaustif d'obligations legales.
-- AUCUN taux, seuil, calendrier legal ou sanction n'est impose par ce script.
-- Les regles doivent etre confirmees par un professionnel competent pour la periode.
-- Montants MAD; fractions pour taux (0.20 = 20%). NULL = inconnu, non zero.
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE lf_axis (
 axis_code text PRIMARY KEY, label text NOT NULL, sort_order int UNIQUE NOT NULL,
 research_reference text NOT NULL);
CREATE TABLE lf_question (
 question_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES lf_axis,
 sort_order int NOT NULL, label text NOT NULL, priority smallint NOT NULL CHECK(priority BETWEEN 1 AND 3),
 UNIQUE(axis_code,sort_order));
INSERT INTO lf_axis VALUES
('IDENT','Identification et conformite juridique',1,'Loi 5-96 / RC / OMPIC'),
('CAP','Capital social et associes',2,'Loi 5-96'),
('GOV','Gouvernance et decisions sociales',3,'Loi 5-96'),
('ACC','Obligations comptables legales',4,'Loi 9-88 / CGNC'),
('CON','Contrats et engagements',5,'Code des obligations et contrats'),
('CCA','CCA et parties liees',6,'Loi 5-96 / CGI'),
('PAY','Delais de paiement',7,'Loi 69-21 / Code de commerce'),
('ASSET','Autorisations et patrimoine',8,'Textes fonciers et sectoriels'),
('IS','Impot sur les societes',9,'CGI / loi de finances'),
('TVA','Taxe sur la valeur ajoutee',10,'CGI / DGI'),
('IR','Impot sur le revenu',11,'CGI / DGI'),
('RAS','Retenues a la source',12,'CGI / DGI'),
('TAX','Autres impots et taxes',13,'CGI / fiscalite locale'),
('SOC','CNSS AMO et droit social',14,'Code du travail / CNSS'),
('LIT','Controles fiscaux et contentieux',15,'CGI / procedures applicables'),
('REG','Reglementation sectorielle et donnees',16,'Loi 09-08 / textes sectoriels'),
('CAL','Calendrier fiscal et veille',17,'DGI / SGG / CNSS'),
('SYN','Diagnostic de conformite et optimisation',18,'Methodologie interne / textes applicables');
INSERT INTO lf_question VALUES
('IDENT01','IDENT',1,'Raison sociale et forme juridique',1),
('IDENT02','IDENT',2,'Extrait RC actualise',1),
('IDENT03','IDENT',3,'ICE et identifiant fiscal',1),
('IDENT04','IDENT',4,'Inscription taxe professionnelle',1),
('IDENT05','IDENT',5,'Siege et etablissements',1),
('IDENT06','IDENT',6,'Objet social et activites',2),
('IDENT07','IDENT',7,'Statuts et modifications',2),
('IDENT08','IDENT',8,'Formalites de publicite et immatriculation',2),
('CAP01','CAP',1,'Capital statutaire et comptable',1),
('CAP02','CAP',2,'Repartition des parts',1),
('CAP03','CAP',3,'Liberation des apports',1),
('CAP04','CAP',4,'Apports en nature et evaluation',1),
('CAP05','CAP',5,'Cessions de parts',1),
('CAP06','CAP',6,'Augmentations et reductions de capital',2),
('CAP07','CAP',7,'Pertes cumulees et mesures legales',2),
('CAP08','CAP',8,'Beneficiaires effectifs et formalites applicables',2),
('GOV01','GOV',1,'Mandat du gerant',1),
('GOV02','GOV',2,'Pouvoirs et delegations',1),
('GOV03','GOV',3,'Proces-verbaux des assemblees',1),
('GOV04','GOV',4,'Approbation des comptes',1),
('GOV05','GOV',5,'Affectation du resultat',1),
('GOV06','GOV',6,'Dividendes et decisions',2),
('GOV07','GOV',7,'Commissaire aux comptes si applicable',2),
('GOV08','GOV',8,'Conventions reglementees et conflits',2),
('ACC01','ACC',1,'Tenue de la comptabilite',1),
('ACC02','ACC',2,'Etats de synthese applicables',1),
('ACC03','ACC',3,'Inventaires',1),
('ACC04','ACC',4,'Justificatifs et piste audit',1),
('ACC05','ACC',5,'Conservation des documents',1),
('ACC06','ACC',6,'Approbation et calendrier',2),
('ACC07','ACC',7,'Depot des comptes si applicable',2),
('ACC08','ACC',8,'Rapport audit et reserves',2),
('CON01','CON',1,'Contrats clients',1),
('CON02','CON',2,'Contrats fournisseurs',1),
('CON03','CON',3,'Baux commerciaux',1),
('CON04','CON',4,'Sous-traitance',1),
('CON05','CON',5,'Assurances',1),
('CON06','CON',6,'Contrats financiers',2),
('CON07','CON',7,'Partenariats',2),
('CON08','CON',8,'Garanties et cautions',2),
('CCA01','CCA',1,'Conventions CCA',1),
('CCA02','CCA',2,'Justification des apports',1),
('CCA03','CCA',3,'Remboursements et exigibilite',1),
('CCA04','CCA',4,'Blocage et duree',1),
('CCA05','CCA',5,'Interets et deductibilite',1),
('CCA06','CCA',6,'Financements interentreprises',2),
('CCA07','CCA',7,'Facturations et conditions entre parties liees',2),
('CCA08','CCA',8,'Garanties croisees',2),
('PAY01','PAY',1,'Perimetre et seuils applicables',1),
('PAY02','PAY',2,'Dates et pieces des factures',1),
('PAY03','PAY',3,'Delais contractuels',1),
('PAY04','PAY',4,'Date limite reglementaire documentee',1),
('PAY05','PAY',5,'Reglements partiels',1),
('PAY06','PAY',6,'Retards et soldes',2),
('PAY07','PAY',7,'Declarations applicables',2),
('PAY08','PAY',8,'Sanctions et regularisations',2),
('ASSET01','ASSET',1,'Titres de propriete',1),
('ASSET02','ASSET',2,'Titres fonciers et charges',1),
('ASSET03','ASSET',3,'Hypotheques',1),
('ASSET04','ASSET',4,'Autorisations exploitation',1),
('ASSET05','ASSET',5,'Permis et urbanisme',1),
('ASSET06','ASSET',6,'Licences et agrements',2),
('ASSET07','ASSET',7,'Marques et brevets',2),
('ASSET08','ASSET',8,'Assurances du patrimoine',2),
('IS01','IS',1,'Resultat comptable avant impot',1),
('IS02','IS',2,'Reintegrations fiscales',1),
('IS03','IS',3,'Deductions fiscales',1),
('IS04','IS',4,'Deficits et imputations',1),
('IS05','IS',5,'Taux et regime IS',1),
('IS06','IS',6,'Cotisation minimale si applicable',2),
('IS07','IS',7,'Acomptes et credits imputables',2),
('IS08','IS',8,'Liquidation et declaration annuelle',2),
('TVA01','TVA',1,'Regime exigibilite et periodicite',1),
('TVA02','TVA',2,'Bases taxables et exonerees',1),
('TVA03','TVA',3,'TVA collectee et taux',1),
('TVA04','TVA',4,'TVA deductible et justificatifs',1),
('TVA05','TVA',5,'Immobilisations et regularisations',1),
('TVA06','TVA',6,'Credits anterieurs et remboursements',2),
('TVA07','TVA',7,'Retenues TVA et liquidation',2),
('TVA08','TVA',8,'Declaration SIMPL et paiement',2),
('IR01','IR',1,'Bases salariales imposables',1),
('IR02','IR',2,'Exonerations et deductions',1),
('IR03','IR',3,'Bareme applicable',1),
('IR04','IR',4,'Retenues sur paie',1),
('IR05','IR',5,'Declarations periodiques',1),
('IR06','IR',6,'Declarations annuelles',2),
('IR07','IR',7,'Versements et rapprochement bancaire',2),
('IR08','IR',8,'Ecarts et regularisations',2),
('RAS01','RAS',1,'Dividendes et revenus assimiles',1),
('RAS02','RAS',2,'Interets et placements',1),
('RAS03','RAS',3,'Remunerations de tiers',1),
('RAS04','RAS',4,'Prestations concernees',1),
('RAS05','RAS',5,'Non-residents si applicable',1),
('RAS06','RAS',6,'Retenues TVA selon operation',2),
('RAS07','RAS',7,'Bases taux et justificatifs',2),
('RAS08','RAS',8,'Declarations et versements',2),
('TAX01','TAX',1,'Taxe professionnelle',1),
('TAX02','TAX',2,'Taxe de services communaux',1),
('TAX03','TAX',3,'Droits enregistrement',1),
('TAX04','TAX',4,'Droits timbre',1),
('TAX05','TAX',5,'Taxes vehicules',1),
('TAX06','TAX',6,'Taxes locales',2),
('TAX07','TAX',7,'Contributions specifiques',2),
('TAX08','TAX',8,'Taxes sectorielles',2),
('SOC01','SOC',1,'Affiliation employeur',1),
('SOC02','SOC',2,'Immatriculation des salaries',1),
('SOC03','SOC',3,'Contrats et dossiers du personnel',1),
('SOC04','SOC',4,'Declarations de salaires',1),
('SOC05','SOC',5,'Cotisations CNSS et AMO',1),
('SOC06','SOC',6,'Paiements et rapprochement paie',2),
('SOC07','SOC',7,'Temps de travail conges et remunerations',2),
('SOC08','SOC',8,'Sante securite et litiges sociaux',2),
('LIT01','LIT',1,'Notifications et dates de reception',1),
('LIT02','LIT',2,'Exercices et impots controles',1),
('LIT03','LIT',3,'Montants contestes',1),
('LIT04','LIT',4,'Delais de reponse et recours',1),
('LIT05','LIT',5,'Arguments et justificatifs',1),
('LIT06','LIT',6,'Provisions et passifs eventuels',2),
('LIT07','LIT',7,'Accords paiements et echeanciers',2),
('LIT08','LIT',8,'Cloture et suivi des risques',2),
('REG01','REG',1,'Agrements et obligations sectorielles',1),
('REG02','REG',2,'Urbanisme et immobilier si applicable',1),
('REG03','REG',3,'Environnement et securite',1),
('REG04','REG',4,'Protection du consommateur',1),
('REG05','REG',5,'Donnees personnelles et formalites CNDP',1),
('REG06','REG',6,'Minimisation et conservation',2),
('REG07','REG',7,'Acces securite et sous-traitants',2),
('REG08','REG',8,'Transferts de donnees et droits des personnes',2),
('CAL01','CAL',1,'Registre des textes par exercice',1),
('CAL02','CAL',2,'Dates effet et fin de validite',1),
('CAL03','CAL',3,'Applicabilite par societe',1),
('CAL04','CAL',4,'Calendrier declarations',1),
('CAL05','CAL',5,'Calendrier paiements',1),
('CAL06','CAL',6,'Echeances juridiques et renouvellements',2),
('CAL07','CAL',7,'Responsables preuves et relances',2),
('CAL08','CAL',8,'Veille et validation des changements',2),
('SYN01','SYN',1,'Synthese conformite juridique',1),
('SYN02','SYN',2,'Synthese fiscale et sociale',1),
('SYN03','SYN',3,'Anomalies et impacts financiers',1),
('SYN04','SYN',4,'Regimes et avantages eligibles',1),
('SYN05','SYN',5,'Optimisation licite et substance economique',1),
('SYN06','SYN',6,'Priorisation des actions',2),
('SYN07','SYN',7,'Validation independante',2),
('SYN08','SYN',8,'Rapport direction et limites',2);

-- Dossier par societe/exercice/version. La date d'evaluation fige le calcul historique.
CREATE TABLE lf_dossier (
 dossier_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL,
 fiscal_year int NOT NULL, version_no int NOT NULL CHECK(version_no>0),
 assessment_date date NOT NULL DEFAULT CURRENT_DATE, status review_status NOT NULL DEFAULT 'draft',
 prepared_by bigint NOT NULL REFERENCES app_user, reviewed_by bigint REFERENCES app_user,
 reviewed_at timestamptz, review_note text, summary text, limitations text,
 opinion text CHECK(opinion IN ('compliant','qualified','noncompliant','inconclusive')),
 created_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(company_code,dossier_id), UNIQUE(company_code,fiscal_year,version_no),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 CHECK(reviewed_by IS NULL OR reviewed_by<>prepared_by));
CREATE UNIQUE INDEX lf_one_approved ON lf_dossier(company_code,fiscal_year) WHERE status='approved';
CREATE TABLE lf_answer (
 company_code text NOT NULL, dossier_id bigint NOT NULL, question_code text NOT NULL REFERENCES lf_question,
 status text NOT NULL DEFAULT 'todo' CHECK(status IN ('todo','in_progress','compliant','noncompliant','na','insufficient')),
 conclusion text, source_id bigint REFERENCES source_reference, legal_reference text, evidence_note text,
 PRIMARY KEY(dossier_id,question_code), UNIQUE(company_code,dossier_id,question_code),
 FOREIGN KEY(company_code,dossier_id) REFERENCES lf_dossier(company_code,dossier_id),
 CHECK(status IN ('todo','in_progress') OR nullif(btrim(conclusion),'') IS NOT NULL),
 CHECK(status NOT IN ('compliant','noncompliant') OR (nullif(btrim(evidence_note),'') IS NOT NULL AND nullif(btrim(legal_reference),'') IS NOT NULL)));
-- Regles juridiques versionnees dans le dossier; copier la reference exacte, pas seulement un lien.
CREATE TABLE lf_rule (
 rule_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL,dossier_id bigint NOT NULL,
 rule_code text NOT NULL, version_label text NOT NULL, domain text NOT NULL, title text NOT NULL,
 source_id bigint REFERENCES source_reference, legal_reference text NOT NULL, official_url text NOT NULL,
 effective_from date NOT NULL,effective_to date, verified_on date NOT NULL, verified_by bigint NOT NULL REFERENCES app_user,
 applicability_basis text NOT NULL, computation_basis text, rate_fraction numeric CHECK(rate_fraction BETWEEN 0 AND 1),
 threshold_mad numeric(20,2) CHECK(threshold_mad>=0), notes text,
 UNIQUE(company_code,dossier_id,rule_id), UNIQUE(dossier_id,rule_code,version_label),
 FOREIGN KEY(company_code,dossier_id) REFERENCES lf_dossier(company_code,dossier_id),
 CHECK(effective_to IS NULL OR effective_to>=effective_from),
 CHECK(btrim(legal_reference)<>'' AND btrim(applicability_basis)<>'' AND official_url ~ '^https?://'));
CREATE TABLE lf_obligation (
 obligation_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL,dossier_id bigint NOT NULL,
 rule_id bigint NOT NULL, obligation_code text NOT NULL, label text NOT NULL,
 period_start date NOT NULL, period_end date NOT NULL, applicability text NOT NULL DEFAULT 'unknown' CHECK(applicability IN ('unknown','applicable','na')),
 applicability_reason text, owner_id bigint REFERENCES app_user,
 filing_required boolean NOT NULL, payment_required boolean NOT NULL,
 filing_due date, payment_due date, filed_on date, filing_receipt text,
 declared_amount_mad numeric(20,2), payable_mad numeric(20,2) CHECK(payable_mad>=0),
 payment_basis text, notes text,
 UNIQUE(company_code,dossier_id,obligation_id), UNIQUE(dossier_id,obligation_code,period_start,period_end),
 FOREIGN KEY(company_code,dossier_id,rule_id) REFERENCES lf_rule(company_code,dossier_id,rule_id),
 CHECK(period_end>=period_start), CHECK(applicability='unknown' OR nullif(btrim(applicability_reason),'') IS NOT NULL),
 CHECK(filed_on IS NULL OR (filing_required AND nullif(btrim(filing_receipt),'') IS NOT NULL)),
 CHECK(applicability<>'applicable' OR filing_required OR payment_required));
CREATE TABLE lf_payment (
 payment_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 obligation_id bigint NOT NULL, paid_on date NOT NULL, amount_mad numeric(20,2) NOT NULL CHECK(amount_mad>0),
 reference text NOT NULL CHECK(btrim(reference)<>''), document_id bigint,
 FOREIGN KEY(company_code,dossier_id,obligation_id) REFERENCES lf_obligation(company_code,dossier_id,obligation_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id), UNIQUE(obligation_id,reference));
CREATE TABLE lf_reconciliation (
 reconciliation_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 domain text NOT NULL CHECK(domain IN ('IS','TVA','IR','RAS','CNSS','AMO','OTHER')),
 period_start date NOT NULL,period_end date NOT NULL,line_code text NOT NULL,label text NOT NULL,
 accounting_mad numeric(20,2), adjustment_mad numeric(20,2), declared_mad numeric(20,2),
 tolerance_mad numeric(20,2) NOT NULL DEFAULT 0.01 CHECK(tolerance_mad>=0), adjustment_basis text, explanation text,
 FOREIGN KEY(company_code,dossier_id) REFERENCES lf_dossier(company_code,dossier_id),
 UNIQUE(dossier_id,domain,period_start,period_end,line_code), CHECK(period_end>=period_start),
 CHECK(adjustment_mad IS NULL OR adjustment_mad=0 OR nullif(btrim(adjustment_basis),'') IS NOT NULL));
CREATE TABLE lf_tax_bridge (
 company_code text NOT NULL,dossier_id bigint NOT NULL, accounting_profit_before_tax numeric(20,2),
 reintegrations_mad numeric(20,2) CHECK(reintegrations_mad>=0), deductions_mad numeric(20,2) CHECK(deductions_mad>=0),
 eligible_loss_used_mad numeric(20,2) CHECK(eligible_loss_used_mad>=0), declared_tax_base_mad numeric(20,2),
 assessed_tax_mad numeric(20,2) CHECK(assessed_tax_mad>=0), credited_installments_mad numeric(20,2) CHECK(credited_installments_mad>=0),
 other_tax_credits_mad numeric(20,2) CHECK(other_tax_credits_mad>=0), calculation_basis text,
 PRIMARY KEY(dossier_id), FOREIGN KEY(company_code,dossier_id) REFERENCES lf_dossier(company_code,dossier_id),
 CHECK(eligible_loss_used_mad IS NULL OR accounting_profit_before_tax IS NULL OR reintegrations_mad IS NULL OR deductions_mad IS NULL OR eligible_loss_used_mad<=greatest(0,accounting_profit_before_tax+reintegrations_mad-deductions_mad)));
CREATE TABLE lf_contract (
 contract_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 contract_ref text NOT NULL,contract_type text NOT NULL,counterparty text NOT NULL,subject text NOT NULL,
 signed_on date, valid_from date,expires_on date, notice_due date, amount_mad numeric(20,2) CHECK(amount_mad>=0),
 guarantee_mad numeric(20,2) CHECK(guarantee_mad>=0), clauses text,owner_id bigint REFERENCES app_user,document_id bigint,
 FOREIGN KEY(company_code,dossier_id) REFERENCES lf_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id), UNIQUE(dossier_id,contract_ref),
 CHECK(expires_on IS NULL OR valid_from IS NULL OR expires_on>=valid_from));
CREATE TABLE lf_permit (
 permit_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 label text NOT NULL, reference text, authority text NOT NULL, asset_or_project text,
 issued_on date, expires_on date, renewal_due date, owner_id bigint REFERENCES app_user, document_id bigint,
 status text NOT NULL CHECK(status IN ('unknown','pending','issued','revoked','na')),
 FOREIGN KEY(company_code,dossier_id) REFERENCES lf_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id),
 CHECK(expires_on IS NULL OR issued_on IS NULL OR expires_on>=issued_on));
CREATE TABLE lf_invoice (
 invoice_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL,dossier_id bigint NOT NULL,
 counterparty text NOT NULL, invoice_ref text NOT NULL, invoice_date date NOT NULL, delivery_date date,
 amount_mad numeric(20,2) NOT NULL CHECK(amount_mad>0), contract_due date, statutory_due date,
 applicability text NOT NULL DEFAULT 'unknown' CHECK(applicability IN ('unknown','applicable','na')),
 rule_id bigint, due_basis text, document_id bigint,
 UNIQUE(company_code,dossier_id,invoice_id), UNIQUE(dossier_id,counterparty,invoice_ref),
 FOREIGN KEY(company_code,dossier_id) REFERENCES lf_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,dossier_id,rule_id) REFERENCES lf_rule(company_code,dossier_id,rule_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id),
 CHECK(applicability<>'applicable' OR (rule_id IS NOT NULL AND statutory_due IS NOT NULL AND nullif(btrim(due_basis),'') IS NOT NULL)));
CREATE TABLE lf_invoice_payment (
 invoice_payment_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 invoice_id bigint NOT NULL,paid_on date NOT NULL,amount_mad numeric(20,2) NOT NULL CHECK(amount_mad>0),reference text NOT NULL,
 UNIQUE(invoice_id,reference), FOREIGN KEY(company_code,dossier_id,invoice_id) REFERENCES lf_invoice(company_code,dossier_id,invoice_id));
CREATE TABLE lf_case (
 case_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 domain text NOT NULL, title text NOT NULL, authority text, notification_on date, response_due date,
 status text NOT NULL CHECK(status IN ('open','appeal','settlement','closed')),
 claimed_principal_mad numeric(20,2) CHECK(claimed_principal_mad>=0), claimed_penalty_mad numeric(20,2) CHECK(claimed_penalty_mad>=0),
 estimated_remaining_exposure_mad numeric(20,2) CHECK(estimated_remaining_exposure_mad>=0), provision_mad numeric(20,2) CHECK(provision_mad>=0),
 estimate_basis text, owner_id bigint REFERENCES app_user,document_id bigint,
 FOREIGN KEY(company_code,dossier_id) REFERENCES lf_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id),
 CHECK(estimated_remaining_exposure_mad IS NULL OR nullif(btrim(estimate_basis),'') IS NOT NULL));
CREATE TABLE lf_finding (
 finding_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 question_code text NOT NULL REFERENCES lf_question, title text NOT NULL, description text NOT NULL, cause text,
 severity severity NOT NULL, exposure_mad numeric(20,2) CHECK(exposure_mad>=0), exposure_basis text,
 status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','in_progress','resolved','accepted_residual')),
 resolution_note text, UNIQUE(company_code,dossier_id,finding_id),
 FOREIGN KEY(company_code,dossier_id,question_code) REFERENCES lf_answer(company_code,dossier_id,question_code),
 CHECK(exposure_mad IS NULL OR nullif(btrim(exposure_basis),'') IS NOT NULL),
 CHECK(status NOT IN ('resolved','accepted_residual') OR nullif(btrim(resolution_note),'') IS NOT NULL));
CREATE TABLE lf_action (
 action_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 finding_id bigint NOT NULL, title text NOT NULL, owner_id bigint NOT NULL REFERENCES app_user,due_date date NOT NULL,
 status text NOT NULL DEFAULT 'todo' CHECK(status IN ('todo','in_progress','done','cancelled')),
 completed_on date, proof text,
 FOREIGN KEY(company_code,dossier_id,finding_id) REFERENCES lf_finding(company_code,dossier_id,finding_id),
 CHECK(status<>'done' OR (completed_on IS NOT NULL AND nullif(btrim(proof),'') IS NOT NULL)));
CREATE TABLE lf_evidence (
 evidence_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 question_code text NOT NULL,document_id bigint NOT NULL, evidence_note text NOT NULL,
 FOREIGN KEY(company_code,dossier_id,question_code) REFERENCES lf_answer(company_code,dossier_id,question_code),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id), UNIQUE(dossier_id,question_code,document_id));
-- Vues historiques: la date d'evaluation est fixe, contrairement aux alertes live.
CREATE VIEW v_lf_question_detail WITH (security_invoker=true) AS
 SELECT d.company_code,d.fiscal_year,d.dossier_id,a.axis_code,a.label AS axis_label,a.sort_order AS axis_order,
 q.question_code,q.label,q.priority,q.sort_order AS question_order,r.status,r.conclusion,r.legal_reference,r.evidence_note
 FROM lf_dossier d JOIN lf_answer r USING(company_code,dossier_id)
 JOIN lf_question q USING(question_code) JOIN lf_axis a USING(axis_code);
CREATE VIEW v_lf_axis_progress WITH (security_invoker=true) AS
 SELECT company_code,fiscal_year,dossier_id,axis_code,axis_label,
 count(*) AS expected, count(*) FILTER(WHERE status NOT IN ('todo','in_progress')) AS reviewed,
 count(*) FILTER(WHERE status='compliant') AS compliant,
 count(*) FILTER(WHERE status='noncompliant') AS noncompliant,
 count(*) FILTER(WHERE status='insufficient') AS insufficient,
 count(*) FILTER(WHERE priority=1 AND status IN ('todo','in_progress','insufficient')) AS p1_unresolved,
 count(*) FILTER(WHERE status='compliant')::numeric / nullif(count(*) FILTER(WHERE status<>'na'),0) AS compliance_fraction
 FROM v_lf_question_detail GROUP BY company_code,fiscal_year,dossier_id,axis_code,axis_label;
CREATE VIEW v_lf_obligations WITH (security_invoker=true) AS
 WITH b AS (
 SELECT o.*,d.fiscal_year,d.assessment_date,r.legal_reference,r.effective_from,r.effective_to,
 coalesce(p.paid_mad,0) AS paid_mad,coalesce(p.paid_by_due_mad,0) AS paid_by_due_mad
 FROM lf_obligation o JOIN lf_dossier d USING(company_code,dossier_id)
 JOIN lf_rule r USING(company_code,dossier_id,rule_id)
 LEFT JOIN LATERAL (SELECT sum(amount_mad) FILTER(WHERE paid_on<=d.assessment_date) AS paid_mad,
 sum(amount_mad) FILTER(WHERE paid_on<=d.assessment_date AND paid_on<=o.payment_due) AS paid_by_due_mad
 FROM lf_payment p WHERE p.company_code=o.company_code AND p.dossier_id=o.dossier_id AND p.obligation_id=o.obligation_id) p ON true
 ) SELECT b.*,
 CASE WHEN applicability='na' OR NOT filing_required THEN 'na' WHEN applicability='unknown' OR filing_due IS NULL THEN 'unknown'
 WHEN filed_on<=assessment_date THEN CASE WHEN filed_on<=filing_due THEN 'on_time' ELSE 'late_filed' END
 WHEN filing_due<assessment_date THEN 'overdue' ELSE 'pending' END AS filing_status,
 CASE WHEN applicability='na' OR NOT payment_required THEN 'na' WHEN applicability='unknown' OR payable_mad IS NULL OR payment_due IS NULL THEN 'unknown'
 WHEN payable_mad=0 THEN 'no_amount_due' WHEN paid_mad>=payable_mad THEN CASE WHEN paid_by_due_mad>=payable_mad THEN 'on_time' ELSE 'late_paid' END
 WHEN payment_due<assessment_date THEN 'overdue' ELSE 'pending' END AS payment_status,
 CASE WHEN applicability='applicable' AND payment_required AND payable_mad IS NOT NULL THEN greatest(0,payable_mad-paid_mad) END AS outstanding_mad
 FROM b;
CREATE VIEW v_lf_reconciliation WITH (security_invoker=true) AS
 SELECT r.*,d.fiscal_year,accounting_mad+adjustment_mad AS adjusted_mad,
 accounting_mad+adjustment_mad-declared_mad AS gap_mad,
 CASE WHEN accounting_mad IS NULL OR adjustment_mad IS NULL OR declared_mad IS NULL THEN 'unknown'
 WHEN abs(accounting_mad+adjustment_mad-declared_mad)<=tolerance_mad THEN 'pass' ELSE 'review' END AS result
 FROM lf_reconciliation r JOIN lf_dossier d USING(company_code,dossier_id);
CREATE VIEW v_lf_tax_bridge WITH (security_invoker=true) AS
 SELECT t.*,d.fiscal_year,accounting_profit_before_tax+reintegrations_mad-deductions_mad AS tax_result_before_losses,
 accounting_profit_before_tax+reintegrations_mad-deductions_mad-eligible_loss_used_mad AS tax_result_after_losses,
 accounting_profit_before_tax+reintegrations_mad-deductions_mad-eligible_loss_used_mad-declared_tax_base_mad AS tax_base_gap,
 assessed_tax_mad-credited_installments_mad-other_tax_credits_mad AS net_settlement_mad
 FROM lf_tax_bridge t JOIN lf_dossier d USING(company_code,dossier_id);
CREATE VIEW v_lf_invoice_delays WITH (security_invoker=true) AS
 WITH b AS (SELECT i.*,d.fiscal_year,d.assessment_date,coalesce(p.total_paid,0) AS paid_mad,coalesce(p.on_time_paid,0) AS on_time_paid,
 p.full_payment_on FROM lf_invoice i JOIN lf_dossier d USING(company_code,dossier_id)
 LEFT JOIN LATERAL (SELECT sum(amount_mad) AS total_paid,sum(amount_mad) FILTER(WHERE paid_on<=i.statutory_due) AS on_time_paid,
 min(paid_on) FILTER(WHERE running_paid>=i.amount_mad) AS full_payment_on
 FROM (SELECT paid_on,amount_mad,sum(amount_mad) OVER(ORDER BY paid_on,invoice_payment_id) AS running_paid
 FROM lf_invoice_payment p WHERE p.company_code=i.company_code AND p.dossier_id=i.dossier_id AND p.invoice_id=i.invoice_id AND p.paid_on<=d.assessment_date) s) p ON true)
 SELECT b.*,greatest(0,amount_mad-paid_mad) AS outstanding_mad,
 CASE WHEN applicability='na' THEN 'na' WHEN applicability='unknown' OR statutory_due IS NULL THEN 'unknown'
 WHEN paid_mad>=amount_mad THEN CASE WHEN on_time_paid>=amount_mad THEN 'on_time' ELSE 'late_paid' END
 WHEN statutory_due<assessment_date THEN 'overdue' ELSE 'pending' END AS payment_status,
 CASE WHEN applicability='applicable' AND statutory_due IS NOT NULL THEN greatest(0,coalesce(full_payment_on,assessment_date)-statutory_due) END AS days_late
 FROM b;
CREATE VIEW v_lf_deadlines WITH (security_invoker=true) AS
 SELECT company_code,fiscal_year,dossier_id,'filing'::text AS deadline_type,label,filing_due AS due_date,filing_status AS status,owner_id FROM v_lf_obligations WHERE applicability='applicable' AND filing_required
 UNION ALL SELECT company_code,fiscal_year,dossier_id,'payment',label,payment_due,payment_status,owner_id FROM v_lf_obligations WHERE applicability='applicable' AND payment_required
 UNION ALL SELECT c.company_code,d.fiscal_year,c.dossier_id,'contract_notice',c.subject,c.notice_due,CASE WHEN c.notice_due<d.assessment_date THEN 'review_expired' ELSE 'pending' END,c.owner_id FROM lf_contract c JOIN lf_dossier d USING(company_code,dossier_id) WHERE c.notice_due IS NOT NULL
 UNION ALL SELECT c.company_code,d.fiscal_year,c.dossier_id,'permit_renewal',c.label,coalesce(c.renewal_due,c.expires_on),CASE WHEN coalesce(c.renewal_due,c.expires_on)<d.assessment_date THEN 'review_expired' ELSE 'pending' END,c.owner_id FROM lf_permit c JOIN lf_dossier d USING(company_code,dossier_id) WHERE c.status='issued' AND coalesce(c.renewal_due,c.expires_on) IS NOT NULL
 UNION ALL SELECT c.company_code,d.fiscal_year,c.dossier_id,'case_response',c.title,c.response_due,CASE WHEN c.response_due<d.assessment_date THEN 'review_expired' ELSE 'pending' END,c.owner_id FROM lf_case c JOIN lf_dossier d USING(company_code,dossier_id) WHERE c.status<>'closed' AND c.response_due IS NOT NULL;
CREATE VIEW v_lf_cases WITH (security_invoker=true) AS
 SELECT c.*,d.fiscal_year,claimed_principal_mad+claimed_penalty_mad AS claimed_total_mad,
 estimated_remaining_exposure_mad-provision_mad AS exposure_minus_provision_mad
 FROM lf_case c JOIN lf_dossier d USING(company_code,dossier_id);
CREATE VIEW v_lf_actions WITH (security_invoker=true) AS
 SELECT a.*,d.fiscal_year,f.severity,(a.status IN ('todo','in_progress') AND a.due_date<d.assessment_date) AS overdue
 FROM lf_action a JOIN lf_dossier d USING(company_code,dossier_id) JOIN lf_finding f USING(company_code,dossier_id,finding_id);
CREATE VIEW v_lf_dashboard WITH (security_invoker=true) AS
 SELECT d.*,p.expected,p.reviewed,p.compliant,p.noncompliant,p.insufficient,p.p1_unresolved,
 p.reviewed::numeric/nullif(p.expected,0) AS progress_fraction,
 o.overdue_filings,o.overdue_payments,o.unknown_obligations,o.outstanding_mad,
 i.late_invoices,f.open_findings,f.critical_findings,a.overdue_actions,c.open_cases,c.unknown_case_exposure
 FROM lf_dossier d
 LEFT JOIN LATERAL (SELECT sum(expected) AS expected,sum(reviewed) AS reviewed,sum(compliant) AS compliant,sum(noncompliant) AS noncompliant,sum(insufficient) AS insufficient,sum(p1_unresolved) AS p1_unresolved FROM v_lf_axis_progress x WHERE x.dossier_id=d.dossier_id) p ON true
 LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE filing_status='overdue') AS overdue_filings,count(*) FILTER(WHERE payment_status='overdue') AS overdue_payments,count(*) FILTER(WHERE applicability='unknown' OR 'unknown' IN (filing_status,payment_status)) AS unknown_obligations,
 CASE WHEN count(*) FILTER(WHERE applicability='unknown' OR (applicability='applicable' AND payment_required AND outstanding_mad IS NULL))=0 THEN sum(outstanding_mad) END AS outstanding_mad FROM v_lf_obligations x WHERE x.dossier_id=d.dossier_id) o ON true
 LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE payment_status IN ('overdue','late_paid')) AS late_invoices FROM v_lf_invoice_delays x WHERE x.dossier_id=d.dossier_id) i ON true
 LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE status<>'resolved') AS open_findings,count(*) FILTER(WHERE severity='critical' AND status<>'resolved') AS critical_findings FROM lf_finding x WHERE x.dossier_id=d.dossier_id) f ON true
 LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE overdue) AS overdue_actions FROM v_lf_actions x WHERE x.dossier_id=d.dossier_id) a ON true
 LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE status<>'closed') AS open_cases,count(*) FILTER(WHERE status<>'closed' AND estimated_remaining_exposure_mad IS NULL) AS unknown_case_exposure FROM lf_case x WHERE x.dossier_id=d.dossier_id) c ON true;
CREATE VIEW v_lf_portfolio WITH (security_invoker=true) AS
 SELECT c.legal_name,c.sector,d.* FROM v_lf_dashboard d JOIN company c USING(company_code) WHERE d.status='approved';

-- Gouvernance: seul le preparateur modifie le brouillon; le validateur est distinct.
CREATE FUNCTION lf_is_reviewer(code text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=atlas,pg_catalog AS $$
 SELECT EXISTS(SELECT 1 FROM company_access a JOIN app_user u USING(user_id) WHERE a.company_code=code AND a.user_id=actor_id() AND u.active AND a.role IN ('reviewer','admin'))
$$;
CREATE FUNCTION lf_guard_dossier() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Dossier non supprimable'; END IF;
 IF NOT can_write_company(NEW.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 IF TG_OP='INSERT' THEN
  IF NEW.status<>'draft' OR NEW.prepared_by IS DISTINCT FROM actor_id() OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Creation en brouillon par preparateur'; END IF;
  RETURN NEW;
 END IF;
 IF ROW(NEW.company_code,NEW.dossier_id,NEW.fiscal_year,NEW.version_no,NEW.prepared_by,NEW.created_at) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id,OLD.fiscal_year,OLD.version_no,OLD.prepared_by,OLD.created_at) THEN RAISE EXCEPTION 'Identite immuable'; END IF;
 IF OLD.status='approved' AND NEW.status='superseded' AND lf_is_reviewer(NEW.company_code) AND (to_jsonb(NEW)-'status')=(to_jsonb(OLD)-'status') THEN RETURN NEW; END IF;
 IF OLD.status IN ('approved','rejected','superseded') THEN RAISE EXCEPTION 'Dossier final fige'; END IF;
 IF OLD.status='submitted' THEN
  IF NEW.status NOT IN ('approved','rejected') OR NOT lf_is_reviewer(NEW.company_code) OR actor_id() IS NOT DISTINCT FROM OLD.prepared_by THEN RAISE EXCEPTION 'Validation independante obligatoire'; END IF;
  IF (to_jsonb(NEW)-ARRAY['status','reviewed_by','reviewed_at','review_note']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','reviewed_by','reviewed_at','review_note']) THEN RAISE EXCEPTION 'Dossier soumis fige'; END IF;
  IF nullif(btrim(NEW.review_note),'') IS NULL THEN RAISE EXCEPTION 'Motif de revue obligatoire'; END IF;
  NEW.reviewed_by:=actor_id(); NEW.reviewed_at:=clock_timestamp();
  IF NEW.status='rejected' THEN RETURN NEW; END IF;
 ELSE
  IF actor_id() IS DISTINCT FROM OLD.prepared_by OR NEW.status NOT IN ('draft','submitted') OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Transition invalide'; END IF;
 END IF;
 IF NEW.status IN ('submitted','approved') THEN
  IF NEW.assessment_date IS DISTINCT FROM OLD.assessment_date THEN RAISE EXCEPTION 'Fixer la date avant soumission'; END IF;
  IF NEW.opinion IS NULL OR nullif(btrim(NEW.summary),'') IS NULL OR nullif(btrim(NEW.limitations),'') IS NULL THEN RAISE EXCEPTION 'Avis, synthese et limites requis'; END IF;
  IF EXISTS(SELECT 1 FROM lf_answer WHERE dossier_id=NEW.dossier_id AND status IN ('todo','in_progress')) THEN RAISE EXCEPTION 'Checklist non terminee'; END IF;
  IF NEW.opinion='compliant' AND (NOT EXISTS(SELECT 1 FROM lf_answer WHERE dossier_id=NEW.dossier_id AND status='compliant') OR EXISTS(SELECT 1 FROM lf_answer WHERE dossier_id=NEW.dossier_id AND status IN ('noncompliant','insufficient')) OR EXISTS(SELECT 1 FROM lf_finding WHERE dossier_id=NEW.dossier_id AND status<>'resolved') OR EXISTS(SELECT 1 FROM v_lf_obligations WHERE dossier_id=NEW.dossier_id AND (applicability='unknown' OR filing_status IN ('unknown','overdue','late_filed') OR payment_status IN ('unknown','overdue','late_paid'))) OR EXISTS(SELECT 1 FROM v_lf_invoice_delays WHERE dossier_id=NEW.dossier_id AND payment_status IN ('unknown','overdue','late_paid')) OR EXISTS(SELECT 1 FROM v_lf_reconciliation WHERE dossier_id=NEW.dossier_id AND result<>'pass') OR EXISTS(SELECT 1 FROM lf_case WHERE dossier_id=NEW.dossier_id AND status<>'closed')) THEN RAISE EXCEPTION 'Avis conforme incompatible avec anomalies, incertitudes ou retards'; END IF;
  IF NEW.opinion NOT IN ('inconclusive','qualified') AND EXISTS(SELECT 1 FROM lf_answer a JOIN lf_question q USING(question_code) WHERE a.dossier_id=NEW.dossier_id AND q.priority=1 AND a.status='insufficient') THEN RAISE EXCEPTION 'Reserves ou avis non conclusif requis'; END IF;
  IF EXISTS(SELECT 1 FROM lf_finding f WHERE f.dossier_id=NEW.dossier_id AND f.status<>'resolved' AND f.severity IN ('high','critical') AND NOT EXISTS(SELECT 1 FROM lf_action a WHERE a.finding_id=f.finding_id AND a.status<>'cancelled')) THEN RAISE EXCEPTION 'Constat majeur sans action'; END IF;
  IF EXISTS(SELECT 1 FROM lf_obligation o JOIN lf_rule r USING(company_code,dossier_id,rule_id) WHERE o.dossier_id=NEW.dossier_id AND o.applicability='applicable' AND (o.period_end<r.effective_from OR (r.effective_to IS NOT NULL AND o.period_start>r.effective_to) OR (o.filing_required AND o.filing_due IS NULL) OR (o.payment_required AND o.payment_due IS NULL))) THEN RAISE EXCEPTION 'Regle hors periode ou echeance manquante'; END IF;
  IF EXISTS(SELECT 1 FROM lf_evidence e JOIN document doc USING(company_code,document_id) WHERE e.dossier_id=NEW.dossier_id AND (doc.scan_status<>'clean' OR doc.review<>'approved')) THEN RAISE EXCEPTION 'Justificatif non valide'; END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE FUNCTION lf_seed() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 INSERT INTO lf_answer(company_code,dossier_id,question_code) SELECT NEW.company_code,NEW.dossier_id,question_code FROM lf_question;
 RETURN NEW;
END $$;
CREATE FUNCTION lf_guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE c text; did bigint; p record;
BEGIN
 IF TG_OP='DELETE' THEN c:=OLD.company_code; did:=OLD.dossier_id; ELSE c:=NEW.company_code; did:=NEW.dossier_id; END IF;
 IF TG_OP='UPDATE' AND ROW(NEW.company_code,NEW.dossier_id) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id) THEN RAISE EXCEPTION 'Dossier enfant immuable'; END IF;
 IF TG_OP='UPDATE' AND TG_TABLE_NAME='lf_answer' THEN
  IF (to_jsonb(NEW)->>'question_code') IS DISTINCT FROM (to_jsonb(OLD)->>'question_code') THEN RAISE EXCEPTION 'Question immuable'; END IF;
 END IF;
 IF NOT can_write_company(c) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 SELECT status,prepared_by INTO p FROM lf_dossier WHERE company_code=c AND dossier_id=did FOR UPDATE;
 IF NOT FOUND OR p.status<>'draft' OR p.prepared_by IS DISTINCT FROM actor_id() THEN RAISE EXCEPTION 'Modification reservee au preparateur du brouillon'; END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END $$;
CREATE TRIGGER lf_dossier_guard BEFORE INSERT OR UPDATE OR DELETE ON lf_dossier FOR EACH ROW EXECUTE FUNCTION lf_guard_dossier();
CREATE TRIGGER lf_dossier_seed AFTER INSERT ON lf_dossier FOR EACH ROW EXECUTE FUNCTION lf_seed();
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['lf_dossier','lf_answer','lf_rule','lf_obligation','lf_payment','lf_reconciliation','lf_tax_bridge','lf_contract','lf_permit','lf_invoice','lf_invoice_payment','lf_case','lf_finding','lf_action','lf_evidence'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY lf_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY lf_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE POLICY lf_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  IF t NOT IN ('lf_dossier','lf_answer') THEN EXECUTE format('CREATE POLICY lf_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t); END IF;
  IF t<>'lf_dossier' THEN EXECUTE format('CREATE TRIGGER lf_child_guard BEFORE INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.lf_guard_child()',t); END IF;
  EXECUTE format('CREATE TRIGGER lf_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
  EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code,dossier_id)','ix_'||t||'_scope',t);
 END LOOP;
END $$;
INSERT INTO schema_version(version,description) VALUES('1.9-legal-tax','Analyse juridique fiscale et sociale : 18 axes, 144 controles, obligations et rapprochements');
COMMIT;
/*
REFERENCES DE RECHERCHE (verifier le texte consolide, l'article et la date avant usage)
- OMPIC : https://www.ompic.ma/fr/rcc/references-juridiques-rcc
- CGI 2026 : https://www.finances.gov.ma/Publication/dgi/2025/CGI-2026-FR.pdf
- DGI echeances : https://www.tax.gov.ma/wps/portal/DGI/Vos-impots-procedures/Vos-echeances-fiscales
- Delais de paiement : https://www.finances.gov.ma/fr/Pages/textes-juridiques.aspx
- SGG : https://www.sgg.gov.ma/ ; CNSS : https://www.cnss.ma/ ; CNDP : https://www.cndp.ma/
INTEGRATION
- Le socle doit etre installe. Conserver les anciens compliance_check comme historique;
  importer les constats utiles apres validation. Aucun doublon automatique.
- Le backend authentifie le sujet OIDC et etablit SET LOCAL atlas.user_id. Roles SQL
  non-owner, sans BYPASSRLS, GRANT minimaux; pas d'acces SQL depuis le navigateur.
- Le catalogue est en lecture seule pour les roles applicatifs. Figer les versions
  des references et documents, limiter donnees personnelles et acces aux pieces.
- Creer un dossier brouillon par societe et exercice : 144 reponses initialisees.
  Completer l'applicabilite, les references exactes, les dates et les preuves.
- Le moteur n'invente pas les dates: les saisir apres validation du texte, du regime,
  des exceptions et du fait generateur. Scinder les obligations dont les regles changent.
- Rapprochement : comptabilite + ajustement signe = declaration; saisir 0 uniquement
  si absence d'ajustement verifiee. Tax bridge : base simplifiee, ne calcule pas l'IS legal.
- Paiements: montant effectivement impute sur une obligation ou facture. Ne pas saisir
  deux fois un versement; gerer annulations, avoirs et remboursements en amont.
- Les penalites legales ne sont pas calculees. Enregistrer les montants documentes
  dans lf_case ou lf_finding sans les additionner si les expositions se recouvrent.
- Les dates d'alerte sont historiques a assessment_date; suivi courant via nouvelle
  version ou plan d'action central. Les relances et exports necessitent une API.
- Les documents associes aux autres registres doivent etre controles par le backend;
  le trigger de revue controle les preuves lf_evidence. Verifier l'exhaustivite du
  registre des obligations (absence de lignes ne prouve jamais la conformite).
- API : /companies/{code}/legal-tax/dossiers, /rules, /obligations, /payments,
  /reconciliations, /tax-bridge, /contracts, /permits, /invoices, /cases,
  /findings, /actions, /submit, /approve, /portfolio.
RECETTE : 18 axes/144 controles; seed; justification N/A; source obligatoire;
 isolation intersociete; validation independante; gel des dossiers; paiement partiel;
 retard historique; echec date manquante; TVA ecart NULL; IS base; action majeure;
 version de regle; justificatif invalide; role BI non-owner; audit et export.
EXEMPLES
 SELECT * FROM atlas.v_lf_dashboard WHERE company_code='S01' AND fiscal_year=2025;
 SELECT * FROM atlas.v_lf_obligations WHERE filing_status='overdue' OR payment_status='overdue';
 SELECT * FROM atlas.v_lf_reconciliation WHERE result<>'pass';
 SELECT * FROM atlas.v_lf_tax_bridge;
 SELECT * FROM atlas.v_lf_invoice_delays WHERE payment_status IN ('overdue','late_paid');
 SELECT * FROM atlas.v_lf_deadlines WHERE status IN ('pending','overdue','review_expired');
 SELECT * FROM atlas.v_lf_cases WHERE status<>'closed';
 SELECT * FROM atlas.v_lf_actions WHERE overdue;
 SELECT * FROM atlas.v_lf_portfolio WHERE fiscal_year=2025;
*/
