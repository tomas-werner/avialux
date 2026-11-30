/* ATLAS FINANCE - Migration 05 : Analyse strategique
 PostgreSQL 15+, UTF-8. Installer apres 01-04, sur une base de test.
 18 axes, 144 questions. Aucune donnee d'entreprise fictive.
 Les tables strategy_template, strategy_analysis, sector_benchmark, risk_register,
 action_plan et bp_dossier du socle restent intactes. Le nouveau dossier versionne
 est le referentiel de travail detaille; ne pas sommer ses mesures avec celles du socle.
 Les sources externes doivent etre datees et verifiees par l'analyste (HCP, BAM,
 OMPIC, OMTPME, DGI, SGG, autorites sectorielles). Aucun taux legal code en dur.
 */
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE st_axis (
 axis_code text PRIMARY KEY, label text NOT NULL, sort_order int NOT NULL UNIQUE
);
CREATE TABLE st_question (
 question_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES st_axis,
 sort_order int NOT NULL, label text NOT NULL, priority smallint NOT NULL CHECK(priority BETWEEN 1 AND 3),
 evidence_expected text NOT NULL, UNIQUE(axis_code,sort_order)
);
INSERT INTO st_axis VALUES
('VISION','Vision, mission et objectifs',1),
('PESTEL','Macro-environnement PESTEL',2),
('MARCHE','Marche et demande',3),
('PORTER','Cinq forces de Porter',4),
('CONC','Concurrence et positionnement',5),
('BENCH','Benchmark sectoriel',6),
('RESS','Ressources et competences',7),
('VRIO','Avantages concurrentiels VRIO',8),
('VALEUR','Chaine de valeur',9),
('SWOT','Synthese SWOT',10),
('TOWS','Strategies TOWS',11),
('BCG','Portefeuille activites BCG',12),
('ANSOFF','Options de croissance Ansoff',13),
('FCS','Facteurs cles de succes',14),
('GOUV','Gouvernance et synergies',15),
('RISQ','Risques strategiques',16),
('CHOIX','Choix et arbitrages',17),
('PILOT','Plan action et pilotage',18);
INSERT INTO st_question VALUES
('VISION-01','VISION',1,'Mission',1,'Source datee, document, entretien ou mesure: Mission'),
('VISION-02','VISION',2,'Vision a 3-5 ans',1,'Source datee, document, entretien ou mesure: Vision a 3-5 ans'),
('VISION-03','VISION',3,'Objectifs financiers',2,'Source datee, document, entretien ou mesure: Objectifs financiers'),
('VISION-04','VISION',4,'Objectifs commerciaux',2,'Source datee, document, entretien ou mesure: Objectifs commerciaux'),
('VISION-05','VISION',5,'Objectifs operationnels',2,'Source datee, document, entretien ou mesure: Objectifs operationnels'),
('VISION-06','VISION',6,'Intentions des associes',2,'Source datee, document, entretien ou mesure: Intentions des associes'),
('VISION-07','VISION',7,'Politique de financement et dividendes',2,'Source datee, document, entretien ou mesure: Politique de financement et dividendes'),
('VISION-08','VISION',8,'Appetence au risque et contraintes',1,'Source datee, document, entretien ou mesure: Appetence au risque et contraintes'),
('PESTEL-01','PESTEL',1,'Politique economique et publique',1,'Source datee, document, entretien ou mesure: Politique economique et publique'),
('PESTEL-02','PESTEL',2,'Conjoncture et inflation',1,'Source datee, document, entretien ou mesure: Conjoncture et inflation'),
('PESTEL-03','PESTEL',3,'Taux et financement',2,'Source datee, document, entretien ou mesure: Taux et financement'),
('PESTEL-04','PESTEL',4,'Tendances sociales et demographiques',2,'Source datee, document, entretien ou mesure: Tendances sociales et demographiques'),
('PESTEL-05','PESTEL',5,'Technologie et digitalisation',2,'Source datee, document, entretien ou mesure: Technologie et digitalisation'),
('PESTEL-06','PESTEL',6,'Climat eau et energie',2,'Source datee, document, entretien ou mesure: Climat eau et energie'),
('PESTEL-07','PESTEL',7,'Cadre legal et fiscal applicable',2,'Source datee, document, entretien ou mesure: Cadre legal et fiscal applicable'),
('PESTEL-08','PESTEL',8,'Impact et horizon des facteurs externes',1,'Source datee, document, entretien ou mesure: Impact et horizon des facteurs externes'),
('MARCHE-01','MARCHE',1,'Definition du marche et perimetre',1,'Source datee, document, entretien ou mesure: Definition du marche et perimetre'),
('MARCHE-02','MARCHE',2,'Taille en valeur et volume',1,'Source datee, document, entretien ou mesure: Taille en valeur et volume'),
('MARCHE-03','MARCHE',3,'Croissance historique et attendue',2,'Source datee, document, entretien ou mesure: Croissance historique et attendue'),
('MARCHE-04','MARCHE',4,'Segmentation et besoins',2,'Source datee, document, entretien ou mesure: Segmentation et besoins'),
('MARCHE-05','MARCHE',5,'TAM SAM SOM',2,'Source datee, document, entretien ou mesure: TAM SAM SOM'),
('MARCHE-06','MARCHE',6,'Saisonnalite et maturite',2,'Source datee, document, entretien ou mesure: Saisonnalite et maturite'),
('MARCHE-07','MARCHE',7,'Prix et zones geographiques',2,'Source datee, document, entretien ou mesure: Prix et zones geographiques'),
('MARCHE-08','MARCHE',8,'Part de marche et incertitude',1,'Source datee, document, entretien ou mesure: Part de marche et incertitude'),
('PORTER-01','PORTER',1,'Rivalite concurrentielle',1,'Source datee, document, entretien ou mesure: Rivalite concurrentielle'),
('PORTER-02','PORTER',2,'Pouvoir des clients',1,'Source datee, document, entretien ou mesure: Pouvoir des clients'),
('PORTER-03','PORTER',3,'Pouvoir des fournisseurs',2,'Source datee, document, entretien ou mesure: Pouvoir des fournisseurs'),
('PORTER-04','PORTER',4,'Menace des entrants',2,'Source datee, document, entretien ou mesure: Menace des entrants'),
('PORTER-05','PORTER',5,'Menace des substituts',2,'Source datee, document, entretien ou mesure: Menace des substituts'),
('PORTER-06','PORTER',6,'Barrieres et couts de changement',2,'Source datee, document, entretien ou mesure: Barrieres et couts de changement'),
('PORTER-07','PORTER',7,'Impact sur prix et marges',2,'Source datee, document, entretien ou mesure: Impact sur prix et marges'),
('PORTER-08','PORTER',8,'Attractivite du secteur',1,'Source datee, document, entretien ou mesure: Attractivite du secteur'),
('CONC-01','CONC',1,'Concurrents directs et indirects',1,'Source datee, document, entretien ou mesure: Concurrents directs et indirects'),
('CONC-02','CONC',2,'Taille et parts de marche',1,'Source datee, document, entretien ou mesure: Taille et parts de marche'),
('CONC-03','CONC',3,'Prix et qualite',2,'Source datee, document, entretien ou mesure: Prix et qualite'),
('CONC-04','CONC',4,'Distribution et couverture',2,'Source datee, document, entretien ou mesure: Distribution et couverture'),
('CONC-05','CONC',5,'Capacites et innovation',2,'Source datee, document, entretien ou mesure: Capacites et innovation'),
('CONC-06','CONC',6,'Marque et reputation',2,'Source datee, document, entretien ou mesure: Marque et reputation'),
('CONC-07','CONC',7,'Solidite et strategie des concurrents',2,'Source datee, document, entretien ou mesure: Solidite et strategie des concurrents'),
('CONC-08','CONC',8,'Differenciation et positionnement relatif',1,'Source datee, document, entretien ou mesure: Differenciation et positionnement relatif'),
('BENCH-01','BENCH',1,'Choix des comparables',1,'Source datee, document, entretien ou mesure: Choix des comparables'),
('BENCH-02','BENCH',2,'Croissance et volumes',1,'Source datee, document, entretien ou mesure: Croissance et volumes'),
('BENCH-03','BENCH',3,'Marges et rentabilite',2,'Source datee, document, entretien ou mesure: Marges et rentabilite'),
('BENCH-04','BENCH',4,'Productivite',2,'Source datee, document, entretien ou mesure: Productivite'),
('BENCH-05','BENCH',5,'BFR et delais',2,'Source datee, document, entretien ou mesure: BFR et delais'),
('BENCH-06','BENCH',6,'Liquidite et solvabilite',2,'Source datee, document, entretien ou mesure: Liquidite et solvabilite'),
('BENCH-07','BENCH',7,'Investissement et structure des couts',2,'Source datee, document, entretien ou mesure: Investissement et structure des couts'),
('BENCH-08','BENCH',8,'Homogeneite sources et echantillon',1,'Source datee, document, entretien ou mesure: Homogeneite sources et echantillon'),
('RESS-01','RESS',1,'Ressources financieres et CCA',1,'Source datee, document, entretien ou mesure: Ressources financieres et CCA'),
('RESS-02','RESS',2,'Competences humaines',1,'Source datee, document, entretien ou mesure: Competences humaines'),
('RESS-03','RESS',3,'Actifs productifs et immobiliers',2,'Source datee, document, entretien ou mesure: Actifs productifs et immobiliers'),
('RESS-04','RESS',4,'Technologie et SI',2,'Source datee, document, entretien ou mesure: Technologie et SI'),
('RESS-05','RESS',5,'Ressources commerciales',2,'Source datee, document, entretien ou mesure: Ressources commerciales'),
('RESS-06','RESS',6,'Organisation et controle interne',2,'Source datee, document, entretien ou mesure: Organisation et controle interne'),
('RESS-07','RESS',7,'Actifs incorporels',2,'Source datee, document, entretien ou mesure: Actifs incorporels'),
('RESS-08','RESS',8,'Relations et dependances cles',1,'Source datee, document, entretien ou mesure: Relations et dependances cles'),
('VRIO-01','VRIO',1,'Inventaire des ressources distinctives',1,'Source datee, document, entretien ou mesure: Inventaire des ressources distinctives'),
('VRIO-02','VRIO',2,'Valeur creee',1,'Source datee, document, entretien ou mesure: Valeur creee'),
('VRIO-03','VRIO',3,'Rarete',2,'Source datee, document, entretien ou mesure: Rarete'),
('VRIO-04','VRIO',4,'Difficulte imitation',2,'Source datee, document, entretien ou mesure: Difficulte imitation'),
('VRIO-05','VRIO',5,'Organisation pour exploiter',2,'Source datee, document, entretien ou mesure: Organisation pour exploiter'),
('VRIO-06','VRIO',6,'Duree probable de avantage',2,'Source datee, document, entretien ou mesure: Duree probable de avantage'),
('VRIO-07','VRIO',7,'Preuves et limites',2,'Source datee, document, entretien ou mesure: Preuves et limites'),
('VRIO-08','VRIO',8,'Actions de protection',1,'Source datee, document, entretien ou mesure: Actions de protection'),
('VALEUR-01','VALEUR',1,'Logistique interne et approvisionnement',1,'Source datee, document, entretien ou mesure: Logistique interne et approvisionnement'),
('VALEUR-02','VALEUR',2,'Production et operations',1,'Source datee, document, entretien ou mesure: Production et operations'),
('VALEUR-03','VALEUR',3,'Logistique externe',2,'Source datee, document, entretien ou mesure: Logistique externe'),
('VALEUR-04','VALEUR',4,'Marketing et ventes',2,'Source datee, document, entretien ou mesure: Marketing et ventes'),
('VALEUR-05','VALEUR',5,'Services et SAV',2,'Source datee, document, entretien ou mesure: Services et SAV'),
('VALEUR-06','VALEUR',6,'Infrastructure et gouvernance',2,'Source datee, document, entretien ou mesure: Infrastructure et gouvernance'),
('VALEUR-07','VALEUR',7,'RH technologie et innovation',2,'Source datee, document, entretien ou mesure: RH technologie et innovation'),
('VALEUR-08','VALEUR',8,'Couts productivite et gains potentiels',1,'Source datee, document, entretien ou mesure: Couts productivite et gains potentiels'),
('SWOT-01','SWOT',1,'Forces internes documentees',1,'Source datee, document, entretien ou mesure: Forces internes documentees'),
('SWOT-02','SWOT',2,'Faiblesses internes documentees',1,'Source datee, document, entretien ou mesure: Faiblesses internes documentees'),
('SWOT-03','SWOT',3,'Opportunites externes',2,'Source datee, document, entretien ou mesure: Opportunites externes'),
('SWOT-04','SWOT',4,'Menaces externes',2,'Source datee, document, entretien ou mesure: Menaces externes'),
('SWOT-05','SWOT',5,'Impact sur CA et marge',2,'Source datee, document, entretien ou mesure: Impact sur CA et marge'),
('SWOT-06','SWOT',6,'Impact sur cash et BFR',2,'Source datee, document, entretien ou mesure: Impact sur cash et BFR'),
('SWOT-07','SWOT',7,'Importance et horizon',2,'Source datee, document, entretien ou mesure: Importance et horizon'),
('SWOT-08','SWOT',8,'Hierarchisation et preuves',1,'Source datee, document, entretien ou mesure: Hierarchisation et preuves'),
('TOWS-01','TOWS',1,'SO exploiter forces et opportunites',1,'Source datee, document, entretien ou mesure: SO exploiter forces et opportunites'),
('TOWS-02','TOWS',2,'ST mobiliser forces contre menaces',1,'Source datee, document, entretien ou mesure: ST mobiliser forces contre menaces'),
('TOWS-03','TOWS',3,'WO corriger faiblesses pour saisir opportunites',2,'Source datee, document, entretien ou mesure: WO corriger faiblesses pour saisir opportunites'),
('TOWS-04','TOWS',4,'WT reduire vulnerabilites',2,'Source datee, document, entretien ou mesure: WT reduire vulnerabilites'),
('TOWS-05','TOWS',5,'Liens vers constats SWOT',2,'Source datee, document, entretien ou mesure: Liens vers constats SWOT'),
('TOWS-06','TOWS',6,'Actions et ressources',2,'Source datee, document, entretien ou mesure: Actions et ressources'),
('TOWS-07','TOWS',7,'Risques et faisabilite',2,'Source datee, document, entretien ou mesure: Risques et faisabilite'),
('TOWS-08','TOWS',8,'Priorites et arbitrages',1,'Source datee, document, entretien ou mesure: Priorites et arbitrages'),
('BCG-01','BCG',1,'Definition des DAS',1,'Source datee, document, entretien ou mesure: Definition des DAS'),
('BCG-02','BCG',2,'CA et marge par DAS',1,'Source datee, document, entretien ou mesure: CA et marge par DAS'),
('BCG-03','BCG',3,'Croissance du marche par DAS',2,'Source datee, document, entretien ou mesure: Croissance du marche par DAS'),
('BCG-04','BCG',4,'Part relative de marche',2,'Source datee, document, entretien ou mesure: Part relative de marche'),
('BCG-05','BCG',5,'Seuils et perimetres comparables',2,'Source datee, document, entretien ou mesure: Seuils et perimetres comparables'),
('BCG-06','BCG',6,'Classification BCG',2,'Source datee, document, entretien ou mesure: Classification BCG'),
('BCG-07','BCG',7,'Besoins de cash et synergies',2,'Source datee, document, entretien ou mesure: Besoins de cash et synergies'),
('BCG-08','BCG',8,'Arbitrage investir maintenir ou sortir',1,'Source datee, document, entretien ou mesure: Arbitrage investir maintenir ou sortir'),
('ANSOFF-01','ANSOFF',1,'Penetration du marche',1,'Source datee, document, entretien ou mesure: Penetration du marche'),
('ANSOFF-02','ANSOFF',2,'Developpement de marches marocains',1,'Source datee, document, entretien ou mesure: Developpement de marches marocains'),
('ANSOFF-03','ANSOFF',3,'Developpement de produits',2,'Source datee, document, entretien ou mesure: Developpement de produits'),
('ANSOFF-04','ANSOFF',4,'Diversification',2,'Source datee, document, entretien ou mesure: Diversification'),
('ANSOFF-05','ANSOFF',5,'Potentiel commercial',2,'Source datee, document, entretien ou mesure: Potentiel commercial'),
('ANSOFF-06','ANSOFF',6,'Capacites necessaires',2,'Source datee, document, entretien ou mesure: Capacites necessaires'),
('ANSOFF-07','ANSOFF',7,'CAPEX et BFR incrementaux',2,'Source datee, document, entretien ou mesure: CAPEX et BFR incrementaux'),
('ANSOFF-08','ANSOFF',8,'Risques et validation',1,'Source datee, document, entretien ou mesure: Risques et validation'),
('FCS-01','FCS',1,'Facteurs decisifs pour les clients',1,'Source datee, document, entretien ou mesure: Facteurs decisifs pour les clients'),
('FCS-02','FCS',2,'Competitivite prix et couts',1,'Source datee, document, entretien ou mesure: Competitivite prix et couts'),
('FCS-03','FCS',3,'Qualite et fiabilite',2,'Source datee, document, entretien ou mesure: Qualite et fiabilite'),
('FCS-04','FCS',4,'Distribution et delais',2,'Source datee, document, entretien ou mesure: Distribution et delais'),
('FCS-05','FCS',5,'Competences et innovation',2,'Source datee, document, entretien ou mesure: Competences et innovation'),
('FCS-06','FCS',6,'Solidite financiere',2,'Source datee, document, entretien ou mesure: Solidite financiere'),
('FCS-07','FCS',7,'Ecarts face aux concurrents',2,'Source datee, document, entretien ou mesure: Ecarts face aux concurrents'),
('FCS-08','FCS',8,'Indicateurs et actions',1,'Source datee, document, entretien ou mesure: Indicateurs et actions'),
('GOUV-01','GOUV',1,'Pouvoirs et decisions des associes',1,'Source datee, document, entretien ou mesure: Pouvoirs et decisions des associes'),
('GOUV-02','GOUV',2,'Dependance au gerant et succession',1,'Source datee, document, entretien ou mesure: Dependance au gerant et succession'),
('GOUV-03','GOUV',3,'Organisation et delegation',2,'Source datee, document, entretien ou mesure: Organisation et delegation'),
('GOUV-04','GOUV',4,'Qualite du pilotage',2,'Source datee, document, entretien ou mesure: Qualite du pilotage'),
('GOUV-05','GOUV',5,'Synergies commerciales',2,'Source datee, document, entretien ou mesure: Synergies commerciales'),
('GOUV-06','GOUV',6,'Mutualisation des ressources',2,'Source datee, document, entretien ou mesure: Mutualisation des ressources'),
('GOUV-07','GOUV',7,'Flux intragroupe et conflits interets',2,'Source datee, document, entretien ou mesure: Flux intragroupe et conflits interets'),
('GOUV-08','GOUV',8,'Autonomie et risques de contagion',1,'Source datee, document, entretien ou mesure: Autonomie et risques de contagion'),
('RISQ-01','RISQ',1,'Concentration clients et fournisseurs',1,'Source datee, document, entretien ou mesure: Concentration clients et fournisseurs'),
('RISQ-02','RISQ',2,'Choc concurrentiel et substitution',1,'Source datee, document, entretien ou mesure: Choc concurrentiel et substitution'),
('RISQ-03','RISQ',3,'Risque reglementaire et fiscal',2,'Source datee, document, entretien ou mesure: Risque reglementaire et fiscal'),
('RISQ-04','RISQ',4,'Risque technologique et cyber',2,'Source datee, document, entretien ou mesure: Risque technologique et cyber'),
('RISQ-05','RISQ',5,'Climat et ressources',2,'Source datee, document, entretien ou mesure: Climat et ressources'),
('RISQ-06','RISQ',6,'Retrait des CCA et risque de financement',2,'Source datee, document, entretien ou mesure: Retrait des CCA et risque de financement'),
('RISQ-07','RISQ',7,'Scenario de rupture et contingence',2,'Source datee, document, entretien ou mesure: Scenario de rupture et contingence'),
('RISQ-08','RISQ',8,'Lien avec registre risques',1,'Source datee, document, entretien ou mesure: Lien avec registre risques'),
('CHOIX-01','CHOIX',1,'Scenario statu quo',1,'Source datee, document, entretien ou mesure: Scenario statu quo'),
('CHOIX-02','CHOIX',2,'Options alternatives',1,'Source datee, document, entretien ou mesure: Options alternatives'),
('CHOIX-03','CHOIX',3,'Alignement avec objectifs',2,'Source datee, document, entretien ou mesure: Alignement avec objectifs'),
('CHOIX-04','CHOIX',4,'Rentabilite et valeur incrementale',2,'Source datee, document, entretien ou mesure: Rentabilite et valeur incrementale'),
('CHOIX-05','CHOIX',5,'Capacite de financement et liquidite',2,'Source datee, document, entretien ou mesure: Capacite de financement et liquidite'),
('CHOIX-06','CHOIX',6,'Risque et faisabilite',2,'Source datee, document, entretien ou mesure: Risque et faisabilite'),
('CHOIX-07','CHOIX',7,'Sensibilite et limites',2,'Source datee, document, entretien ou mesure: Sensibilite et limites'),
('CHOIX-08','CHOIX',8,'Decision et conditions de lancement',1,'Source datee, document, entretien ou mesure: Decision et conditions de lancement'),
('PILOT-01','PILOT',1,'Objectifs SMART',1,'Source datee, document, entretien ou mesure: Objectifs SMART'),
('PILOT-02','PILOT',2,'KPI de reference et cibles',1,'Source datee, document, entretien ou mesure: KPI de reference et cibles'),
('PILOT-03','PILOT',3,'Responsables et echeances',2,'Source datee, document, entretien ou mesure: Responsables et echeances'),
('PILOT-04','PILOT',4,'Budget et ressources',2,'Source datee, document, entretien ou mesure: Budget et ressources'),
('PILOT-05','PILOT',5,'Jalons et dependances',2,'Source datee, document, entretien ou mesure: Jalons et dependances'),
('PILOT-06','PILOT',6,'Suivi des ecarts',2,'Source datee, document, entretien ou mesure: Suivi des ecarts'),
('PILOT-07','PILOT',7,'Revue periodique et actions correctives',2,'Source datee, document, entretien ou mesure: Revue periodique et actions correctives'),
('PILOT-08','PILOT',8,'Validation et compte rendu des associes',1,'Source datee, document, entretien ou mesure: Validation et compte rendu des associes');

-- 1. Dossier versionne et preuves
CREATE TABLE st_dossier (
 dossier_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year int NOT NULL,
 scope_key text NOT NULL DEFAULT 'company', title text NOT NULL CHECK(btrim(title)<>''),
 version_no int NOT NULL CHECK(version_no>0), analysis_date date NOT NULL DEFAULT current_date,
 horizon_years int NOT NULL DEFAULT 3 CHECK(horizon_years BETWEEN 1 AND 10),
 financial_version_id bigint, business_model_id bigint,
 prepared_by bigint NOT NULL REFERENCES app_user, status review_status NOT NULL DEFAULT 'draft',
 reviewed_by bigint REFERENCES app_user, reviewed_at timestamptz, review_note text,
 conclusion text, decision text CHECK(decision IN ('maintain','grow','restructure','defer','exit','conditional')),
 UNIQUE(company_code,dossier_id), UNIQUE(company_code,fiscal_year,scope_key,version_no),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 FOREIGN KEY(company_code,financial_version_id) REFERENCES financial_version(company_code,version_id),
 FOREIGN KEY(company_code,business_model_id) REFERENCES bp_dossier(company_code,dossier_id),
 CHECK(reviewed_by IS NULL OR reviewed_by<>prepared_by)
);
CREATE UNIQUE INDEX st_one_approved ON st_dossier(company_code,fiscal_year,scope_key) WHERE status='approved';
CREATE TABLE st_answer (
 company_code text NOT NULL,dossier_id bigint NOT NULL,question_code text NOT NULL REFERENCES st_question,
 status text NOT NULL DEFAULT 'todo' CHECK(status IN ('todo','answered','na')),
 finding text, source_note text, source_id bigint REFERENCES source_reference, observed_on date,
 numeric_value numeric, unit text, implication text, recommendation text, na_reason text,
 PRIMARY KEY(dossier_id,question_code), UNIQUE(company_code,dossier_id,question_code),
 FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id),
 CHECK(status<>'answered' OR (nullif(btrim(finding),'') IS NOT NULL AND observed_on IS NOT NULL AND (source_id IS NOT NULL OR nullif(btrim(source_note),'') IS NOT NULL))),
 CHECK(status<>'na' OR nullif(btrim(na_reason),'') IS NOT NULL), CHECK(numeric_value IS NULL OR nullif(btrim(unit),'') IS NOT NULL)
);
CREATE TABLE st_evidence (
 company_code text NOT NULL,dossier_id bigint NOT NULL,question_code text NOT NULL,document_id bigint NOT NULL,
 locator text, note text, PRIMARY KEY(dossier_id,question_code,document_id),
 FOREIGN KEY(company_code,dossier_id,question_code) REFERENCES st_answer(company_code,dossier_id,question_code),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
-- 2. Facteurs externes et internes. Impact 1-5 = ampleur; sens distinct.
CREATE TABLE st_factor (
 factor_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 method text NOT NULL CHECK(method IN ('PESTEL','PORTER','SWOT')),
 dimension text NOT NULL, title text NOT NULL, finding text NOT NULL,
 direction text NOT NULL CHECK(direction IN ('positive','negative','mixed','neutral')),
 probability int CHECK(probability BETWEEN 1 AND 5), impact int CHECK(impact BETWEEN 1 AND 5),
 importance int GENERATED ALWAYS AS (probability*impact) STORED,
 porter_pressure int CHECK(porter_pressure BETWEEN 1 AND 5),
 horizon text CHECK(horizon IN ('short','medium','long')), estimated_annual_impact_mad numeric,
 source_id bigint REFERENCES source_reference, source_note text NOT NULL, observed_on date NOT NULL, response text,
 FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id), UNIQUE(company_code,dossier_id,factor_id),
 CHECK((method='PESTEL' AND dimension IN ('P','ECO','S','T','ENV','L')) OR
 (method='PORTER' AND dimension IN ('rivalry','buyers','suppliers','entrants','substitutes')) OR
 (method='SWOT' AND dimension IN ('S','W','O','T'))),
 CHECK((method='PORTER')=(porter_pressure IS NOT NULL)),
 CHECK(method<>'SWOT' OR (dimension IN ('S','O') AND direction='positive') OR (dimension IN ('W','T') AND direction='negative'))
);
CREATE UNIQUE INDEX st_one_porter_force ON st_factor(dossier_id,dimension) WHERE method='PORTER';
CREATE TABLE st_market (
 market_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 market_name text NOT NULL, geography text NOT NULL DEFAULT 'Maroc', period_start date NOT NULL, period_end date NOT NULL,
 tam_mad numeric CHECK(tam_mad>=0),sam_mad numeric CHECK(sam_mad>=0),som_mad numeric CHECK(som_mad>=0),
 company_sales_mad numeric CHECK(company_sales_mad>=0),market_growth_fraction numeric CHECK(market_growth_fraction>=-1),
 sales_basis text NOT NULL,methodology text NOT NULL,source_id bigint REFERENCES source_reference,source_note text NOT NULL,
 observed_on date NOT NULL, FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id),
 CHECK(period_end>=period_start),CHECK(sam_mad IS NULL OR tam_mad IS NULL OR sam_mad<=tam_mad),
 CHECK(som_mad IS NULL OR sam_mad IS NULL OR som_mad<=sam_mad),CHECK(som_mad IS NULL OR tam_mad IS NULL OR som_mad<=tam_mad),
 CHECK(company_sales_mad IS NULL OR tam_mad IS NULL OR company_sales_mad<=tam_mad)
);
CREATE TABLE st_competitor (
 competitor_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 name text NOT NULL, competitor_type text NOT NULL CHECK(competitor_type IN ('direct','indirect','substitute')),
 segment text, geography text, positioning text, sales_mad numeric CHECK(sales_mad>=0),
 market_share_fraction numeric CHECK(market_share_fraction BETWEEN 0 AND 1),
 strengths text, weaknesses text, price_note text, distribution_note text, strategy_note text,
 observed_on date NOT NULL, source_id bigint REFERENCES source_reference, source_note text NOT NULL,
 FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id)
);
CREATE TABLE st_benchmark (
 benchmark_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 metric_code text NOT NULL, comparator text NOT NULL, unit text NOT NULL,
 company_value numeric, peer_value numeric, direction text NOT NULL CHECK(direction IN ('higher','lower','context')),
 period_label text NOT NULL, sample_size int CHECK(sample_size>0),
 comparable boolean NOT NULL DEFAULT false, comparison_basis text NOT NULL, limitations text,
 source_id bigint REFERENCES source_reference, source_note text NOT NULL, observed_on date NOT NULL,
 FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id),
 CHECK(comparable OR nullif(btrim(limitations),'') IS NOT NULL)
);
-- 3. Capacites internes et portefeuille
CREATE TABLE st_resource (
 resource_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 resource_name text NOT NULL,resource_type text NOT NULL, description text,
 valuable boolean,rare boolean,hard_to_imitate boolean,organized boolean,
 evidence_note text NOT NULL, improvement text,
 FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id)
);
CREATE TABLE st_value_activity (
 activity_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 activity_name text NOT NULL, activity_type text NOT NULL CHECK(activity_type IN ('primary','support')),
 annual_cost_mad numeric CHECK(annual_cost_mad>=0), productivity_value numeric, productivity_unit text,
 strategic_importance int CHECK(strategic_importance BETWEEN 1 AND 5), bottleneck text,
 estimated_savings_mad numeric CHECK(estimated_savings_mad>=0), improvement text, evidence_note text NOT NULL,
 FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id)
);
CREATE TABLE st_portfolio (
 activity_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 business_unit text NOT NULL, revenue_mad numeric CHECK(revenue_mad>=0), margin_mad numeric,
 market_growth_fraction numeric CHECK(market_growth_fraction>=-1),
 own_market_share numeric CHECK(own_market_share BETWEEN 0 AND 1),
 largest_other_share numeric CHECK(largest_other_share BETWEEN 0 AND 1),
 growth_cutoff numeric NOT NULL,relative_share_cutoff numeric NOT NULL DEFAULT 1 CHECK(relative_share_cutoff>0),
 market_scope text NOT NULL,threshold_rationale text NOT NULL,source_note text NOT NULL,
 cash_need_mad numeric CHECK(cash_need_mad>=0), recommended_action text,
 FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id), UNIQUE(dossier_id,business_unit)
);
-- 4. Options strategiques, TOWS, decision multicritere
CREATE TABLE st_option (
 option_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 title text NOT NULL, option_type text NOT NULL CHECK(option_type IN ('status_quo','penetration','market_development','product_development','diversification','restructure','exit','other')),
 rationale text NOT NULL, incremental_capex_mad numeric CHECK(incremental_capex_mad>=0),
 incremental_bfr_mad numeric, expected_npv_mad numeric, financial_assumptions text,
 feasibility text, key_risks text, funding_note text, decision text CHECK(decision IN ('shortlisted','selected','rejected','deferred','conditional')),
 FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id), UNIQUE(company_code,dossier_id,option_id),
 CHECK(expected_npv_mad IS NULL OR nullif(btrim(financial_assumptions),'') IS NOT NULL)
);
CREATE TABLE st_tows (
 company_code text NOT NULL,dossier_id bigint NOT NULL,option_id bigint NOT NULL,
 internal_factor_id bigint NOT NULL,external_factor_id bigint NOT NULL,
 strategy_type text NOT NULL CHECK(strategy_type IN ('SO','ST','WO','WT')), rationale text NOT NULL,
 PRIMARY KEY(option_id,internal_factor_id,external_factor_id),
 FOREIGN KEY(company_code,dossier_id,option_id) REFERENCES st_option(company_code,dossier_id,option_id),
 FOREIGN KEY(company_code,dossier_id,internal_factor_id) REFERENCES st_factor(company_code,dossier_id,factor_id),
 FOREIGN KEY(company_code,dossier_id,external_factor_id) REFERENCES st_factor(company_code,dossier_id,factor_id)
);
CREATE TABLE st_criterion (
 company_code text NOT NULL,dossier_id bigint NOT NULL,criterion_code text NOT NULL,label text NOT NULL,
 weight numeric NOT NULL CHECK(weight>0 AND weight<=1), PRIMARY KEY(dossier_id,criterion_code), UNIQUE(company_code,dossier_id,criterion_code),
 FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id)
);
CREATE TABLE st_option_score (
 company_code text NOT NULL,dossier_id bigint NOT NULL,option_id bigint NOT NULL,criterion_code text NOT NULL,
 score int NOT NULL CHECK(score BETWEEN 1 AND 5), justification text NOT NULL,
 PRIMARY KEY(option_id,criterion_code),
 FOREIGN KEY(company_code,dossier_id,option_id) REFERENCES st_option(company_code,dossier_id,option_id),
 FOREIGN KEY(company_code,dossier_id,criterion_code) REFERENCES st_criterion(company_code,dossier_id,criterion_code)
);
CREATE TABLE st_objective (
 objective_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,company_code text NOT NULL,dossier_id bigint NOT NULL,
 title text NOT NULL,metric_code text NOT NULL,unit text NOT NULL,baseline_value numeric,target_value numeric NOT NULL,
 actual_value numeric,actual_on date,direction text NOT NULL CHECK(direction IN ('higher','lower','equal')),
 owner_id bigint REFERENCES app_user,due_date date NOT NULL,action_id bigint,source_note text NOT NULL,
 FOREIGN KEY(company_code,dossier_id) REFERENCES st_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,action_id) REFERENCES action_plan(company_code,action_id),
 CHECK((actual_value IS NULL)=(actual_on IS NULL))
);
-- 5. Vues BI. security_invoker preserve les politiques de securite du lecteur.
CREATE VIEW v_st_question_detail WITH (security_invoker=true) AS
 SELECT d.company_code,d.fiscal_year,d.dossier_id,d.version_no,d.scope_key,d.status AS dossier_status,
 x.axis_code,x.label AS axis_label,x.sort_order AS axis_order,q.question_code,q.label AS question_label,
 q.sort_order AS question_order,q.priority,a.status,a.finding,a.source_note,a.source_id,a.observed_on,a.numeric_value,a.unit,a.implication,a.recommendation,a.na_reason
 FROM st_dossier d CROSS JOIN st_question q JOIN st_axis x USING(axis_code)
 LEFT JOIN st_answer a ON a.dossier_id=d.dossier_id AND a.question_code=q.question_code;
CREATE VIEW v_st_axis_progress WITH (security_invoker=true) AS
 SELECT company_code,fiscal_year,dossier_id,axis_code,axis_label,axis_order,count(*) AS points,
 count(*) FILTER(WHERE status IN ('answered','na')) AS processed,
 count(*) FILTER(WHERE priority=1 AND coalesce(status,'todo') NOT IN ('answered','na')) AS p1_pending,
 round(100.0*count(*) FILTER(WHERE status='answered')/nullif(count(*) FILTER(WHERE status IS DISTINCT FROM 'na'),0),2) AS completion_pct
 FROM v_st_question_detail GROUP BY company_code,fiscal_year,dossier_id,axis_code,axis_label,axis_order;
CREATE VIEW v_st_market_kpis WITH (security_invoker=true) AS
 SELECT m.*,company_sales_mad/nullif(tam_mad,0) AS market_share_fraction,
 sam_mad/nullif(tam_mad,0) AS accessible_fraction,som_mad/nullif(sam_mad,0) AS capturable_fraction
 FROM st_market m;
CREATE VIEW v_st_benchmark_gap WITH (security_invoker=true) AS
 SELECT b.*,CASE WHEN comparable THEN company_value-peer_value END AS absolute_gap,
 CASE WHEN comparable THEN (company_value-peer_value)/nullif(abs(peer_value),0) END AS relative_gap,
 CASE WHEN NOT comparable OR company_value IS NULL OR peer_value IS NULL OR direction='context' THEN NULL
 WHEN company_value=peer_value THEN 'equal'
 WHEN (direction='higher' AND company_value>peer_value) OR (direction='lower' AND company_value<peer_value) THEN 'favorable' ELSE 'unfavorable' END AS assessment FROM st_benchmark b;
CREATE VIEW v_st_vrio WITH (security_invoker=true) AS
 SELECT r.*,CASE WHEN valuable IS NULL THEN 'incomplete' WHEN NOT valuable THEN 'disadvantage'
 WHEN rare IS NULL THEN 'incomplete' WHEN NOT rare THEN 'parity' WHEN hard_to_imitate IS NULL THEN 'incomplete'
 WHEN NOT hard_to_imitate THEN 'temporary_advantage' WHEN organized IS NULL THEN 'incomplete'
 WHEN NOT organized THEN 'unexploited_advantage' ELSE 'potentially_sustainable_advantage' END AS vrio_result FROM st_resource r;
CREATE VIEW v_st_bcg WITH (security_invoker=true) AS
 SELECT p.*,own_market_share/nullif(largest_other_share,0) AS relative_market_share,
 CASE WHEN market_growth_fraction IS NULL OR own_market_share IS NULL OR largest_other_share IS NULL OR largest_other_share=0 THEN 'unclassified'
 WHEN market_growth_fraction>=growth_cutoff THEN CASE WHEN own_market_share/largest_other_share>=relative_share_cutoff THEN 'star' ELSE 'question_mark' END
 ELSE CASE WHEN own_market_share/largest_other_share>=relative_share_cutoff THEN 'cash_cow' ELSE 'dog' END END AS bcg_class FROM st_portfolio p;
CREATE VIEW v_st_porter WITH (security_invoker=true) AS
 SELECT company_code,dossier_id,count(*) AS forces_assessed,CASE WHEN count(*)=5 THEN avg(porter_pressure) END AS pressure_average,
 max(porter_pressure) AS maximum_pressure FROM st_factor WHERE method='PORTER' GROUP BY company_code,dossier_id;
CREATE VIEW v_st_option_ranking WITH (security_invoker=true) AS
 WITH scored AS (SELECT o.company_code,o.dossier_id,o.option_id,o.title,o.option_type,o.decision,
 count(c.criterion_code) AS criteria_count,count(s.score) AS scores_count,sum(c.weight) AS weight_total,
 CASE WHEN count(c.criterion_code)>0 AND count(c.criterion_code)=count(s.score) AND sum(c.weight)=1 THEN sum(s.score*c.weight)*20 END AS weighted_score_pct
 FROM st_option o LEFT JOIN st_criterion c ON c.dossier_id=o.dossier_id LEFT JOIN st_option_score s ON s.option_id=o.option_id AND s.criterion_code=c.criterion_code
 GROUP BY o.company_code,o.dossier_id,o.option_id,o.title,o.option_type,o.decision)
 SELECT scored.*,CASE WHEN weighted_score_pct IS NOT NULL THEN dense_rank() OVER(PARTITION BY dossier_id ORDER BY weighted_score_pct DESC NULLS LAST) END AS option_rank FROM scored;
CREATE VIEW v_st_objective_progress WITH (security_invoker=true) AS
 SELECT o.*,CASE WHEN actual_value IS NULL THEN NULL WHEN direction='higher' THEN actual_value>=target_value WHEN direction='lower' THEN actual_value<=target_value ELSE actual_value=target_value END AS target_met,
 CASE WHEN actual_value IS NULL THEN NULL ELSE actual_value-target_value END AS gap FROM st_objective o;
CREATE VIEW v_st_dashboard WITH (security_invoker=true) AS
 SELECT d.company_code,d.fiscal_year,d.dossier_id,d.scope_key,d.version_no,d.status,d.conclusion,d.decision,
 p.points,p.processed,p.p1_pending,p.completion_pct,
 (SELECT count(*) FROM st_factor f WHERE f.dossier_id=d.dossier_id AND f.method='SWOT') AS swot_factors,
 (SELECT count(*) FROM st_option o WHERE o.dossier_id=d.dossier_id) AS options_count,
 (SELECT count(*) FROM v_st_option_ranking o WHERE o.dossier_id=d.dossier_id AND weighted_score_pct IS NOT NULL) AS options_scored,
 (SELECT count(*) FROM v_st_objective_progress o WHERE o.dossier_id=d.dossier_id AND target_met) AS objectives_met,
 (SELECT count(*) FROM st_objective o WHERE o.dossier_id=d.dossier_id) AS objectives_count,
 (SELECT pressure_average FROM v_st_porter p2 WHERE p2.dossier_id=d.dossier_id) AS porter_pressure,
 CASE WHEN d.financial_version_id IS NULL THEN NULL ELSE EXISTS(SELECT 1 FROM financial_version v WHERE v.version_id=d.financial_version_id AND v.status='approved') END AS financial_source_current,
 CASE WHEN d.business_model_id IS NULL THEN NULL ELSE EXISTS(SELECT 1 FROM bp_dossier b WHERE b.dossier_id=d.business_model_id AND b.status='approved') END AS bm_source_current
 FROM st_dossier d CROSS JOIN LATERAL (SELECT count(*) AS points,count(*) FILTER(WHERE status IN ('answered','na')) AS processed,
 count(*) FILTER(WHERE priority=1 AND coalesce(status,'todo') NOT IN ('answered','na')) AS p1_pending,
 round(100.0*count(*) FILTER(WHERE status='answered')/nullif(count(*) FILTER(WHERE status IS DISTINCT FROM 'na'),0),2) AS completion_pct
 FROM v_st_question_detail q WHERE q.dossier_id=d.dossier_id) p;
-- 6. Workflow et controles d'integrite
CREATE FUNCTION st_is_reviewer(code text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=atlas,pg_catalog AS $$
 SELECT EXISTS(SELECT 1 FROM company_access a JOIN app_user u USING(user_id) WHERE a.company_code=code AND a.user_id=actor_id() AND u.active AND a.role IN ('reviewer','admin'))
$$;
CREATE FUNCTION st_ready(code text,id bigint) RETURNS void LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 IF EXISTS(SELECT 1 FROM v_st_question_detail WHERE company_code=code AND dossier_id=id AND priority=1 AND coalesce(status,'todo') NOT IN ('answered','na')) THEN RAISE EXCEPTION 'Questions P1 en attente'; END IF;
 IF NOT EXISTS(SELECT 1 FROM st_option WHERE dossier_id=id AND option_type='status_quo') OR (SELECT count(*) FROM st_option WHERE dossier_id=id)<2 THEN RAISE EXCEPTION 'Documenter statu quo et au moins une alternative'; END IF;
 IF EXISTS(SELECT 1 FROM v_st_option_ranking WHERE dossier_id=id AND weighted_score_pct IS NULL) THEN RAISE EXCEPTION 'Notation incomplete ou somme des poids differente de 1'; END IF;
 IF EXISTS(SELECT 1 FROM st_evidence e JOIN document doc ON doc.document_id=e.document_id WHERE e.dossier_id=id AND doc.scan_status<>'clean') THEN RAISE EXCEPTION 'Document non controle'; END IF;
END $$;
CREATE FUNCTION st_guard_dossier() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Dossier non supprimable'; END IF;
 IF NOT can_write_company(NEW.company_code) THEN RAISE EXCEPTION 'Acces refuse'; END IF;
 IF TG_OP='INSERT' THEN
  IF NEW.status<>'draft' OR NEW.prepared_by IS DISTINCT FROM actor_id() OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Creation en brouillon par preparateur uniquement'; END IF;
 ELSE
  IF ROW(NEW.company_code,NEW.dossier_id,NEW.fiscal_year,NEW.scope_key,NEW.version_no,NEW.prepared_by) IS DISTINCT FROM ROW(OLD.company_code,OLD.dossier_id,OLD.fiscal_year,OLD.scope_key,OLD.version_no,OLD.prepared_by) THEN RAISE EXCEPTION 'Identite dossier immuable'; END IF;
  IF OLD.status IN ('approved','superseded','rejected') THEN
   IF OLD.status='approved' AND NEW.status='superseded' AND st_is_reviewer(OLD.company_code) AND (to_jsonb(NEW)-'status')=(to_jsonb(OLD)-'status') THEN RETURN NEW; END IF;
   RAISE EXCEPTION 'Dossier final immuable; creer une nouvelle version';
  ELSIF OLD.status='submitted' THEN
   IF NEW.status NOT IN ('approved','rejected') OR NOT st_is_reviewer(NEW.company_code) OR actor_id() IS NOT DISTINCT FROM OLD.prepared_by THEN RAISE EXCEPTION 'Revue independante requise'; END IF;
   IF (to_jsonb(NEW)-ARRAY['status','reviewed_by','reviewed_at','review_note'])<>(to_jsonb(OLD)-ARRAY['status','reviewed_by','reviewed_at','review_note']) THEN RAISE EXCEPTION 'Contenu soumis immuable'; END IF;
   IF nullif(btrim(NEW.review_note),'') IS NULL THEN RAISE EXCEPTION 'Motif de revue requis'; END IF;
   NEW.reviewed_by:=actor_id(); NEW.reviewed_at:=clock_timestamp();
  ELSE
   IF actor_id() IS DISTINCT FROM OLD.prepared_by OR NEW.status NOT IN ('draft','submitted') OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL THEN RAISE EXCEPTION 'Transition ou preparateur invalide'; END IF;
  END IF;
 END IF;
 IF NEW.status IN ('submitted','approved') THEN
  IF nullif(btrim(NEW.conclusion),'') IS NULL OR NEW.decision IS NULL THEN RAISE EXCEPTION 'Conclusion et decision requises'; END IF;
  IF NEW.financial_version_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM financial_version f WHERE f.version_id=NEW.financial_version_id AND f.company_code=NEW.company_code AND f.fiscal_year=NEW.fiscal_year AND f.status='approved') THEN RAISE EXCEPTION 'Version financiere non valide'; END IF;
  IF NEW.business_model_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM bp_dossier b WHERE b.dossier_id=NEW.business_model_id AND b.company_code=NEW.company_code AND b.fiscal_year=NEW.fiscal_year AND b.kind='BM' AND b.status='approved') THEN RAISE EXCEPTION 'Business Model non valide'; END IF;
  PERFORM st_ready(NEW.company_code,NEW.dossier_id);
 END IF;
 RETURN NEW;
END $$;
CREATE FUNCTION st_seed() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 INSERT INTO st_answer(company_code,dossier_id,question_code) SELECT NEW.company_code,NEW.dossier_id,question_code FROM st_question;
 INSERT INTO st_criterion VALUES
 (NEW.company_code,NEW.dossier_id,'ALIGN','Alignement strategique',0.20),
 (NEW.company_code,NEW.dossier_id,'VALUE','Rentabilite et valeur',0.25),
 (NEW.company_code,NEW.dossier_id,'CASH','Liquidite et financement',0.20),
 (NEW.company_code,NEW.dossier_id,'RISK','Maitrise des risques',0.20),
 (NEW.company_code,NEW.dossier_id,'FEAS','Faisabilite operationnelle',0.15);
 RETURN NEW;
END $$;
CREATE FUNCTION st_guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE r jsonb; d st_dossier%ROWTYPE; f1 text; f2 text;
BEGIN
 IF TG_OP='DELETE' THEN r:=to_jsonb(OLD); ELSE r:=to_jsonb(NEW); END IF;
 IF TG_OP='UPDATE' AND (NEW.company_code,NEW.dossier_id) IS DISTINCT FROM (OLD.company_code,OLD.dossier_id) THEN RAISE EXCEPTION 'Perimetre immuable'; END IF;
 SELECT * INTO d FROM st_dossier WHERE company_code=r->>'company_code' AND dossier_id=(r->>'dossier_id')::bigint FOR UPDATE;
 IF NOT FOUND OR d.status<>'draft' OR d.prepared_by IS DISTINCT FROM actor_id() OR NOT can_write_company(d.company_code) THEN RAISE EXCEPTION 'Dossier non modifiable'; END IF;
 IF TG_TABLE_NAME='st_answer' THEN
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Utiliser N/A justifie'; END IF;
  IF TG_OP='UPDATE' AND r->>'question_code' IS DISTINCT FROM to_jsonb(OLD)->>'question_code' THEN RAISE EXCEPTION 'Question immuable'; END IF;
 END IF;
 IF TG_TABLE_NAME='st_tows' AND TG_OP<>'DELETE' THEN
  SELECT dimension INTO f1 FROM st_factor WHERE factor_id=(r->>'internal_factor_id')::bigint AND method='SWOT';
  SELECT dimension INTO f2 FROM st_factor WHERE factor_id=(r->>'external_factor_id')::bigint AND method='SWOT';
  IF f1 IS NULL OR f2 IS NULL OR f1 NOT IN ('S','W') OR f2 NOT IN ('O','T') OR f1||f2<>r->>'strategy_type' THEN RAISE EXCEPTION 'Combinaison TOWS incoherente'; END IF;
 END IF;
 IF TG_TABLE_NAME='st_factor' AND TG_OP='UPDATE' AND ((r->>'method',r->>'dimension') IS DISTINCT FROM (to_jsonb(OLD)->>'method',to_jsonb(OLD)->>'dimension')) THEN RAISE EXCEPTION 'Methode et dimension immuables; recreer facteur'; END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END $$;
CREATE TRIGGER st_dossier_guard BEFORE INSERT OR UPDATE OR DELETE ON st_dossier FOR EACH ROW EXECUTE FUNCTION st_guard_dossier();
CREATE TRIGGER st_dossier_seed AFTER INSERT ON st_dossier FOR EACH ROW EXECUTE FUNCTION st_seed();
DO $$ DECLARE t text; BEGIN
 FOREACH t IN ARRAY ARRAY['st_dossier','st_answer','st_evidence','st_factor','st_market','st_competitor','st_benchmark','st_resource','st_value_activity','st_portfolio','st_option','st_tows','st_criterion','st_option_score','st_objective'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY st_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY st_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE POLICY st_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  IF t NOT IN ('st_dossier','st_answer') THEN EXECUTE format('CREATE POLICY st_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t); END IF;
  IF t<>'st_dossier' THEN EXECUTE format('CREATE TRIGGER st_child_guard BEFORE INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.st_guard_child()',t); END IF;
  EXECUTE format('CREATE TRIGGER st_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
  EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code,dossier_id)', 'ix_'||t||'_scope',t);
 END LOOP;
END $$;
REVOKE ALL ON FUNCTION st_ready(text,bigint),st_is_reviewer(text),st_guard_dossier(),st_seed(),st_guard_child() FROM PUBLIC;
INSERT INTO schema_version(version,description) VALUES('1.4-strategy','Analyse strategique: 18 axes et 144 questions');
COMMIT;

/* FRONTEND / API / RECETTE
 Navigation : societe > exercice > perimetre (societe ou DAS) > version.
 Ecrans : synthese, PESTEL, marche, Porter, concurrence, benchmark, ressources/VRIO,
 chaine de valeur, SWOT/TOWS, BCG, Ansoff, FCS, gouvernance, risques, options, objectifs.
 API indicative : GET/POST /companies/{code}/strategy-dossiers; PATCH /strategy/{id}/answers/{code};
 POST /strategy/{id}/factors; POST /strategy/{id}/options; PUT /strategy/{id}/scores;
 POST /strategy/{id}/submit; POST /strategy/{id}/review; GET /strategy/{id}/dashboard.
 Aucune API HTTP ni frontend n'est cree par ce SQL. Le backend doit fixer SET LOCAL atlas.user_id
 apres authentification verifiee, avec role non-owner sans BYPASSRLS. Ne jamais exposer SQL directement.
 Accorder SELECT sur catalogues et vues/tables, INSERT/UPDATE aux tables de travail, DELETE seulement
 si autorise, USAGE sequences, EXECUTE st_ready et st_is_reviewer au role API approprie.
 Les catalogues sont reserves aux migrations. Le validateur controle la pertinence des N/A,
 la couverture des axes, les preuves, les options retenues et la coherence des hypothese/decisions.
 Les liens financiers et BM sont facultatifs pour une analyse qualitative; une recommandation
 d'investissement doit etre rapprochee d'un Business Plan valide. Alerter si source superseded.
 Les documents, risques et actions restent des references externes mutables; figer les preuves
 dans un export versionne si necessaire. Les actions et risques du socle doivent etre rapproches
 par le backend; aucun transfert automatique pour eviter les doublons. Le lien action_id est par societe.
 Les 5 poids proposes (20/25/20/20/15%) sont modifiables en brouillon; la somme doit valoir 1.
 Score 1-5 : 1 tres defavorable, 5 tres favorable, y compris risque (5 = risque bien maitrise).
 Un score de 100% signifie note maximale selon les criteres, pas probabilite de succes.
 Seuils BCG a justifier par marche, et BCG uniquement si plusieurs DAS comparables. Si donnees
 manquantes, laisser NULL. Ne pas confondre part relative et part absolue, ni TAM et CA cible.
 Sources externes : retenir dates, methodes et perimetres. Taux en fractions (0.15=15%).
 Les estimations de VAN, CAPEX et BFR des options ne sont pas calculees ici : utiliser BP/financement.
 Les notes Porter et SWOT sont des jugements documentes. Score probabilite x impact ordinal,
 non une estimation de perte monetaire. Les options se classent par score, sans decision automatique.
 RECETTE (a executer sur PostgreSQL 15+):
 1. Installer migrations 01-05 sans erreur; verifier 18 axes et 144 questions.
 2. Creer dossier authentifie; verifier 144 reponses et 5 criteres; autre societe inaccessible.
 3. P1 non traite bloque soumission, N/A exige justification.
 4. Verifier sources financieres/BM, preuves documentaires et refus de document d'autre societe.
 5. Refus SAM>TAM, SOM>SAM, part >100%; ratio de marche NULL sur denominateur nul.
 6. Benchmark non comparable: ecarts NULL; VRIO incomplet; BCG sans donnees non classe.
 7. Porter: 5 forces distinctes; TOWS refuse dimension incompatible; tester options orphelines.
 8. Score option incomplet ou poids !=1 => NULL et soumission refusee; score complet correct.
 9. Refus auto-validation; contenu soumis non modifiable; revue independante.
 10. Approuve immuable; superseder ancien avant nouvelle approbation dans meme transaction.
 11. Verifier RLS, droits API, audit, sauvegarde et transactions concurrentes.
 12. Reconciliation des exports avec BP, risques, actions et reporting Power BI.
*/
-- SELECT * FROM atlas.v_st_dashboard WHERE company_code='S01' AND fiscal_year=2025;
-- SELECT * FROM atlas.v_st_question_detail WHERE company_code='S01' AND priority=1 AND coalesce(status,'todo')='todo';
-- SELECT * FROM atlas.v_st_option_ranking WHERE company_code='S01' ORDER BY dossier_id,option_rank;
-- SELECT * FROM atlas.v_st_bcg WHERE company_code='S01';
-- SELECT * FROM atlas.v_st_benchmark_gap WHERE assessment='unfavorable';
