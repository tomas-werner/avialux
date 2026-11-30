/* ATLAS FINANCE - Migration 04 : Business Model & Business Plan
 PostgreSQL 15+ / UTF-8. Installer après les migrations 01, 02 et 03.
 Analyse interne pour les SARL marocaines. Les seuils et priorités sont des propositions,
 non des normes légales. Montants MAD, fractions (0,15 = 15 %), années civiles.
 Aucune donnée financière fictive. Les zéros doivent être saisis explicitement.
 Réutilise le référentiel business_block (B01-B11), company, fiscal_period,
 financial_version, document, source_reference, app_user et les fonctions de sécurité.
 Les dossiers BM/BP versionnés ne modifient pas business_analysis ni forecast_scenario.
 Les projections intégrées simplifiées ci-dessous sont un espace de travail distinct;
 les liens facultatifs vers les modules existants servent à tracer les rapprochements.
 Ne jamais additionner ces projections aux prévisions du socle.
*/
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE bp_section (
 section_code text PRIMARY KEY, kind text NOT NULL CHECK(kind IN ('BM','BP')),
 label text NOT NULL, sort_order int NOT NULL, business_block_code text REFERENCES business_block,
 UNIQUE(kind,sort_order), UNIQUE(kind,section_code),
 CHECK((kind='BM')=(business_block_code IS NOT NULL))
);
CREATE TABLE bp_question (
 question_code text PRIMARY KEY, kind text NOT NULL, section_code text NOT NULL,
 sort_order int NOT NULL CHECK(sort_order>0), label text NOT NULL,
 priority int NOT NULL CHECK(priority BETWEEN 1 AND 3), evidence_expected text NOT NULL,
 FOREIGN KEY(kind,section_code) REFERENCES bp_section(kind,section_code),
 UNIQUE(section_code,sort_order), UNIQUE(kind,question_code)
);
INSERT INTO bp_section VALUES
('B01','BM','Segments de clientèle',1,'B01'),
('B02','BM','Proposition de valeur',2,'B02'),
('B03','BM','Canaux de distribution',3,'B03'),
('B04','BM','Relations clients',4,'B04'),
('B05','BM','Sources de revenus',5,'B05'),
('B06','BM','Ressources clés',6,'B06'),
('B07','BM','Activités clés',7,'B07'),
('B08','BM','Partenaires clés',8,'B08'),
('B09','BM','Structure des coûts',9,'B09'),
('B10','BM','Concentration et dépendances',10,'B10'),
('B11','BM','Croissance et résilience',11,'B11'),
('P01','BP','Résumé exécutif et objectifs',1,NULL),
('P02','BP','Historique et situation de départ',2,NULL),
('P03','BP','Marché et concurrence',3,NULL),
('P04','BP','Stratégie et plan commercial',4,NULL),
('P05','BP','Plan opérationnel',5,NULL),
('P06','BP','Organisation et ressources humaines',6,NULL),
('P07','BP','Hypothèses financières',7,NULL),
('P08','BP','Investissement et CAPEX',8,NULL),
('P09','BP','Prévisions intégrées',9,NULL),
('P10','BP','Financement et associés',10,NULL),
('P11','BP','Rentabilité et création de valeur',11,NULL),
('P12','BP','Scénarios et risques',12,NULL),
('P13','BP','Pilotage et décision',13,NULL);
INSERT INTO bp_question VALUES
('B01-01','BM','B01',1,'Typologie B2B/B2C/public',1,'Document, entretien daté ou mesure vérifiable : Typologie B2B/B2C/public'),
('B01-02','BM','B01',2,'Segments et besoins',1,'Document, entretien daté ou mesure vérifiable : Segments et besoins'),
('B01-03','BM','B01',3,'CA par segment',1,'Document, entretien daté ou mesure vérifiable : CA par segment'),
('B01-04','BM','B01',4,'CA par région',2,'Document, entretien daté ou mesure vérifiable : CA par région'),
('B01-05','BM','B01',5,'Top 5 clients',1,'Document, entretien daté ou mesure vérifiable : Top 5 clients'),
('B01-06','BM','B01',6,'Marge par client',2,'Document, entretien daté ou mesure vérifiable : Marge par client'),
('B01-07','BM','B01',7,'Fréquence et volumes',2,'Document, entretien daté ou mesure vérifiable : Fréquence et volumes'),
('B01-08','BM','B01',8,'Rétention',2,'Document, entretien daté ou mesure vérifiable : Rétention'),
('B01-09','BM','B01',9,'Impayés et délais',1,'Document, entretien daté ou mesure vérifiable : Impayés et délais'),
('B01-10','BM','B01',10,'Coût acquisition client',2,'Document, entretien daté ou mesure vérifiable : Coût acquisition client'),
('B02-01','BM','B02',1,'Produits et services',1,'Document, entretien daté ou mesure vérifiable : Produits et services'),
('B02-02','BM','B02',2,'Besoins satisfaits',1,'Document, entretien daté ou mesure vérifiable : Besoins satisfaits'),
('B02-03','BM','B02',3,'Positionnement prix',1,'Document, entretien daté ou mesure vérifiable : Positionnement prix'),
('B02-04','BM','B02',4,'Différenciation',2,'Document, entretien daté ou mesure vérifiable : Différenciation'),
('B02-05','BM','B02',5,'Avantages concurrentiels',2,'Document, entretien daté ou mesure vérifiable : Avantages concurrentiels'),
('B02-06','BM','B02',6,'Satisfaction et réclamations',2,'Document, entretien daté ou mesure vérifiable : Satisfaction et réclamations'),
('B02-07','BM','B02',7,'Innovation',2,'Document, entretien daté ou mesure vérifiable : Innovation'),
('B02-08','BM','B02',8,'Produits substituts',2,'Document, entretien daté ou mesure vérifiable : Produits substituts'),
('B02-09','BM','B02',9,'Politique tarifaire',2,'Document, entretien daté ou mesure vérifiable : Politique tarifaire'),
('B02-10','BM','B02',10,'Barrières à entrée',2,'Document, entretien daté ou mesure vérifiable : Barrières à entrée'),
('B03-01','BM','B03',1,'Vente directe',1,'Document, entretien daté ou mesure vérifiable : Vente directe'),
('B03-02','BM','B03',2,'Distributeurs et commissions',1,'Document, entretien daté ou mesure vérifiable : Distributeurs et commissions'),
('B03-03','BM','B03',3,'Points de vente',1,'Document, entretien daté ou mesure vérifiable : Points de vente'),
('B03-04','BM','B03',4,'Canal numérique',2,'Document, entretien daté ou mesure vérifiable : Canal numérique'),
('B03-05','BM','B03',5,'Couverture géographique',2,'Document, entretien daté ou mesure vérifiable : Couverture géographique'),
('B03-06','BM','B03',6,'Coûts et marge par canal',2,'Document, entretien daté ou mesure vérifiable : Coûts et marge par canal'),
('B03-07','BM','B03',7,'Conversion commerciale',2,'Document, entretien daté ou mesure vérifiable : Conversion commerciale'),
('B03-08','BM','B03',8,'Logistique et livraison',2,'Document, entretien daté ou mesure vérifiable : Logistique et livraison'),
('B04-01','BM','B04',1,'Contrats et renouvellement',1,'Document, entretien daté ou mesure vérifiable : Contrats et renouvellement'),
('B04-02','BM','B04',2,'Fidélisation',1,'Document, entretien daté ou mesure vérifiable : Fidélisation'),
('B04-03','BM','B04',3,'Service après-vente',1,'Document, entretien daté ou mesure vérifiable : Service après-vente'),
('B04-04','BM','B04',4,'Délais et conditions de règlement',2,'Document, entretien daté ou mesure vérifiable : Délais et conditions de règlement'),
('B04-05','BM','B04',5,'Réclamations',2,'Document, entretien daté ou mesure vérifiable : Réclamations'),
('B04-06','BM','B04',6,'Revenus récurrents',2,'Document, entretien daté ou mesure vérifiable : Revenus récurrents'),
('B04-07','BM','B04',7,'Risque perte contrats',2,'Document, entretien daté ou mesure vérifiable : Risque perte contrats'),
('B04-08','BM','B04',8,'CRM et suivi',2,'Document, entretien daté ou mesure vérifiable : CRM et suivi'),
('B05-01','BM','B05',1,'Ventes produits',1,'Document, entretien daté ou mesure vérifiable : Ventes produits'),
('B05-02','BM','B05',2,'Prestations de services',1,'Document, entretien daté ou mesure vérifiable : Prestations de services'),
('B05-03','BM','B05',3,'Revenus récurrents',1,'Document, entretien daté ou mesure vérifiable : Revenus récurrents'),
('B05-04','BM','B05',4,'Revenus ponctuels',2,'Document, entretien daté ou mesure vérifiable : Revenus ponctuels'),
('B05-05','BM','B05',5,'Prix unitaires',2,'Document, entretien daté ou mesure vérifiable : Prix unitaires'),
('B05-06','BM','B05',6,'Volumes',2,'Document, entretien daté ou mesure vérifiable : Volumes'),
('B05-07','BM','B05',7,'Mix produits',2,'Document, entretien daté ou mesure vérifiable : Mix produits'),
('B05-08','BM','B05',8,'Saisonnalité',2,'Document, entretien daté ou mesure vérifiable : Saisonnalité'),
('B05-09','BM','B05',9,'Carnet de commandes',2,'Document, entretien daté ou mesure vérifiable : Carnet de commandes'),
('B05-10','BM','B05',10,'Sensibilité prix et demande',2,'Document, entretien daté ou mesure vérifiable : Sensibilité prix et demande'),
('B06-01','BM','B06',1,'Trésorerie et autofinancement',1,'Document, entretien daté ou mesure vérifiable : Trésorerie et autofinancement'),
('B06-02','BM','B06',2,'CCA et capitaux propres',1,'Document, entretien daté ou mesure vérifiable : CCA et capitaux propres'),
('B06-03','BM','B06',3,'Compétences et effectifs',1,'Document, entretien daté ou mesure vérifiable : Compétences et effectifs'),
('B06-04','BM','B06',4,'Équipements',2,'Document, entretien daté ou mesure vérifiable : Équipements'),
('B06-05','BM','B06',5,'Immobilier',2,'Document, entretien daté ou mesure vérifiable : Immobilier'),
('B06-06','BM','B06',6,'Systèmes information',2,'Document, entretien daté ou mesure vérifiable : Systèmes information'),
('B06-07','BM','B06',7,'Marques et savoir-faire',2,'Document, entretien daté ou mesure vérifiable : Marques et savoir-faire'),
('B06-08','BM','B06',8,'Capacité productive et personnes clés',2,'Document, entretien daté ou mesure vérifiable : Capacité productive et personnes clés'),
('B07-01','BM','B07',1,'Approvisionnement',1,'Document, entretien daté ou mesure vérifiable : Approvisionnement'),
('B07-02','BM','B07',2,'Production ou prestation',1,'Document, entretien daté ou mesure vérifiable : Production ou prestation'),
('B07-03','BM','B07',3,'Commercialisation',1,'Document, entretien daté ou mesure vérifiable : Commercialisation'),
('B07-04','BM','B07',4,'Logistique',2,'Document, entretien daté ou mesure vérifiable : Logistique'),
('B07-05','BM','B07',5,'Gestion stocks',2,'Document, entretien daté ou mesure vérifiable : Gestion stocks'),
('B07-06','BM','B07',6,'Pilotage BFR',2,'Document, entretien daté ou mesure vérifiable : Pilotage BFR'),
('B07-07','BM','B07',7,'Qualité',2,'Document, entretien daté ou mesure vérifiable : Qualité'),
('B07-08','BM','B07',8,'Innovation et amélioration',2,'Document, entretien daté ou mesure vérifiable : Innovation et amélioration'),
('B07-09','BM','B07',9,'Sous-traitance',2,'Document, entretien daté ou mesure vérifiable : Sous-traitance'),
('B08-01','BM','B08',1,'Fournisseurs stratégiques',1,'Document, entretien daté ou mesure vérifiable : Fournisseurs stratégiques'),
('B08-02','BM','B08',2,'Sous-traitants',1,'Document, entretien daté ou mesure vérifiable : Sous-traitants'),
('B08-03','BM','B08',3,'Associés',1,'Document, entretien daté ou mesure vérifiable : Associés'),
('B08-04','BM','B08',4,'Sociétés liées',2,'Document, entretien daté ou mesure vérifiable : Sociétés liées'),
('B08-05','BM','B08',5,'Banques',2,'Document, entretien daté ou mesure vérifiable : Banques'),
('B08-06','BM','B08',6,'Distributeurs',2,'Document, entretien daté ou mesure vérifiable : Distributeurs'),
('B08-07','BM','B08',7,'Partenaires techniques',2,'Document, entretien daté ou mesure vérifiable : Partenaires techniques'),
('B08-08','BM','B08',8,'Assureurs',2,'Document, entretien daté ou mesure vérifiable : Assureurs'),
('B08-09','BM','B08',9,'Partenaires publics',2,'Document, entretien daté ou mesure vérifiable : Partenaires publics'),
('B09-01','BM','B09',1,'Charges fixes',1,'Document, entretien daté ou mesure vérifiable : Charges fixes'),
('B09-02','BM','B09',2,'Charges variables',1,'Document, entretien daté ou mesure vérifiable : Charges variables'),
('B09-03','BM','B09',3,'Charges directes',1,'Document, entretien daté ou mesure vérifiable : Charges directes'),
('B09-04','BM','B09',4,'Charges indirectes',2,'Document, entretien daté ou mesure vérifiable : Charges indirectes'),
('B09-05','BM','B09',5,'Masse salariale',2,'Document, entretien daté ou mesure vérifiable : Masse salariale'),
('B09-06','BM','B09',6,'Achats consommés',2,'Document, entretien daté ou mesure vérifiable : Achats consommés'),
('B09-07','BM','B09',7,'Charges externes',2,'Document, entretien daté ou mesure vérifiable : Charges externes'),
('B09-08','BM','B09',8,'Coût unitaire',2,'Document, entretien daté ou mesure vérifiable : Coût unitaire'),
('B09-09','BM','B09',9,'Coût distribution',2,'Document, entretien daté ou mesure vérifiable : Coût distribution'),
('B09-10','BM','B09',10,'Seuil de rentabilité',1,'Document, entretien daté ou mesure vérifiable : Seuil de rentabilité'),
('B09-11','BM','B09',11,'Marge sur coût variable',1,'Document, entretien daté ou mesure vérifiable : Marge sur coût variable'),
('B09-12','BM','B09',12,'Économies échelle',2,'Document, entretien daté ou mesure vérifiable : Économies échelle'),
('B10-01','BM','B10',1,'Dépendance clients',1,'Document, entretien daté ou mesure vérifiable : Dépendance clients'),
('B10-02','BM','B10',2,'Dépendance fournisseurs',1,'Document, entretien daté ou mesure vérifiable : Dépendance fournisseurs'),
('B10-03','BM','B10',3,'Dépendance gérant',1,'Document, entretien daté ou mesure vérifiable : Dépendance gérant'),
('B10-04','BM','B10',4,'Dépendance CCA',1,'Document, entretien daté ou mesure vérifiable : Dépendance CCA'),
('B10-05','BM','B10',5,'Intrants importés et devises',2,'Document, entretien daté ou mesure vérifiable : Intrants importés et devises'),
('B10-06','BM','B10',6,'Dépendance sociétés liées',2,'Document, entretien daté ou mesure vérifiable : Dépendance sociétés liées'),
('B10-07','BM','B10',7,'Risques de rupture et alternatives',2,'Document, entretien daté ou mesure vérifiable : Risques de rupture et alternatives'),
('B11-01','BM','B11',1,'Chaîne de valeur',1,'Document, entretien daté ou mesure vérifiable : Chaîne de valeur'),
('B11-02','BM','B11',2,'Unit economics',1,'Document, entretien daté ou mesure vérifiable : Unit economics'),
('B11-03','BM','B11',3,'Operating model',1,'Document, entretien daté ou mesure vérifiable : Operating model'),
('B11-04','BM','B11',4,'Revenue drivers',2,'Document, entretien daté ou mesure vérifiable : Revenue drivers'),
('B11-05','BM','B11',5,'Cost drivers',2,'Document, entretien daté ou mesure vérifiable : Cost drivers'),
('B11-06','BM','B11',6,'Scalabilité',2,'Document, entretien daté ou mesure vérifiable : Scalabilité'),
('B11-07','BM','B11',7,'Résilience',2,'Document, entretien daté ou mesure vérifiable : Résilience'),
('B11-08','BM','B11',8,'Cycle de conversion cash',2,'Document, entretien daté ou mesure vérifiable : Cycle de conversion cash'),
('B11-09','BM','B11',9,'Maturité et actions prioritaires',2,'Document, entretien daté ou mesure vérifiable : Maturité et actions prioritaires'),
('P01-01','BP','P01',1,'Contexte et historique',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Contexte et historique'),
('P01-02','BP','P01',2,'Objectifs SMART',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Objectifs SMART'),
('P01-03','BP','P01',3,'Périmètre société ou projet',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Périmètre société ou projet'),
('P01-04','BP','P01',4,'Horizon et calendrier',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Horizon et calendrier'),
('P01-05','BP','P01',5,'Proposition de décision',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Proposition de décision'),
('P01-06','BP','P01',6,'Indicateurs de succès',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Indicateurs de succès'),
('P02-01','BP','P02',1,'Version financière validée',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Version financière validée'),
('P02-02','BP','P02',2,'CA et marges historiques',1,'Hypothèse chiffrée, source, calcul ou décision documentée : CA et marges historiques'),
('P02-03','BP','P02',3,'CAF et flux de trésorerie',1,'Hypothèse chiffrée, source, calcul ou décision documentée : CAF et flux de trésorerie'),
('P02-04','BP','P02',4,'BFR et délais',2,'Hypothèse chiffrée, source, calcul ou décision documentée : BFR et délais'),
('P02-05','BP','P02',5,'Capitaux propres et CCA',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Capitaux propres et CCA'),
('P02-06','BP','P02',6,'Dette existante',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Dette existante'),
('P02-07','BP','P02',7,'Anomalies ou réserves',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Anomalies ou réserves'),
('P02-08','BP','P02',8,'Hypothèses de normalisation',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Hypothèses de normalisation'),
('P03-01','BP','P03',1,'Taille de marché et sources',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Taille de marché et sources'),
('P03-02','BP','P03',2,'Demande et tendances',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Demande et tendances'),
('P03-03','BP','P03',3,'Segments cibles',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Segments cibles'),
('P03-04','BP','P03',4,'Concurrents et prix',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Concurrents et prix'),
('P03-05','BP','P03',5,'Parts de marché et limites',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Parts de marché et limites'),
('P03-06','BP','P03',6,'Barrières à entrée',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Barrières à entrée'),
('P03-07','BP','P03',7,'Réglementation sectorielle',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Réglementation sectorielle'),
('P03-08','BP','P03',8,'SWOT et risques externes',2,'Hypothèse chiffrée, source, calcul ou décision documentée : SWOT et risques externes'),
('P04-01','BP','P04',1,'Objectifs par segment',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Objectifs par segment'),
('P04-02','BP','P04',2,'Prix et volumes',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Prix et volumes'),
('P04-03','BP','P04',3,'Mix produits',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Mix produits'),
('P04-04','BP','P04',4,'Canaux',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Canaux'),
('P04-05','BP','P04',5,'Plan marketing',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Plan marketing'),
('P04-06','BP','P04',6,'Carnet et pipeline',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Carnet et pipeline'),
('P04-07','BP','P04',7,'Taux de conversion',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Taux de conversion'),
('P04-08','BP','P04',8,'Saisonnalité',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Saisonnalité'),
('P04-09','BP','P04',9,'Politique de crédit client',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Politique de crédit client'),
('P05-01','BP','P05',1,'Capacité installée',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Capacité installée'),
('P05-02','BP','P05',2,'Capacité requise',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Capacité requise'),
('P05-03','BP','P05',3,'Processus',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Processus'),
('P05-04','BP','P05',4,'Achats et fournisseurs',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Achats et fournisseurs'),
('P05-05','BP','P05',5,'Stocks et logistique',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Stocks et logistique'),
('P05-06','BP','P05',6,'Qualité',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Qualité'),
('P05-07','BP','P05',7,'Sous-traitance',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Sous-traitance'),
('P05-08','BP','P05',8,'Calendrier opérationnel',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Calendrier opérationnel'),
('P05-09','BP','P05',9,'Goulots et continuité',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Goulots et continuité'),
('P06-01','BP','P06',1,'Organigramme',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Organigramme'),
('P06-02','BP','P06',2,'Besoins effectifs',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Besoins effectifs'),
('P06-03','BP','P06',3,'Recrutement',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Recrutement'),
('P06-04','BP','P06',4,'Masse salariale',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Masse salariale'),
('P06-05','BP','P06',5,'Compétences clés',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Compétences clés'),
('P06-06','BP','P06',6,'Gouvernance et responsabilités',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Gouvernance et responsabilités'),
('P06-07','BP','P06',7,'Dépendance personnes clés',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Dépendance personnes clés'),
('P07-01','BP','P07',1,'Prix et volumes',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Prix et volumes'),
('P07-02','BP','P07',2,'Inflation des coûts',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Inflation des coûts'),
('P07-03','BP','P07',3,'Charges fixes et variables',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Charges fixes et variables'),
('P07-04','BP','P07',4,'Délai clients',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Délai clients'),
('P07-05','BP','P07',5,'Délai fournisseurs',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Délai fournisseurs'),
('P07-06','BP','P07',6,'Rotation stocks',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Rotation stocks'),
('P07-07','BP','P07',7,'Fiscalité applicable et sources',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Fiscalité applicable et sources'),
('P07-08','BP','P07',8,'Amortissements',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Amortissements'),
('P07-09','BP','P07',9,'Saisonnalité cash',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Saisonnalité cash'),
('P07-10','BP','P07',10,'Hypothèses sourcées et datées',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Hypothèses sourcées et datées'),
('P08-01','BP','P08',1,'CAPEX initial',1,'Hypothèse chiffrée, source, calcul ou décision documentée : CAPEX initial'),
('P08-02','BP','P08',2,'CAPEX maintenance',1,'Hypothèse chiffrée, source, calcul ou décision documentée : CAPEX maintenance'),
('P08-03','BP','P08',3,'CAPEX croissance',1,'Hypothèse chiffrée, source, calcul ou décision documentée : CAPEX croissance'),
('P08-04','BP','P08',4,'Devis et coûts',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Devis et coûts'),
('P08-05','BP','P08',5,'Calendrier décaissements',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Calendrier décaissements'),
('P08-06','BP','P08',6,'Durée utile',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Durée utile'),
('P08-07','BP','P08',7,'Valeur résiduelle',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Valeur résiduelle'),
('P08-08','BP','P08',8,'Dépassements et contingence',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Dépassements et contingence'),
('P08-09','BP','P08',9,'Gains incrémentaux',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Gains incrémentaux'),
('P09-01','BP','P09',1,'CPC prévisionnel',1,'Hypothèse chiffrée, source, calcul ou décision documentée : CPC prévisionnel'),
('P09-02','BP','P09',2,'Bilan prévisionnel',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Bilan prévisionnel'),
('P09-03','BP','P09',3,'Flux de trésorerie',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Flux de trésorerie'),
('P09-04','BP','P09',4,'Budget mensuel',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Budget mensuel'),
('P09-05','BP','P09',5,'Plan financement',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Plan financement'),
('P09-06','BP','P09',6,'BFR prévisionnel',1,'Hypothèse chiffrée, source, calcul ou décision documentée : BFR prévisionnel'),
('P09-07','BP','P09',7,'Continuité des soldes',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Continuité des soldes'),
('P09-08','BP','P09',8,'Rapprochement des états',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Rapprochement des états'),
('P09-09','BP','P09',9,'Contrôle des hypothèses',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Contrôle des hypothèses'),
('P10-01','BP','P10',1,'Autofinancement',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Autofinancement'),
('P10-02','BP','P10',2,'Apports capital',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Apports capital'),
('P10-03','BP','P10',3,'CCA et conditions',1,'Hypothèse chiffrée, source, calcul ou décision documentée : CCA et conditions'),
('P10-04','BP','P10',4,'Remboursements CCA',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Remboursements CCA'),
('P10-05','BP','P10',5,'Dette bancaire éventuelle',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Dette bancaire éventuelle'),
('P10-06','BP','P10',6,'Crédit-bail et autres options',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Crédit-bail et autres options'),
('P10-07','BP','P10',7,'Échéancier et coût',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Échéancier et coût'),
('P10-08','BP','P10',8,'Garanties et clauses',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Garanties et clauses'),
('P10-09','BP','P10',9,'Cash minimum',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Cash minimum'),
('P10-10','BP','P10',10,'Appétence risque',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Appétence risque'),
('P10-11','BP','P10',11,'Comparaison des options',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Comparaison des options'),
('P11-01','BP','P11',1,'Marge contributive',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Marge contributive'),
('P11-02','BP','P11',2,'Seuil de rentabilité',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Seuil de rentabilité'),
('P11-03','BP','P11',3,'Marge de sécurité',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Marge de sécurité'),
('P11-04','BP','P11',4,'VAN',2,'Hypothèse chiffrée, source, calcul ou décision documentée : VAN'),
('P11-05','BP','P11',5,'TRI',2,'Hypothèse chiffrée, source, calcul ou décision documentée : TRI'),
('P11-06','BP','P11',6,'Payback',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Payback'),
('P11-07','BP','P11',7,'ROIC',2,'Hypothèse chiffrée, source, calcul ou décision documentée : ROIC'),
('P11-08','BP','P11',8,'Coût du capital',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Coût du capital'),
('P11-09','BP','P11',9,'Analyse incrémentale',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Analyse incrémentale'),
('P11-10','BP','P11',10,'Alternatives sans projet',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Alternatives sans projet'),
('P12-01','BP','P12',1,'Central',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Central'),
('P12-02','BP','P12',2,'Prudent',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Prudent'),
('P12-03','BP','P12',3,'Favorable',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Favorable'),
('P12-04','BP','P12',4,'Choc CA',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Choc CA'),
('P12-05','BP','P12',5,'Choc marge',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Choc marge'),
('P12-06','BP','P12',6,'Choc DSO',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Choc DSO'),
('P12-07','BP','P12',7,'Choc CAPEX',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Choc CAPEX'),
('P12-08','BP','P12',8,'Retrait CCA',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Retrait CCA'),
('P12-09','BP','P12',9,'Risque taux si applicable',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Risque taux si applicable'),
('P12-10','BP','P12',10,'Stress combiné',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Stress combiné'),
('P12-11','BP','P12',11,'Reverse stress test',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Reverse stress test'),
('P12-12','BP','P12',12,'Plan de mitigation',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Plan de mitigation'),
('P13-01','BP','P13',1,'Jalons',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Jalons'),
('P13-02','BP','P13',2,'Responsables',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Responsables'),
('P13-03','BP','P13',3,'Budget versus réel',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Budget versus réel'),
('P13-04','BP','P13',4,'KPI et seuils',2,'Hypothèse chiffrée, source, calcul ou décision documentée : KPI et seuils'),
('P13-05','BP','P13',5,'Plan action',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Plan action'),
('P13-06','BP','P13',6,'Conditions de lancement',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Conditions de lancement'),
('P13-07','BP','P13',7,'Décision motivée',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Décision motivée'),
('P13-08','BP','P13',8,'Validation associés',1,'Hypothèse chiffrée, source, calcul ou décision documentée : Validation associés'),
('P13-09','BP','P13',9,'Revue périodique',2,'Hypothèse chiffrée, source, calcul ou décision documentée : Revue périodique');

-- DOSSIERS, REPONSES, SOURCES, INDICATEURS HISTORIQUES
CREATE TABLE bp_dossier (
 dossier_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year int NOT NULL,
 kind text NOT NULL CHECK(kind IN ('BM','BP')),
 title text NOT NULL CHECK(btrim(title)<>''), scope_key text NOT NULL DEFAULT 'company',
 version_no int NOT NULL CHECK(version_no>0),
 status review_status NOT NULL DEFAULT 'draft',
 base_version_id bigint, model_dossier_id bigint,
 start_year int, horizon_years int,
 prepared_by bigint NOT NULL REFERENCES app_user,
 submitted_at timestamptz, reviewed_by bigint REFERENCES app_user, reviewed_at timestamptz,
 conclusion text, decision text CHECK(decision IN ('go','conditional','defer','no_go')),
 created_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(company_code,fiscal_year,kind,scope_key,version_no),
 UNIQUE(company_code,dossier_id), UNIQUE(company_code,dossier_id,kind),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 FOREIGN KEY(company_code,base_version_id) REFERENCES financial_version(company_code,version_id),
 FOREIGN KEY(company_code,model_dossier_id) REFERENCES bp_dossier(company_code,dossier_id),
 CHECK(reviewed_by IS NULL OR reviewed_by<>prepared_by),
 CHECK((kind='BM' AND start_year IS NULL AND horizon_years IS NULL AND model_dossier_id IS NULL)
 OR (kind='BP' AND start_year IS NOT NULL AND start_year=fiscal_year+1 AND horizon_years BETWEEN 3 AND 5 AND horizon_years IS NOT NULL))
);
CREATE UNIQUE INDEX bp_one_approved ON bp_dossier(company_code,fiscal_year,kind,scope_key) WHERE status='approved';
CREATE TABLE bp_answer (
 company_code text NOT NULL, dossier_id bigint NOT NULL, kind text NOT NULL,
 question_code text NOT NULL, status text NOT NULL DEFAULT 'todo' CHECK(status IN ('todo','answered','na')),
 finding text, source_note text, source_id bigint REFERENCES source_reference,
 numeric_value numeric, unit text, risk_opportunity text, recommendation text, na_reason text,
 PRIMARY KEY(dossier_id,question_code), UNIQUE(company_code,dossier_id,question_code),
 FOREIGN KEY(company_code,dossier_id,kind) REFERENCES bp_dossier(company_code,dossier_id,kind),
 FOREIGN KEY(kind,question_code) REFERENCES bp_question(kind,question_code),
 CHECK(status<>'answered' OR (nullif(btrim(finding),'') IS NOT NULL AND nullif(btrim(source_note),'') IS NOT NULL)),
 CHECK(status<>'na' OR nullif(btrim(na_reason),'') IS NOT NULL)
);
CREATE TABLE bp_evidence (
 company_code text NOT NULL,dossier_id bigint NOT NULL,question_code text NOT NULL,document_id bigint NOT NULL,
 page_or_range text, notes text, PRIMARY KEY(dossier_id,question_code,document_id),
 FOREIGN KEY(company_code,dossier_id,question_code) REFERENCES bp_answer(company_code,dossier_id,question_code),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE bp_model_metrics (
 company_code text NOT NULL,dossier_id bigint PRIMARY KEY,
 revenue_ht mad CHECK(revenue_ht>=0), recurring_revenue mad CHECK(recurring_revenue>=0),
 merchandise_sales mad CHECK(merchandise_sales>=0), trade_margin mad, variable_cost mad CHECK(variable_cost>=0),
 fixed_cost mad CHECK(fixed_cost>=0), ebe mad, value_added mad,
 top5_customer_revenue mad CHECK(top5_customer_revenue>=0), total_purchases mad CHECK(total_purchases>=0),
 top5_supplier_purchases mad CHECK(top5_supplier_purchases>=0),
 average_staff numeric CHECK(average_staff>=0), output_volume numeric CHECK(output_volume>=0),
 available_capacity numeric CHECK(available_capacity>=0), capacity_unit text,
 starting_customers int CHECK(starting_customers>=0), retained_customers int CHECK(retained_customers>=0),
 new_customers int CHECK(new_customers>=0), acquisition_cost mad CHECK(acquisition_cost>=0),
 dso_days numeric CHECK(dso_days>=0), dio_days numeric CHECK(dio_days>=0), dpo_days numeric CHECK(dpo_days>=0),
 source_note text NOT NULL CHECK(btrim(source_note)<>''),
 FOREIGN KEY(company_code,dossier_id) REFERENCES bp_dossier(company_code,dossier_id),
 CHECK(recurring_revenue<=revenue_ht), CHECK(top5_customer_revenue<=revenue_ht),
 CHECK(top5_supplier_purchases<=total_purchases), CHECK(retained_customers<=starting_customers)
);
CREATE VIEW v_bp_model_kpis WITH (security_invoker=true) AS
WITH m AS (SELECT x.*, revenue_ht-variable_cost AS contribution,
 (revenue_ht-variable_cost)/NULLIF(revenue_ht,0) AS contribution_rate FROM bp_model_metrics x),
b AS (SELECT m.*,CASE WHEN contribution_rate>0 THEN fixed_cost/contribution_rate END AS breakeven_revenue FROM m)
SELECT b.*, d.fiscal_year, d.status,
 trade_margin/NULLIF(merchandise_sales,0) AS trade_margin_rate, ebe/NULLIF(revenue_ht,0) AS ebe_margin,
 recurring_revenue/NULLIF(revenue_ht,0) AS recurring_rate,
 top5_customer_revenue/NULLIF(revenue_ht,0) AS top5_customer_rate,
 top5_supplier_purchases/NULLIF(total_purchases,0) AS top5_supplier_rate,
 revenue_ht/NULLIF(average_staff,0) AS revenue_per_staff, value_added/NULLIF(average_staff,0) AS va_per_staff,
 output_volume/NULLIF(available_capacity,0) AS utilisation_rate,
 retained_customers::numeric/NULLIF(starting_customers,0) AS retention_rate,
 acquisition_cost/NULLIF(new_customers,0) AS cac,
 (revenue_ht-breakeven_revenue)/NULLIF(revenue_ht,0) AS safety_margin,
 dso_days+dio_days-dpo_days AS cash_conversion_days,
 CASE WHEN f.revenue_ht>0 THEN revenue_ht/f.revenue_ht-1 END AS revenue_growth_vs_prior,
 revenue_ht-cur.revenue_ht AS revenue_gap_vs_base, ebe-cur.ebe AS ebe_gap_vs_base
FROM b JOIN bp_dossier d USING(company_code,dossier_id)
LEFT JOIN v_approved_financial f ON d.scope_key='company' AND f.company_code=d.company_code AND f.fiscal_year=d.fiscal_year-1
LEFT JOIN financial_snapshot cur ON d.scope_key='company' AND cur.company_code=d.company_code AND cur.version_id=d.base_version_id;

-- PLAN : scénarios versionnés par dossier; liaison optionnelle aux scénarios existants.
CREATE TABLE bp_scenario (
 scenario_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL,dossier_id bigint NOT NULL, kind text NOT NULL DEFAULT 'BP' CHECK(kind='BP'),
 scenario_name text NOT NULL, scenario_type text NOT NULL CHECK(scenario_type IN ('central','prudent','favorable','stress','custom')),
 linked_forecast_id bigint, assumptions text NOT NULL CHECK(btrim(assumptions)<>''),
 UNIQUE(company_code,dossier_id,scenario_id), UNIQUE(dossier_id,scenario_name),
 FOREIGN KEY(company_code,dossier_id,kind) REFERENCES bp_dossier(company_code,dossier_id,kind),
 FOREIGN KEY(company_code,linked_forecast_id) REFERENCES forecast_scenario(company_code,scenario_id)
);
CREATE UNIQUE INDEX bp_scenario_baseline_unique ON bp_scenario(dossier_id,scenario_type)
 WHERE scenario_type IN ('central','prudent','favorable');
CREATE TABLE bp_assumption (
 assumption_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,
 fiscal_year int, driver_code text NOT NULL, description text NOT NULL,
 value_numeric numeric, unit text, source_note text NOT NULL CHECK(btrim(source_note)<>''),
 source_id bigint REFERENCES source_reference, evidence_date date NOT NULL, uncertainty_note text,
 FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES bp_scenario(company_code,dossier_id,scenario_id),
 UNIQUE NULLS NOT DISTINCT (scenario_id,fiscal_year,driver_code)
);
-- Une ligne annuelle entièrement renseignée; aucune valeur zéro par défaut.
-- Charges et produits : HT. Autres flux cash signés. BFR = exploitation uniquement.
-- Encaisse nette négative = besoin de financement non couvert, pas un actif négatif publié.
CREATE TABLE bp_year (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,fiscal_year int NOT NULL,
 revenue_ht mad NOT NULL CHECK(revenue_ht>=0), variable_cost mad NOT NULL CHECK(variable_cost>=0),
 fixed_cost mad NOT NULL CHECK(fixed_cost>=0), other_operating_net mad NOT NULL,
 depreciation mad NOT NULL CHECK(depreciation>=0), other_operating_accrual_net mad NOT NULL,
 financial_result_net mad NOT NULL, noncurrent_result_net mad NOT NULL, tax_expense mad NOT NULL CHECK(tax_expense>=0),
 opening_cash mad NOT NULL, opening_bfr mad NOT NULL,
 closing_inventory mad NOT NULL CHECK(closing_inventory>=0), closing_operating_receivables mad NOT NULL CHECK(closing_operating_receivables>=0),
 closing_operating_payables mad NOT NULL CHECK(closing_operating_payables>=0),
 opening_fixed_assets mad NOT NULL CHECK(opening_fixed_assets>=0), capex mad NOT NULL CHECK(capex>=0),
 disposal_book_value mad NOT NULL CHECK(disposal_book_value>=0), other_fixed_asset_movement mad NOT NULL,
 disposal_cash mad NOT NULL CHECK(disposal_cash>=0), closing_other_net_assets mad NOT NULL,
 cash_taxes mad NOT NULL CHECK(cash_taxes>=0), other_operating_cash mad NOT NULL, other_investing_cash mad NOT NULL,
 opening_equity mad NOT NULL, equity_injection mad NOT NULL CHECK(equity_injection>=0), dividends mad NOT NULL CHECK(dividends>=0), other_equity_movement mad NOT NULL,
 opening_bank_debt mad NOT NULL CHECK(opening_bank_debt>=0), new_bank_debt mad NOT NULL CHECK(new_bank_debt>=0), bank_principal mad NOT NULL CHECK(bank_principal>=0),
 bank_interest_paid mad NOT NULL CHECK(bank_interest_paid>=0), bank_fees_paid mad NOT NULL CHECK(bank_fees_paid>=0),
 opening_cca mad NOT NULL CHECK(opening_cca>=0), cca_injection mad NOT NULL CHECK(cca_injection>=0), cca_withdrawal mad NOT NULL CHECK(cca_withdrawal>=0), cca_interest_paid mad NOT NULL CHECK(cca_interest_paid>=0),
 other_financing_cash mad NOT NULL, cash_floor mad NOT NULL CHECK(cash_floor>=0),
 assumptions_note text NOT NULL CHECK(btrim(assumptions_note)<>''),
 PRIMARY KEY(scenario_id,fiscal_year), UNIQUE(company_code,dossier_id,scenario_id,fiscal_year),
 FOREIGN KEY(company_code,dossier_id,scenario_id) REFERENCES bp_scenario(company_code,dossier_id,scenario_id),
 CHECK(opening_fixed_assets+capex-depreciation-disposal_book_value+other_fixed_asset_movement>=0),
 CHECK(opening_bank_debt+new_bank_debt>=bank_principal), CHECK(opening_cca+cca_injection>=cca_withdrawal)
);
CREATE TABLE bp_revenue_driver (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,fiscal_year int NOT NULL,
 stream_code text NOT NULL, stream_label text NOT NULL, segment text, channel text, unit text NOT NULL,
 quantity numeric NOT NULL CHECK(quantity>=0), net_price_ht numeric NOT NULL CHECK(net_price_ht>=0),
 source_note text NOT NULL CHECK(btrim(source_note)<>''),
 revenue_ht mad GENERATED ALWAYS AS (round(quantity*net_price_ht,2)) STORED,
 PRIMARY KEY(scenario_id,fiscal_year,stream_code),
 FOREIGN KEY(company_code,dossier_id,scenario_id,fiscal_year) REFERENCES bp_year(company_code,dossier_id,scenario_id,fiscal_year)
);
-- Budget mensuel de trésorerie directe : première année obligatoire à la soumission.
CREATE TABLE bp_month (
 company_code text NOT NULL,dossier_id bigint NOT NULL,scenario_id bigint NOT NULL,fiscal_year int NOT NULL,
 month_no int NOT NULL CHECK(month_no BETWEEN 1 AND 12), opening_cash mad NOT NULL,
 operating_receipts mad NOT NULL CHECK(operating_receipts>=0), operating_payments mad NOT NULL CHECK(operating_payments>=0),
 tax_payments mad NOT NULL CHECK(tax_payments>=0), capex mad NOT NULL CHECK(capex>=0), disposal_cash mad NOT NULL CHECK(disposal_cash>=0),
 equity_injection mad NOT NULL CHECK(equity_injection>=0), cca_injection mad NOT NULL CHECK(cca_injection>=0), bank_draws mad NOT NULL CHECK(bank_draws>=0),
 bank_service mad NOT NULL CHECK(bank_service>=0), cca_service mad NOT NULL CHECK(cca_service>=0), dividends mad NOT NULL CHECK(dividends>=0),
 other_net_cash mad NOT NULL, cash_floor mad NOT NULL CHECK(cash_floor>=0), notes text,
 PRIMARY KEY(scenario_id,fiscal_year,month_no),
 FOREIGN KEY(company_code,dossier_id,scenario_id,fiscal_year) REFERENCES bp_year(company_code,dossier_id,scenario_id,fiscal_year)
);
CREATE TABLE bp_project_link (
 company_code text NOT NULL,dossier_id bigint NOT NULL, project_id bigint NOT NULL,
 incremental_scope text NOT NULL, decision_note text,
 PRIMARY KEY(dossier_id,project_id), FOREIGN KEY(company_code,dossier_id) REFERENCES bp_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,project_id) REFERENCES investment_project(company_code,project_id)
);
CREATE TABLE bp_milestone (
 milestone_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL,dossier_id bigint NOT NULL,title text NOT NULL, owner_id bigint REFERENCES app_user,
 due_date date, kpi_code text, baseline numeric,target numeric,unit text, action_id bigint,
 notes text, FOREIGN KEY(company_code,dossier_id) REFERENCES bp_dossier(company_code,dossier_id),
 FOREIGN KEY(company_code,action_id) REFERENCES action_plan(company_code,action_id)
);

-- CALCULS ET CONTRÔLES : conventions explicites, pas de remplacement des états CGNC.
CREATE VIEW v_bp_year_projection WITH (security_invoker=true) AS
WITH b AS (SELECT y.*,revenue_ht-variable_cost AS contribution,
 revenue_ht-variable_cost-fixed_cost+other_operating_net AS ebitda_proxy,
 closing_inventory+closing_operating_receivables-closing_operating_payables AS closing_bfr,
 opening_fixed_assets+capex-depreciation-disposal_book_value+other_fixed_asset_movement AS closing_fixed_assets,
 opening_bank_debt+new_bank_debt-bank_principal AS closing_bank_debt,
 opening_cca+cca_injection-cca_withdrawal AS closing_cca,
 bank_principal+bank_interest_paid+bank_fees_paid AS bank_service,
 cca_withdrawal+cca_interest_paid AS cca_service FROM bp_year y),
c AS (SELECT b.*,ebitda_proxy-depreciation+other_operating_accrual_net AS operating_result,
 ebitda_proxy-depreciation+other_operating_accrual_net+financial_result_net+noncurrent_result_net-tax_expense AS net_income,
 closing_bfr-opening_bfr AS change_bfr,
 ebitda_proxy-cash_taxes-(closing_bfr-opening_bfr)+other_operating_cash AS operating_cash_before_interest,
 -capex+disposal_cash+other_investing_cash AS investing_cash,
 equity_injection+cca_injection+new_bank_debt-bank_service-cca_service-dividends+other_financing_cash AS financing_cash_after_interest
 FROM b),
e AS (SELECT c.*, opening_equity+net_income+equity_injection-dividends+other_equity_movement AS closing_equity,
 opening_cash+operating_cash_before_interest+investing_cash+financing_cash_after_interest AS closing_cash,
 operating_cash_before_interest-capex AS cfads_proxy,
 CASE WHEN contribution>0 AND revenue_ht>0 THEN fixed_cost/(contribution/revenue_ht) END AS breakeven_revenue FROM c),
r AS (SELECT scenario_id,fiscal_year,count(*) AS revenue_lines,sum(revenue_ht) AS driver_revenue FROM bp_revenue_driver GROUP BY scenario_id,fiscal_year)
SELECT e.*, ebitda_proxy/NULLIF(revenue_ht,0) AS ebitda_margin,
 net_income/NULLIF(revenue_ht,0) AS net_margin, contribution/NULLIF(revenue_ht,0) AS contribution_rate,
 (revenue_ht-breakeven_revenue)/NULLIF(revenue_ht,0) AS safety_margin,
 cfads_proxy/NULLIF(bank_service,0) AS dscr_bank_proxy,
 cfads_proxy/NULLIF(bank_service+cca_service,0) AS dscr_all_proxy,
 closing_cash-cash_floor AS cash_headroom, greatest(0,cash_floor-closing_cash) AS funding_gap,
 closing_fixed_assets+closing_bfr+closing_other_net_assets+closing_cash-closing_equity-closing_bank_debt-closing_cca AS condensed_balance_gap,
 revenue_ht-r.driver_revenue AS revenue_driver_gap, r.revenue_lines,
 opening_cash-lag(closing_cash) OVER w AS cash_continuity_gap,
 opening_bfr-lag(closing_bfr) OVER w AS bfr_continuity_gap,
 opening_equity-lag(closing_equity) OVER w AS equity_continuity_gap,
 opening_fixed_assets-lag(closing_fixed_assets) OVER w AS assets_continuity_gap,
 opening_bank_debt-lag(closing_bank_debt) OVER w AS debt_continuity_gap,
 opening_cca-lag(closing_cca) OVER w AS cca_continuity_gap,
 revenue_ht/NULLIF(lag(revenue_ht) OVER w,0)-1 AS revenue_growth
FROM e LEFT JOIN r USING(scenario_id,fiscal_year)
WINDOW w AS (PARTITION BY e.scenario_id ORDER BY e.fiscal_year);
CREATE VIEW v_bp_month_cash WITH (security_invoker=true) AS
WITH m AS (SELECT x.*,operating_receipts-operating_payments-tax_payments-capex+disposal_cash+
 equity_injection+cca_injection+bank_draws-bank_service-cca_service-dividends+other_net_cash AS cash_change FROM bp_month x),
b AS (SELECT m.*,opening_cash+cash_change AS closing_cash FROM m)
SELECT b.*,closing_cash-cash_floor AS cash_headroom,
 greatest(0,cash_floor-closing_cash) AS funding_gap,
 opening_cash-lag(closing_cash) OVER(PARTITION BY scenario_id ORDER BY fiscal_year,month_no) AS continuity_gap
FROM b;
CREATE VIEW v_bp_month_reconciliation WITH (security_invoker=true) AS
SELECT y.company_code,y.dossier_id,y.scenario_id,y.fiscal_year,count(m.month_no) AS month_count,
 min(m.cash_headroom) AS minimum_cash_headroom,max(m.funding_gap) AS maximum_funding_gap,
 max(abs(m.continuity_gap)) FILTER(WHERE m.month_no>1) AS max_continuity_gap,
 max(m.opening_cash) FILTER(WHERE m.month_no=1)-y.opening_cash AS opening_gap,
 max(m.closing_cash) FILTER(WHERE m.month_no=12)-y.closing_cash AS closing_gap,
 sum(m.capex)-y.capex AS capex_gap,sum(m.tax_payments)-y.cash_taxes AS tax_gap,
 sum(m.equity_injection)-y.equity_injection AS equity_gap,sum(m.cca_injection)-y.cca_injection AS cca_gap,
 sum(m.bank_draws)-y.new_bank_debt AS debt_gap,sum(m.bank_service)-y.bank_service AS bank_service_gap,
 sum(m.cca_service)-y.cca_service AS cca_service_gap,sum(m.dividends)-y.dividends AS dividend_gap,
 sum(m.disposal_cash)-y.disposal_cash AS disposal_gap,
 sum(m.operating_receipts-m.operating_payments-m.tax_payments+m.other_net_cash)-
 (y.operating_cash_before_interest+y.other_investing_cash+y.other_financing_cash) AS other_cash_gap
FROM v_bp_year_projection y LEFT JOIN v_bp_month_cash m USING(company_code,dossier_id,scenario_id,fiscal_year)
GROUP BY y.company_code,y.dossier_id,y.scenario_id,y.fiscal_year,y.opening_cash,y.closing_cash,y.capex,y.cash_taxes,
 y.equity_injection,y.cca_injection,y.new_bank_debt,y.bank_service,y.cca_service,y.dividends,y.disposal_cash,
 y.operating_cash_before_interest,y.other_investing_cash,y.other_financing_cash;
CREATE VIEW v_bp_year_control WITH (security_invoker=true) AS
SELECT y.*, CASE WHEN y.fiscal_year NOT BETWEEN d.start_year AND d.start_year+d.horizon_years-1 THEN false
 WHEN abs(y.condensed_balance_gap)>0.01 OR coalesce(abs(y.revenue_driver_gap),1)>0.01 THEN false
 WHEN y.fiscal_year>d.start_year AND (y.cash_continuity_gap IS NULL OR greatest(abs(y.cash_continuity_gap),abs(y.bfr_continuity_gap),
 abs(y.equity_continuity_gap),abs(y.assets_continuity_gap),abs(y.debt_continuity_gap),abs(y.cca_continuity_gap))>0.01) THEN false
 WHEN y.fiscal_year=d.start_year AND (r.month_count<>12 OR greatest(abs(r.opening_gap),abs(r.closing_gap),abs(r.max_continuity_gap),abs(r.capex_gap),
 abs(r.tax_gap),abs(r.equity_gap),abs(r.cca_gap),abs(r.debt_gap),abs(r.bank_service_gap),abs(r.cca_service_gap),abs(r.dividend_gap),abs(r.disposal_gap),abs(r.other_cash_gap))>0.01) THEN false
 ELSE true END AS control_pass
FROM v_bp_year_projection y JOIN bp_dossier d USING(company_code,dossier_id)
JOIN v_bp_month_reconciliation r ON r.company_code=y.company_code AND r.dossier_id=y.dossier_id AND r.scenario_id=y.scenario_id AND r.fiscal_year=y.fiscal_year;
CREATE VIEW v_bp_scenario_dashboard WITH (security_invoker=true) AS
SELECT s.company_code,s.dossier_id,s.scenario_id,s.scenario_name,s.scenario_type,d.start_year,d.horizon_years,
 count(y.fiscal_year) AS years_entered,count(*) FILTER(WHERE y.control_pass) AS years_pass,
 count(*) FILTER(WHERE NOT y.control_pass) AS years_failed,
 min(y.cash_headroom) AS minimum_annual_headroom,min(y.dscr_bank_proxy) AS minimum_bank_dscr,
 min(y.dscr_all_proxy) AS minimum_all_funding_dscr,max(y.funding_gap) AS maximum_annual_gap,
 min(r.minimum_cash_headroom) AS minimum_monthly_headroom,max(r.maximum_funding_gap) AS maximum_monthly_gap,
 max(y.revenue_ht) FILTER(WHERE y.fiscal_year=d.start_year+d.horizon_years-1) AS terminal_revenue,
 max(y.net_income) FILTER(WHERE y.fiscal_year=d.start_year+d.horizon_years-1) AS terminal_net_income,
 count(y.fiscal_year)=d.horizon_years AND count(*) FILTER(WHERE y.control_pass)=d.horizon_years AS technically_complete
FROM bp_scenario s JOIN bp_dossier d USING(company_code,dossier_id)
LEFT JOIN v_bp_year_control y USING(company_code,dossier_id,scenario_id)
LEFT JOIN v_bp_month_reconciliation r ON r.company_code=y.company_code AND r.dossier_id=y.dossier_id AND r.scenario_id=y.scenario_id AND r.fiscal_year=y.fiscal_year
GROUP BY s.company_code,s.dossier_id,s.scenario_id,s.scenario_name,s.scenario_type,d.start_year,d.horizon_years;
CREATE VIEW v_bp_question_detail WITH (security_invoker=true) AS
SELECT a.*,d.fiscal_year,d.status AS dossier_status,q.section_code,s.label AS section_label,s.sort_order AS section_order,
 q.label AS question_label,q.priority,q.sort_order AS question_order,q.evidence_expected
FROM bp_answer a JOIN bp_dossier d USING(company_code,dossier_id,kind)
JOIN bp_question q USING(kind,question_code) JOIN bp_section s USING(kind,section_code);
CREATE VIEW v_bp_section_progress WITH (security_invoker=true) AS
SELECT company_code,dossier_id,kind,fiscal_year,section_code,section_label,section_order,
 count(*) AS total_questions,count(*) FILTER(WHERE status='na') AS not_applicable,
 count(*) FILTER(WHERE status='answered') AS answered,
 count(*) FILTER(WHERE priority=1 AND status='todo') AS missing_p1,
 100.0*count(*) FILTER(WHERE status='answered')/NULLIF(count(*) FILTER(WHERE status<>'na'),0) AS completion_pct
FROM v_bp_question_detail GROUP BY company_code,dossier_id,kind,fiscal_year,section_code,section_label,section_order;
CREATE VIEW v_bp_dossier_dashboard WITH (security_invoker=true) AS
SELECT d.company_code,d.fiscal_year,d.dossier_id,d.kind,d.title,d.scope_key,d.version_no,d.status,d.decision,
 q.total_questions,q.answered,q.not_applicable,q.missing_p1,q.completion_pct,
 s.scenario_count,s.complete_scenarios,s.min_monthly_headroom,s.max_funding_gap
FROM bp_dossier d LEFT JOIN LATERAL (
 SELECT sum(total_questions) AS total_questions,sum(answered) AS answered,sum(not_applicable) AS not_applicable,sum(missing_p1) AS missing_p1,
 100.0*sum(answered)/NULLIF(sum(total_questions)-sum(not_applicable),0) AS completion_pct
 FROM v_bp_section_progress p WHERE p.dossier_id=d.dossier_id) q ON true
LEFT JOIN LATERAL (SELECT count(*) AS scenario_count,count(*) FILTER(WHERE technically_complete) AS complete_scenarios,
 min(minimum_monthly_headroom) AS min_monthly_headroom,greatest(max(maximum_annual_gap),max(maximum_monthly_gap)) AS max_funding_gap
 FROM v_bp_scenario_dashboard s WHERE s.dossier_id=d.dossier_id) s ON true;
CREATE VIEW v_bp_project_returns WITH (security_invoker=true) AS
SELECT l.dossier_id,l.incremental_scope,l.decision_note,r.* FROM bp_project_link l JOIN v_investment_return r USING(company_code,project_id);

-- VALIDATION : contrôle des sources et de la complétude; ne certifie pas la viabilité.
CREATE FUNCTION bp_check_ready(p_company text,p_dossier bigint) RETURNS void
LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE d bp_dossier%ROWTYPE; base v_approved_financial%ROWTYPE; fp fiscal_period%ROWTYPE;
BEGIN
 SELECT * INTO STRICT d FROM bp_dossier WHERE company_code=p_company AND dossier_id=p_dossier;
 IF EXISTS(SELECT 1 FROM bp_question q WHERE q.kind=d.kind AND q.priority=1 AND NOT EXISTS(
  SELECT 1 FROM bp_answer a WHERE a.dossier_id=d.dossier_id AND a.question_code=q.question_code AND a.status IN ('answered','na'))) THEN
  RAISE EXCEPTION 'Questions P1 non traitées';
 END IF;
 IF d.base_version_id IS NOT NULL THEN
  SELECT * INTO base FROM v_approved_financial WHERE company_code=d.company_code AND version_id=d.base_version_id AND fiscal_year=d.fiscal_year;
  IF NOT FOUND THEN RAISE EXCEPTION 'Version financière de base non approuvée ou exercice différent'; END IF;
 END IF;
 IF d.kind='BM' THEN RETURN; END IF;
 IF d.base_version_id IS NULL THEN RAISE EXCEPTION 'Business Plan : version financière de base obligatoire'; END IF;
 SELECT * INTO STRICT fp FROM fiscal_period WHERE company_code=d.company_code AND fiscal_year=d.fiscal_year;
 IF fp.start_date<>make_date(d.fiscal_year,1,1) OR fp.end_date<>make_date(d.fiscal_year,12,31) OR fp.status<>'closed' THEN
  RAISE EXCEPTION 'Ce modèle exige une base annuelle civile clôturée; créer une extension pour exercice décalé/provisoire';
 END IF;
 IF NOT EXISTS(SELECT 1 FROM bp_dossier m WHERE m.company_code=d.company_code AND m.dossier_id=d.model_dossier_id
 AND m.kind='BM' AND m.status='approved' AND m.fiscal_year=d.fiscal_year) THEN
  RAISE EXCEPTION 'Business Model approuvé du même exercice obligatoire';
 END IF;
 IF (SELECT count(*) FROM bp_scenario WHERE dossier_id=d.dossier_id AND scenario_type IN ('central','prudent','favorable'))<>3 THEN
  RAISE EXCEPTION 'Trois scénarios de référence obligatoires';
 END IF;
 IF EXISTS(SELECT 1 FROM v_bp_scenario_dashboard WHERE dossier_id=d.dossier_id AND NOT technically_complete) THEN
  RAISE EXCEPTION 'Scénario incomplet, bilan non équilibré, détail CA ou budget cash incohérent';
 END IF;
 IF EXISTS(SELECT 1 FROM bp_scenario s WHERE s.dossier_id=d.dossier_id AND NOT EXISTS(SELECT 1 FROM bp_assumption a WHERE a.scenario_id=s.scenario_id)) THEN
  RAISE EXCEPTION 'Hypothèses sourcées manquantes';
 END IF;
 -- Tous les scénarios commencent sur le même bilan historique; dette hors trésorerie-passif.
 IF base.net_cash IS NULL OR base.bfr_operating IS NULL OR base.equity IS NULL OR base.fixed_assets_net IS NULL
 OR base.stable_financial_debt IS NULL OR base.stable_cca IS NULL OR base.callable_cca IS NULL THEN
  RAISE EXCEPTION 'Soldes historiques incomplets';
 END IF;
 IF EXISTS(SELECT 1 FROM bp_year y WHERE y.dossier_id=d.dossier_id AND y.fiscal_year=d.start_year AND greatest(
 abs(y.opening_cash-base.net_cash),abs(y.opening_bfr-base.bfr_operating),abs(y.opening_equity-base.equity),
 abs(y.opening_fixed_assets-base.fixed_assets_net),abs(y.opening_bank_debt-base.stable_financial_debt),
 abs(y.opening_cca-base.stable_cca-base.callable_cca))>0.01) THEN
  RAISE EXCEPTION 'Soldes de départ différents de la version financière de base';
 END IF;
END $$;
CREATE FUNCTION bp_guard_dossier() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Suppression du dossier interdite'; END IF;
 IF TG_OP='INSERT' THEN
  IF NEW.status<>'draft' OR NEW.prepared_by IS DISTINCT FROM actor_id() OR NOT can_write_company(NEW.company_code)
   OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL OR NEW.submitted_at IS NOT NULL OR NEW.decision IS NOT NULL THEN
   RAISE EXCEPTION 'Créer un brouillon avec utilisateur authentifié'; END IF;
  RETURN NEW;
 END IF;
 IF (NEW.company_code,NEW.fiscal_year,NEW.dossier_id,NEW.kind,NEW.scope_key,NEW.version_no,NEW.prepared_by)
 IS DISTINCT FROM (OLD.company_code,OLD.fiscal_year,OLD.dossier_id,OLD.kind,OLD.scope_key,OLD.version_no,OLD.prepared_by) THEN
  RAISE EXCEPTION 'Identité du dossier immuable'; END IF;
 IF OLD.status='draft' THEN
  IF actor_id() IS DISTINCT FROM OLD.prepared_by THEN RAISE EXCEPTION 'Seul le préparateur soumet ou modifie son dossier'; END IF;
  IF NEW.status NOT IN ('draft','submitted') OR NEW.reviewed_by IS NOT NULL OR NEW.reviewed_at IS NOT NULL OR NEW.decision IS NOT NULL THEN
   RAISE EXCEPTION 'Transition invalide'; END IF;
  IF NEW.status='submitted' THEN
   -- Empêche de modifier les sources ou le périmètre dans le même UPDATE que la soumission.
   IF (to_jsonb(NEW)-ARRAY['status','submitted_at']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','submitted_at']) THEN
    RAISE EXCEPTION 'Enregistrer les modifications avant soumission'; END IF;
   PERFORM bp_check_ready(OLD.company_code,OLD.dossier_id);
   NEW.submitted_at:=now();
  ELSE NEW.submitted_at:=NULL; END IF;
  RETURN NEW;
 END IF;
 IF OLD.status='submitted' THEN
  IF NEW.status NOT IN ('approved','rejected') OR NOT collection_can_review(OLD.company_code)
   OR actor_id() IS NULL OR actor_id()=OLD.prepared_by OR nullif(btrim(NEW.conclusion),'') IS NULL THEN
   RAISE EXCEPTION 'Revue indépendante et conclusion obligatoires'; END IF;
  IF (to_jsonb(NEW)-ARRAY['status','reviewed_by','reviewed_at','conclusion','decision']) IS DISTINCT FROM
   (to_jsonb(OLD)-ARRAY['status','reviewed_by','reviewed_at','conclusion','decision']) THEN
   RAISE EXCEPTION 'Dossier soumis immuable hors décision'; END IF;
  IF NEW.status='approved' THEN
   PERFORM bp_check_ready(OLD.company_code,OLD.dossier_id);
   IF OLD.kind='BP' AND NEW.decision IS NULL THEN RAISE EXCEPTION 'Décision BP obligatoire'; END IF;
   IF OLD.kind='BP' AND NEW.decision='go' AND EXISTS(SELECT 1 FROM v_bp_scenario_dashboard
    WHERE dossier_id=OLD.dossier_id AND scenario_type='central' AND greatest(maximum_annual_gap,maximum_monthly_gap)>0.01) THEN
    RAISE EXCEPTION 'Financement central non couvert : décision conditionnelle, report ou refus nécessaire'; END IF;
  END IF;
  NEW.reviewed_by:=actor_id(); NEW.reviewed_at:=now(); RETURN NEW;
 END IF;
 IF OLD.status='approved' AND NEW.status='superseded' AND collection_can_review(OLD.company_code)
 AND (to_jsonb(NEW)-'status')=(to_jsonb(OLD)-'status') THEN RETURN NEW; END IF;
 RAISE EXCEPTION 'Dossier final immuable; créer une nouvelle version';
END $$;
CREATE FUNCTION bp_seed_questions() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 INSERT INTO bp_answer(company_code,dossier_id,kind,question_code)
 SELECT NEW.company_code,NEW.dossier_id,NEW.kind,question_code FROM bp_question WHERE kind=NEW.kind;
 RETURN NEW;
END $$;
CREATE FUNCTION bp_guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE c text; id bigint; d bp_dossier%ROWTYPE;
BEGIN
 IF TG_OP='DELETE' THEN c:=OLD.company_code; id:=OLD.dossier_id;
 ELSE c:=NEW.company_code; id:=NEW.dossier_id; END IF;
 IF TG_OP='UPDATE' AND (NEW.company_code,NEW.dossier_id) IS DISTINCT FROM (OLD.company_code,OLD.dossier_id) THEN
  RAISE EXCEPTION 'Déplacement de donnée interdit'; END IF;
 SELECT * INTO STRICT d FROM bp_dossier WHERE company_code=c AND dossier_id=id FOR UPDATE;
 IF d.status<>'draft' OR NOT can_write_company(c) OR actor_id() IS DISTINCT FROM d.prepared_by THEN
  RAISE EXCEPTION 'Données modifiables uniquement par le préparateur en brouillon'; END IF;
 IF TG_TABLE_NAME='bp_model_metrics' AND d.kind<>'BM' THEN RAISE EXCEPTION 'Indicateurs réservés au BM'; END IF;
 IF TG_TABLE_NAME='bp_project_link' AND d.kind<>'BP' THEN RAISE EXCEPTION 'Projet réservé au BP'; END IF;
 IF TG_TABLE_NAME='bp_answer' AND TG_OP='DELETE' THEN RAISE EXCEPTION 'Utiliser statut N/A avec justification'; END IF;
 IF TG_TABLE_NAME='bp_answer' AND TG_OP='UPDATE' THEN
  IF (to_jsonb(NEW)->>'question_code') IS DISTINCT FROM (to_jsonb(OLD)->>'question_code') THEN RAISE EXCEPTION 'Question immuable'; END IF;
 END IF;
 IF TG_OP<>'DELETE' AND TG_TABLE_NAME IN ('bp_year','bp_assumption') THEN
  IF (to_jsonb(NEW)->>'fiscal_year')::int NOT BETWEEN d.start_year AND d.start_year+d.horizon_years-1 THEN
   RAISE EXCEPTION 'Année hors horizon du plan'; END IF;
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END $$;
CREATE TRIGGER bp_dossier_guard BEFORE INSERT OR UPDATE OR DELETE ON bp_dossier FOR EACH ROW EXECUTE FUNCTION bp_guard_dossier();
CREATE TRIGGER bp_dossier_seed AFTER INSERT ON bp_dossier FOR EACH ROW EXECUTE FUNCTION bp_seed_questions();
DO $$
DECLARE t text;
BEGIN
 FOREACH t IN ARRAY ARRAY['bp_dossier','bp_answer','bp_evidence','bp_model_metrics','bp_scenario','bp_assumption','bp_year','bp_revenue_driver','bp_month','bp_project_link','bp_milestone'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY bp_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY bp_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE POLICY bp_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  IF t NOT IN ('bp_dossier','bp_answer') THEN
   EXECUTE format('CREATE POLICY bp_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t);
  END IF;
  IF t<>'bp_dossier' THEN
   EXECUTE format('CREATE TRIGGER bp_child_guard BEFORE INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.bp_guard_child()',t);
  END IF;
  EXECUTE format('CREATE TRIGGER bp_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
  EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code,dossier_id)', 'ix_'||t||'_scope',t);
 END LOOP;
END $$;
INSERT INTO schema_version(version,description) VALUES('1.3-business-model-plan','Business Model et Business Plan : 24 axes et 217 questions');
-- Les nouvelles tables/fonctions ne sont pas ouvertes à PUBLIC. Ne pas révoquer les anciens grants du socle.
DO $$ DECLARE r record; BEGIN
 FOR r IN SELECT c.relname FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
 WHERE n.nspname='atlas' AND (c.relname LIKE 'bp\_%' ESCAPE '\' OR c.relname LIKE 'v\_bp\_%' ESCAPE '\') AND c.relkind IN ('r','v','S') LOOP
  IF EXISTS(SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='atlas' AND c.relname=r.relname AND c.relkind='S') THEN
   EXECUTE format('REVOKE ALL ON SEQUENCE atlas.%I FROM PUBLIC',r.relname);
  ELSE EXECUTE format('REVOKE ALL ON TABLE atlas.%I FROM PUBLIC',r.relname); END IF;
 END LOOP;
END $$;
REVOKE ALL ON FUNCTION bp_check_ready(text,bigint),bp_guard_dossier(),bp_seed_questions(),bp_guard_child() FROM PUBLIC;
COMMIT;

/* CAHIER DES CHARGES COMPLEMENTAIRE - FRONTEND / API
 Navigation : société > exercice de base > type dossier BM ou BP > périmètre/projet > version.
 BM : canvas B01-B09, dépendances et résilience B10-B11, fiches questions, KPI, pièces et recommandations.
 BP : résumé, historique, marché, commercial, opérations, RH, hypothèses, CAPEX, CPC/bilan/cash,
 financement, investissements, risques/scénarios, jalons et décision. Comparatif central/prudent/favorable.
 Graphiques : CA et marges, waterfall cash, besoins de financement, seuil rentabilité, concentration,
 sensibilité et progression des questions. Afficher les manquants (NULL), pas 0. Afficher taux en %.
 API indicatives : GET/POST /companies/{code}/business-dossiers, PATCH /dossiers/{id}/answers/{question},
 POST /dossiers/{id}/scenarios, PUT /scenarios/{id}/years/{year}, PUT /scenarios/{id}/months/{year}/{month},
 POST /dossiers/{id}/submit, POST /dossiers/{id}/review, GET /dossiers/{id}/dashboard.
 API : utiliser une transaction par opération, vérifier rôle/périmètre et l'identité du préparateur,
 limiter la taille des documents, contrôler scan et classification avant diffusion. Motif N/A vérifié
 par le validateur. Aucun droit d'accès direct aux utilisateurs finaux; un backend de confiance non-owner,
 sans BYPASSRLS fixe SET LOCAL atlas.user_id après authentification, jamais à partir d'un champ client.
 Accorder USAGE atlas, SELECT catalogues/vues/tables nécessaires, INSERT/UPDATE des tables de travail,
 DELETE aux tables de brouillon autorisées, USAGE des séquences et EXECUTE fonctions nécessaires.
 Catalogues réservés à la migration administrative; versionner tout changement pour préserver l'historique.
 Sources et preuves : version financière approuvée, notes/justificatifs, hypothèses datées, cohérence CGNC.
 Les liens facultatifs vers forecast_scenario et investment_project ne garantissent pas l'immuabilité
 de leurs résultats : l'API doit enregistrer des exports versionnés et signaler les sources obsolètes.
 Le BP exige ici une année civile clôturée et une version financière approuvée, même pour un projet
 d'une SARL existante. Extension à prévoir pour exercice décalé, modèle autonome de projet ou situation intermédiaire.
 Les budgets mensuels sont obligatoires pour la première année de chaque scénario. Les années suivantes
 peuvent être détaillées, mais la règle automatique ne vérifie que la réconciliation de la première année.
 Les revenus doivent avoir au moins une ligne prix x quantité (y compris une ligne 0 explicite si CA nul).
 Le moteur annuel est simplifié : EBITDA proxy != EBE CGNC; BFR d'exploitation seulement; other_operating_cash
 réconcilie les autres flux d'exploitation hors intérêts/impôts/BFR déjà comptés. Les intérêts et frais
 payés sont classés en financement pour cette simulation (ne pas les compter aussi en flux exploitation).
 Les amortissements renseignés portent sur les actifs inclus; les autres mouvements d'actifs et capitaux
 propres doivent être documentés. closing_other_net_assets = autres actifs moins autres passifs hors cash,
 exploitation, dette et CCA. Cash signé = trésorerie nette; dette bancaire/financière hors trésorerie-passif;
 adapter la classification à la version de base. Une encaisse négative est une alerte de financement,
 pas un poste d'actif négatif à publier. N'utiliser aucun montant d'équilibrage artificiel.
 CFADS proxy = cash opérationnel avant intérêts moins CAPEX total (convention prudente); DSCR banque
 exclut CCA; DSCR global inclut CCA. Aucune dette => ratio NULL, jamais infini. Pas de taux fiscal codé.
 Seuil de rentabilité sur coûts fixes et taux de contribution positif, hors autres produits/charges;
 il est indicatif et repose sur mix prix/coûts constant. Les KPI historiques utilisent données saisies
 et une base approuvée si liée; les écarts ne sont pas automatiquement corrigés.
 Le calcul VAN/TRI réutilise v_investment_return : flux incrémentaux uniquement, TRI conventionnel;
 Payback, WACC, ROIC, DCF avancé, stress automatisés/reverse stress, échéanciers détaillés et valorisation
 sont à traiter dans les modules financiers existants et/ou extensions. Le questionnaire les documente.
 Une approbation signifie dossier interne contrôlé, pas approbation juridique des comptes ou garantie de succès.
 Pour remplacer un dossier approuvé : passer l'ancien à superseded puis approuver le nouveau dans la même transaction.
 Le remplacement de la source financière ou du BM doit déclencher une alerte de réexamen du BP; pas de mutation silencieuse.

 RECETTE À EXÉCUTER SUR POSTGRESQL 15+ (non exécutée dans l'environnement de rédaction)
 01. Migrations 01,02,03,04 installées dans une base de test, sans erreurs.
 02. Création BM -> 100 réponses; BP -> 117 réponses; aucune autre société visible via rôle API.
 03. P1 non traité bloque soumission; N/A exige motif; réponse exige constat et source.
 04. Référence document/société étrangère refusée; modification du dossier soumis refusée.
 05. Modèle sans CA retourne taux NULL; zéro dette donne DSCR NULL; marge négative pas de seuil.
 06. Trois scénarios obligatoires; projection hors horizon rejetée; CA prix x volume différent bloque.
 07. Bilan condensé non équilibré ou solde d'ouverture N/N-1 différent bloque.
 08. Année 1 sans 12 mois ou écarts de flux mensuels/annuels bloque.
 09. Source financière non approuvée, non annuelle ou BM non approuvé bloque BP.
 10. Auto-validation interdite; commentaire et décision indépendants requis.
 11. Scénario central sous plancher : décision go refusée; conditional/no_go documenté accepté.
 12. Dossier approuvé immuable; ancien dossier superseded et nouveau approuvé atomiquement.
 13. Vérifier journaux audit, droits SQL et sauvegarde/restauration; tester les sessions concurrentes.
 14. Vérifier VAN/TRI sur cas connus et impossibilité de sommer projections du socle et de ce module.
 15. Vérifier les calculs sur données réelles, les états CGNC, les conventions fiscales et les seuils des associés.
*/

-- REQUETES UTILISATEUR (décommenter après installation et configuration du rôle API)
-- SELECT * FROM atlas.v_bp_dossier_dashboard WHERE company_code='S01' AND fiscal_year=2025;
-- SELECT * FROM atlas.v_bp_question_detail WHERE company_code='S01' AND kind='BM' AND priority=1 AND status='todo';
-- SELECT * FROM atlas.v_bp_model_kpis WHERE company_code='S01';
-- SELECT * FROM atlas.v_bp_scenario_dashboard WHERE company_code='S01';
-- SELECT * FROM atlas.v_bp_year_control WHERE company_code='S01' AND NOT control_pass;
-- SELECT * FROM atlas.v_bp_month_cash WHERE company_code='S01' AND cash_headroom<0;
-- SELECT * FROM atlas.v_bp_project_returns WHERE company_code='S01';
