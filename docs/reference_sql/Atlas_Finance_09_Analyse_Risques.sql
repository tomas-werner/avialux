-- ATLAS FINANCE / MODULE 09 : ANALYSE DES RISQUES
-- PostgreSQL 15+. Migration unique apres le socle, 03, 07 et 08.
-- Les tables historiques risk_register, risk_policy, risk_appetite et stress_test
-- restent intactes. Ce module ajoute des dossiers versionnes et des evaluations
-- detaillees. Un lien optionnel permet de rapprocher un risque historique.
-- Montants MAD; ratios en fractions (0.15 = 15%); notes ordinales de 1 a 5.
-- Seuils internes a valider, non normes bancaires ni obligations legales.
-- Donnees manquantes = NULL, jamais zero par defaut dans les calculs financiers.
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE rm_axis (
 axis_code text PRIMARY KEY, label text NOT NULL, sort_order int UNIQUE NOT NULL,
 legacy_risk_code text NOT NULL REFERENCES risk_template(risk_code)
);
CREATE TABLE rm_question (
 question_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES rm_axis,
 sort_order int NOT NULL, label text NOT NULL, priority smallint NOT NULL CHECK(priority IN (1,2,3)),
 UNIQUE(axis_code,sort_order)
);
INSERT INTO rm_axis VALUES
('LIQ','Liquidité',1,'R01'),
('SOLV','Solvabilité',2,'R02'),
('CREDIT','Crédit et contrepartie',3,'R03'),
('CONC','Concentration',4,'R04'),
('RENT','Rentabilité',5,'R11'),
('FUND','Financement',6,'R13'),
('CCA','Comptes courants associés',7,'R08'),
('GROUP','Intragroupe',8,'R08'),
('RATE','Taux d’intérêt',9,'R13'),
('FX','Change',10,'R12'),
('OPS','Opérationnel',11,'R06'),
('SUP','Fournisseurs',12,'R05'),
('STR','Stratégique et commercial',13,'R11'),
('TAX','Fiscal',14,'R09'),
('LAW','Juridique et réglementaire',15,'R10'),
('HR','Social et ressources humaines',16,'R17'),
('GOV','Gouvernance',17,'R07'),
('FRAUD','Fraude et contrôle interne',18,'R14'),
('IT','Informatique et cybersécurité',19,'R15'),
('ENV','Environnement et continuité',20,'R06');
INSERT INTO rm_question VALUES
('LIQ01','LIQ',1,'Trésorerie disponible hors fonds bloqués',1),
('LIQ02','LIQ',2,'Échéances et gaps à 30, 60 et 90 jours',1),
('LIQ03','LIQ',3,'FRNG, BFR et déséquilibres structurels',1),
('LIQ04','LIQ',4,'Saisonnalité et budget mensuel de trésorerie',1),
('LIQ05','LIQ',5,'Retards d’encaissement et couverture des dettes courtes',2),
('LIQ06','LIQ',6,'Plancher de trésorerie et marge de sécurité',2),
('SOLV01','SOLV',1,'Capitaux propres et pertes cumulées',1),
('SOLV02','SOLV',2,'Autonomie financière et gearing avec et sans CCA',1),
('SOLV03','SOLV',3,'Dette nette / CAF et couverture des intérêts',1),
('SOLV04','SOLV',4,'Service de la dette et DSCR',1),
('SOLV05','SOLV',5,'Dépréciation et qualité des actifs',2),
('SOLV06','SOLV',6,'Garanties et engagements hors bilan',2),
('CREDIT01','CREDIT',1,'Balance âgée et créances échues',1),
('CREDIT02','CREDIT',2,'Solvabilité des contreparties et incidents',1),
('CREDIT03','CREDIT',3,'Créances douteuses et garanties',1),
('CREDIT04','CREDIT',4,'Politique de crédit et limites par client',1),
('CREDIT05','CREDIT',5,'Hypothèses PD, LGD, EAD et pertes attendues',2),
('CREDIT06','CREDIT',6,'Recouvrement et adéquation des provisions',2),
('CONC01','CONC',1,'Top 1 et Top 5 clients',1),
('CONC02','CONC',2,'Concentration fournisseurs et intrants',1),
('CONC03','CONC',3,'Concentration produits et services',1),
('CONC04','CONC',4,'Concentration géographique et par projet',1),
('CONC05','CONC',5,'Concentration par associé ou financeur',2),
('CONC06','CONC',6,'Indice HHI et dépendances communes',2),
('RENT01','RENT',1,'Sensibilité du CA aux prix et volumes',1),
('RENT02','RENT',2,'Dégradation de la marge commerciale et EBE',1),
('RENT03','RENT',3,'Hausse des coûts fixes et variables',1),
('RENT04','RENT',4,'Seuil de rentabilité et marge de sécurité',1),
('RENT05','RENT',5,'Rentabilité des investissements',2),
('RENT06','RENT',6,'Dépendance aux résultats non récurrents',2),
('FUND01','FUND',1,'CAF, autofinancement et besoin futur',1),
('FUND02','FUND',2,'Sources de financement alternatives et disponibilité',1),
('FUND03','FUND',3,'Échéanciers et concentration des maturités',1),
('FUND04','FUND',4,'Adéquation durée des emplois et ressources',1),
('FUND05','FUND',5,'Garanties, coût et conditions de financement',2),
('FUND06','FUND',6,'Risque de refinancement et covenants',2),
('CCA01','CCA',1,'CCA par associé et part du financement',1),
('CCA02','CCA',2,'Exigibilité et conventions de blocage',1),
('CCA03','CCA',3,'Historique des apports et remboursements',1),
('CCA04','CCA',4,'Concentration des apports',1),
('CCA05','CCA',5,'Capacité de soutien et engagements documentés',2),
('CCA06','CCA',6,'Stress de retrait simultané des CCA',2),
('GROUP01','GROUP',1,'Créances et dettes réciproques',1),
('GROUP02','GROUP',2,'Avances et flux interentreprises',1),
('GROUP03','GROUP',3,'Garanties croisées et engagements',1),
('GROUP04','GROUP',4,'Clients et fournisseurs communs',1),
('GROUP05','GROUP',5,'Ressources et personnel mutualisés',2),
('GROUP06','GROUP',6,'Transmission de difficultés et limites de soutien',2),
('RATE01','RATE',1,'Dette à taux fixe et variable',1),
('RATE02','RATE',2,'Dates de révision des taux',1),
('RATE03','RATE',3,'Sensibilité des charges d’intérêts',1),
('RATE04','RATE',4,'Impact sur DSCR et trésorerie',1),
('RATE05','RATE',5,'Conditions de refinancement',2),
('RATE06','RATE',6,'Possibilités de couverture et limites',2),
('FX01','FX',1,'Achats et dettes en devises',1),
('FX02','FX',2,'Exposition par devise et maturité',1),
('FX03','FX',3,'Exposition indirecte via fournisseurs locaux',1),
('FX04','FX',4,'Clauses d’indexation et répercussion des prix',1),
('FX05','FX',5,'Sensibilité de la marge au change',2),
('FX06','FX',6,'Couverture éventuelle et position nette',2),
('OPS01','OPS',1,'Processus critiques et erreurs humaines',1),
('OPS02','OPS',2,'Défaillances des équipements',1),
('OPS03','OPS',3,'Non-conformités qualité et facturation',1),
('OPS04','OPS',4,'Pertes de stocks et inventaires',1),
('OPS05','OPS',5,'Retards de réalisation et sous-traitance',2),
('OPS06','OPS',6,'Contrôles opérationnels et incidents',2),
('SUP01','SUP',1,'Concentration et fournisseurs critiques',1),
('SUP02','SUP',2,'Ruptures et délais d’approvisionnement',1),
('SUP03','SUP',3,'Sensibilité aux prix des intrants',1),
('SUP04','SUP',4,'Qualité et fiabilité des fournisseurs',1),
('SUP05','SUP',5,'Solvabilité des partenaires critiques',2),
('SUP06','SUP',6,'Alternatives et stocks de sécurité',2),
('STR01','STR',1,'Évolution du marché et de la demande',1),
('STR02','STR',2,'Rivalité et perte de parts de marché',1),
('STR03','STR',3,'Substitution et obsolescence de l’offre',1),
('STR04','STR',4,'Risques du modèle économique',1),
('STR05','STR',5,'Diversification et projets de croissance',2),
('STR06','STR',6,'Cohérence avec PESTEL, SWOT et Business Plan',2),
('TAX01','TAX',1,'Risque IS et résultat fiscal',1),
('TAX02','TAX',2,'TVA et justification des crédits',1),
('TAX03','TAX',3,'IR et retenues à la source',1),
('TAX04','TAX',4,'Transactions avec parties liées',1),
('TAX05','TAX',5,'Notifications, pénalités et redressements',2),
('TAX06','TAX',6,'Contentieux, provisions et échéances',2),
('LAW01','LAW',1,'Statuts et pouvoirs du gérant',1),
('LAW02','LAW',2,'Contrats et clauses critiques',1),
('LAW03','LAW',3,'Autorisations et réglementation sectorielle',1),
('LAW04','LAW',4,'Litiges, garanties et engagements',1),
('LAW05','LAW',5,'Protection des données personnelles',2),
('LAW06','LAW',6,'Veille juridique et preuve de conformité',2),
('HR01','HR',1,'Dépendance aux compétences clés',1),
('HR02','HR',2,'Turnover et recrutement',1),
('HR03','HR',3,'Litiges sociaux et conditions de travail',1),
('HR04','HR',4,'Déclarations et dettes sociales',1),
('HR05','HR',5,'Accidents et sécurité au travail',2),
('HR06','HR',6,'Formation et continuité des compétences',2),
('GOV01','GOV',1,'Dépendance au dirigeant',1),
('GOV02','GOV',2,'Conflits entre associés',1),
('GOV03','GOV',3,'Séparation des responsabilités et délégations',1),
('GOV04','GOV',4,'Conflits d’intérêts et parties liées',1),
('GOV05','GOV',5,'Qualité des décisions et transparence',2),
('GOV06','GOV',6,'Succession et continuité managériale',2),
('FRAUD01','FRAUD',1,'Détournements et paiements non autorisés',1),
('FRAUD02','FRAUD',2,'Factures fictives ou doublons',1),
('FRAUD03','FRAUD',3,'Manipulation comptable et anomalies bancaires',1),
('FRAUD04','FRAUD',4,'Séparation des tâches et habilitations',1),
('FRAUD05','FRAUD',5,'Contrôles antifraude et remontée des alertes',2),
('FRAUD06','FRAUD',6,'Incidents, investigations et remédiation',2),
('IT01','IT',1,'Habilitations et accès aux données',1),
('IT02','IT',2,'Confidentialité et intégrité des données',1),
('IT03','IT',3,'Sauvegardes et tests de restauration',1),
('IT04','IT',4,'Traçabilité et journalisation',1),
('IT05','IT',5,'Disponibilité des logiciels critiques',2),
('IT06','IT',6,'Incidents cyber et plan de réponse',2),
('ENV01','ENV',1,'Stress hydrique et coût énergétique',1),
('ENV02','ENV',2,'Aléas climatiques, incendie et interruption',1),
('ENV03','ENV',3,'Couverture d’assurance et exclusions',1),
('ENV04','ENV',4,'Risques fonciers et chantier si applicables',1),
('ENV05','ENV',5,'Plan de continuité et reprise d’activité',2),
('ENV06','ENV',6,'Tests de résilience et mesures de prévention',2);

-- Dossier : reference a une version approuvee du diagnostic, meme societe/exercice.
CREATE TABLE rm_dossier (
 dossier_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year int NOT NULL, version_no int NOT NULL CHECK(version_no>0),
 df_dossier_id bigint NOT NULL, status review_status NOT NULL DEFAULT 'draft',
 prepared_by bigint NOT NULL REFERENCES app_user, reviewed_by bigint REFERENCES app_user,
 reviewed_at timestamptz, review_note text, created_at timestamptz NOT NULL DEFAULT now(),
 assessment_date date NOT NULL DEFAULT CURRENT_DATE,
 low_max smallint NOT NULL DEFAULT 4, moderate_max smallint NOT NULL DEFAULT 9, high_max smallint NOT NULL DEFAULT 16,
 scoring_basis text NOT NULL, summary text, limitations text,
 opinion text CHECK(opinion IN ('controlled','watch','material','critical','inconclusive')),
 UNIQUE(company_code,dossier_id), UNIQUE(company_code,fiscal_year,version_no),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 FOREIGN KEY(company_code,df_dossier_id) REFERENCES df_dossier(company_code,dossier_id),
 CHECK(1<=low_max AND low_max<moderate_max AND moderate_max<high_max AND high_max<25),
 CHECK(reviewed_by IS NULL OR reviewed_by<>prepared_by)
);
CREATE UNIQUE INDEX rm_one_approved ON rm_dossier(company_code,fiscal_year) WHERE status='approved';
CREATE TABLE rm_answer (
 company_code text NOT NULL, dossier_id bigint NOT NULL, question_code text NOT NULL REFERENCES rm_question,
 status text NOT NULL DEFAULT 'todo' CHECK(status IN ('todo','in_progress','answered','na','insufficient')),
 conclusion text, evidence_note text,
 PRIMARY KEY(dossier_id,question_code), FOREIGN KEY(company_code,dossier_id) REFERENCES rm_dossier(company_code,dossier_id),
 CHECK(status NOT IN ('answered','na','insufficient') OR nullif(btrim(conclusion),'') IS NOT NULL),
 CHECK(status<>'answered' OR nullif(btrim(evidence_note),'') IS NOT NULL)
);
CREATE UNIQUE INDEX rm_legacy_risk_scope ON risk_register(company_code,fiscal_year,risk_id);
CREATE TABLE rm_risk (
 risk_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, dossier_id bigint NOT NULL, axis_code text NOT NULL REFERENCES rm_axis,
 legacy_risk_id bigint, legacy_fiscal_year int,
 title text NOT NULL, event_description text NOT NULL, cause text NOT NULL, consequence text NOT NULL,
 horizon text NOT NULL CHECK(horizon IN ('short','medium','long')),
 inherent_probability smallint CHECK(inherent_probability BETWEEN 1 AND 5),
 inherent_impact smallint CHECK(inherent_impact BETWEEN 1 AND 5),
 inherent_score int GENERATED ALWAYS AS (inherent_probability*inherent_impact) STORED,
 residual_probability smallint CHECK(residual_probability BETWEEN 1 AND 5),
 residual_impact smallint CHECK(residual_impact BETWEEN 1 AND 5),
 residual_score int GENERATED ALWAYS AS (residual_probability*residual_impact) STORED,
 potential_loss_mad numeric(20,2) CHECK(potential_loss_mad>=0), loss_basis text,
 rating_basis text, owner_id bigint REFERENCES app_user, review_due date,
 response text CHECK(response IN ('avoid','reduce','transfer','accept')),
 status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','monitoring','closed')),
 closure_note text,
 UNIQUE(company_code,dossier_id,risk_id), FOREIGN KEY(company_code,dossier_id) REFERENCES rm_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,legacy_fiscal_year,legacy_risk_id) REFERENCES risk_register(company_code,fiscal_year,risk_id),
 CHECK((legacy_risk_id IS NULL)=(legacy_fiscal_year IS NULL)),
 CHECK((inherent_probability IS NULL)=(inherent_impact IS NULL)),
 CHECK((residual_probability IS NULL)=(residual_impact IS NULL)),
 CHECK(residual_probability IS NULL OR inherent_probability IS NOT NULL),
 CHECK(inherent_probability IS NULL OR nullif(btrim(rating_basis),'') IS NOT NULL),
 CHECK(potential_loss_mad IS NULL OR nullif(btrim(loss_basis),'') IS NOT NULL),
 CHECK(status<>'closed' OR nullif(btrim(closure_note),'') IS NOT NULL)
);
CREATE TABLE rm_control (
 control_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, dossier_id bigint NOT NULL,
 risk_id bigint NOT NULL, title text NOT NULL, control_type text NOT NULL CHECK(control_type IN ('preventive','detective','corrective')),
 owner_id bigint REFERENCES app_user, frequency text, design_rating smallint CHECK(design_rating BETWEEN 1 AND 5),
 operating_rating smallint CHECK(operating_rating BETWEEN 1 AND 5), tested_on date, test_note text,
 FOREIGN KEY(company_code,dossier_id,risk_id) REFERENCES rm_risk(company_code,dossier_id,risk_id),
 CHECK(operating_rating IS NULL OR (tested_on IS NOT NULL AND nullif(btrim(test_note),'') IS NOT NULL))
);
CREATE TABLE rm_evidence (
 company_code text NOT NULL, dossier_id bigint NOT NULL, risk_id bigint NOT NULL, document_id bigint NOT NULL,
 locator text NOT NULL, PRIMARY KEY(risk_id,document_id,locator),
 FOREIGN KEY(company_code,dossier_id,risk_id) REFERENCES rm_risk(company_code,dossier_id,risk_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE rm_action (
 action_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, dossier_id bigint NOT NULL,
 risk_id bigint NOT NULL, title text NOT NULL, treatment text NOT NULL, owner_id bigint NOT NULL REFERENCES app_user,
 due_date date NOT NULL, cost_mad numeric(20,2) CHECK(cost_mad>=0),
 target_probability smallint CHECK(target_probability BETWEEN 1 AND 5), target_impact smallint CHECK(target_impact BETWEEN 1 AND 5),
 status text NOT NULL DEFAULT 'planned' CHECK(status IN ('planned','in_progress','done','cancelled')),
 completion_note text, completed_on date,
 FOREIGN KEY(company_code,dossier_id,risk_id) REFERENCES rm_risk(company_code,dossier_id,risk_id),
 CHECK((target_probability IS NULL)=(target_impact IS NULL)),
 CHECK(status<>'done' OR (completed_on IS NOT NULL AND nullif(btrim(completion_note),'') IS NOT NULL))
);
-- KRI : valeurs observees figees a la validation, seuils propres au dossier.
-- metric_code permet de reprendre un KPI du module 07; un KRI manuel est possible.
CREATE TABLE rm_kri (
 kri_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, dossier_id bigint NOT NULL,
 risk_id bigint NOT NULL, metric_code text REFERENCES fa_metric_catalog(metric_code), label text NOT NULL, unit text NOT NULL,
 direction text NOT NULL CHECK(direction IN ('higher_bad','lower_bad')),
 warning_value numeric NOT NULL, critical_value numeric NOT NULL, appetite_limit numeric,
 observed_value numeric, observed_on date, source_note text,
 owner_id bigint REFERENCES app_user, frequency text NOT NULL, threshold_basis text NOT NULL,
 FOREIGN KEY(company_code,dossier_id,risk_id) REFERENCES rm_risk(company_code,dossier_id,risk_id),
 CHECK((direction='higher_bad' AND warning_value<critical_value) OR (direction='lower_bad' AND warning_value>critical_value)),
 CHECK(observed_value IS NULL OR (observed_on IS NOT NULL AND nullif(btrim(source_note),'') IS NOT NULL))
);
CREATE TABLE rm_appetite (
 company_code text NOT NULL, dossier_id bigint NOT NULL, criterion_code text NOT NULL REFERENCES appetite_template(criterion_code),
 numeric_limit numeric, qualitative_limit text, unit text NOT NULL, approved_by bigint REFERENCES app_user,
 decision_date date, evidence_note text, PRIMARY KEY(dossier_id,criterion_code),
 FOREIGN KEY(company_code,dossier_id) REFERENCES rm_dossier(company_code,dossier_id),
 CHECK(numeric_limit IS NOT NULL OR nullif(btrim(qualitative_limit),'') IS NOT NULL),
 CHECK(approved_by IS NULL OR (decision_date IS NOT NULL AND nullif(btrim(evidence_note),'') IS NOT NULL))
);
CREATE TABLE rm_incident (
 incident_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL,dossier_id bigint NOT NULL,
 risk_id bigint NOT NULL, occurred_on date NOT NULL, reported_on date NOT NULL, description text NOT NULL,
 gross_loss_mad numeric(20,2) CHECK(gross_loss_mad>=0), recovery_mad numeric(20,2) CHECK(recovery_mad>=0),
 net_loss_mad numeric GENERATED ALWAYS AS (gross_loss_mad-recovery_mad) STORED,
 root_cause text, corrective_action text, closed_on date,
 FOREIGN KEY(company_code,dossier_id,risk_id) REFERENCES rm_risk(company_code,dossier_id,risk_id),
 CHECK(reported_on>=occurred_on), CHECK(closed_on IS NULL OR closed_on>=occurred_on),
 CHECK(recovery_mad IS NULL OR gross_loss_mad IS NULL OR recovery_mad<=gross_loss_mad)
);
-- Estimation indicative de perte attendue, sans norme de provisionnement implicite.
CREATE TABLE rm_exposure (
 exposure_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL,dossier_id bigint NOT NULL,
 risk_id bigint NOT NULL, counterparty text NOT NULL, exposure_date date NOT NULL, horizon_months int NOT NULL CHECK(horizon_months>0),
 ead_mad numeric(20,2) NOT NULL CHECK(ead_mad>=0), pd numeric CHECK(pd BETWEEN 0 AND 1), lgd numeric CHECK(lgd BETWEEN 0 AND 1),
 expected_loss_mad numeric GENERATED ALWAYS AS (ead_mad*pd*lgd) STORED, methodology text NOT NULL,
 FOREIGN KEY(company_code,dossier_id,risk_id) REFERENCES rm_risk(company_code,dossier_id,risk_id)
);
-- Concentration : saisir le perimetre complet (pas seulement les plus gros).
CREATE TABLE rm_concentration (
 company_code text NOT NULL,dossier_id bigint NOT NULL, dimension text NOT NULL CHECK(dimension IN ('client','supplier','product','region','shareholder','project')),
 member_code text NOT NULL, amount_mad numeric(20,2) NOT NULL CHECK(amount_mad>=0), source_note text NOT NULL,
 PRIMARY KEY(dossier_id,dimension,member_code), FOREIGN KEY(company_code,dossier_id) REFERENCES rm_dossier(company_code,dossier_id)
);
-- Stress test de liquidite mensuel (12 mois ou horizon partiel explicite).
-- Les montants de flux sont des hypothèses de cash et non des produits comptables.
-- Aucun double comptage : les chocs additionnels sont INCREMENTAUX vs budget central.
CREATE TABLE rm_stress (
 stress_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL,dossier_id bigint NOT NULL,
 title text NOT NULL, test_type text NOT NULL CHECK(test_type IN ('sensitivity','combined','reverse')),
 start_month date NOT NULL CHECK(EXTRACT(day FROM start_month)=1), months int NOT NULL CHECK(months BETWEEN 1 AND 36),
 opening_cash_mad numeric(20,2) NOT NULL, cash_floor_mad numeric(20,2) NOT NULL CHECK(cash_floor_mad>=0),
 sales_cash_shock numeric NOT NULL CHECK(sales_cash_shock BETWEEN 0 AND 1),
 methodology text NOT NULL, base_source text NOT NULL, conclusion text,
 UNIQUE(company_code,dossier_id,stress_id), FOREIGN KEY(company_code,dossier_id) REFERENCES rm_dossier(company_code,dossier_id)
);
CREATE TABLE rm_stress_month (
 company_code text NOT NULL,dossier_id bigint NOT NULL,stress_id bigint NOT NULL, month_no int NOT NULL CHECK(month_no BETWEEN 1 AND 36),
 base_net_cash_mad numeric(20,2) NOT NULL,
 exposed_receipts_mad numeric(20,2) NOT NULL CHECK(exposed_receipts_mad>=0),
 avoided_cost_at_full_shock_mad numeric(20,2) NOT NULL CHECK(avoided_cost_at_full_shock_mad>=0),
 extra_input_cost_mad numeric(20,2) NOT NULL CHECK(extra_input_cost_mad>=0),
 delayed_receipts_mad numeric(20,2) NOT NULL CHECK(delayed_receipts_mad>=0),
 recovered_receipts_mad numeric(20,2) NOT NULL CHECK(recovered_receipts_mad>=0),
 extra_cca_withdrawal_mad numeric(20,2) NOT NULL CHECK(extra_cca_withdrawal_mad>=0),
 extra_interest_mad numeric(20,2) NOT NULL CHECK(extra_interest_mad>=0),
 extra_capex_mad numeric(20,2) NOT NULL CHECK(extra_capex_mad>=0),
 other_net_shock_mad numeric(20,2) NOT NULL, assumption_note text NOT NULL,
 PRIMARY KEY(stress_id,month_no), FOREIGN KEY(company_code,dossier_id,stress_id) REFERENCES rm_stress(company_code,dossier_id,stress_id),
 CHECK(avoided_cost_at_full_shock_mad<=exposed_receipts_mad)
);
-- Les vues ne contournent pas les RLS sous PostgreSQL 15+.
CREATE VIEW v_rm_risk WITH (security_invoker=true) AS
SELECT r.*,d.fiscal_year,a.label AS axis_label,
 CASE WHEN r.inherent_score IS NULL THEN 'unrated' WHEN r.inherent_score<=d.low_max THEN 'low' WHEN r.inherent_score<=d.moderate_max THEN 'moderate' WHEN r.inherent_score<=d.high_max THEN 'high' ELSE 'critical' END AS inherent_level,
 CASE WHEN r.residual_score IS NULL THEN 'unrated' WHEN r.residual_score<=d.low_max THEN 'low' WHEN r.residual_score<=d.moderate_max THEN 'moderate' WHEN r.residual_score<=d.high_max THEN 'high' ELSE 'critical' END AS residual_level,
 r.inherent_score-r.residual_score AS score_reduction
FROM rm_risk r JOIN rm_dossier d USING(company_code,dossier_id) JOIN rm_axis a USING(axis_code);
CREATE VIEW v_rm_kri WITH (security_invoker=true) AS
SELECT k.*,d.fiscal_year,
 CASE WHEN k.observed_value IS NULL THEN 'not_available'
 WHEN k.direction='higher_bad' AND k.observed_value>=k.critical_value OR k.direction='lower_bad' AND k.observed_value<=k.critical_value THEN 'critical'
 WHEN k.direction='higher_bad' AND k.observed_value>=k.warning_value OR k.direction='lower_bad' AND k.observed_value<=k.warning_value THEN 'warning' ELSE 'normal' END AS signal,
 CASE WHEN k.observed_value IS NULL OR k.appetite_limit IS NULL THEN NULL
 WHEN k.direction='higher_bad' THEN k.observed_value>k.appetite_limit ELSE k.observed_value<k.appetite_limit END AS appetite_breach,
 m.value AS live_source_value, m.unit AS live_source_unit
FROM rm_kri k JOIN rm_dossier d USING(company_code,dossier_id)
LEFT JOIN v_df_metrics m ON m.company_code=k.company_code AND m.dossier_id=d.df_dossier_id AND m.metric_code=k.metric_code;
CREATE VIEW v_rm_progress WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.dossier_id,a.axis_code,a.label,
 count(q.question_code) AS expected,
 count(*) FILTER(WHERE x.status IN ('answered','na','insufficient')) AS reviewed,
 count(*) FILTER(WHERE q.priority=1 AND coalesce(x.status,'todo') IN ('todo','in_progress')) AS p1_pending,
 count(*) FILTER(WHERE q.priority=1 AND x.status='insufficient') AS p1_insufficient
FROM rm_dossier d CROSS JOIN rm_axis a JOIN rm_question q ON q.axis_code=a.axis_code
LEFT JOIN rm_answer x ON x.dossier_id=d.dossier_id AND x.company_code=d.company_code AND x.question_code=q.question_code
GROUP BY d.company_code,d.fiscal_year,d.dossier_id,a.axis_code,a.label;
CREATE VIEW v_rm_concentration WITH (security_invoker=true) AS
WITH t AS (SELECT c.*,sum(amount_mad) OVER(PARTITION BY dossier_id,dimension) AS total,
 row_number() OVER(PARTITION BY dossier_id,dimension ORDER BY amount_mad DESC,member_code) AS rn FROM rm_concentration c)
SELECT company_code,dossier_id,dimension,count(*) AS members,max(total) AS total_mad,
 max(amount_mad/nullif(total,0)) FILTER(WHERE rn=1) AS top1_fraction,
 sum(amount_mad/nullif(total,0)) FILTER(WHERE rn<=5) AS top5_fraction,
 sum(power(amount_mad/nullif(total,0),2)) AS hhi_fraction
FROM t GROUP BY company_code,dossier_id,dimension;
CREATE VIEW v_rm_stress_cash WITH (security_invoker=true) AS
WITH x AS (SELECT s.company_code,s.dossier_id,s.stress_id,s.title,s.test_type,s.months,s.opening_cash_mad,s.cash_floor_mad,s.sales_cash_shock,m.month_no,
 (s.start_month+make_interval(months=>m.month_no-1))::date AS month_start,
 m.base_net_cash_mad,
 m.exposed_receipts_mad-m.avoided_cost_at_full_shock_mad AS loss_at_full_shock,
 -m.extra_input_cost_mad-m.delayed_receipts_mad+m.recovered_receipts_mad-m.extra_cca_withdrawal_mad-m.extra_interest_mad-m.extra_capex_mad+m.other_net_shock_mad AS other_shocks
 FROM rm_stress s JOIN rm_stress_month m USING(company_code,dossier_id,stress_id)),
 y AS (SELECT x.*,opening_cash_mad+sum(base_net_cash_mad) OVER w AS base_cash,
 opening_cash_mad+sum(base_net_cash_mad+other_shocks) OVER w AS cash_before_sales_shock,
 sum(loss_at_full_shock) OVER w AS cum_loss_at_full_shock,
 row_number() OVER(PARTITION BY stress_id ORDER BY month_no) AS rn
 FROM x WINDOW w AS (PARTITION BY stress_id ORDER BY month_no ROWS UNBOUNDED PRECEDING)),
 z AS (SELECT y.*,cash_before_sales_shock-sales_cash_shock*cum_loss_at_full_shock AS stressed_cash,
 min(CASE WHEN rn=month_no THEN 1 ELSE 0 END) OVER(PARTITION BY stress_id ORDER BY month_no ROWS UNBOUNDED PRECEDING) AS contiguous
 FROM y)
SELECT z.*,stressed_cash-cash_floor_mad AS cash_headroom,greatest(0,cash_floor_mad-stressed_cash) AS funding_gap,
 CASE WHEN cash_before_sales_shock<=cash_floor_mad THEN 0::numeric
 WHEN cum_loss_at_full_shock>0 AND cash_before_sales_shock-cash_floor_mad<=cum_loss_at_full_shock
 THEN (cash_before_sales_shock-cash_floor_mad)/cum_loss_at_full_shock END AS reverse_shock_to_floor
FROM z WHERE contiguous=1 AND month_no<=months;
CREATE VIEW v_rm_stress_summary WITH (security_invoker=true) AS
SELECT s.company_code,s.dossier_id,s.stress_id,s.title,s.test_type,s.months,
 count(c.month_no)=s.months AND (SELECT count(*) FROM rm_stress_month m WHERE m.stress_id=s.stress_id)=s.months AS complete,
 CASE WHEN count(c.month_no)=s.months THEN least(s.opening_cash_mad,min(c.stressed_cash)) END AS minimum_cash,
 CASE WHEN count(c.month_no)=s.months THEN greatest(0,s.cash_floor_mad-s.opening_cash_mad,max(c.funding_gap)) END AS maximum_funding_gap,
 CASE WHEN count(c.month_no)=s.months THEN CASE WHEN s.opening_cash_mad<s.cash_floor_mad THEN s.start_month ELSE min(c.month_start) FILTER(WHERE c.cash_headroom<0) END END AS first_breach_month,
 CASE WHEN count(c.month_no)=s.months THEN CASE WHEN s.opening_cash_mad<=s.cash_floor_mad THEN 0::numeric ELSE min(c.reverse_shock_to_floor) END END AS reverse_sales_shock_fraction
FROM rm_stress s LEFT JOIN v_rm_stress_cash c USING(company_code,dossier_id,stress_id)
GROUP BY s.stress_id,s.company_code,s.dossier_id,s.title,s.test_type,s.months,s.opening_cash_mad,s.cash_floor_mad,s.start_month;
CREATE VIEW v_rm_heatmap WITH (security_invoker=true) AS
SELECT company_code,dossier_id,stage,probability,impact,count(*) AS risk_count
FROM rm_risk CROSS JOIN LATERAL (VALUES ('inherent',inherent_probability,inherent_impact),('residual',residual_probability,residual_impact)) v(stage,probability,impact)
WHERE status<>'closed' AND probability IS NOT NULL AND impact IS NOT NULL GROUP BY company_code,dossier_id,stage,probability,impact;
CREATE VIEW v_rm_action_due WITH (security_invoker=true) AS
SELECT a.*,d.fiscal_year,a.due_date<CURRENT_DATE AND a.status IN ('planned','in_progress') AS overdue
FROM rm_action a JOIN rm_dossier d USING(company_code,dossier_id);
CREATE VIEW v_rm_dashboard WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.dossier_id,d.status,d.opinion,d.assessment_date,
 (SELECT sum(expected) FROM v_rm_progress p WHERE p.dossier_id=d.dossier_id) AS expected_points,
 (SELECT sum(reviewed) FROM v_rm_progress p WHERE p.dossier_id=d.dossier_id) AS reviewed_points,
 (SELECT sum(p1_pending) FROM v_rm_progress p WHERE p.dossier_id=d.dossier_id) AS p1_pending,
 (SELECT count(*) FROM v_rm_risk r WHERE r.dossier_id=d.dossier_id AND r.status<>'closed') AS open_risks,
 (SELECT count(*) FROM v_rm_risk r WHERE r.dossier_id=d.dossier_id AND r.status<>'closed' AND r.residual_level='critical') AS critical_risks,
 (SELECT count(*) FROM v_rm_risk r WHERE r.dossier_id=d.dossier_id AND r.status<>'closed' AND r.residual_level='unrated') AS unrated_risks,
 (SELECT count(*) FROM v_rm_kri k WHERE k.dossier_id=d.dossier_id AND k.signal IN ('warning','critical')) AS kri_alerts,
 (SELECT count(*) FROM v_rm_kri k WHERE k.dossier_id=d.dossier_id AND k.appetite_breach) AS appetite_breaches,
 (SELECT count(*) FROM v_rm_action_due a WHERE a.dossier_id=d.dossier_id AND a.overdue) AS overdue_actions,
 (SELECT max(maximum_funding_gap) FROM v_rm_stress_summary s WHERE s.dossier_id=d.dossier_id AND s.complete) AS worst_test_gap_mad
FROM rm_dossier d;
CREATE VIEW v_rm_portfolio WITH (security_invoker=true) AS
SELECT d.*,c.legal_name,c.sector FROM v_rm_dashboard d JOIN company c USING(company_code) WHERE d.status='approved';
-- Gouvernance: meme modele de confiance backend que les modules precedents.
CREATE FUNCTION rm_guard_dossier() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE src record;
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Dossier non supprimable'; END IF;
 IF NOT can_write_company(NEW.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 IF TG_OP='INSERT' THEN
  IF NEW.status<>'draft' OR NEW.prepared_by IS DISTINCT FROM actor_id() OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Creation en brouillon par preparateur'; END IF;
 ELSE
  IF ROW(NEW.company_code,NEW.dossier_id,NEW.fiscal_year,NEW.version_no,NEW.df_dossier_id,NEW.prepared_by,NEW.created_at) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id,OLD.fiscal_year,OLD.version_no,OLD.df_dossier_id,OLD.prepared_by,OLD.created_at) THEN RAISE EXCEPTION 'Identite et source immuables'; END IF;
  IF OLD.status='approved' AND NEW.status='superseded' AND fa_is_reviewer(OLD.company_code) AND (to_jsonb(NEW)-'status')=(to_jsonb(OLD)-'status') THEN RETURN NEW; END IF;
  IF OLD.status IN ('approved','superseded','rejected') THEN RAISE EXCEPTION 'Dossier final immuable'; END IF;
  IF OLD.status='submitted' THEN
   IF NEW.status NOT IN ('approved','rejected') OR NOT fa_is_reviewer(NEW.company_code) OR actor_id() IS NOT DISTINCT FROM OLD.prepared_by THEN RAISE EXCEPTION 'Validation independante obligatoire'; END IF;
   IF (to_jsonb(NEW)-ARRAY['status','reviewed_by','reviewed_at','review_note']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','reviewed_by','reviewed_at','review_note']) THEN RAISE EXCEPTION 'Dossier soumis fige'; END IF;
   IF nullif(btrim(NEW.review_note),'') IS NULL THEN RAISE EXCEPTION 'Motif de revue requis'; END IF;
   NEW.reviewed_by:=actor_id(); NEW.reviewed_at:=clock_timestamp();
   IF NEW.status='rejected' THEN RETURN NEW; END IF;
  ELSE
   IF actor_id() IS DISTINCT FROM OLD.prepared_by OR NEW.status NOT IN ('draft','submitted') OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Transition invalide'; END IF;
  END IF;
 END IF;
 SELECT d.status,d.fiscal_year INTO src FROM df_dossier d WHERE d.company_code=NEW.company_code AND d.dossier_id=NEW.df_dossier_id FOR SHARE;
 IF NOT FOUND OR src.status<>'approved' OR src.fiscal_year<>NEW.fiscal_year THEN RAISE EXCEPTION 'Diagnostic approuve du meme exercice requis'; END IF;
 IF NEW.status IN ('submitted','approved') THEN
  IF NEW.opinion IS NULL OR nullif(btrim(NEW.summary),'') IS NULL OR nullif(btrim(NEW.limitations),'') IS NULL THEN RAISE EXCEPTION 'Avis, synthese et limites requis'; END IF;
  IF EXISTS(SELECT 1 FROM v_rm_progress WHERE dossier_id=NEW.dossier_id AND p1_pending>0) THEN RAISE EXCEPTION 'Points P1 non examines'; END IF;
  IF NEW.opinion<>'inconclusive' AND (EXISTS(SELECT 1 FROM v_rm_progress WHERE dossier_id=NEW.dossier_id AND p1_insufficient>0) OR EXISTS(SELECT 1 FROM rm_risk WHERE dossier_id=NEW.dossier_id AND status<>'closed' AND residual_score IS NULL)) THEN RAISE EXCEPTION 'Avis non conclusif requis si risques non evalues ou P1 insuffisants'; END IF;
  IF EXISTS(SELECT 1 FROM rm_risk r WHERE r.dossier_id=NEW.dossier_id AND r.status<>'closed' AND r.residual_score>NEW.moderate_max AND (r.owner_id IS NULL OR r.response IS NULL OR r.review_due IS NULL OR NOT EXISTS(SELECT 1 FROM rm_action a WHERE a.risk_id=r.risk_id AND a.status<>'cancelled'))) THEN RAISE EXCEPTION 'Risque eleve ou critique sans traitement documente'; END IF;
  IF NEW.opinion='controlled' AND (EXISTS(SELECT 1 FROM rm_risk WHERE dossier_id=NEW.dossier_id AND status<>'closed' AND residual_score>NEW.moderate_max) OR EXISTS(SELECT 1 FROM v_rm_kri WHERE dossier_id=NEW.dossier_id AND (signal='critical' OR appetite_breach))) THEN RAISE EXCEPTION 'Avis controle incompatible avec alertes majeures'; END IF;
  IF EXISTS(SELECT 1 FROM rm_risk r WHERE r.dossier_id=NEW.dossier_id AND r.legacy_fiscal_year IS NOT NULL AND r.legacy_fiscal_year<>NEW.fiscal_year) THEN RAISE EXCEPTION 'Lien historique hors exercice'; END IF;
  IF EXISTS(SELECT 1 FROM rm_evidence e JOIN document doc USING(company_code,document_id) WHERE e.dossier_id=NEW.dossier_id AND (doc.scan_status<>'clean' OR doc.review<>'approved')) THEN RAISE EXCEPTION 'Justificatif non valide'; END IF;
  IF EXISTS(SELECT 1 FROM v_rm_stress_summary WHERE dossier_id=NEW.dossier_id AND NOT complete) THEN RAISE EXCEPTION 'Stress test incomplet'; END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE FUNCTION rm_seed() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 INSERT INTO rm_answer(company_code,dossier_id,question_code) SELECT NEW.company_code,NEW.dossier_id,question_code FROM rm_question;
 RETURN NEW;
END $$;
CREATE FUNCTION rm_guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE c text; did bigint; p record;
BEGIN
 IF TG_OP='DELETE' THEN c:=OLD.company_code; did:=OLD.dossier_id; ELSE c:=NEW.company_code; did:=NEW.dossier_id; END IF;
 IF TG_OP='UPDATE' AND ROW(NEW.company_code,NEW.dossier_id) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id) THEN RAISE EXCEPTION 'Dossier enfant immuable'; END IF;
 IF NOT can_write_company(c) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 SELECT status,prepared_by INTO p FROM rm_dossier WHERE company_code=c AND dossier_id=did FOR UPDATE;
 IF NOT FOUND OR p.status<>'draft' OR p.prepared_by IS DISTINCT FROM actor_id() THEN RAISE EXCEPTION 'Modification reservee au preparateur du brouillon'; END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END $$;
-- Figer une mesure source issue du diagnostic; ne pas afficher le KPI live comme une mesure archivee.
CREATE FUNCTION rm_capture_kri(p_kri_id bigint) RETURNS void LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE v record;
BEGIN
 SELECT k.kri_id,k.company_code,k.unit,k.metric_code,k.live_source_value,k.live_source_unit INTO v FROM v_rm_kri k WHERE k.kri_id=p_kri_id;
 IF NOT FOUND OR v.metric_code IS NULL OR v.live_source_value IS NULL OR v.unit IS DISTINCT FROM v.live_source_unit THEN RAISE EXCEPTION 'KPI source indisponible ou unite incompatible'; END IF;
 UPDATE rm_kri SET observed_value=v.live_source_value,observed_on=CURRENT_DATE,source_note='Capture module 08 / KPI '||v.metric_code WHERE kri_id=p_kri_id AND company_code=v.company_code;
END $$;
CREATE TRIGGER rm_dossier_guard BEFORE INSERT OR UPDATE OR DELETE ON rm_dossier FOR EACH ROW EXECUTE FUNCTION rm_guard_dossier();
CREATE TRIGGER rm_dossier_seed AFTER INSERT ON rm_dossier FOR EACH ROW EXECUTE FUNCTION rm_seed();
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['rm_dossier','rm_answer','rm_risk','rm_control','rm_evidence','rm_action','rm_kri','rm_appetite','rm_incident','rm_exposure','rm_concentration','rm_stress','rm_stress_month'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY rm_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY rm_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE POLICY rm_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  IF t NOT IN ('rm_dossier','rm_answer') THEN EXECUTE format('CREATE POLICY rm_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t); END IF;
  IF t<>'rm_dossier' THEN EXECUTE format('CREATE TRIGGER rm_child_guard BEFORE INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.rm_guard_child()',t); END IF;
  EXECUTE format('CREATE TRIGGER rm_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
  EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code,dossier_id)','ix_'||t||'_scope',t);
 END LOOP;
END $$;
INSERT INTO schema_version(version,description) VALUES('1.8-risk-management','Analyse des risques : 20 axes, 120 points, KRI, stress tests et traitement');
COMMIT;
/*
 INTEGRATION / RECETTE
 - Preparer les habilitations GRANT du role API et du role BI non-owner; ne jamais
   donner SQL arbitraire au navigateur. SET LOCAL atlas.user_id apres OIDC.
 - Dossier approuve = photographie de l'evaluation, y compris traitements et KRI.
   Pour suivi ulterieur utiliser nouvelle version ou action_plan existant. Les champs
   live_source_* et overdue sont dynamiques, ne pas les archiver comme mesures historiques.
 - Le catalogue 20 axes ne remplace pas les 17 risques historiques du socle.
   Eviter la double saisie : importer/rapprocher les lignes via legacy_risk_id.
 - Pour probabilite 1..5 documenter la periode (ex: 12 mois), echelles et criteres
   d'impact MAD, liquidite, exploitation et conformite dans scoring_basis.
 - Les scores residuels sont une evaluation humaine, pas une soustraction automatique.
 - Les scenarii BP/FP&A alimentent manuellement ou via ETL les flux mensuels de stress.
   Aucun taux fiscal ou seuil bancaire n'est impose. Les tests sont lineaires,
   sans retroaction prix-volume, sans calcul DSCR prospectif integre. Les chocs de
   retard doivent etre reconstitues par mois, recuperations explicites. Le reverse
   stress calcule la fraction de recettes exposees perdue pour atteindre le plancher,
   a autres chocs constants. NULL = seuil non atteint a 100% ou donnees incompletes
   (verifier complete). Stress du taux : extra_interest_mad fourni via echeancier.
 - HHI/Top 5 uniquement sur population exhaustive et perimetre documente; pas
   d'aggregation des pertes attendues de maturites differentes ou risques correles.
 - API proposee : /companies/{code}/risk-dossiers, /risks, /controls, /kri,
   /incidents, /stress-tests, /risk-actions, /submit, /approve, /portfolio/risks.
 - Ecrans : cartographie 5x5, registre, KRI, appetence, contreparties, incidents,
   concentration, CCA/intragroupe, stress et plan de traitement, rapport direction.
 - Recette : 20 axes/120 questions; isolation intersociete; diagnostic approuve;
   seed questions; rejet autovalidation; blocage dossier fige; score 4*5=20;
   score NULL si note absente; alerte seuil; preuve meme societe; action critique;
   stress avec mois manquant; reverse stress; test a taux zero; HHI population;
   EL sans PD ou LGD = NULL; export BI; test RLS avec role non-owner.
 - Exemples :
 SELECT * FROM atlas.v_rm_dashboard WHERE company_code='S01' AND fiscal_year=2025;
 SELECT * FROM atlas.v_rm_risk WHERE residual_level IN ('high','critical');
 SELECT * FROM atlas.v_rm_kri WHERE signal IN ('warning','critical') OR appetite_breach;
 SELECT * FROM atlas.v_rm_stress_summary WHERE complete;
 SELECT * FROM atlas.v_rm_action_due WHERE overdue;
 SELECT * FROM atlas.v_rm_portfolio WHERE fiscal_year=2025;
*/
