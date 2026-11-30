/* ATLAS FINANCE - Migration 03 : Analyse et fiabilisation comptable
 PostgreSQL 15+ | UTF-8 | Après les migrations 01 et 02.
 16 axes, 140 contrôles, catalogue de travail interne adaptable aux SARL marocaines.
 Ne remplace ni la tenue comptable ni une certification par un commissaire aux comptes.
 Les corrections proposées ne sont jamais passées automatiquement au grand livre.
 Une revue par société/exercice/version/date de référence; conserver les versions.
 Une balance doit contenir uniquement les comptes de détail, sans sous-totaux.
 Vérifier le modèle CGNC et les règles fiscales de l'exercice avant de paramétrer.
 P1 indispensable, P2 approfondissement, P3 complémentaire (extension du catalogue).
 Les contrôles automatiques sont des alertes; le jugement métier reste nécessaire.
 */
BEGIN;
SET LOCAL search_path=atlas,pg_catalog;
CREATE TABLE accounting_review_axis (
 axis_code text PRIMARY KEY, label text NOT NULL, sort_order integer NOT NULL UNIQUE CHECK(sort_order>0)
);
CREATE TABLE accounting_control_catalog (
 control_code text PRIMARY KEY, axis_code text NOT NULL REFERENCES accounting_review_axis,
 sort_order integer NOT NULL CHECK(sort_order>0), label text NOT NULL, method text NOT NULL,
 priority smallint NOT NULL CHECK(priority BETWEEN 1 AND 3), blocking boolean NOT NULL,
 allow_na boolean NOT NULL DEFAULT true, active boolean NOT NULL DEFAULT true,
 UNIQUE(axis_code,sort_order)
);
INSERT INTO accounting_review_axis VALUES
('IMPORT', 'Contrôle des données importées', 1),
('BALANCE', 'Balance générale', 2),
('LEDGER', 'Grand livre et journaux', 3),
('STATEMENTS', 'Cohérence des états de synthèse', 4),
('ASSETS', 'Immobilisations et amortissements', 5),
('STOCK', 'Stocks et travaux en cours', 6),
('CLIENTS', 'Clients et créances', 7),
('SUPPLIERS', 'Fournisseurs et dettes', 8),
('CASH', 'Trésorerie et rapprochements bancaires', 9),
('EQUITY', 'Capitaux propres', 10),
('CCA', 'Comptes courants d’associés et intragroupe', 11),
('PNL', 'Charges, produits et résultats', 12),
('TAX', 'Fiscalité et social', 13),
('PROVISIONS', 'Provisions et engagements hors bilan', 14),
('CLOSING', 'Clôture et régularisations', 15),
('FINAL', 'Anomalies, corrections et validation', 16);
INSERT INTO accounting_control_catalog(control_code,axis_code,sort_order,label,method,priority,blocking,allow_na) VALUES
('FC01-01', 'IMPORT', 1, 'Société et exercice corrects', 'Comparer les identifiants et dates aux fichiers sources', 1, true, false),
('FC01-02', 'IMPORT', 2, 'Formats et structure des fichiers', 'Vérifier colonnes, types, encodage et séparateurs', 1, false, true),
('FC01-03', 'IMPORT', 3, 'Doublons, valeurs manquantes et lignes invalides', 'Contrôler les rejets et la clé métier; documenter les exceptions', 1, true, true),
('FC01-04', 'IMPORT', 4, 'Codes et libellés comptables', 'Comparer au plan de comptes de la société et au mapping approuvé', 1, false, true),
('FC01-05', 'IMPORT', 5, 'Signes et unités monétaires', 'Contrôler débit/crédit, MAD, unités et conversion', 1, true, false),
('FC01-06', 'IMPORT', 6, 'Nombre de lignes et totaux importés', 'Comparer les totaux source et import, hors sous-totaux', 1, true, false),
('FC01-07', 'IMPORT', 7, 'Version des documents importés', 'Identifier version, date de référence et empreinte', 1, false, true),
('FC01-08', 'IMPORT', 8, 'Traçabilité des fichiers sources', 'Relier les lots et documents originaux', 1, false, true),
('FC02-01', 'BALANCE', 1, 'Égalité des soldes débiteurs et créditeurs', 'Somme débit clôture moins crédit clôture = zéro', 1, true, false),
('FC02-02', 'BALANCE', 2, 'Égalité des mouvements débit et crédit', 'Somme mouvements débit moins crédit = zéro sur la balance complète', 1, true, false),
('FC02-03', 'BALANCE', 3, 'Équilibre des soldes d’ouverture', 'Somme débit ouverture moins crédit ouverture = zéro', 1, false, false),
('FC02-04', 'BALANCE', 4, 'Concordance ouverture N / clôture N-1', 'Comparer par compte à périmètre constant; justifier reclassements et clôture', 1, false, true),
('FC02-05', 'BALANCE', 5, 'Reconstitution du solde final par compte', 'Ouverture nette + mouvements nets = clôture nette', 1, true, false),
('FC02-06', 'BALANCE', 6, 'Soldes anormaux', 'Comparer sens du solde à la nature du compte; justifier exceptions', 1, false, true),
('FC02-07', 'BALANCE', 7, 'Comptes d’attente', 'Examiner ancienneté et justification des soldes', 1, false, true),
('FC02-08', 'BALANCE', 8, 'Variations significatives', 'Comparer N et N-1 selon seuil de matérialité', 2, false, true),
('FC03-01', 'LEDGER', 1, 'Concordance grand livre / balance', 'Rapprocher mouvements par compte; isoler les écritures d’ouverture et clôture', 1, true, true),
('FC03-02', 'LEDGER', 2, 'Équilibre des écritures par pièce', 'Contrôler la clé de pièce complète, pas chaque ligne isolée', 1, true, true),
('FC03-03', 'LEDGER', 3, 'Dates et périodes d’enregistrement', 'Comparer dates aux limites de l’exercice et périodes autorisées', 1, false, true),
('FC03-04', 'LEDGER', 4, 'Pièces justificatives', 'Contrôler existence, date, montant et autorisation sur échantillon', 1, false, true),
('FC03-05', 'LEDGER', 5, 'Écritures potentiellement dupliquées', 'Rechercher signatures identiques; confirmer avant correction', 1, false, true),
('FC03-06', 'LEDGER', 6, 'Écritures manuelles inhabituelles', 'Analyser saisies hors processus ou montants atypiques', 2, false, true),
('FC03-07', 'LEDGER', 7, 'Extournes et régularisations', 'Rapprocher écritures d’origine et d’extourne', 1, false, true),
('FC03-08', 'LEDGER', 8, 'Mouvements atypiques par compte', 'Analyser fréquence, montants et contreparties', 2, false, true),
('FC04-01', 'STATEMENTS', 1, 'Total actif / total passif', 'Comparer totaux du bilan sur le même périmètre et unité', 1, true, false),
('FC04-02', 'STATEMENTS', 2, 'Résultat du CPC / résultat du bilan', 'Comparer résultats nets de même exercice', 1, true, false),
('FC04-03', 'STATEMENTS', 3, 'Balance générale / bilan', 'Rapprocher postes selon mapping comptable validé', 1, true, true),
('FC04-04', 'STATEMENTS', 4, 'Balance générale / CPC', 'Rapprocher produits et charges selon mapping validé', 1, true, true),
('FC04-05', 'STATEMENTS', 5, 'CPC / ESG', 'Reconstituer les agrégats applicables', 1, false, true),
('FC04-06', 'STATEMENTS', 6, 'Tableau de financement', 'Rapprocher emplois, ressources et variations du bilan si applicable', 1, false, true),
('FC04-07', 'STATEMENTS', 7, 'ETIC', 'Rapprocher annexes et postes concernés si applicable', 1, false, true),
('FC04-08', 'STATEMENTS', 8, 'Liasse fiscale / états comptables', 'Comparer versions et rapprochements déclaratifs', 1, false, true),
('FC05-01', 'ASSETS', 1, 'Registre / comptabilité', 'Rapprocher brut, amortissements et net par classe', 1, true, true),
('FC05-02', 'ASSETS', 2, 'Existence et propriété', 'Vérifier factures, titres et inventaires physiques', 1, false, true),
('FC05-03', 'ASSETS', 3, 'Acquisitions et cessions', 'Rapprocher mouvements avec pièces et dates', 1, false, true),
('FC05-04', 'ASSETS', 4, 'Bases et durées d’amortissement', 'Vérifier méthodes et dates de mise en service', 1, false, true),
('FC05-05', 'ASSETS', 5, 'Dotations aux amortissements', 'Recalculer sur base documentée', 1, false, true),
('FC05-06', 'ASSETS', 6, 'Valeurs nettes comptables', 'Brut moins amortissements et dépréciations selon présentation', 1, false, true),
('FC05-07', 'ASSETS', 7, 'Actifs inutilisés ou dépréciés', 'Rechercher indices de perte de valeur', 2, false, true),
('FC05-08', 'ASSETS', 8, 'Immobilisations en cours et imputations', 'Contrôler coûts incorporés et mises en service', 1, false, true),
('FC06-01', 'STOCK', 1, 'Inventaire physique / comptabilité', 'Rapprocher quantités et valeurs; expliquer écarts', 1, true, true),
('FC06-02', 'STOCK', 2, 'Méthodes de valorisation', 'Vérifier méthode retenue et permanence', 1, false, true),
('FC06-03', 'STOCK', 3, 'Stock initial et final', 'Rapprocher inventaires et comptes N/N-1', 1, false, true),
('FC06-04', 'STOCK', 4, 'Mouvements et écarts d’inventaire', 'Contrôler entrées, sorties et ajustements', 1, false, true),
('FC06-05', 'STOCK', 5, 'Stocks négatifs', 'Identifier et justifier les anomalies de quantité ou valeur', 1, false, true),
('FC06-06', 'STOCK', 6, 'Stocks dormants et obsolètes', 'Analyser ancienneté et rotation', 2, false, true),
('FC06-07', 'STOCK', 7, 'Dépréciations des stocks', 'Vérifier calcul et justification des provisions', 1, false, true),
('FC06-08', 'STOCK', 8, 'Travaux en cours et coûts incorporés', 'Contrôler coûts par projet, terrains et titres si immobilier', 1, false, true),
('FC07-01', 'CLIENTS', 1, 'Auxiliaire clients / balance générale', 'Rapprocher totaux et comptes collectifs', 1, true, true),
('FC07-02', 'CLIENTS', 2, 'Factures et encaissements', 'Lettrer factures, règlements, chèques et avances', 1, false, true),
('FC07-03', 'CLIENTS', 3, 'Balance âgée clients', 'Recalculer ancienneté selon échéances', 1, false, true),
('FC07-04', 'CLIENTS', 4, 'Créances échues', 'Identifier impayés et actions de recouvrement', 1, false, true),
('FC07-05', 'CLIENTS', 5, 'Créances douteuses', 'Documenter litiges et insolvabilité', 1, false, true),
('FC07-06', 'CLIENTS', 6, 'Provisions clients', 'Rapprocher risques identifiés et dépréciations', 1, false, true),
('FC07-07', 'CLIENTS', 7, 'Avances et acomptes reçus', 'Rapprocher contrats et paiements; contrôler classement', 1, false, true),
('FC07-08', 'CLIENTS', 8, 'Confirmation des soldes significatifs', 'Obtenir confirmations ou procédures alternatives', 2, false, true),
('FC07-09', 'CLIENTS', 9, 'Avoirs et annulations', 'Rapprocher pièces, motifs et période', 2, false, true),
('FC07-10', 'CLIENTS', 10, 'Encaissements postérieurs à la clôture', 'Vérifier recouvrabilité sur extraits ultérieurs', 2, false, true),
('FC08-01', 'SUPPLIERS', 1, 'Auxiliaire fournisseurs / balance générale', 'Rapprocher totaux et comptes collectifs', 1, true, true),
('FC08-02', 'SUPPLIERS', 2, 'Factures, réceptions et règlements', 'Rapprocher commandes, livraisons, factures et paiements', 1, false, true),
('FC08-03', 'SUPPLIERS', 3, 'Dettes échues', 'Identifier ancienneté et litiges', 1, false, true),
('FC08-04', 'SUPPLIERS', 4, 'Factures non parvenues', 'Rechercher engagements de la période sans facture', 1, false, true),
('FC08-05', 'SUPPLIERS', 5, 'Avances versées', 'Rapprocher contrats, paiements et imputation', 1, false, true),
('FC08-06', 'SUPPLIERS', 6, 'Factures et règlements en double', 'Détecter signatures similaires et confirmer', 1, false, true),
('FC08-07', 'SUPPLIERS', 7, 'Avoirs fournisseurs', 'Rapprocher pièces et comptes', 2, false, true),
('FC08-08', 'SUPPLIERS', 8, 'Confirmation des soldes significatifs', 'Obtenir confirmations ou procédures alternatives', 2, false, true),
('FC08-09', 'SUPPLIERS', 9, 'Paiements postérieurs à la clôture', 'Rechercher dettes omises et valider les soldes', 2, false, true),
('FC09-01', 'CASH', 1, 'Banques / relevés bancaires', 'Rapprocher chaque compte à la date de référence', 1, true, true),
('FC09-02', 'CASH', 2, 'Chèques émis non débités', 'Rapprocher liste des chèques et débits ultérieurs', 1, false, true),
('FC09-03', 'CASH', 3, 'Chèques reçus non encaissés', 'Rapprocher remises et crédits ultérieurs', 1, false, true),
('FC09-04', 'CASH', 4, 'Virements en transit', 'Vérifier dates de valeur et dénouement', 1, false, true),
('FC09-05', 'CASH', 5, 'Frais et commissions', 'Rapprocher relevés et écritures', 2, false, true),
('FC09-06', 'CASH', 6, 'Caisse et comptages', 'Rapprocher comptage daté et solde comptable', 1, true, true),
('FC09-07', 'CASH', 7, 'Mouvements non comptabilisés', 'Identifier et expliquer mouvements des relevés absents du grand livre', 1, false, true),
('FC09-08', 'CASH', 8, 'Transferts entre banques', 'Rapprocher les deux jambes et dates', 1, false, true),
('FC09-09', 'CASH', 9, 'Fonds bloqués et découverts', 'Identifier restrictions et soldes négatifs', 1, false, true),
('FC09-10', 'CASH', 10, 'Écarts de rapprochement résiduels', 'Justifier chaque écart ou constater une anomalie', 1, true, true),
('FC10-01', 'EQUITY', 1, 'Capital social / statuts', 'Comparer capital comptable et documents juridiques', 1, false, true),
('FC10-02', 'EQUITY', 2, 'Libération et mouvements du capital', 'Rapprocher décisions, apports et paiements', 1, false, true),
('FC10-03', 'EQUITY', 3, 'Réserves et report à nouveau', 'Rapprocher avec soldes N-1 et affectations', 1, false, true),
('FC10-04', 'EQUITY', 4, 'Affectation des résultats antérieurs', 'Vérifier décisions et écritures', 1, false, true),
('FC10-05', 'EQUITY', 5, 'Distribution des dividendes', 'Rapprocher décisions, dettes et paiements', 1, false, true),
('FC10-06', 'EQUITY', 6, 'Variation des capitaux propres', 'Reconstituer ouverture, résultat, apports, distributions et autres mouvements', 1, true, true),
('FC10-07', 'EQUITY', 7, 'Pertes cumulées et déséquilibres patrimoniaux', 'Quantifier et transmettre à la revue juridique si nécessaire', 1, false, true),
('FC10-08', 'EQUITY', 8, 'Décisions des associés', 'Vérifier pièces autorisant les mouvements', 1, false, true),
('FC11-01', 'CCA', 1, 'Soldes CCA par associé', 'Rapprocher détail nominatif et balance générale', 1, true, true),
('FC11-02', 'CCA', 2, 'Justification des apports', 'Rapprocher origine et pièces bancaires', 1, false, true),
('FC11-03', 'CCA', 3, 'Justification des remboursements', 'Rapprocher décisions, échéances et règlements', 1, false, true),
('FC11-04', 'CCA', 4, 'Conventions de comptes courants', 'Vérifier conditions contractuelles et pièces', 1, false, true),
('FC11-05', 'CCA', 5, 'Exigibilité des CCA', 'Documenter maturité, remboursement à vue et restrictions', 1, false, true),
('FC11-06', 'CCA', 6, 'Conventions de blocage', 'Contrôler validité, durée et conditions si existantes', 1, false, true),
('FC11-07', 'CCA', 7, 'Comptes réciproques intragroupe', 'Rapprocher soldes par contrepartie et période; accès autorisé requis', 1, true, true),
('FC11-08', 'CCA', 8, 'Facturations interentreprises', 'Vérifier réalité, pièces et imputation', 1, false, true),
('FC11-09', 'CCA', 9, 'Intérêts éventuels', 'Rapprocher calcul, conventions et traitement fiscal applicable', 1, false, true),
('FC11-10', 'CCA', 10, 'Soldes débiteurs inhabituels', 'Identifier, justifier et transmettre au juridique si nécessaire', 1, false, true),
('FC12-01', 'PNL', 1, 'Exhaustivité du chiffre d’affaires', 'Rapprocher facturation, livraisons et comptes', 1, true, true),
('FC12-02', 'PNL', 2, 'Ventes / facturation', 'Comparer totaux HT et pièces', 1, false, true),
('FC12-03', 'PNL', 3, 'Achats et consommations', 'Rapprocher achats et variation des stocks', 1, false, true),
('FC12-04', 'PNL', 4, 'Charges externes', 'Analyser pièces et variations', 2, false, true),
('FC12-05', 'PNL', 5, 'Charges de personnel / paie', 'Rapprocher paie, charges sociales et comptes', 1, false, true),
('FC12-06', 'PNL', 6, 'Charges et produits financiers', 'Rapprocher contrats, relevés et calculs', 1, false, true),
('FC12-07', 'PNL', 7, 'Éléments non courants et non récurrents', 'Identifier et documenter sans retraiter à ce stade', 1, false, true),
('FC12-08', 'PNL', 8, 'Variations inhabituelles', 'Comparer N/N-1 et budget selon seuil', 2, false, true),
('FC12-09', 'PNL', 9, 'Erreurs d’imputation', 'Contrôler nature des comptes et pièces', 1, false, true),
('FC12-10', 'PNL', 10, 'Opérations avec parties liées', 'Identifier et documenter conventions et opérations', 1, false, true),
('FC13-01', 'TAX', 1, 'TVA collectée', 'Rapprocher ventes, comptes TVA et déclarations selon exigibilité applicable', 1, false, true),
('FC13-02', 'TAX', 2, 'TVA déductible', 'Rapprocher achats, justificatifs et déclarations', 1, false, true),
('FC13-03', 'TAX', 3, 'Crédit de TVA', 'Reconstituer ouverture, mouvements et solde', 1, false, true),
('FC13-04', 'TAX', 4, 'IS et résultat fiscal', 'Rapprocher résultat comptable, réintégrations, déductions et déclaration', 1, false, true),
('FC13-05', 'TAX', 5, 'Acomptes IS', 'Comparer versements et comptes', 1, false, true),
('FC13-06', 'TAX', 6, 'IR salarial', 'Rapprocher paie, retenues et déclarations', 1, false, true),
('FC13-07', 'TAX', 7, 'CNSS', 'Rapprocher charges, déclarations et règlements', 1, false, true),
('FC13-08', 'TAX', 8, 'Dettes fiscales et sociales', 'Justifier soldes et échéances', 1, false, true),
('FC13-09', 'TAX', 9, 'Contrôles et litiges fiscaux', 'Recenser dossiers, montants et exposition', 1, false, true),
('FC14-01', 'PROVISIONS', 1, 'Provisions pour risques et charges', 'Rapprocher dossiers et évaluations', 1, false, true),
('FC14-02', 'PROVISIONS', 2, 'Dépréciations d’actifs', 'Vérifier indices et calculs', 1, false, true),
('FC14-03', 'PROVISIONS', 3, 'Litiges et contentieux', 'Recenser exposition et position du conseil', 1, false, true),
('FC14-04', 'PROVISIONS', 4, 'Garanties et cautionnements', 'Recenser contrats et montants', 1, false, true),
('FC14-05', 'PROVISIONS', 5, 'Crédit-bail', 'Vérifier contrats et engagements restant dus', 1, false, true),
('FC14-06', 'PROVISIONS', 6, 'Engagements contractuels non comptabilisés', 'Recenser obligations et traitement applicable', 1, false, true),
('FC14-07', 'PROVISIONS', 7, 'Événements postérieurs à la clôture', 'Documenter incidence et traitement selon nature', 1, false, true),
('FC14-08', 'PROVISIONS', 8, 'Informations complémentaires', 'Rapprocher annexes et dossiers', 1, false, true),
('FC15-01', 'CLOSING', 1, 'Charges constatées d’avance', 'Vérifier période de consommation et calcul', 1, false, true),
('FC15-02', 'CLOSING', 2, 'Produits constatés d’avance', 'Vérifier période de réalisation et calcul', 1, false, true),
('FC15-03', 'CLOSING', 3, 'Factures non parvenues', 'Contrôler biens et services reçus avant clôture', 1, false, true),
('FC15-04', 'CLOSING', 4, 'Produits à recevoir et factures à établir', 'Contrôler prestations réalisées avant clôture', 1, false, true),
('FC15-05', 'CLOSING', 5, 'Cut-off ventes et achats', 'Échantillon avant/après date de référence, vérifier livraison ou réalisation', 1, true, true),
('FC15-06', 'CLOSING', 6, 'Écritures d’inventaire et clôture', 'Contrôler pièces et approbations', 1, false, true),
('FC15-07', 'CLOSING', 7, 'Écritures de report à nouveau', 'Vérifier correspondance aux décisions et soldes', 1, false, true),
('FC15-08', 'CLOSING', 8, 'Modifications après clôture', 'Examiner journal des modifications et versions', 1, false, true),
('FC16-01', 'FINAL', 1, 'Centralisation des anomalies', 'Vérifier exhaustivité du registre des constats', 1, false, true),
('FC16-02', 'FINAL', 2, 'Gravité et impact financier', 'Évaluer montant, nature et matérialité; NULL si non chiffrable', 1, false, true),
('FC16-03', 'FINAL', 3, 'Causes des anomalies', 'Documenter origine et cause racine', 2, false, true),
('FC16-04', 'FINAL', 4, 'Comptes concernés', 'Identifier comptes, postes et période', 1, false, true),
('FC16-05', 'FINAL', 5, 'Propositions de correction', 'Documenter écritures équilibrées et pièces', 1, false, true),
('FC16-06', 'FINAL', 6, 'Approbation des corrections', 'Vérifier autorisation indépendante dans le système comptable', 1, false, true),
('FC16-07', 'FINAL', 7, 'Corrections effectivement comptabilisées', 'Rapprocher références du journal et données corrigées', 1, false, true),
('FC16-08', 'FINAL', 8, 'Nouveau contrôle après correction', 'Rejouer contrôle et conserver preuve', 1, false, true),
('FC16-09', 'FINAL', 9, 'Réserves résiduelles', 'Documenter impact, responsable et décision du validateur', 1, false, true),
('FC16-10', 'FINAL', 10, 'Validation de la base comptable', 'Vérifier dossier, couverture, blocages et conclusion avant soumission', 1, true, false);

-- Dossiers versionnés. Une revue provisoire est distincte d'une revue de clôture.
CREATE TABLE accounting_review (
 review_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year integer NOT NULL,
 version_no integer NOT NULL CHECK(version_no>0), as_of_date date NOT NULL,
 scope_type text NOT NULL CHECK(scope_type IN ('interim','closing')),
 status text NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','submitted','approved','approved_with_reservations','rejected','superseded')),
 tolerance mad NOT NULL DEFAULT 0.01 CHECK(tolerance>=0),
 materiality mad CHECK(materiality>=0), scope_note text NOT NULL CHECK(length(btrim(scope_note))>0),
 prepared_by bigint NOT NULL REFERENCES app_user, submitted_by bigint REFERENCES app_user,
 submitted_at timestamptz, reviewed_by bigint REFERENCES app_user, reviewed_at timestamptz,
 conclusion text, created_at timestamptz NOT NULL DEFAULT now(),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 UNIQUE(company_code,fiscal_year,version_no), UNIQUE(company_code,fiscal_year,review_id),
 CHECK(reviewed_by IS NULL OR (reviewed_by<>prepared_by AND reviewed_by IS DISTINCT FROM submitted_by))
);
CREATE UNIQUE INDEX accounting_review_one_current ON accounting_review(company_code,fiscal_year,as_of_date,scope_type)
 WHERE status IN ('approved','approved_with_reservations');

-- Sélection explicite des lots : ne jamais additionner plusieurs imports d'une même balance.
CREATE TABLE accounting_review_source (
 company_code text NOT NULL, fiscal_year integer NOT NULL, review_id bigint NOT NULL,
 batch_id bigint NOT NULL, dataset_type text NOT NULL, notes text,
 PRIMARY KEY(review_id,batch_id), UNIQUE(review_id,dataset_type),
 FOREIGN KEY(company_code,fiscal_year,review_id) REFERENCES accounting_review(company_code,fiscal_year,review_id),
 FOREIGN KEY(company_code,batch_id) REFERENCES import_batch(company_code,batch_id)
);
CREATE TABLE accounting_control_result (
 company_code text NOT NULL, fiscal_year integer NOT NULL, review_id bigint NOT NULL,
 control_code text NOT NULL REFERENCES accounting_control_catalog,
 status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','in_progress','pass','fail','na')),
 expected_amount mad, observed_amount mad, tolerance mad CHECK(tolerance>=0),
 difference mad GENERATED ALWAYS AS (observed_amount-expected_amount) STORED,
 tested_population integer CHECK(tested_population>=0), tested_sample integer CHECK(tested_sample>=0),
 method_note text, evidence_note text, na_reason text, source_batch_id bigint,
 performed_by bigint REFERENCES app_user, performed_at timestamptz,
 PRIMARY KEY(review_id,control_code), UNIQUE(company_code,fiscal_year,review_id,control_code),
 FOREIGN KEY(review_id,source_batch_id) REFERENCES accounting_review_source(review_id,batch_id),
 FOREIGN KEY(company_code,fiscal_year,review_id) REFERENCES accounting_review(company_code,fiscal_year,review_id),
 CHECK(tested_sample IS NULL OR tested_population IS NULL OR tested_sample<=tested_population),
 CHECK(status<>'na' OR nullif(btrim(na_reason),'') IS NOT NULL),
 CHECK(status NOT IN ('pass','fail','na') OR (performed_by IS NOT NULL AND performed_at IS NOT NULL)),
 CHECK(status<>'pass' OR ((expected_amount IS NULL AND observed_amount IS NULL) OR
       (expected_amount IS NOT NULL AND observed_amount IS NOT NULL AND tolerance IS NOT NULL AND abs(observed_amount-expected_amount)<=tolerance)))
);
CREATE TABLE accounting_control_evidence (
 company_code text NOT NULL, fiscal_year integer NOT NULL, review_id bigint NOT NULL,
 control_code text NOT NULL, document_id bigint NOT NULL, evidence_location text,
 PRIMARY KEY(review_id,control_code,document_id),
 FOREIGN KEY(company_code,fiscal_year,review_id,control_code) REFERENCES accounting_control_result(company_code,fiscal_year,review_id,control_code),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE accounting_finding (
 finding_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year integer NOT NULL, review_id bigint NOT NULL, control_code text NOT NULL,
 account_code text, title text NOT NULL, description text NOT NULL, root_cause text,
 severity severity NOT NULL DEFAULT 'moderate', blocking boolean NOT NULL DEFAULT false,
 -- Montants estimatifs signés : impact positif = augmentation du poste concerné.
 impact_assets mad, impact_liabilities mad, impact_equity mad, impact_income mad, impact_cash mad,
 estimation_note text, status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','in_progress','resolved','residual')),
 owner_id bigint REFERENCES app_user, due_date date, created_at timestamptz NOT NULL DEFAULT now(),
 resolution_note text, retest_note text, resolution_document_id bigint,
 UNIQUE(company_code,fiscal_year,review_id,finding_id),
 FOREIGN KEY(company_code,fiscal_year,review_id,control_code) REFERENCES accounting_control_result(company_code,fiscal_year,review_id,control_code),
 FOREIGN KEY(company_code,resolution_document_id) REFERENCES document(company_code,document_id),
 CHECK(severity<>'critical' OR blocking),
 CHECK(status<>'residual' OR NOT blocking),
 CHECK(status NOT IN ('resolved','residual') OR nullif(btrim(resolution_note),'') IS NOT NULL),
 CHECK(status<>'resolved' OR (nullif(btrim(retest_note),'') IS NOT NULL AND resolution_document_id IS NOT NULL))
);
CREATE TABLE accounting_correction (
 correction_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year integer NOT NULL, review_id bigint NOT NULL, finding_id bigint NOT NULL,
 proposed_date date NOT NULL, description text NOT NULL,
 status text NOT NULL DEFAULT 'proposed' CHECK(status IN ('proposed','posted','abandoned')),
 posted_reference text, posted_document_id bigint, approval_note text,
 UNIQUE(company_code,fiscal_year,review_id,correction_id),
 FOREIGN KEY(company_code,fiscal_year,review_id,finding_id) REFERENCES accounting_finding(company_code,fiscal_year,review_id,finding_id),
 FOREIGN KEY(company_code,posted_document_id) REFERENCES document(company_code,document_id),
 CHECK(status<>'posted' OR (nullif(btrim(posted_reference),'') IS NOT NULL AND posted_document_id IS NOT NULL AND nullif(btrim(approval_note),'') IS NOT NULL))
);
CREATE TABLE accounting_correction_line (
 company_code text NOT NULL, fiscal_year integer NOT NULL, review_id bigint NOT NULL, correction_id bigint NOT NULL,
 line_no integer NOT NULL CHECK(line_no>0), account_code text NOT NULL, label text,
 debit mad NOT NULL DEFAULT 0 CHECK(debit>=0), credit mad NOT NULL DEFAULT 0 CHECK(credit>=0),
 PRIMARY KEY(correction_id,line_no),
 FOREIGN KEY(company_code,fiscal_year,review_id,correction_id) REFERENCES accounting_correction(company_code,fiscal_year,review_id,correction_id),
 CHECK((debit>0 AND credit=0) OR (credit>0 AND debit=0))
);

-- Calculs automatiques de contrôle : les valeurs absentes restent NULL.
CREATE VIEW v_accounting_balance_account WITH (security_invoker=true) AS
SELECT s.company_code,s.fiscal_year,s.review_id,t.batch_id,t.account_code,t.account_label,
 t.opening_debit-t.opening_credit AS opening_net,t.movement_debit-t.movement_credit AS movement_net,
 t.closing_balance AS closing_net,
 t.closing_balance-(t.opening_debit-t.opening_credit+t.movement_debit-t.movement_credit) AS gap,
 CASE WHEN t.opening_debit IS NULL OR t.opening_credit IS NULL OR t.movement_debit IS NULL OR t.movement_credit IS NULL THEN 'missing'
 WHEN abs(t.closing_balance-(t.opening_debit-t.opening_credit+t.movement_debit-t.movement_credit))>r.tolerance THEN 'fail' ELSE 'pass' END AS account_control,
 (t.closing_debit>0 AND t.closing_credit>0) AS double_sided_closing_alert
FROM accounting_review_source s JOIN accounting_review r USING(company_code,fiscal_year,review_id)
JOIN trial_balance t USING(company_code,batch_id) WHERE s.dataset_type='trial_balance';
CREATE VIEW v_accounting_balance_summary WITH (security_invoker=true) AS
SELECT r.company_code,r.fiscal_year,r.review_id,r.tolerance,
 count(a.account_code) AS accounts,
 CASE WHEN count(a.account_code)=count(a.opening_net) THEN sum(a.opening_net) END AS opening_gap,
 CASE WHEN count(a.account_code)=count(a.movement_net) THEN sum(a.movement_net) END AS movement_gap,
 sum(a.closing_net) AS closing_gap,
 count(*) FILTER(WHERE a.account_control='missing') AS missing_account_data,
 count(*) FILTER(WHERE a.account_control='fail') AS failed_account_controls,
 count(*) FILTER(WHERE a.double_sided_closing_alert) AS double_sided_alerts,
 CASE WHEN count(a.account_code)=0 THEN 'missing' WHEN abs(sum(a.closing_net))>r.tolerance THEN 'fail' ELSE 'pass' END AS closing_control
FROM accounting_review r LEFT JOIN v_accounting_balance_account a USING(company_code,fiscal_year,review_id)
GROUP BY r.company_code,r.fiscal_year,r.review_id,r.tolerance;
-- Clé journal/date/pièce = hypothèse de regroupement, à confirmer selon l'ERP.
CREATE VIEW v_accounting_journal_control WITH (security_invoker=true) AS
SELECT s.company_code,s.fiscal_year,s.review_id,l.journal_code,l.entry_date,l.voucher_ref,
 count(*) AS line_count,sum(l.debit) AS debit,sum(l.credit) AS credit,sum(l.debit-l.credit) AS gap,
 CASE WHEN nullif(btrim(l.journal_code),'') IS NULL OR nullif(btrim(l.voucher_ref),'') IS NULL THEN 'missing_key'
 WHEN abs(sum(l.debit-l.credit))>r.tolerance THEN 'alert' ELSE 'pass' END AS check_status
FROM accounting_review_source s JOIN accounting_review r USING(company_code,fiscal_year,review_id)
JOIN ledger_entry l USING(company_code,batch_id) WHERE s.dataset_type='ledger'
GROUP BY s.company_code,s.fiscal_year,s.review_id,l.journal_code,l.entry_date,l.voucher_ref,r.tolerance;
CREATE VIEW v_accounting_ledger_date_alert WITH (security_invoker=true) AS
SELECT s.company_code,s.fiscal_year,s.review_id,l.entry_id,l.entry_date,l.account_code,l.voucher_ref,l.debit,l.credit
FROM accounting_review_source s JOIN accounting_review r USING(company_code,fiscal_year,review_id)
JOIN fiscal_period p USING(company_code,fiscal_year) JOIN ledger_entry l USING(company_code,batch_id)
WHERE s.dataset_type='ledger' AND (l.entry_date<p.start_date OR l.entry_date>r.as_of_date);
CREATE VIEW v_accounting_correction_balance WITH (security_invoker=true) AS
SELECT c.company_code,c.fiscal_year,c.review_id,c.correction_id,c.status,count(l.line_no) AS lines,
 sum(l.debit) AS debit,sum(l.credit) AS credit,sum(l.debit-l.credit) AS gap,
 CASE WHEN count(l.line_no)<2 THEN 'missing' WHEN sum(l.debit-l.credit)<>0 THEN 'fail' ELSE 'pass' END AS balance_status
FROM accounting_correction c LEFT JOIN accounting_correction_line l USING(company_code,fiscal_year,review_id,correction_id)
GROUP BY c.company_code,c.fiscal_year,c.review_id,c.correction_id,c.status;
CREATE VIEW v_accounting_control_detail WITH (security_invoker=true) AS
SELECT r.*,c.axis_code,a.label AS axis_label,a.sort_order AS axis_order,c.sort_order AS control_order,
 c.label AS control_label,c.method,c.priority,c.blocking,c.allow_na
FROM accounting_control_result r JOIN accounting_control_catalog c USING(control_code) JOIN accounting_review_axis a USING(axis_code);
CREATE VIEW v_accounting_axis_dashboard WITH (security_invoker=true) AS
SELECT company_code,fiscal_year,review_id,axis_code,axis_label,axis_order,
 count(*) AS controls,count(*) FILTER(WHERE status<>'na') AS applicable,
 count(*) FILTER(WHERE status='pass') AS passed,count(*) FILTER(WHERE status='fail') AS failed,
 count(*) FILTER(WHERE status IN ('pending','in_progress')) AS pending,
 count(*) FILTER(WHERE status='na') AS not_applicable,
 round(100.0*count(*) FILTER(WHERE status='pass')/nullif(count(*) FILTER(WHERE status<>'na'),0),2) AS pass_pct,
 round(100.0*count(*) FILTER(WHERE status IN ('pass','fail','na'))/nullif(count(*),0),2) AS progress_pct
FROM v_accounting_control_detail GROUP BY company_code,fiscal_year,review_id,axis_code,axis_label,axis_order;
CREATE VIEW v_accounting_open_findings WITH (security_invoker=true) AS
SELECT f.*,c.label AS control_label,c.axis_code,
 (f.due_date<current_date AND f.status IN ('open','in_progress')) AS overdue
FROM accounting_finding f JOIN accounting_control_catalog c USING(control_code) WHERE f.status<>'resolved';
CREATE VIEW v_accounting_review_dashboard WITH (security_invoker=true) AS
SELECT r.company_code,r.fiscal_year,r.review_id,r.version_no,r.as_of_date,r.scope_type,r.status,
 q.controls,q.passed,q.failed,q.pending,q.not_applicable,q.p1_unpassed,q.blocking_failed,
 q.progress_pct,q.pass_pct,coalesce(f.open_findings,0) AS open_findings,coalesce(f.blocking_findings,0) AS blocking_findings,
 coalesce(f.residual_findings,0) AS residual_findings,b.closing_control,b.closing_gap,b.failed_account_controls
FROM accounting_review r JOIN v_accounting_balance_summary b USING(company_code,fiscal_year,review_id)
LEFT JOIN LATERAL (SELECT count(*) AS controls,count(*) FILTER(WHERE status='pass') AS passed,
 count(*) FILTER(WHERE status='fail') AS failed,count(*) FILTER(WHERE status IN ('pending','in_progress')) AS pending,
 count(*) FILTER(WHERE status='na') AS not_applicable,
 count(*) FILTER(WHERE priority=1 AND status NOT IN ('pass','na')) AS p1_unpassed,
 count(*) FILTER(WHERE blocking AND status='fail') AS blocking_failed,
 round(100.0*count(*) FILTER(WHERE status IN ('pass','fail','na'))/nullif(count(*),0),2) AS progress_pct,
 round(100.0*count(*) FILTER(WHERE status='pass')/nullif(count(*) FILTER(WHERE status<>'na'),0),2) AS pass_pct
 FROM v_accounting_control_detail d WHERE d.review_id=r.review_id) q ON true
LEFT JOIN LATERAL (SELECT count(*) FILTER(WHERE status IN ('open','in_progress')) AS open_findings,
 count(*) FILTER(WHERE blocking AND status<>'resolved') AS blocking_findings,
 count(*) FILTER(WHERE status='residual') AS residual_findings
 FROM accounting_finding a WHERE a.review_id=r.review_id) f ON true;

-- Workflow et contrôles de cohérence. Les justificatifs doivent être propres et approuvés.
CREATE FUNCTION accounting_document_ok(p_company text,p_year integer,p_doc bigint) RETURNS boolean
 LANGUAGE sql STABLE SET search_path=atlas,pg_catalog AS $$
 SELECT EXISTS(SELECT 1 FROM document d WHERE d.company_code=p_company AND d.document_id=p_doc
 AND (d.fiscal_year IS NULL OR d.fiscal_year=p_year) AND d.scan_status='clean' AND d.review='approved')
$$;
CREATE FUNCTION accounting_guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE r accounting_review%ROWTYPE; v_id bigint; ctl accounting_control_catalog%ROWTYPE;
BEGIN
 IF TG_OP='DELETE' THEN v_id:=OLD.review_id; ELSE v_id:=NEW.review_id; END IF;
 SELECT * INTO STRICT r FROM accounting_review WHERE review_id=v_id FOR UPDATE;
 IF NOT can_write_company(r.company_code) OR r.status<>'draft' THEN RAISE EXCEPTION 'Dossier non modifiable ou accès refusé'; END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 IF (NEW.company_code,NEW.fiscal_year) IS DISTINCT FROM (r.company_code,r.fiscal_year) THEN RAISE EXCEPTION 'Périmètre incorrect'; END IF;
 IF TG_OP='UPDATE' AND (NEW.company_code,NEW.fiscal_year,NEW.review_id) IS DISTINCT FROM (OLD.company_code,OLD.fiscal_year,OLD.review_id) THEN RAISE EXCEPTION 'Déplacement interdit'; END IF;
 IF TG_TABLE_NAME='accounting_review_source' THEN
  IF NOT EXISTS(SELECT 1 FROM import_batch b WHERE b.company_code=NEW.company_code AND b.fiscal_year=NEW.fiscal_year
    AND b.batch_id=NEW.batch_id AND b.dataset_type=NEW.dataset_type AND b.status='committed') THEN RAISE EXCEPTION 'Lot non validé ou hors périmètre'; END IF;
 ELSIF TG_TABLE_NAME='accounting_control_result' THEN
  IF TG_OP='UPDATE' AND NEW.control_code<>OLD.control_code THEN RAISE EXCEPTION 'Identifiant de contrôle immuable'; END IF;
  SELECT * INTO STRICT ctl FROM accounting_control_catalog WHERE control_code=NEW.control_code;
  IF NEW.status='na' AND NOT ctl.allow_na THEN RAISE EXCEPTION 'Contrôle non dispensable'; END IF;
  IF NEW.status IN ('pass','fail','na') THEN
   NEW.performed_by:=actor_id(); NEW.performed_at:=clock_timestamp();
   IF nullif(btrim(NEW.method_note),'') IS NULL OR (NEW.status<>'na' AND nullif(btrim(NEW.evidence_note),'') IS NULL) THEN
    RAISE EXCEPTION 'Méthode et résultat documentés requis'; END IF;
  ELSE NEW.performed_by:=NULL; NEW.performed_at:=NULL; END IF;
 ELSIF TG_TABLE_NAME='accounting_control_evidence' THEN
  IF NOT accounting_document_ok(NEW.company_code,NEW.fiscal_year,NEW.document_id) THEN RAISE EXCEPTION 'Justificatif non approuvé ou hors périmètre'; END IF;
 ELSIF TG_TABLE_NAME='accounting_finding' THEN
  IF NEW.resolution_document_id IS NOT NULL AND NOT accounting_document_ok(NEW.company_code,NEW.fiscal_year,NEW.resolution_document_id) THEN RAISE EXCEPTION 'Preuve de résolution invalide'; END IF;
 ELSIF TG_TABLE_NAME='accounting_correction' THEN
  IF NEW.posted_document_id IS NOT NULL AND NOT accounting_document_ok(NEW.company_code,NEW.fiscal_year,NEW.posted_document_id) THEN RAISE EXCEPTION 'Preuve de comptabilisation invalide'; END IF;
 END IF;
 RETURN NEW;
END $$;

CREATE FUNCTION accounting_guard_review() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE p fiscal_period%ROWTYPE; b record; reservations boolean;
BEGIN
 IF NOT can_write_company(NEW.company_code) THEN RAISE EXCEPTION 'Accès refusé'; END IF;
 IF TG_OP='INSERT' THEN
  SELECT * INTO STRICT p FROM fiscal_period WHERE company_code=NEW.company_code AND fiscal_year=NEW.fiscal_year;
  IF NEW.as_of_date NOT BETWEEN p.start_date AND p.end_date OR (NEW.scope_type='closing' AND NEW.as_of_date<>p.end_date) THEN RAISE EXCEPTION 'Date de référence incohérente'; END IF;
  IF NEW.status<>'draft' THEN RAISE EXCEPTION 'Créer un brouillon'; END IF;
  NEW.prepared_by:=actor_id(); NEW.submitted_by:=NULL; NEW.submitted_at:=NULL; NEW.reviewed_by:=NULL; NEW.reviewed_at:=NULL;
  RETURN NEW;
 END IF;
 IF (NEW.review_id,NEW.company_code,NEW.fiscal_year,NEW.version_no,NEW.as_of_date,NEW.scope_type,NEW.prepared_by,NEW.created_at)
 IS DISTINCT FROM (OLD.review_id,OLD.company_code,OLD.fiscal_year,OLD.version_no,OLD.as_of_date,OLD.scope_type,OLD.prepared_by,OLD.created_at) THEN RAISE EXCEPTION 'Identité du dossier immuable'; END IF;
 IF OLD.status IN ('approved','approved_with_reservations') THEN
  IF NEW.status='superseded' AND collection_can_review(NEW.company_code) AND (to_jsonb(NEW)-'status')=(to_jsonb(OLD)-'status') THEN RETURN NEW; END IF;
  RAISE EXCEPTION 'Dossier validé figé';
 END IF;
 IF OLD.status IN ('rejected','superseded') THEN RAISE EXCEPTION 'Créer une nouvelle version'; END IF;
 IF OLD.status='draft' THEN
  NEW.submitted_by:=NULL; NEW.submitted_at:=NULL; NEW.reviewed_by:=NULL; NEW.reviewed_at:=NULL;
  IF NEW.status='draft' THEN RETURN NEW; END IF;
  IF NEW.status<>'submitted' THEN RAISE EXCEPTION 'Soumission obligatoire'; END IF;
  IF EXISTS(SELECT 1 FROM accounting_control_catalog c WHERE c.active AND NOT EXISTS(SELECT 1 FROM accounting_control_result t WHERE t.review_id=NEW.review_id AND t.control_code=c.control_code))
  OR EXISTS(SELECT 1 FROM accounting_control_result t WHERE t.review_id=NEW.review_id AND t.status IN ('pending','in_progress')) THEN RAISE EXCEPTION 'Checklist incomplète'; END IF;
  IF EXISTS(SELECT 1 FROM accounting_control_result t WHERE t.review_id=NEW.review_id AND t.status='fail' AND NOT EXISTS(SELECT 1 FROM accounting_finding f WHERE f.review_id=t.review_id AND f.control_code=t.control_code AND f.status<>'resolved')) THEN RAISE EXCEPTION 'Échec sans anomalie ouverte'; END IF;
  IF EXISTS(SELECT 1 FROM accounting_control_result t WHERE t.review_id=NEW.review_id AND t.status IN ('pass','fail') AND t.source_batch_id IS NULL AND NOT EXISTS(SELECT 1 FROM accounting_control_evidence e WHERE e.review_id=t.review_id AND e.control_code=t.control_code)) THEN RAISE EXCEPTION 'Contrôle sans lot source ni justificatif'; END IF;
  NEW.submitted_by:=actor_id(); NEW.submitted_at:=clock_timestamp(); RETURN NEW;
 END IF;
 -- Dossier soumis : décision indépendante. Le validateur ne modifie pas les tests.
 IF NOT collection_can_review(NEW.company_code) OR actor_id() IN (OLD.prepared_by,OLD.submitted_by) THEN RAISE EXCEPTION 'Validation indépendante obligatoire'; END IF;
 IF (to_jsonb(NEW)-ARRAY['status','conclusion','reviewed_by','reviewed_at']) IS DISTINCT FROM (to_jsonb(OLD)-ARRAY['status','conclusion','reviewed_by','reviewed_at']) THEN RAISE EXCEPTION 'Données soumises immuables'; END IF;
 IF NEW.status NOT IN ('approved','approved_with_reservations','rejected') OR nullif(btrim(NEW.conclusion),'') IS NULL THEN RAISE EXCEPTION 'Décision et conclusion requises'; END IF;
 NEW.reviewed_by:=actor_id(); NEW.reviewed_at:=clock_timestamp();
 IF NEW.status='rejected' THEN RETURN NEW; END IF;
 IF EXISTS(SELECT 1 FROM accounting_control_result t WHERE t.review_id=NEW.review_id AND t.performed_by=actor_id()) THEN RAISE EXCEPTION 'Le validateur a exécuté un contrôle du dossier'; END IF;
 IF EXISTS(SELECT 1 FROM v_accounting_control_detail t WHERE t.review_id=NEW.review_id AND (t.status IN ('pending','in_progress') OR (t.status='fail' AND t.blocking) OR (t.status='na' AND NOT t.allow_na))) THEN RAISE EXCEPTION 'Contrôle bloquant ou incomplet'; END IF;
 IF EXISTS(SELECT 1 FROM accounting_finding f WHERE f.review_id=NEW.review_id AND (f.status IN ('open','in_progress') OR (f.blocking AND f.status<>'resolved'))) THEN RAISE EXCEPTION 'Anomalie non traitée'; END IF;
 IF EXISTS(SELECT 1 FROM accounting_review_source s JOIN import_batch b USING(company_code,batch_id) WHERE s.review_id=NEW.review_id AND b.status<>'committed') THEN RAISE EXCEPTION 'Lot source non disponible'; END IF;
 SELECT * INTO STRICT b FROM v_accounting_balance_summary WHERE review_id=NEW.review_id;
 IF b.closing_control<>'pass' OR b.failed_account_controls>0 OR b.missing_account_data>0 OR (b.opening_gap IS NOT NULL AND abs(b.opening_gap)>NEW.tolerance) OR (b.movement_gap IS NOT NULL AND abs(b.movement_gap)>NEW.tolerance) THEN RAISE EXCEPTION 'Balance manquante ou incohérente'; END IF;
 IF EXISTS(SELECT 1 FROM accounting_control_evidence e WHERE e.review_id=NEW.review_id AND NOT accounting_document_ok(e.company_code,e.fiscal_year,e.document_id)) THEN RAISE EXCEPTION 'Justificatif devenu non valide'; END IF;
 IF EXISTS(SELECT 1 FROM accounting_finding f WHERE f.review_id=NEW.review_id AND f.resolution_document_id IS NOT NULL AND NOT accounting_document_ok(f.company_code,f.fiscal_year,f.resolution_document_id)) THEN RAISE EXCEPTION 'Preuve de résolution devenue non valide'; END IF;
 IF EXISTS(SELECT 1 FROM accounting_correction c JOIN v_accounting_correction_balance v USING(company_code,fiscal_year,review_id,correction_id) WHERE c.review_id=NEW.review_id AND (c.status='proposed' OR (c.status='posted' AND (v.balance_status<>'pass' OR NOT accounting_document_ok(c.company_code,c.fiscal_year,c.posted_document_id))))) THEN RAISE EXCEPTION 'Correction proposée non traitée ou écriture déséquilibrée'; END IF;
 SELECT EXISTS(SELECT 1 FROM accounting_finding WHERE review_id=NEW.review_id AND status='residual') OR EXISTS(SELECT 1 FROM accounting_control_result WHERE review_id=NEW.review_id AND status='fail') INTO reservations;
 IF reservations AND NEW.status<>'approved_with_reservations' THEN RAISE EXCEPTION 'Réserves à déclarer'; END IF;
 IF NOT reservations AND NEW.status<>'approved' THEN RAISE EXCEPTION 'Aucune réserve documentée'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER accounting_review_guard BEFORE INSERT OR UPDATE ON accounting_review FOR EACH ROW EXECUTE FUNCTION accounting_guard_review();
CREATE FUNCTION accounting_initialize_controls() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
BEGIN
 INSERT INTO accounting_control_result(company_code,fiscal_year,review_id,control_code)
 SELECT NEW.company_code,NEW.fiscal_year,NEW.review_id,control_code FROM accounting_control_catalog WHERE active;
 RETURN NEW;
END $$;
CREATE TRIGGER accounting_review_initialize AFTER INSERT ON accounting_review FOR EACH ROW EXECUTE FUNCTION accounting_initialize_controls();

-- Sécurité: réutiliser les fonctions RLS du socle. DELETE limité, aucun TRUNCATE à l'API.
DO $$
DECLARE t text;
BEGIN
 FOREACH t IN ARRAY ARRAY['accounting_review','accounting_review_source','accounting_control_result','accounting_control_evidence','accounting_finding','accounting_correction','accounting_correction_line'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY ar_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY ar_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  EXECUTE format('CREATE POLICY ar_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  IF t<>'accounting_review' THEN
   EXECUTE format('CREATE TRIGGER ar_child_guard BEFORE INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.accounting_guard_child()',t);
  END IF;
  -- Seules les pièces de travail remplaçables peuvent être retirées en brouillon.
  IF t IN ('accounting_review_source','accounting_control_evidence','accounting_correction_line') THEN
   EXECUTE format('CREATE POLICY ar_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t);
  END IF;
  EXECUTE format('CREATE TRIGGER ar_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
  EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code,fiscal_year)', 'ix_'||t||'_scope',t);
 END LOOP;
END $$;
CREATE INDEX ix_accounting_findings_open ON accounting_finding(review_id,status,blocking);
CREATE INDEX ix_accounting_control_status ON accounting_control_result(review_id,status);
CREATE INDEX ix_accounting_evidence_doc ON accounting_control_evidence(document_id);
INSERT INTO schema_version(version,description) VALUES('1.2-accounting-review','16 axes et 140 contrôles de fiabilisation comptable');
REVOKE ALL ON ALL TABLES IN SCHEMA atlas FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA atlas FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA atlas FROM PUBLIC;
COMMIT;

/* ---------------------------------------------------------------------------
 CAHIER DES CHARGES DU FRONTEND / BACKEND
 Navigation : société > exercice > date de référence > version du dossier.
 Pages : synthèse, contrôles par cycle, balance, journal, anomalies, corrections,
 justificatifs, décision de validation, historique et export du dossier de travail.
 Interface : filtres P1/P2/P3, blocage, statut, compte, responsable, échéance.
 Un contrôle dispose de méthode, montant attendu/observé, tolérance, échantillon,
 résultat, pièces, analyste, date et motif N/A. La soumission exige un document lié ou un lot source choisi pour chaque pass/fail.
 L'API doit vérifier que la preuve correspond réellement au contrôle et à son résultat.
 Aucune écriture n'est envoyée automatiquement au logiciel comptable.
 Les contrôles métiers non calculés dans les vues nécessitent saisie et vérification.
 Les tests d'équilibre du bilan/CPC, de cut-off et de rapprochement des auxiliaires
 reposent sur le mapping validé et les pièces de travail; ne pas coder de ligne CGNC
 universelle sans vérifier le modèle et le plan de comptes utilisés.
 La balance automatique présume un lot complet, au niveau des comptes de détail,
 avec convention débit - crédit. Les mouvements et ouvertures manquants empêchent
 une approbation; le dossier peut rester en brouillon ou être rejeté.
 L'identifiant de pièce du journal doit être adapté à l'ERP : les alertes ne bloquent
 pas automatiquement une revue car une pièce peut couvrir plusieurs dates/journaux.
 Le statut approved atteste seulement une validation interne du dossier de travail.
 Les revues provisoires ne valent pas validation des comptes annuels.
 Les résultats non bloquants en échec nécessitent une anomalie résiduelle explicite;
 aucun constat ouvert n'est autorisé à l'approbation. Pour corriger un dossier soumis,
 rejeter puis créer une nouvelle version (conserver la précédente).
 Pour remplacer une revue approuvée : superseded et approbation de la nouvelle revue
 dans la même transaction; rollback si la nouvelle validation échoue.
 Ne pas agréger les montants d'impact des anomalies sans dédoublonnage.

 INTÉGRATION : réutilise company, fiscal_period, app_user, company_access, document,
 import_batch, trial_balance, ledger_entry, schema_version, audit_event et les fonctions
 actor_id, can_read_company, can_write_company, collection_can_review, capture_audit.
 Ne remplace pas financial_version, adjustment, reconciliation ni collection_records.
 L'API doit relier le dossier à la version financière utilisée (migration future si
 lien FK exigé) et vérifier la disponibilité des données de collecte P1 applicables.
 Ne pas présenter une version financière comme fiabilisée sans dossier correspondant.
 Les imports committés et documents approuvés doivent être immuables/versionnés dans
 le socle et le stockage objet, sinon une revue approuvée peut perdre sa validité.
 Le SQL ne met pas en place cette immutabilité sur les tables des modules précédents.
 La base de production doit empêcher les écritures directes et l'usurpation du GUC
 atlas.user_id; seul un backend de confiance (non-owner sans BYPASSRLS) le fixe dans
 chaque transaction après authentification. Accorder les droits SELECT aux vues et
 tables nécessaires et EXECUTE aux fonctions, INSERT/UPDATE aux tables de travail,
 USAGE aux séquences concernées; DELETE limité aux trois tables ci-dessus.
 Le catalogue est réservé aux migrations administratives et doit rester stable pour
 les dossiers historiques; une évolution doit être versionnée. Les fonctions
 invoker et triggers requièrent les droits correspondants du rôle API.

 EXEMPLES (séparément; avec utilisateur authentifié et habilité):
 BEGIN;
 SELECT set_config('atlas.user_id','1',true); -- remplacer par l'identifiant réel
 INSERT INTO atlas.accounting_review(company_code,fiscal_year,version_no,as_of_date,scope_type,scope_note,prepared_by)
 VALUES ('S01',2025,1,DATE '2025-12-31','closing','Balance et états annuels',atlas.actor_id()) RETURNING review_id;
 COMMIT;
 -- L'insertion initialise les 140 résultats, tous pending. Aucun montant fictif.
 -- Lier ensuite les lots réellement importés avec INSERT INTO accounting_review_source.
 SELECT * FROM atlas.v_accounting_review_dashboard WHERE company_code='S01' AND fiscal_year=2025;
 SELECT * FROM atlas.v_accounting_control_detail WHERE company_code='S01' AND fiscal_year=2025 AND priority=1 ORDER BY axis_order,control_order;
 SELECT * FROM atlas.v_accounting_balance_account WHERE account_control<>'pass';
 SELECT * FROM atlas.v_accounting_journal_control WHERE check_status<>'pass';
 SELECT * FROM atlas.v_accounting_open_findings WHERE company_code='S01';
 SELECT * FROM atlas.v_accounting_correction_balance WHERE balance_status<>'pass';

 API REST à implémenter :
 POST /companies/{company}/periods/{year}/accounting-reviews
 GET /accounting-reviews/{id}/dashboard
 GET /accounting-reviews/{id}/controls?axis=&status=&priority=
 PATCH /accounting-reviews/{id}/controls/{code}
 POST /accounting-reviews/{id}/sources ; POST /controls/{code}/evidence
 GET /accounting-reviews/{id}/balance ; GET /accounting-reviews/{id}/journal
 POST /accounting-reviews/{id}/findings ; PATCH /findings/{id}
 POST /findings/{id}/corrections ; POST /corrections/{id}/lines
 POST /accounting-reviews/{id}/submit ; POST /accounting-reviews/{id}/decision
 GET /accounting-reviews/{id}/export ; GET /accounting-reviews/{id}/history

 RECETTE avant production :
 01. 16 axes, 140 contrôles uniques; 140 résultats pending à la création.
 02. Société/exercice, lots et justificatifs hors périmètre refusés.
 03. Balance vide ou déséquilibrée : approbation refusée.
 04. Ouverture et mouvements manquants : NULL, jamais zéro par défaut; approbation refusée.
 05. Écart de reconstitution du solde d'un compte : alerte et blocage.
 06. Contrôles non applicables motivés; contrôles non dispensables protégés.
 07. Échec sans anomalie, checklist incomplète : soumission refusée.
 08. Auto-validation et validation par analyste refusées.
 09. Anomalie critique non résolue : approbation refusée.
 10. Écriture corrective non équilibrée ou sans preuve : approbation refusée.
 11. Réserve non bloquante : décision approved_with_reservations exigée.
 12. Dossier soumis/approuvé : modification enfant refusée; nouvelle version.
 13. RLS, authentification, privilèges, audit et concurrence (y compris modifications
     des lots sources et pièces dans le socle) à vérifier sur PostgreSQL 15+.
 14. Vérifier les seuils de matérialité, plans de comptes et obligations par exercice.
 15. Vérifier que le dossier ne peut être confondu avec une certification externe.
 --------------------------------------------------------------------------- */
