/*=============================================================================
 ATLAS FINANCE | CAHIER DES CHARGES FONCTIONNEL ET TECHNIQUE + SCHEMA SQL
 Version 1.0 | 27/11/2026 | PostgreSQL 15+ | UTF-8 | Langue : francais
 =============================================================================
 01. OBJET ET PERIMETRE
 Application web de pilotage financier, comptable, strategique et des risques
 pour un portefeuille initial de 17 PME SARL operant au Maroc. Remplace la
 saisie eparpillee du classeur Excel et prolonge Atlas_Finance.html (version locale).
 Objectif : fiabiliser les donnees, comprendre la creation de valeur, comparer
 les societes, objectiver les besoins de financement et soumettre des decisions
 motivees aux gerants et associes. Ne pas presupposer qu'un emprunt est souhaitable.
 Unite monetaire MAD (pas de milliers); taux = decimaux (0.12 = 12 %).
 Historique initial 2022-2026, previsions initiales 2027-2029, parametrables.
 2026 non clos par defaut. Aucun chiffre reel, seuil legal ou conclusion fictive.
 Analyse individuelle et comparaison de portefeuille; consolidation statutaire
 et elimination intersocietes exclues du MVP, a traiter separement si necessaire.

 02. UTILISATEURS ET RESPONSABILITES
 Administrateur : parametre societes, referentiels, comptes et habilitations.
 Analyste : collecte, import, retraitements, analyse, scenarios, recommandations.
 Validateur : revue contradictoire, validation ou rejet motive, gel des versions.
 Direction/associe : consultation des donnees validees, arbitrage et decisions.
 Lecteur BI : acces lecture aux vues autorisees; aucune ecriture.
 Le schema fournit une isolation par societe; la restriction fine par role,
 publication et separation saisie/validation doit etre appliquee par l'API.
 Pas de compte administrateur preconfigure, pas de mot de passe en clair.

 03. UX / PAGES A REALISER (navigation responsive, sidebar repliable)
 P01 Accueil : KPI de portefeuille, alertes de qualite et de risque, taches,
     filtre societe/exercice/version et statut provisoire/valide, favoris.
 P02 Portefeuille : comparaison, tendances et secteurs; ne pas moyenner les
     ratios sans methode documentee; distinguer non disponible de zero.
 P03 Societe : identite, secteur, dirigeants, associes, capital, historique,
     perimetre, conventions, documents et contacts professionnels.
 P04 Checklist : 43 taches d'origine + extensions; statut, echeance, preuve,
     priorite, attribution, N/A motive; progression hors N/A justifies.
 P05 Documents : depot Excel/CSV/PDF, typologie, version, empreinte, source,
     classification, date de validite, acces restreint, historique de revue.
 P06 Import : balances, grand livre, releves, etats financiers, apercu,
     mapping de colonnes, erreurs par ligne, doublons, reconciliation et rollback.
 P07 Mapping et retraitements : CGNC -> rubriques analytiques, sens debit/credit,
     dates d'effet, validation des regles, pont origine/reclassements/ajustements.
 P08 Etats financiers : bilan, CPC, ESG, ETIC, tableau de financement disponibles;
     bilan fonctionnel net simplifie et financier par echeances; bilan brut si
     donnees suffisantes; SIG, CAF, flux, analyse verticale/horizontale, ratios.
 P09 Diagnostic : constat chiffre, cause, consequence, preuve, recommandation,
     materialite, responsable, comparaison historique/sectorielle, avis final.
 P10 Business Model : 9 blocs du Canvas; segments, valeur, canaux, relations,
     revenus, ressources, activites, partenaires, couts; prix/volume/mix,
     saisonnalite, capacite, concentration, dependances, achats importes,
     rentabilite par produit/client et economie unitaire si donnees disponibles.
 P11 Strategie : SWOT, PESTEL, Porter, benchmark comparable; source/date/perimetre.
 P12 Risques : liquidite, solvabilite, credit client, operationnel, fiscal,
     juridique, social, gouvernance, concentration, change indirect, secteur,
     cyber et fraude; risque brut/residuel, controles, plan, proprietaire, revue.
 P13 Juridique/fiscal/social : statuts, pouvoirs, conventions, RC, ICE, IF,
     IS/TVA, CNSS, obligations comptables, delais de paiement, litiges,
     garanties et engagements; texte officiel versionne et applicabilite justifiee.
 P14 Appetence : plafond dette, gearing, tresorerie minimale, DSCR, garanties,
     rendement, recuperation, dividendes, CCA, stress et maintien du controle.
 P15 Financement : fonds propres, autofinancement, CCA stables/exigibles, credit
     fournisseur, banque, leasing, factoring selon pertinence; comparer couts,
     maturite, garanties, clauses, impact cash, risque et souplesse.
 P16 Investissements : CAPEX, flux incrementaux, VAN, TRI, payback, ROIC, WACC
     si justifie; evaluation patrimoniale/DCF/multiples en option; sensibilites.
 P17 Previsions : scenarios central/prudent/favorable, budget cash mensuel,
     CPC/bilan/flux previsionnels integres, plan de financement, stress tests
     (CA, marge, DSO/DPO/DIO, taux, remboursement CCA), reverse stress test.
 P18 Actions : recommandations, impacts, couts, priorites, responsables,
     echeances, decisions des associes et mesure de l'efficacite.
 P19 Reporting : fiche societe, diagnostic, rapports de risques, financement,
     rapport portefeuille, presentation direction; export PDF/XLSX/CSV et BI.
 P20 Ressources : dictionnaire KPI, methodologie, competences, sources officielles.
 P21 Administration : roles, parametres, import/export JSON local, journal,
     sauvegardes, historique des versions, notifications et referentiels.

 04. PARCOURS METIER / REGLES TRANSVERSES
 Collecter -> controler -> mapper -> retraiter -> valider -> analyser ->
 diagnostiquer -> simuler -> arbitrer -> suivre. Chaque constat doit pointer
 vers un chiffre, une preuve, une date et une version. Brouillon modifiable;
 version validee immuable, correction par nouvelle version; ne jamais ecraser
 une donnee source. Workflow validation: soumis -> valide/rejete, auteur
 distinct du validateur, justification obligatoire pour rejet et derogation.
 Une valeur inconnue = NULL; zero signifie zero confirme. Ratios non calculables
 = NULL; afficher la raison (donnee manquante, denominateur nul/non pertinent).
 CCA : classer par exigibilite et convention; stable n'est pas capitaux propres
 juridiques. Le compte courant a vue doit rester exigible. Pas de double comptage.
 Analyse en MAD et par exercice comparable; distinguer TTC/HT, brut/net,
 jours reels de periode, stocks et soldes moyens vs fin de periode.
 Les seuils de scoring, alertes et appetence sont internes, jamais universels.
 Les references legislatives sont a verifier dans les sources marocaines
 officielles a la date d'analyse; pas de taux d'IS/TVA ou seuil de delai code en dur.
 Sources a consulter : DGI, SGG, OMPIC, CNSS, Ministere de l'Economie et des
 Finances, Bank Al-Maghrib, HCP. Saisir loi/article/date d'effet et preuve.
 Domestique ne signifie pas absence de risque de change (intrants importes).

 04-BIS. DONNEES A COLLECTER ET CALCULS METIER A VALIDER
 Bilan detaille : actif brut/net, amortissements, provisions, stocks et ageing,
 clients, fournisseurs, comptes lies, caisse/banque, CP, dette et echeances.
 CPC detaille : ventes marchandises, production, variations stocks, achats,
 charges externes/personnel/impots, dotations/reprises, produits financiers,
 charges financieres, non courant, IS. ESG et ETIC : SIG, CAF, engagements,
 methodes comptables, evenements, immobilisations et informations fiscales.
 Donnees operationnelles : volumes/prix, capacite, effectifs, contrats, clients,
 fournisseurs, commandes, carnet, saisonnalite, litiges et projets CAPEX.
 SIG : marge commerciale = ventes marchandises - cout achats revendus;
 production exercice = production vendue + stockee + immobilisee;
 VA = marge commerciale + production - consommation externe; EBE = VA +
 subventions exploitation - impots/taxes exploitation - charges personnel.
 Resultat courant = exploitation + financier; net = courant + non courant - IS.
 CAF : partir du net, retraiter dotations/reprises eligibles, cessions et
 autres postes sans flux selon ESG/CGNC et methode retenue; conserver le pont.
 Ces SIG/CAF sont stockes dans financial_snapshot et doivent etre rapproches
 des etats source; leur reconstruction depuis la balance est un lot API.
 Bilan financier : reclasser actifs/passifs par maturite, valeur et exigibilite;
 utiliser maturity_exposure et conventions CCA; documenter creances douteuses,
 stocks obsoletes, garanties et engagements hors bilan.
 Seuil de rentabilite = charges fixes / taux marge sur cout variable (si >0).
 ROIC = NOPAT / capital investi moyen (definition et fiscalite documentees).
 WACC = E/(D+E)*Ke + D/(D+E)*Kd*(1-taux fiscal marginal pertinent), avec
 hypotheses de risque, ponderations, couts, fiscalite et limites PME justifies.
 Payback : cumul flux incrementaux jusqu'a recuperation initiale; ne pas
 confondre payback simple et actualise. DCF : actualiser FCF coherents avec
 WACC, valeur terminale justifiee, dette nette et autres ajustements documentes.
 Ne pas appliquer automatiquement un taux fiscal, un WACC ou un DSCR cible.
 Les calculs avances (SIG reconstruits, CAF, ROIC, WACC, payback, DCF, bilan
 financier complet, stress/reverse stress) sont des exigences de developpement,
 non des fonctions SQL deja livrees. Les vues presentes couvrent les ratios,
 le cash simplifie, l'annuite/capacite indicative, la VAN et le TRI conventionnel.

 05. ARCHITECTURE CIBLE ET CONTRATS API (a developper, non fournis par SQL)
 Frontend React/Vue ou equivalent; backend REST versionne /api/v1; PostgreSQL;
 stockage documentaire prive (hors DB, cles objets opaques); authentification
 via fournisseur OIDC, MFA pour profils sensibles, TLS et sessions courtes.
 Pas d'acces SQL direct depuis navigateur. API avec requetes parametrees et
 transaction par requete, controle d'autorisation sur chaque objet. Formats
 JSON: montants decimal string ou type decimal exact, dates ISO 8601.
 GET/POST /companies ; GET/PATCH /companies/{code}; GET /companies/{code}/periods
 GET/POST /companies/{code}/documents ; POST /imports ; GET /imports/{id}/errors
 POST /imports/{id}/validate ; POST /imports/{id}/commit (idempotence)
 GET/PATCH /companies/{code}/tasks ; POST /tasks/{id}/review
 GET/POST /companies/{code}/financial-versions ; POST /financial-versions/{id}/submit
 POST /financial-versions/{id}/approve ou /reject ; GET /financial-versions/{id}/kpis
 GET/POST /companies/{code}/business-model, /strategy, /diagnostics, /risks,
   /compliance, /risk-appetite, /funding, /investments, /forecasts, /actions
 POST /forecasts/{id}/calculate ; POST /stress-tests ; GET /portfolio/kpis
 POST /reports ; GET /reports/{id} ; GET /exports/{dataset} ; GET /audit
 Pagination, tri, filtres, validation serveur, 400/401/403/404/409/422,
 controle optimiste de version (ETag ou row_version), journal de requetes.
 Traitements lourds via jobs avec etat, progression, erreurs et retry idempotent.
 Migration HTML : lire sauvegarde JSON, previsualiser les correspondances,
 importer en zone tampon, reconcilier par societe/exercice; rollback sur erreur.

 06. EXIGENCES NON FONCTIONNELLES (cibles proposees a valider)
 Temps de reponse p95 < 2 s pour pages usuelles et 17 societes hors exports;
 chargement 100k lignes balance/grand livre en tache asynchrone; pagination.
 Responsive desktop/tablette, clavier, contrastes, libelles explicites;
 FR par defaut, MAD, Africa/Casablanca pour affichage, timestamps stockes UTC.
 Sauvegardes chiffrees quotidiennes + PITR si disponible; RPO cible 24 h,
 RTO cible 4 h; exercice de restauration trimestriel. Retention et purge a valider.
 Respect de la confidentialite et des obligations marocaines de protection des
 donnees (applicabilite et formalites a verifier avec responsable juridique).
 Chiffrement en transit/au repos, liens documents temporaires, antivirus,
 limites taille/type, controle des exports, journalisation et alertes.
 Tests : unitaires formules, integration SQL/API, RBAC/RLS, import, e2e,
 performance, sauvegarde/reprise, accessibilite, recettes metier et securite.
 Environnements dev/test/prod distincts, migrations versionnees, CI/CD,
 supervision, erreurs sans donnees financieres, rotation des secrets.

 07. PLAN DE REALISATION
 MVP : societes, habilitations, documents, collecte, import, mapping manuel,
     versions bilan/CPC, ratios, checklist, diagnostic et dashboard.
 Lot 2 : Business Model, strategie, risques, juridique, actions, reporting BI.
 Lot 3 : previsions integrees, stress, financements, investissements, decisions.
 Lot 4 : automatisation mapping, import JSON historique, notifications,
     securite avancee, recette, formation, documentation et exploitation.
 Livrables : code source web/API, migrations, diagramme ER, OpenAPI, tests,
     dictionnaire, guide utilisateur, procedure sauvegarde, rapports BI/PDF.
 Ce fichier est un schema initial concu pour execution sur base PostgreSQL vide, avec
     referentiels et vues. Il ne cree ni serveur, ni interface, ni authentification
     externe, ni connecteur BI, ni moteur d'import/retraitement automatique.
 Le script n'est pas une migration rejouable: utiliser outil de migrations.
=============================================================================*/
BEGIN;
CREATE SCHEMA atlas;
SET LOCAL search_path = atlas, public;

CREATE DOMAIN mad AS numeric(20,2);
CREATE DOMAIN ratio AS numeric(18,8);
CREATE TYPE task_status AS ENUM ('todo','in_progress','blocked','submitted','done','not_applicable');
CREATE TYPE review_status AS ENUM ('draft','submitted','approved','rejected','superseded');
CREATE TYPE access_role AS ENUM ('analyst','reviewer','director','viewer','bi_reader','admin');
CREATE TYPE period_status AS ENUM ('open','provisional','closed');
CREATE TYPE severity AS ENUM ('low','moderate','high','critical');
CREATE TABLE schema_version (version text PRIMARY KEY, installed_at timestamptz NOT NULL DEFAULT now(), description text NOT NULL);
INSERT INTO schema_version VALUES ('1.0',now(),'Cahier des charges Atlas Finance : schema initial');

-- IDENTITE, HABILITATIONS, REFERENTIELS
CREATE TABLE app_user (
 user_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 oidc_subject text NOT NULL UNIQUE, display_name text NOT NULL,
 email text, active boolean NOT NULL DEFAULT true, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE company (
 company_code text PRIMARY KEY, legal_name text, trade_name text,
 legal_form text NOT NULL DEFAULT 'SARL', sector text, activity text,
 ice text, rc text, rc_city text, tax_id text, cnss_id text, city text,
 country char(2) NOT NULL DEFAULT 'MA', currency char(3) NOT NULL DEFAULT 'MAD',
 incorporation_date date, capital mad CHECK(capital>=0), manager_name text,
 analyst_id bigint REFERENCES app_user, source_note text, notes text,
 active boolean NOT NULL DEFAULT true, created_at timestamptz NOT NULL DEFAULT now(),
 CHECK(ice IS NULL OR ice ~ '^[0-9]{15}$'), UNIQUE(ice), UNIQUE(rc,rc_city)
);
CREATE TABLE company_access (
 company_code text NOT NULL REFERENCES company, user_id bigint NOT NULL REFERENCES app_user,
 role access_role NOT NULL, granted_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(company_code,user_id)
);
CREATE TABLE fiscal_period (
 company_code text NOT NULL REFERENCES company, fiscal_year integer NOT NULL CHECK(fiscal_year BETWEEN 1900 AND 2200),
 start_date date NOT NULL, end_date date NOT NULL, status period_status NOT NULL DEFAULT 'open',
 PRIMARY KEY(company_code,fiscal_year), CHECK(end_date>=start_date)
);
CREATE TABLE shareholder (
 shareholder_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL REFERENCES company, name text NOT NULL, ownership_fraction ratio CHECK(ownership_fraction BETWEEN 0 AND 1),
 valid_from date NOT NULL, valid_to date, evidence text, CHECK(valid_to IS NULL OR valid_to>=valid_from)
);
CREATE TABLE source_reference (
 source_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, institution text NOT NULL,
 title text NOT NULL, url text, reference_text text, publication_date date,
 effective_from date, effective_to date, verified_on date, verified_by bigint REFERENCES app_user,
 CHECK(effective_to IS NULL OR effective_from IS NULL OR effective_to>=effective_from)
);
CREATE TABLE document (
 document_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL REFERENCES company, fiscal_year integer,
 document_type text NOT NULL, title text NOT NULL, version_no integer NOT NULL DEFAULT 1 CHECK(version_no>0),
 object_key text NOT NULL UNIQUE, original_filename text NOT NULL, mime_type text,
 sha256 text CHECK(sha256 IS NULL OR sha256 ~ '^[0-9a-fA-F]{64}$'), size_bytes bigint CHECK(size_bytes>=0),
 classification text NOT NULL DEFAULT 'confidential', document_date date, received_at timestamptz NOT NULL DEFAULT now(),
 uploaded_by bigint REFERENCES app_user, scan_status text NOT NULL DEFAULT 'pending' CHECK(scan_status IN ('pending','clean','rejected')),
 review review_status NOT NULL DEFAULT 'draft', source_note text,
 UNIQUE(company_code,document_id), FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period
);
CREATE TABLE checklist_template (
 task_code text PRIMARY KEY, stage text NOT NULL, task_name text NOT NULL, expected_evidence text NOT NULL,
 sort_order integer NOT NULL UNIQUE, mandatory boolean NOT NULL DEFAULT true
);
CREATE TABLE checklist_item (
 company_code text NOT NULL REFERENCES company, task_code text NOT NULL REFERENCES checklist_template,
 status task_status NOT NULL DEFAULT 'todo', assignee_id bigint REFERENCES app_user,
 due_date date, evidence_document_id bigint, evidence_note text, notes text,
 updated_at timestamptz NOT NULL DEFAULT now(), reviewed_by bigint REFERENCES app_user, reviewed_at timestamptz,
 PRIMARY KEY(company_code,task_code), FOREIGN KEY(company_code,evidence_document_id) REFERENCES document(company_code,document_id),
 CHECK(status<>'not_applicable' OR NULLIF(btrim(notes),'') IS NOT NULL),
 CHECK(status<>'done' OR evidence_document_id IS NOT NULL OR NULLIF(btrim(evidence_note),'') IS NOT NULL)
);
-- La checklist d'origine suit la mission globale; une campagne annuelle optionnelle conserve l'historique.
CREATE TABLE annual_checklist (
 company_code text NOT NULL, fiscal_year integer NOT NULL, task_code text NOT NULL REFERENCES checklist_template,
 status task_status NOT NULL DEFAULT 'todo', assignee_id bigint REFERENCES app_user, due_date date, evidence_note text, notes text,
 PRIMARY KEY(company_code,fiscal_year,task_code), FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 CHECK(status<>'not_applicable' OR NULLIF(btrim(notes),'') IS NOT NULL),
 CHECK(status<>'done' OR NULLIF(btrim(evidence_note),'') IS NOT NULL)
);

-- INGESTION COMPTABLE : donnees sources et erreurs preservees
CREATE TABLE import_batch (
 batch_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, fiscal_year integer NOT NULL,
 document_id bigint, dataset_type text NOT NULL CHECK(dataset_type IN ('trial_balance','ledger','financial_statement','bank','receivables','payables','inventory','json','other')),
 idempotency_key text NOT NULL, status text NOT NULL DEFAULT 'staged' CHECK(status IN ('staged','validated','committed','rejected','rolled_back')),
 row_count integer CHECK(row_count>=0), error_count integer CHECK(error_count>=0), created_by bigint REFERENCES app_user,
 created_at timestamptz NOT NULL DEFAULT now(), committed_at timestamptz, notes text,
 UNIQUE(company_code,idempotency_key), UNIQUE(company_code,batch_id),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE import_row (
 company_code text NOT NULL, batch_id bigint NOT NULL, row_no integer NOT NULL CHECK(row_no>0),
 raw_payload jsonb NOT NULL, normalized_payload jsonb, error_messages jsonb,
 PRIMARY KEY(batch_id,row_no), FOREIGN KEY(company_code,batch_id) REFERENCES import_batch(company_code,batch_id)
);
CREATE TABLE trial_balance (
 company_code text NOT NULL, batch_id bigint NOT NULL, account_code text NOT NULL, account_label text NOT NULL,
 opening_debit mad CHECK(opening_debit>=0), opening_credit mad CHECK(opening_credit>=0),
 movement_debit mad CHECK(movement_debit>=0), movement_credit mad CHECK(movement_credit>=0),
 closing_debit mad NOT NULL CHECK(closing_debit>=0), closing_credit mad NOT NULL CHECK(closing_credit>=0),
 closing_balance mad GENERATED ALWAYS AS (closing_debit-closing_credit) STORED,
 PRIMARY KEY(batch_id,account_code), FOREIGN KEY(company_code,batch_id) REFERENCES import_batch(company_code,batch_id)
);
CREATE TABLE ledger_entry (
 entry_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, batch_id bigint NOT NULL,
 source_line integer NOT NULL, entry_date date NOT NULL, journal_code text, voucher_ref text,
 account_code text NOT NULL, counterparty_ref text, label text,
 debit mad NOT NULL CHECK(debit>=0), credit mad NOT NULL CHECK(credit>=0),
 due_date date, UNIQUE(batch_id,source_line), FOREIGN KEY(company_code,batch_id) REFERENCES import_batch(company_code,batch_id),
 CHECK(debit=0 OR credit=0)
);
CREATE TABLE statement_line (
 line_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, batch_id bigint NOT NULL,
 statement_type text NOT NULL CHECK(statement_type IN ('BILAN','CPC','ESG','ETIC','TF','CASHFLOW')),
 line_code text NOT NULL, label text NOT NULL, amount mad, source_page text, original_value text,
 UNIQUE(batch_id,statement_type,line_code), FOREIGN KEY(company_code,batch_id) REFERENCES import_batch(company_code,batch_id)
);
CREATE TABLE accounting_mapping (
 mapping_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 account_pattern text NOT NULL, match_type text NOT NULL CHECK(match_type IN ('exact','prefix')),
 target_metric text NOT NULL, multiplier smallint NOT NULL CHECK(multiplier IN (-1,1)),
 valid_from date NOT NULL, valid_to date, rationale text NOT NULL, review review_status NOT NULL DEFAULT 'draft',
 approved_by bigint REFERENCES app_user, approved_at timestamptz,
 CHECK(valid_to IS NULL OR valid_to>=valid_from), CHECK(review<>'approved' OR (approved_by IS NOT NULL AND approved_at IS NOT NULL))
);

-- VERSIONS FINANCIERES ET RETRAITEMENTS
CREATE TABLE financial_version (
 version_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, fiscal_year integer NOT NULL,
 version_no integer NOT NULL CHECK(version_no>0), basis text NOT NULL DEFAULT 'CGNC_retreated_net',
 status review_status NOT NULL DEFAULT 'draft', prepared_by bigint NOT NULL REFERENCES app_user,
 reviewed_by bigint REFERENCES app_user, reviewed_at timestamptz, review_comment text,
 source_document_id bigint, notes text, created_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(company_code,fiscal_year,version_no), UNIQUE(company_code,version_id),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 FOREIGN KEY(company_code,source_document_id) REFERENCES document(company_code,document_id),
 CHECK(reviewed_by IS NULL OR reviewed_by<>prepared_by),
 CHECK(status NOT IN ('approved','rejected','superseded') OR (reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)),
 CHECK(status<>'rejected' OR NULLIF(btrim(review_comment),'') IS NOT NULL)
);
CREATE UNIQUE INDEX one_approved_version_per_period ON financial_version(company_code,fiscal_year) WHERE status='approved';
CREATE TABLE financial_snapshot (
 version_id bigint PRIMARY KEY, company_code text NOT NULL,
 fixed_assets_net mad, inventory mad, operating_receivables mad, nonoperating_assets mad, cash_assets mad,
 equity mad, stable_financial_debt mad, stable_cca mad, other_stable_liabilities mad,
 operating_payables mad, nonoperating_liabilities mad, callable_cca mad, cash_liabilities mad,
 revenue_ht mad, purchases_consumed_ht mad, personnel_costs mad, trade_margin mad, production mad,
 external_consumption mad, value_added mad, operating_subsidies mad, operating_taxes mad,
 ebe mad, operating_income mad, financial_income mad, noncurrent_income mad, interest_expense mad,
 income_tax mad, net_income mad, caf mad, dividends mad,
 customer_receivables_ttc mad, supplier_payables_ttc mad, sales_ttc mad, purchases_ttc mad,
 opening_customer_receivables_ttc mad, opening_supplier_payables_ttc mad, opening_inventory mad,
 opening_total_assets mad, opening_equity mad, capex mad, operating_cashflow mad,
 investing_cashflow mad, financing_cashflow mad, opening_cash_net mad,
 reported_assets mad, reported_liabilities mad, reported_net_income mad,
 source_note text, FOREIGN KEY(company_code,version_id) REFERENCES financial_version(company_code,version_id)
);
CREATE TABLE adjustment (
 adjustment_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, version_id bigint NOT NULL,
 account_code text, from_metric text, to_metric text, amount mad NOT NULL, rationale text NOT NULL,
 evidence_document_id bigint, prepared_by bigint REFERENCES app_user, reviewed_by bigint REFERENCES app_user,
 review review_status NOT NULL DEFAULT 'draft',
 FOREIGN KEY(company_code,version_id) REFERENCES financial_version(company_code,version_id),
 FOREIGN KEY(company_code,evidence_document_id) REFERENCES document(company_code,document_id),
 CHECK(reviewed_by IS NULL OR reviewed_by IS DISTINCT FROM prepared_by)
);
CREATE TABLE reconciliation (
 reconciliation_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, version_id bigint NOT NULL,
 control_code text NOT NULL, source_amount mad, calculated_amount mad,
 tolerance mad NOT NULL DEFAULT 0.01 CHECK(tolerance>=0),
 difference mad GENERATED ALWAYS AS (calculated_amount-source_amount) STORED,
 status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','pass','fail','waived')),
 explanation text, reviewer_id bigint REFERENCES app_user, evidence_document_id bigint,
 FOREIGN KEY(company_code,version_id) REFERENCES financial_version(company_code,version_id),
 FOREIGN KEY(company_code,evidence_document_id) REFERENCES document(company_code,document_id),
 CHECK(status<>'waived' OR (reviewer_id IS NOT NULL AND NULLIF(btrim(explanation),'') IS NOT NULL)),
 CHECK(status<>'pass' OR (source_amount IS NOT NULL AND calculated_amount IS NOT NULL AND abs(calculated_amount-source_amount)<=tolerance))
);
CREATE TABLE maturity_exposure (
 exposure_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, version_id bigint NOT NULL,
 exposure_type text NOT NULL CHECK(exposure_type IN ('customer','supplier','inventory','bank_debt','cca','lease','other')),
 counterparty_ref text, contract_ref text, amount mad NOT NULL, due_date date, callable_on_demand boolean,
 guarantee_note text, currency char(3) NOT NULL DEFAULT 'MAD', evidence_note text,
 FOREIGN KEY(company_code,version_id) REFERENCES financial_version(company_code,version_id)
);
CREATE TABLE cca_agreement (
 agreement_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 associate_name text NOT NULL, contract_date date, maturity_date date, blocked_until date,
 repayable_on_demand boolean, interest_rate ratio, subordination_note text, balance mad,
 classification text CHECK(classification IN ('stable','callable','to_verify')), justification text, evidence_note text,
 CHECK(classification IS DISTINCT FROM 'stable' OR (repayable_on_demand IS FALSE AND justification IS NOT NULL))
);

-- ANALYSE QUALITATIVE, STRATEGIE, CONCENTRATION
CREATE TABLE business_block (block_code text PRIMARY KEY, name text NOT NULL, guiding_question text NOT NULL, sort_order integer NOT NULL UNIQUE);
CREATE TABLE business_analysis (
 company_code text NOT NULL, fiscal_year integer NOT NULL, block_code text NOT NULL REFERENCES business_block,
 finding text, kpi_note text, source_note text, risk_opportunity text, action_note text,
 PRIMARY KEY(company_code,fiscal_year,block_code), FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period
);
CREATE TABLE strategy_template (strategy_code text PRIMARY KEY, method text NOT NULL, dimension text NOT NULL);
CREATE TABLE strategy_analysis (
 company_code text NOT NULL, fiscal_year integer NOT NULL, strategy_code text NOT NULL REFERENCES strategy_template,
 finding text, business_effect text, source_note text, action_note text,
 PRIMARY KEY(company_code,fiscal_year,strategy_code), FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period
);
CREATE TABLE counterparty_metric (
 metric_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, fiscal_year integer NOT NULL,
 counterparty_type text NOT NULL CHECK(counterparty_type IN ('customer','supplier','product','channel','related_party')),
 counterparty_ref text NOT NULL, revenue_ht mad, purchases_ht mad, gross_margin mad, outstanding mad,
 payment_days ratio, concentration_fraction ratio CHECK(concentration_fraction BETWEEN 0 AND 1), source_note text,
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period
);
CREATE TABLE sector_benchmark (
 benchmark_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 fiscal_year integer NOT NULL, peer_name text, sector text NOT NULL, metric_code text NOT NULL,
 metric_value numeric, unit text NOT NULL, sample_size integer CHECK(sample_size>0), source_id bigint REFERENCES source_reference,
 comparison_basis text NOT NULL, source_date date
);
CREATE TABLE diagnostic_axis (axis_code text PRIMARY KEY, label text NOT NULL);
CREATE TABLE diagnostic (
 diagnostic_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, version_id bigint NOT NULL,
 axis_code text NOT NULL REFERENCES diagnostic_axis, finding text NOT NULL, kpi_code text, kpi_value numeric,
 cause text, consequence text, risk_level severity, recommendation text, evidence_note text NOT NULL,
 review review_status NOT NULL DEFAULT 'draft', FOREIGN KEY(company_code,version_id) REFERENCES financial_version(company_code,version_id)
);

-- RISQUE, CONFORMITE, GOUVERNANCE
CREATE TABLE risk_template (risk_code text PRIMARY KEY, label text NOT NULL, description text);
CREATE TABLE risk_register (
 risk_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, fiscal_year integer NOT NULL,
 risk_code text NOT NULL REFERENCES risk_template, title text NOT NULL, cause text, consequence text,
 inherent_probability smallint CHECK(inherent_probability BETWEEN 1 AND 5), inherent_impact smallint CHECK(inherent_impact BETWEEN 1 AND 5),
 inherent_score smallint GENERATED ALWAYS AS (inherent_probability*inherent_impact) STORED,
 controls text, residual_probability smallint CHECK(residual_probability BETWEEN 1 AND 5), residual_impact smallint CHECK(residual_impact BETWEEN 1 AND 5),
 residual_score smallint GENERATED ALWAYS AS (residual_probability*residual_impact) STORED,
 mitigation text, owner_id bigint REFERENCES app_user, due_date date, review_date date,
 status task_status NOT NULL DEFAULT 'todo', evidence_note text, FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period
);
CREATE TABLE risk_policy (
 policy_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 policy_name text NOT NULL, valid_from date NOT NULL, valid_to date,
 low_max smallint NOT NULL CHECK(low_max BETWEEN 1 AND 25), moderate_max smallint NOT NULL CHECK(moderate_max BETWEEN 1 AND 25),
 high_max smallint NOT NULL CHECK(high_max BETWEEN 1 AND 24), approved_by bigint REFERENCES app_user, evidence_note text,
 CHECK(low_max<moderate_max AND moderate_max<high_max), CHECK(valid_to IS NULL OR valid_to>=valid_from)
);
CREATE TABLE compliance_template (control_code text PRIMARY KEY, domain text NOT NULL, check_description text NOT NULL, research_portal text);
CREATE TABLE compliance_check (
 company_code text NOT NULL, fiscal_year integer NOT NULL, control_code text NOT NULL REFERENCES compliance_template,
 source_id bigint REFERENCES source_reference, applicability_reason text, evidence_note text,
 status text NOT NULL DEFAULT 'to_verify' CHECK(status IN ('to_verify','compliant','noncompliant','not_applicable','pending')),
 due_date date, checked_on date, checked_by bigint REFERENCES app_user, corrective_action text,
 PRIMARY KEY(company_code,fiscal_year,control_code), FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period,
 CHECK(status<>'not_applicable' OR NULLIF(btrim(applicability_reason),'') IS NOT NULL),
 CHECK(status<>'compliant' OR (source_id IS NOT NULL AND checked_on IS NOT NULL AND checked_by IS NOT NULL AND NULLIF(btrim(evidence_note),'') IS NOT NULL))
);
CREATE TABLE appetite_template (criterion_code text PRIMARY KEY, label text NOT NULL, question text NOT NULL, unit text NOT NULL);
CREATE TABLE risk_appetite (
 appetite_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 criterion_code text NOT NULL REFERENCES appetite_template, effective_from date NOT NULL, numeric_value numeric,
 text_value text, approved_by bigint REFERENCES app_user, decision_date date, evidence_note text,
 UNIQUE(company_code,criterion_code,effective_from), CHECK(numeric_value IS NOT NULL OR text_value IS NOT NULL)
);
CREATE TABLE scoring_model (
 model_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 name text NOT NULL, version_no integer NOT NULL, methodology text NOT NULL, approved_by bigint REFERENCES app_user,
 UNIQUE(company_code,model_id), UNIQUE(company_code,name,version_no)
);
CREATE TABLE scoring_criterion (
 criterion_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, model_id bigint NOT NULL,
 metric_code text NOT NULL, weight ratio NOT NULL CHECK(weight>0 AND weight<=1), scoring_rule jsonb NOT NULL,
 FOREIGN KEY(company_code,model_id) REFERENCES scoring_model(company_code,model_id), UNIQUE(model_id,metric_code)
);
CREATE TABLE scoring_result (
 score_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, model_id bigint NOT NULL,
 version_id bigint NOT NULL, score numeric CHECK(score BETWEEN 0 AND 100), grade text, explanation text,
 FOREIGN KEY(company_code,model_id) REFERENCES scoring_model(company_code,model_id),
 FOREIGN KEY(company_code,version_id) REFERENCES financial_version(company_code,version_id)
);
-- FINANCEMENT, INVESTISSEMENT, PREVISIONS ET DECISIONS
CREATE TABLE funding_option (
 funding_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 project_name text NOT NULL, funding_type text NOT NULL CHECK(funding_type IN ('self_financing','equity','cca','bank_loan','leasing','factoring','supplier_credit','other')),
 amount mad CHECK(amount>=0), annual_rate ratio CHECK(annual_rate>=0), term_years integer CHECK(term_years BETWEEN 1 AND 100),
 prudent_cfads mad, existing_debt_service mad CHECK(existing_debt_service>=0), dscr_target ratio CHECK(dscr_target>0),
 cash_floor mad CHECK(cash_floor>=0), upfront_fees mad CHECK(upfront_fees>=0), guarantee_note text,
 covenant_note text, assumptions text, decision text, source_note text, UNIQUE(company_code,funding_id)
);
CREATE TABLE debt_schedule (
 schedule_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, funding_id bigint NOT NULL,
 payment_date date NOT NULL, opening_principal mad CHECK(opening_principal>=0), principal mad CHECK(principal>=0),
 interest mad CHECK(interest>=0), fees mad CHECK(fees>=0), closing_principal mad CHECK(closing_principal>=0),
 UNIQUE(funding_id,payment_date), FOREIGN KEY(company_code,funding_id) REFERENCES funding_option(company_code,funding_id)
);
CREATE TABLE investment_project (
 project_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 project_name text NOT NULL, objective text, initial_investment mad CHECK(initial_investment>0),
 discount_rate ratio CHECK(discount_rate>-1), horizon_years integer CHECK(horizon_years BETWEEN 1 AND 100),
 assumptions text, terminal_value mad, decision text, UNIQUE(company_code,project_id)
);
CREATE TABLE investment_cashflow (
 company_code text NOT NULL, project_id bigint NOT NULL, year_no integer NOT NULL CHECK(year_no>0),
 net_incremental_cashflow mad, evidence_note text, PRIMARY KEY(project_id,year_no),
 FOREIGN KEY(company_code,project_id) REFERENCES investment_project(company_code,project_id)
);
CREATE TABLE forecast_scenario (
 scenario_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 base_version_id bigint, scenario_name text NOT NULL, scenario_type text NOT NULL CHECK(scenario_type IN ('central','prudent','favorable','stress','custom')),
 version_no integer NOT NULL DEFAULT 1 CHECK(version_no>0), start_year integer NOT NULL, end_year integer NOT NULL,
 assumptions text, status review_status NOT NULL DEFAULT 'draft', prepared_by bigint REFERENCES app_user,
 UNIQUE(company_code,scenario_id), UNIQUE(company_code,scenario_name,version_no), CHECK(end_year>=start_year),
 FOREIGN KEY(company_code,base_version_id) REFERENCES financial_version(company_code,version_id)
);
CREATE TABLE forecast_year (
 company_code text NOT NULL, scenario_id bigint NOT NULL, fiscal_year integer NOT NULL,
 revenue_ht mad, ebe_margin ratio, cash_taxes mad, change_bfr mad, capex mad, other_operating_cash mad,
 opening_cash mad, equity_injection mad, cca_injection mad, new_debt mad, debt_service mad,
 dividends mad, cca_withdrawals mad, cash_floor mad,
 assumptions text, PRIMARY KEY(scenario_id,fiscal_year), FOREIGN KEY(company_code,scenario_id) REFERENCES forecast_scenario(company_code,scenario_id),
 CHECK(cash_taxes>=0), CHECK(capex>=0), CHECK(debt_service>=0), CHECK(dividends>=0), CHECK(cca_withdrawals>=0)
);
CREATE TABLE forecast_month (
 company_code text NOT NULL, scenario_id bigint NOT NULL, month_start date NOT NULL,
 opening_cash mad, operating_receipts mad, operating_payments mad, tax_payments mad, capex mad,
 financing_inflows mad, debt_service mad, distributions mad, other_net_cash mad, cash_floor mad,
 PRIMARY KEY(scenario_id,month_start), FOREIGN KEY(company_code,scenario_id) REFERENCES forecast_scenario(company_code,scenario_id),
 CHECK(extract(day FROM month_start)=1)
);
-- Les etats integres previsionnels sont stockables mais le moteur de projection
-- (liens CPC/bilan/cash-flow, amortissements, dette, fiscalite) reste a implementer.
CREATE TABLE forecast_statement_line (
 company_code text NOT NULL, scenario_id bigint NOT NULL, fiscal_year integer NOT NULL,
 statement_type text NOT NULL CHECK(statement_type IN ('BILAN','CPC','CASHFLOW','FUNDING_PLAN')),
 line_code text NOT NULL, amount mad, formula_note text, PRIMARY KEY(scenario_id,fiscal_year,statement_type,line_code),
 FOREIGN KEY(company_code,scenario_id) REFERENCES forecast_scenario(company_code,scenario_id),
 FOREIGN KEY(scenario_id,fiscal_year) REFERENCES forecast_year(scenario_id,fiscal_year)
);
CREATE TABLE stress_test (
 stress_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL, scenario_id bigint NOT NULL,
 title text NOT NULL, test_type text NOT NULL CHECK(test_type IN ('sensitivity','combined','reverse')),
 shocks jsonb NOT NULL, target_metric text, failure_threshold numeric, result_value numeric,
 minimum_cash mad, minimum_dscr ratio, breach_date date, methodology text, conclusion text,
 FOREIGN KEY(company_code,scenario_id) REFERENCES forecast_scenario(company_code,scenario_id)
);
CREATE TABLE valuation (
 valuation_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 version_id bigint, method text NOT NULL CHECK(method IN ('DCF','multiples','net_asset','other')),
 valuation_date date NOT NULL, enterprise_value mad, equity_value mad, wacc ratio, terminal_growth ratio,
 assumptions text, sensitivity_note text, source_note text, FOREIGN KEY(company_code,version_id) REFERENCES financial_version(company_code,version_id),
 CHECK(method<>'DCF' OR wacc IS NULL OR terminal_growth IS NULL OR wacc>terminal_growth)
);
CREATE TABLE action_plan (
 action_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 fiscal_year integer, title text NOT NULL, finding text, evidence_note text, recommendation text NOT NULL,
 priority severity, estimated_impact mad, estimated_cost mad, owner_id bigint REFERENCES app_user,
 due_date date, status task_status NOT NULL DEFAULT 'todo', success_metric text, target_value numeric,
 actual_value numeric, outcome text, completion_date date,
 UNIQUE(company_code,action_id), FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period
);
CREATE TABLE management_decision (
 decision_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 action_id bigint, decision_date date NOT NULL, subject text NOT NULL, options_considered text,
 decision text NOT NULL CHECK(decision IN ('approved','rejected','deferred','conditional')),
 rationale text NOT NULL, conditions text, decided_by text NOT NULL, evidence_document_id bigint,
 FOREIGN KEY(company_code,action_id) REFERENCES action_plan(company_code,action_id),
 FOREIGN KEY(company_code,evidence_document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE report_artifact (
 report_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 version_id bigint, report_type text NOT NULL, format text NOT NULL CHECK(format IN ('PDF','XLSX','CSV','JSON','HTML','PPTX')),
 document_id bigint, parameters jsonb, status text NOT NULL DEFAULT 'queued' CHECK(status IN ('queued','running','ready','failed')),
 requested_by bigint REFERENCES app_user, requested_at timestamptz NOT NULL DEFAULT now(), error_note text,
 FOREIGN KEY(company_code,version_id) REFERENCES financial_version(company_code,version_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE skill_catalog (
 skill_code text PRIMARY KEY, domain text NOT NULL, knowledge text NOT NULL, practical_exercise text NOT NULL,
 resource_url text
);
CREATE TABLE user_skill (
 user_id bigint NOT NULL REFERENCES app_user, skill_code text NOT NULL REFERENCES skill_catalog,
 status task_status NOT NULL DEFAULT 'todo', notes text, evidence_note text, PRIMARY KEY(user_id,skill_code)
);
CREATE TABLE kpi_dictionary (
 kpi_code text PRIMARY KEY, name text NOT NULL, formula text NOT NULL, unit text NOT NULL,
 interpretation_limit text NOT NULL, version_no integer NOT NULL DEFAULT 1
);
CREATE TABLE notification (
 notification_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text NOT NULL REFERENCES company,
 user_id bigint NOT NULL REFERENCES app_user, category text NOT NULL, title text NOT NULL, due_at timestamptz,
 read_at timestamptz, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE audit_event (
 event_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, company_code text, actor_id bigint,
 table_name text NOT NULL, operation text NOT NULL, before_row jsonb, after_row jsonb,
 event_at timestamptz NOT NULL DEFAULT clock_timestamp(), transaction_id bigint NOT NULL DEFAULT txid_current()
);

-- CALCULS : conventions explicites, aucun COALESCE des montants manquants
CREATE VIEW v_financial_base WITH (security_invoker=true) AS
SELECT v.company_code,v.fiscal_year,v.version_id,v.version_no,v.status,p.status AS period_status,
 p.end_date-p.start_date+1 AS period_days,s.fixed_assets_net,
 s.inventory,
 s.operating_receivables,
 s.nonoperating_assets,
 s.cash_assets,
 s.equity,
 s.stable_financial_debt,
 s.stable_cca,
 s.other_stable_liabilities,
 s.operating_payables,
 s.nonoperating_liabilities,
 s.callable_cca,
 s.cash_liabilities,
 s.revenue_ht,
 s.purchases_consumed_ht,
 s.personnel_costs,
 s.trade_margin,
 s.production,
 s.external_consumption,
 s.value_added,
 s.operating_subsidies,
 s.operating_taxes,
 s.ebe,
 s.operating_income,
 s.financial_income,
 s.noncurrent_income,
 s.interest_expense,
 s.income_tax,
 s.net_income,
 s.caf,
 s.dividends,
 s.customer_receivables_ttc,
 s.supplier_payables_ttc,
 s.sales_ttc,
 s.purchases_ttc,
 s.opening_customer_receivables_ttc,
 s.opening_supplier_payables_ttc,
 s.opening_inventory,
 s.opening_total_assets,
 s.opening_equity,
 s.capex,
 s.operating_cashflow,
 s.investing_cashflow,
 s.financing_cashflow,
 s.opening_cash_net,
 s.reported_assets,
 s.reported_liabilities,
 s.reported_net_income,
 s.source_note
FROM financial_version v JOIN financial_snapshot s USING(version_id,company_code)
JOIN fiscal_period p ON p.company_code=v.company_code AND p.fiscal_year=v.fiscal_year;
CREATE VIEW v_financial_kpis WITH (security_invoker=true) AS
WITH b AS (
 SELECT f.*,
 fixed_assets_net+inventory+operating_receivables+nonoperating_assets+cash_assets AS total_assets,
 equity+stable_financial_debt+stable_cca+other_stable_liabilities+operating_payables+nonoperating_liabilities+callable_cca+cash_liabilities AS total_liabilities,
 equity+stable_financial_debt+stable_cca+other_stable_liabilities-fixed_assets_net AS frng,
 inventory+operating_receivables-operating_payables AS bfr_operating,
 nonoperating_assets-nonoperating_liabilities-callable_cca AS bfr_nonoperating,
 cash_assets-cash_liabilities AS net_cash,
 stable_financial_debt+cash_liabilities AS financial_debt_excl_cca,
 stable_financial_debt+cash_liabilities+stable_cca+callable_cca AS financing_debt_incl_cca,
 inventory+operating_receivables+nonoperating_assets+cash_assets AS current_assets,
 operating_payables+nonoperating_liabilities+callable_cca+cash_liabilities AS current_liabilities,
 CASE WHEN sales_ttc>0 THEN ((opening_customer_receivables_ttc+customer_receivables_ttc)/2)*period_days/sales_ttc END AS dso_days,
 CASE WHEN purchases_ttc>0 THEN ((opening_supplier_payables_ttc+supplier_payables_ttc)/2)*period_days/purchases_ttc END AS dpo_days,
 CASE WHEN purchases_consumed_ht>0 THEN ((opening_inventory+inventory)/2)*period_days/purchases_consumed_ht END AS dio_days
 FROM v_financial_base f
), c AS (
 SELECT b.*,bfr_operating+bfr_nonoperating AS bfr_total,total_assets-total_liabilities AS balance_gap,
 total_assets-reported_assets AS assets_source_gap,total_liabilities-reported_liabilities AS liabilities_source_gap,
 net_income-reported_net_income AS income_source_gap FROM b
)
SELECT c.*,
 frng-bfr_total-net_cash AS cash_identity_gap,
 CASE WHEN balance_gap IS NULL THEN 'incomplete' WHEN abs(balance_gap)>0.01 THEN 'unbalanced' ELSE 'balanced' END AS balance_control,
 CASE WHEN revenue_ht>0 THEN ebe/revenue_ht END AS ebe_margin,
 CASE WHEN revenue_ht>0 THEN net_income/revenue_ht END AS net_margin,
 CASE WHEN revenue_ht>0 THEN operating_income/revenue_ht END AS operating_margin,
 CASE WHEN (opening_equity+equity)/2>0 THEN net_income/((opening_equity+equity)/2) END AS roe_avg,
 CASE WHEN (opening_total_assets+total_assets)/2>0 THEN operating_income/((opening_total_assets+total_assets)/2) END AS roa_operating_avg,
 CASE WHEN total_assets>0 THEN equity/total_assets END AS autonomy,
 CASE WHEN equity>0 THEN financial_debt_excl_cca/equity END AS gearing_excl_cca,
 CASE WHEN equity>0 THEN financing_debt_incl_cca/equity END AS gearing_incl_cca,
 CASE WHEN current_liabilities>0 THEN current_assets/current_liabilities END AS current_ratio_proxy,
 CASE WHEN current_liabilities>0 THEN (current_assets-inventory)/current_liabilities END AS quick_ratio_proxy,
 CASE WHEN interest_expense>0 THEN operating_income/interest_expense END AS interest_coverage,
 dso_days+dio_days-dpo_days AS cash_conversion_days,
 CASE WHEN bfr_total>0 THEN frng/bfr_total END AS frng_bfr_coverage,
 caf-dividends AS retained_caf,operating_cashflow-capex AS free_cashflow_proxy,
 opening_cash_net+operating_cashflow+investing_cashflow+financing_cashflow-net_cash AS cashflow_reconciliation_gap
FROM c;

CREATE VIEW v_approved_financial WITH (security_invoker=true) AS
SELECT * FROM v_financial_kpis WHERE status='approved';
CREATE VIEW v_financial_trends WITH (security_invoker=true) AS
SELECT a.company_code,a.fiscal_year,a.version_id,a.revenue_ht,a.net_income,a.ebe,a.net_cash,
 b.revenue_ht AS prior_revenue_ht,a.revenue_ht-b.revenue_ht AS revenue_change_mad,
 CASE WHEN b.revenue_ht>0 THEN (a.revenue_ht-b.revenue_ht)/b.revenue_ht END AS revenue_growth,
 a.ebe_margin-b.ebe_margin AS ebe_margin_change,
 a.net_income-b.net_income AS net_income_change
FROM v_approved_financial a LEFT JOIN v_approved_financial b
ON b.company_code=a.company_code AND b.fiscal_year=a.fiscal_year-1;
CREATE VIEW v_checklist_progress WITH (security_invoker=true) AS
SELECT c.company_code,count(i.task_code) AS task_count,
 count(*) FILTER(WHERE i.status='done') AS done_count,
 count(*) FILTER(WHERE i.status='not_applicable') AS na_count,
 count(*) FILTER(WHERE i.due_date<current_date AND i.status NOT IN ('done','not_applicable')) AS overdue_count,
 count(*) FILTER(WHERE i.status='blocked') AS blocked_count,
 count(*) FILTER(WHERE i.status='done')::numeric/NULLIF(count(i.task_code)-count(*) FILTER(WHERE i.status='not_applicable'),0) AS progress_fraction
FROM company c LEFT JOIN checklist_item i USING(company_code) GROUP BY c.company_code;
CREATE VIEW v_trial_balance_control WITH (security_invoker=true) AS
SELECT b.company_code,b.fiscal_year,b.batch_id,b.status,count(t.account_code) AS account_count,
 sum(t.closing_debit) AS closing_debit,sum(t.closing_credit) AS closing_credit,
 sum(t.closing_balance) AS closing_difference
FROM import_batch b LEFT JOIN trial_balance t USING(company_code,batch_id)
WHERE b.dataset_type='trial_balance' GROUP BY b.company_code,b.fiscal_year,b.batch_id,b.status;
CREATE VIEW v_forecast_cash WITH (security_invoker=true) AS
WITH b AS (SELECT f.*,revenue_ht*ebe_margin AS ebe,
 revenue_ht*ebe_margin-cash_taxes-change_bfr-capex+other_operating_cash AS cfads_proxy FROM forecast_year f),
c AS (SELECT b.*,opening_cash+cfads_proxy+equity_injection+cca_injection+new_debt-debt_service-dividends-cca_withdrawals AS closing_cash FROM b)
SELECT c.*,closing_cash-cash_floor AS cash_headroom,
 CASE WHEN debt_service>0 THEN cfads_proxy/debt_service END AS dscr_proxy,
 opening_cash-lag(closing_cash) OVER(PARTITION BY scenario_id ORDER BY fiscal_year) AS continuity_gap
FROM c;
CREATE VIEW v_monthly_cash WITH (security_invoker=true) AS
WITH b AS (SELECT m.*,opening_cash+operating_receipts-operating_payments-tax_payments-capex+financing_inflows-debt_service-distributions+other_net_cash AS closing_cash FROM forecast_month m)
SELECT b.*,closing_cash-cash_floor AS cash_headroom,
 opening_cash-lag(closing_cash) OVER(PARTITION BY scenario_id ORDER BY month_start) AS continuity_gap FROM b;
CREATE FUNCTION annuity_factor(r numeric,n integer) RETURNS numeric LANGUAGE sql IMMUTABLE STRICT AS $$
 SELECT CASE WHEN n<=0 OR r<0 THEN NULL WHEN r=0 THEN n::numeric ELSE (1-power(1+r,-n))/r END
$$;
CREATE VIEW v_funding_capacity WITH (security_invoker=true) AS
WITH b AS (SELECT f.*,CASE WHEN funding_type='bank_loan' THEN annuity_factor(annual_rate,term_years) END AS factor,
 CASE WHEN prudent_cfads IS NOT NULL AND existing_debt_service IS NOT NULL AND dscr_target>0
 THEN greatest(0,prudent_cfads/dscr_target-existing_debt_service) END AS available_annuity FROM funding_option f),
c AS (SELECT b.*,amount/NULLIF(factor,0) AS new_annuity FROM b)
SELECT c.*,new_annuity+existing_debt_service AS total_debt_service,
 prudent_cfads/NULLIF(new_annuity+existing_debt_service,0) AS estimated_dscr,
 available_annuity*factor AS indicative_max_loan
FROM c;
-- VAN uniquement si tous les flux du projet sont presents; valeur terminale
-- optionnelle, NULL = aucune valeur terminale retenue (convention documentee).
CREATE VIEW v_investment_npv WITH (security_invoker=true) AS
SELECT p.company_code,p.project_id,p.project_name,p.initial_investment,p.discount_rate,p.horizon_years,
 CASE WHEN p.horizon_years IS NOT NULL AND count(c.net_incremental_cashflow) FILTER(WHERE c.year_no<=p.horizon_years)=p.horizon_years
 AND p.initial_investment IS NOT NULL AND p.discount_rate IS NOT NULL
 THEN -p.initial_investment+sum(c.net_incremental_cashflow/power(1+p.discount_rate,c.year_no)) FILTER(WHERE c.year_no<=p.horizon_years)
 +coalesce(p.terminal_value,0)/power(1+p.discount_rate,p.horizon_years) END AS npv
FROM investment_project p LEFT JOIN investment_cashflow c USING(company_code,project_id)
GROUP BY p.project_id;
-- TRI : fonction bisection seulement pour flux conventionnels (investissement
-- initial negatif, flux futurs >=0 et au moins un positif). Sinon retourner NULL
-- et demander analyse des racines multiples par le moteur financier.
CREATE FUNCTION conventional_irr(initial_cost numeric, flows numeric[]) RETURNS numeric
LANGUAGE plpgsql IMMUTABLE STRICT AS $$
DECLARE lo numeric:=-0.9999; hi numeric:=1; mid numeric; val numeric; i integer; j integer;
BEGIN
 IF initial_cost<=0 OR cardinality(flows)=0 OR array_position(flows,NULL) IS NOT NULL OR
 EXISTS(SELECT 1 FROM unnest(flows) AS x(v) WHERE v<0) OR NOT EXISTS(SELECT 1 FROM unnest(flows) AS x(v) WHERE v>0) THEN RETURN NULL; END IF;
 val:=-initial_cost;
 FOR i IN 1..cardinality(flows) LOOP val:=val+flows[i]/power(1+lo,i); END LOOP;
 IF val<0 THEN RETURN NULL; END IF;
 FOR j IN 1..20 LOOP
  val:=-initial_cost;
  FOR i IN 1..cardinality(flows) LOOP val:=val+flows[i]/power(1+hi,i); END LOOP;
  EXIT WHEN val<=0; hi:=hi*2+1;
 END LOOP;
 IF val>0 THEN RETURN NULL; END IF;
 FOR j IN 1..80 LOOP
  mid:=(lo+hi)/2; val:=-initial_cost;
  FOR i IN 1..cardinality(flows) LOOP val:=val+flows[i]/power(1+mid,i); END LOOP;
  IF val>0 THEN lo:=mid; ELSE hi:=mid; END IF;
  EXIT WHEN abs(hi-lo)<0.00000001;
 END LOOP;
 RETURN (lo+hi)/2;
END $$;
CREATE VIEW v_investment_return WITH (security_invoker=true) AS
SELECT n.*,
 CASE WHEN count(c.net_incremental_cashflow) FILTER(WHERE c.year_no<=p.horizon_years)=p.horizon_years
 THEN conventional_irr(p.initial_investment, array_agg(c.net_incremental_cashflow+CASE WHEN c.year_no=p.horizon_years THEN coalesce(p.terminal_value,0) ELSE 0 END ORDER BY c.year_no) FILTER(WHERE c.year_no<=p.horizon_years)) END AS irr
FROM v_investment_npv n JOIN investment_project p USING(company_code,project_id)
LEFT JOIN investment_cashflow c USING(company_code,project_id)
GROUP BY n.company_code,n.project_id,n.project_name,n.initial_investment,n.discount_rate,n.horizon_years,n.npv,p.project_id;
CREATE VIEW v_portfolio_dashboard WITH (security_invoker=true) AS
SELECT c.company_code,c.legal_name,c.sector,p.fiscal_year,p.status AS period_status,
 f.version_id,f.revenue_ht,f.ebe,f.net_income,f.caf,f.frng,f.bfr_total,f.net_cash,f.autonomy,f.ebe_margin,
 f.gearing_incl_cca,f.balance_control,q.progress_fraction,q.overdue_count
FROM company c JOIN fiscal_period p USING(company_code)
LEFT JOIN v_approved_financial f ON f.company_code=c.company_code AND f.fiscal_year=p.fiscal_year
LEFT JOIN v_checklist_progress q ON q.company_code=c.company_code;

-- SECURITE / AUDIT : le backend de confiance etablit SET LOCAL atlas.user_id
-- apres authentification OIDC. Ne jamais exposer le role SQL aux utilisateurs.
CREATE FUNCTION actor_id() RETURNS bigint LANGUAGE sql STABLE AS $$
 SELECT CASE WHEN current_setting('atlas.user_id',true) ~ '^[0-9]{1,18}$' THEN current_setting('atlas.user_id',true)::bigint END
$$;
CREATE FUNCTION can_read_company(code text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER
SET search_path=atlas,pg_catalog AS $$
 SELECT EXISTS(SELECT 1 FROM company_access a JOIN app_user u USING(user_id) WHERE a.company_code=code AND a.user_id=actor_id() AND u.active)
$$;
CREATE FUNCTION can_write_company(code text) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER
SET search_path=atlas,pg_catalog AS $$
 SELECT EXISTS(SELECT 1 FROM company_access a JOIN app_user u USING(user_id) WHERE a.company_code=code AND a.user_id=actor_id() AND u.active AND a.role IN ('analyst','reviewer','admin'))
$$;
CREATE FUNCTION capture_audit() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
SET search_path=atlas,pg_catalog AS $$
DECLARE old_data jsonb; new_data jsonb;
BEGIN
 IF TG_OP IN ('UPDATE','DELETE') THEN old_data:=to_jsonb(OLD); END IF;
 IF TG_OP IN ('INSERT','UPDATE') THEN new_data:=to_jsonb(NEW); END IF;
 INSERT INTO audit_event(company_code,actor_id,table_name,operation,before_row,after_row)
 VALUES(coalesce(new_data->>'company_code',old_data->>'company_code'),actor_id(),TG_TABLE_NAME,TG_OP,old_data,new_data);
 IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END $$;
-- Validation des versions financieres : interdiction de modifier une version
-- approuvee, sauf passage a superseded; controles sources et bilan requis.
CREATE FUNCTION guard_financial_version() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE k record;
BEGIN
 IF TG_OP='INSERT' THEN
  IF NEW.status<>'draft' THEN RAISE EXCEPTION 'Creer une version brouillon'; END IF;
  RETURN NEW;
 END IF;
 IF TG_OP='DELETE' THEN
  IF OLD.status IN ('approved','superseded') THEN RAISE EXCEPTION 'Version validee non supprimable'; END IF;
  RETURN OLD;
 END IF;
 IF OLD.status IN ('approved','superseded') THEN
  IF NOT (OLD.status='approved' AND NEW.status='superseded' AND (to_jsonb(NEW)-'status')=(to_jsonb(OLD)-'status')) THEN
   RAISE EXCEPTION 'Version validee figee';
  END IF;
 END IF;
 IF NEW.status='approved' AND OLD.status<>'approved' THEN
  IF OLD.status<>'submitted' THEN RAISE EXCEPTION 'Soumission obligatoire avant validation'; END IF;
  SELECT * INTO k FROM v_financial_kpis WHERE version_id=NEW.version_id;
  IF NOT FOUND OR k.balance_control<>'balanced' OR k.cash_identity_gap IS NULL OR abs(k.cash_identity_gap)>0.01 THEN
   RAISE EXCEPTION 'Bilan incomplet ou desequilibre'; END IF;
  IF NOT EXISTS(SELECT 1 FROM reconciliation WHERE version_id=NEW.version_id AND control_code='SOURCE_BALANCE' AND status='pass') THEN
   RAISE EXCEPTION 'Rapprochement bilan source obligatoire'; END IF;
  IF EXISTS(SELECT 1 FROM reconciliation WHERE version_id=NEW.version_id AND status IN ('pending','fail')) THEN
   RAISE EXCEPTION 'Controles non resolus'; END IF;
  IF EXISTS(SELECT 1 FROM adjustment WHERE version_id=NEW.version_id AND review<>'approved') THEN
   RAISE EXCEPTION 'Retraitements non valides'; END IF;
 END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER guard_version BEFORE INSERT OR UPDATE OR DELETE ON financial_version FOR EACH ROW EXECUTE FUNCTION guard_financial_version();
CREATE FUNCTION guard_version_child() RETURNS trigger LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE target_id bigint; st review_status;
BEGIN
 IF TG_OP='UPDATE' AND NEW.version_id<>OLD.version_id THEN RAISE EXCEPTION 'Changement de version interdit'; END IF;
 IF TG_OP='DELETE' THEN target_id:=OLD.version_id; ELSE target_id:=NEW.version_id; END IF;
 SELECT status INTO st FROM financial_version WHERE version_id=target_id FOR UPDATE;
 IF st IN ('approved','superseded') THEN RAISE EXCEPTION 'Donnees de version validee figees'; END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END $$;
CREATE TRIGGER guard_snapshot BEFORE INSERT OR UPDATE OR DELETE ON financial_snapshot FOR EACH ROW EXECUTE FUNCTION guard_version_child();
CREATE TRIGGER guard_adjustment BEFORE INSERT OR UPDATE OR DELETE ON adjustment FOR EACH ROW EXECUTE FUNCTION guard_version_child();
CREATE TRIGGER guard_reconciliation BEFORE INSERT OR UPDATE OR DELETE ON reconciliation FOR EACH ROW EXECUTE FUNCTION guard_version_child();
CREATE TRIGGER guard_maturity BEFORE INSERT OR UPDATE OR DELETE ON maturity_exposure FOR EACH ROW EXECUTE FUNCTION guard_version_child();

-- REFERENTIELS INITIAUX : repris du site existant et completes.
INSERT INTO company(company_code) SELECT 'S'||lpad(n::text,2,'0') FROM generate_series(1,17) n;
INSERT INTO fiscal_period(company_code,fiscal_year,start_date,end_date,status)
 SELECT company_code,y,make_date(y,1,1),make_date(y,12,31),'provisional'::period_status FROM company CROSS JOIN generate_series(2022,2026) y;

INSERT INTO checklist_template (task_code, stage, task_name, expected_evidence, sort_order) VALUES
 ('T001', 'Collecte', 'Fiche signalétique et statuts', 'RC, ICE, IF, statuts, PV, capital', 1),
 ('T002', 'Collecte', 'États financiers 3–5 ans', 'Bilan, CPC, ESG, ETIC, tableau financement si disponible', 2),
 ('T003', 'Collecte', 'Balance et grand livre', 'Export comptable détaillé', 3),
 ('T004', 'Collecte', 'Banques et caisse', 'Relevés, rapprochements, caisse', 4),
 ('T005', 'Collecte', 'Clients et fournisseurs', 'Balances âgées, contrats, échéances', 5),
 ('T006', 'Collecte', 'Stocks et immobilisations', 'Inventaires, registre, amortissements', 6),
 ('T007', 'Collecte', 'Financement associés', 'Conventions CCA, échéances, mouvements', 7),
 ('T008', 'Collecte', 'Fiscal/social', 'Déclarations, attestations, contrôles', 8),
 ('T009', 'Collecte', 'Budget et projets', 'Business plan, capex, devis', 9),
 ('T010', 'Fiabilité et retraitements', 'Contrôler équilibre et exhaustivité', 'Bilan actif/passif, cohérence balance', 10),
 ('T011', 'Fiabilité et retraitements', 'Contrôler cut-off et rapprochements', 'Banque, clients, fournisseurs, TVA', 11),
 ('T012', 'Fiabilité et retraitements', 'Vérifier provisions et dépréciations', 'Créances, stock, risques, litiges', 12),
 ('T013', 'Fiabilité et retraitements', 'Identifier non récurrent et hors bilan', 'Éléments exceptionnels, crédit-bail, garanties', 13),
 ('T014', 'Fiabilité et retraitements', 'Retraiter CCA et dettes', 'Échéance réelle, conventions, stabilité', 14),
 ('T015', 'Fiabilité et retraitements', 'Documenter mapping et écarts', 'Réconciliation états/agrégats', 15),
 ('T016', 'Fiabilité et retraitements', 'Normaliser résultat et CAF', 'Pont du résultat comptable au récurrent', 16),
 ('T017', 'Business model et stratégie', 'Documenter les 9 blocs', 'Canvas et preuves', 17),
 ('T018', 'Business model et stratégie', 'Mesurer dépendances', 'Clients, fournisseurs, dirigeant, intrants importés', 18),
 ('T019', 'Business model et stratégie', 'Analyser secteur et concurrence', 'PESTEL, Porter, SWOT, benchmarks', 19),
 ('T020', 'Business model et stratégie', 'Évaluer création de valeur', 'Prix, volumes, marge, capacité, saisonnalité', 20),
 ('T021', 'Diagnostic financier', 'Analyser croissance et marges', 'CA, VA, EBE, résultat, variations', 21),
 ('T022', 'Diagnostic financier', 'Analyser structure financière', 'FRNG, BFR, TN, bilan fonctionnel simplifié', 22),
 ('T023', 'Diagnostic financier', 'Analyser liquidité et solvabilité', 'Ratios et échéancier', 23),
 ('T024', 'Diagnostic financier', 'Analyser cycle exploitation', 'DSO, DPO, DIO, cash conversion', 24),
 ('T025', 'Diagnostic financier', 'Analyser cash et autofinancement', 'CAF, flux réels, écarts cash', 25),
 ('T026', 'Diagnostic financier', 'Interpréter ratios et comparer', 'Tendances, pairs comparables, limites', 26),
 ('T027', 'Diagnostic financier', 'Rédiger diagnostic', 'Forces, faiblesses, causes, conséquences', 27),
 ('T028', 'Risques et conformité', 'Cartographier risques', 'Probabilité, impact, contrôles', 28),
 ('T029', 'Risques et conformité', 'Évaluer concentration et gouvernance', 'Contreparties, personnes clés, associés', 29),
 ('T030', 'Risques et conformité', 'Vérifier cadre juridique/fiscal/social', 'Textes marocains à jour, pièces, avis si nécessaire', 30),
 ('T031', 'Risques et conformité', 'Tester sensibilité et scénario défavorable', 'CA, marge, BFR, taux, liquidité', 31),
 ('T032', 'Risques et conformité', 'Formaliser appétence au risque', 'Plancher cash, dette, garanties, dividendes', 32),
 ('T033', 'Ingénierie et prévisions', 'Comparer ressources de financement', 'Autofinancement, CCA, capital, banque, leasing', 33),
 ('T034', 'Ingénierie et prévisions', 'Évaluer projet et rentabilité', 'VAN, TRI, récupération, hypothèses', 34),
 ('T035', 'Ingénierie et prévisions', 'Simuler service de la dette', 'Annuité, DSCR, cash minimum', 35),
 ('T036', 'Ingénierie et prévisions', 'Construire prévisions de trésorerie', 'Central, prudent, favorable, 3 ans', 36),
 ('T037', 'Ingénierie et prévisions', 'Préparer états intégrés si requis', 'CPC, bilan, cash-flow prévisionnels et plan de financement', 37),
 ('T038', 'Ingénierie et prévisions', 'Analyser effet de levier et coût du capital', 'ROIC vs coût de financement, WACC si justifié', 38),
 ('T039', 'Reporting et décision', 'Préparer base Power Query et contrôles', 'Types, clés, doublons, nulls', 39),
 ('T040', 'Reporting et décision', 'Préparer dashboard Power BI', 'KPI, tendances, comparaison', 40),
 ('T041', 'Reporting et décision', 'Rédiger rapport et plan d’action', 'Recommandations chiffrées et responsables', 41),
 ('T042', 'Reporting et décision', 'Présenter aux associés', 'Scénarios et décision motivée', 42),
 ('T043', 'Reporting et décision', 'Organiser suivi périodique', 'Échéances, revue, mise à jour', 43),
 ('T044', 'Collecte', 'Contrôler la disponibilité et version des documents', 'Liste des pièces, empreinte, exercice, source', 44),
 ('T045', 'Fiabilité et retraitements', 'Contrôler l’exhaustivité des transactions liées', 'Comptes réciproques, conventions, rapprochements', 45),
 ('T046', 'Fiabilité et retraitements', 'Contrôler les échéances et engagements', 'Bilan financier, engagements, garanties et maturités', 46),
 ('T047', 'Business model et stratégie', 'Analyser économie unitaire et rentabilité par segment', 'Marge produit, coût unitaire, capacité, prix et volumes', 47),
 ('T048', 'Diagnostic financier', 'Réconcilier les flux réels de trésorerie', 'Ouverture, flux exploitation/investissement/financement, clôture', 48),
 ('T049', 'Risques et conformité', 'Évaluer risques résiduels et contrôles', 'Registre, efficacité des contrôles, date de revue', 49),
 ('T050', 'Risques et conformité', 'Formaliser un reverse stress test', 'Seuil de rupture, hypothèses, réponse management', 50),
 ('T051', 'Risques et conformité', 'Valider le scoring interne', 'Pondérations, méthodologie, seuils, données manquantes', 51),
 ('T052', 'Ingénierie et prévisions', 'Construire budget mensuel de trésorerie', 'Encaissements, décaissements, saisonnalité, cash minimum', 52),
 ('T053', 'Ingénierie et prévisions', 'Établir échéancier de financement', 'Capital, intérêts, frais, clauses et garanties', 53),
 ('T054', 'Reporting et décision', 'Soumettre et faire valider les versions financières', 'Contrôles sources, avis indépendant, historique', 54),
 ('T055', 'Reporting et décision', 'Sécuriser les données et vérifier les sauvegardes', 'Habilitations, export chiffré, test de restauration', 55);
INSERT INTO checklist_item(company_code,task_code) SELECT company_code,task_code FROM company CROSS JOIN checklist_template;

INSERT INTO business_block (block_code, name, guiding_question, sort_order) VALUES
 ('B01', 'Segments clients', 'Qui achète ? Part du top 5, B2B/B2C/public ?', 1),
 ('B02', 'Proposition de valeur', 'Pourquoi achètent-ils ? Prix, qualité, disponibilité, différenciation ?', 2),
 ('B03', 'Canaux', 'Direct, distributeur, digital, géographie ?', 3),
 ('B04', 'Relations clients', 'Contrats, fidélité, récurrence, SAV, délais ?', 4),
 ('B05', 'Revenus', 'Produits/services, prix × volume, récurrence, saisonnalité ?', 5),
 ('B06', 'Ressources clés', 'Personnel, équipements, marques, liquidité ?', 6),
 ('B07', 'Activités clés', 'Production, achats, distribution, prestation, capacité ?', 7),
 ('B08', 'Partenaires clés', 'Fournisseurs, sous-traitants, associés, dépendances ?', 8),
 ('B09', 'Structure de coûts', 'Fixes/variables, coûts directs, marge par produit ?', 9),
 ('B10', 'Concentration / dépendances', 'Top clients, fournisseurs, dirigeant, intrants importés ?', 10),
 ('B11', 'Croissance / résilience', 'Capacité additionnelle, barrières, cash requis, risques ?', 11);

INSERT INTO strategy_template (strategy_code, method, dimension) VALUES
 ('ST01', 'SWOT', 'Forces'),
 ('ST02', 'SWOT', 'Faiblesses'),
 ('ST03', 'SWOT', 'Opportunités'),
 ('ST04', 'SWOT', 'Menaces'),
 ('ST05', 'PESTEL', 'Politique'),
 ('ST06', 'PESTEL', 'Économique'),
 ('ST07', 'PESTEL', 'Social'),
 ('ST08', 'PESTEL', 'Technologique'),
 ('ST09', 'PESTEL', 'Environnemental'),
 ('ST10', 'PESTEL', 'Légal'),
 ('ST11', 'Porter', 'Concurrence'),
 ('ST12', 'Porter', 'Clients'),
 ('ST13', 'Porter', 'Fournisseurs'),
 ('ST14', 'Porter', 'Entrants'),
 ('ST15', 'Porter', 'Substituts'),
 ('ST16', 'Benchmark', 'Comparables secteur / taille');

INSERT INTO risk_template (risk_code, label) VALUES
 ('R01', 'Liquidité / BFR'),
 ('R02', 'Solvabilité'),
 ('R03', 'Client / recouvrement'),
 ('R04', 'Concentration clients'),
 ('R05', 'Fournisseurs / intrants'),
 ('R06', 'Opérationnel'),
 ('R07', 'Dirigeant / gouvernance'),
 ('R08', 'Associés / retrait CCA'),
 ('R09', 'Fiscal / social'),
 ('R10', 'Juridique'),
 ('R11', 'Secteur / concurrence'),
 ('R12', 'Change indirect / import'),
 ('R13', 'Taux / financement'),
 ('R14', 'Fraude / contrôle interne'),
 ('R15', 'Cyber / données / continuité'),
 ('R16', 'Litiges / engagements hors bilan'),
 ('R17', 'Risque social / compétences');

INSERT INTO compliance_template (control_code, domain, check_description, research_portal) VALUES
 ('C01', 'SARL / statuts', 'Statuts, RC, PV, pouvoirs, conventions associés', 'https://www.ompic.ma/'),
 ('C02', 'Fiscalité IS / TVA', 'Déclarations, régime, taux et échéances applicables', 'https://www.tax.gov.ma/'),
 ('C03', 'Délais paiement', 'Obligations et déclarations selon texte et périmètre applicables', 'https://www.sgg.gov.ma/'),
 ('C04', 'Social / CNSS', 'Affiliation, déclarations, cotisations, conformité', 'https://www.cnss.ma/'),
 ('C05', 'Comptabilité / CGNC', 'États exigibles, obligations, conservation, contrôle', 'https://www.finances.gov.ma/'),
 ('C06', 'Litiges et engagements', 'Contrats, garanties, litiges, hors bilan', 'https://www.sgg.gov.ma/'),
 ('C07', 'Protection des données', 'Évaluer applicabilité, accès, conservation et formalités avec conseil juridique', 'https://www.cndp.ma/'),
 ('C08', 'Gouvernance / parties liées', 'Vérifier décisions des associés et conventions avec personnes liées', 'https://www.sgg.gov.ma/'),
 ('C09', 'Fiscalité / contrôles', 'Vérifier notifications, litiges, provisions, échéances et justificatifs', 'https://www.tax.gov.ma/');

INSERT INTO appetite_template (criterion_code, label, question, unit) VALUES
 ('A01', 'Endettement maximum', 'Quel plafond de dette totale ou nouvelle accepter ?', 'MAD'),
 ('A02', 'Gearing maximum', 'Quel ratio dette / capitaux propres est acceptable ?', 'x'),
 ('A03', 'Durée de remboursement', 'Quelle durée maximale de remboursement ?', 'années'),
 ('A04', 'Cash minimum', 'Quel montant de trésorerie doit rester disponible ?', 'MAD'),
 ('A05', 'DSCR cible', 'Quelle marge de sécurité sur le service annuel de la dette ?', 'x'),
 ('A06', 'Garanties', 'Garanties personnelles, réelles ou alternatives acceptables ?', 'texte'),
 ('A07', 'Rendement minimum', 'Quel rendement minimal justifie le risque projet ?', '%'),
 ('A08', 'Délai de retour', 'Quel délai maximum de récupération ?', 'années'),
 ('A09', 'Dividendes', 'Quelle politique de distribution durant le projet ?', 'texte'),
 ('A10', 'CCA', 'Engagement de maintien ou retrait des comptes courants ?', 'texte'),
 ('A11', 'Stress test', 'Que faire en cas de baisse de CA, marge ou cash ?', 'texte'),
 ('A12', 'Contrôle', 'Quelles contraintes contractuelles ou de gouvernance acceptables ?', 'texte');

INSERT INTO diagnostic_axis (axis_code, label) VALUES
 ('D01', 'Structure financière'),
 ('D02', 'Rentabilité'),
 ('D03', 'Liquidité / trésorerie'),
 ('D04', 'Cycle d’exploitation'),
 ('D05', 'Solvabilité'),
 ('D06', 'Conclusion générale');

INSERT INTO skill_catalog (skill_code, domain, knowledge, practical_exercise) VALUES
 ('K01', 'CGNC', 'Bilan, CPC, ESG, ETIC, tableau financement', 'Reconstituer agrégats et contrôles'),
 ('K02', 'Diagnostic', 'FRNG, BFR, cash, ratios et interprétation', 'Note de diagnostic chiffrée'),
 ('K03', 'Business Model', 'Canvas, économie unitaire, coûts, dépendances', 'Fiche modèle économique'),
 ('K04', 'Stratégie', 'SWOT, Porter, PESTEL, benchmark', 'Analyse de secteur'),
 ('K05', 'Risques', 'Stress tests, scoring, appétence, recouvrement', 'Matrice de risques et scénarios'),
 ('K06', 'Ingénierie financière', 'CCA, capital, dette, DSCR, VAN, TRI, WACC', 'Étude comparative financement'),
 ('K07', 'Prévisions', 'CPC, bilan, cash-flow, sensibilités', 'Modèle intégré si nécessaire'),
 ('K08', 'Droit / fiscal Maroc', 'SARL, CGNC, IS, TVA, délais, social', 'Veille officielle et contrôle'),
 ('K09', 'Data', 'Power Query, modèle étoile, DAX, qualité', 'Dashboard reproductible');

INSERT INTO kpi_dictionary (kpi_code, name, formula, unit, interpretation_limit) VALUES
 ('frng', 'FRNG', 'Capitaux propres + dette stable + CCA stables + autres passifs stables - immobilisations nettes', 'MAD', 'Bilan net simplifié, pas bilan fonctionnel brut.'),
 ('bfr_operating', 'BFR exploitation', 'Stocks + créances exploitation - dettes exploitation', 'MAD', 'Périmètre exploitation homogène.'),
 ('bfr_nonoperating', 'BFR hors exploitation', 'Actifs hors exploitation - passifs hors exploitation - CCA exigibles', 'MAD', 'CCA selon exigibilité réelle.'),
 ('bfr_total', 'BFR total', 'BFR exploitation + BFR hors exploitation', 'MAD', 'Peut être négatif.'),
 ('net_cash', 'Trésorerie nette', 'Trésorerie actif - trésorerie passif', 'MAD', 'FRNG - BFR = TN si bilan équilibré.'),
 ('ebe_margin', 'Marge EBE', 'EBE / CA HT', 'ratio', 'CA positif; EBE documenté.'),
 ('net_margin', 'Marge nette', 'Résultat net / CA HT', 'ratio', 'CA positif.'),
 ('operating_margin', 'Marge exploitation', 'Résultat exploitation / CA HT', 'ratio', 'CA positif.'),
 ('roe_avg', 'ROE moyen', 'Résultat net / capitaux propres moyens', 'ratio', 'Moyenne ouverture/clôture positive; NULL si manquante.'),
 ('roa_operating_avg', 'ROA exploitation moyen', 'Résultat exploitation / actifs moyens', 'ratio', 'Moyenne ouverture/clôture positive.'),
 ('autonomy', 'Autonomie', 'Capitaux propres / actif total', 'ratio', 'CCA distincts des capitaux propres.'),
 ('gearing_incl_cca', 'Gearing avec CCA', 'Dette financière + CCA stables/exigibles / capitaux propres', 'ratio', 'CP positifs; distinguer dette financière hors CCA.'),
 ('gearing_excl_cca', 'Gearing hors CCA', 'Dette stable + trésorerie passif / capitaux propres', 'ratio', 'CP positifs.'),
 ('current_ratio_proxy', 'Liquidité générale', 'Actifs circulants et cash / passifs circulants et cash passif', 'ratio', 'Proxy : vérifier échéances réelles.'),
 ('quick_ratio_proxy', 'Liquidité réduite', 'Actifs circulants hors stocks et cash / passifs circulants et cash passif', 'ratio', 'Proxy, tenir compte des créances douteuses.'),
 ('interest_coverage', 'Couverture intérêts', 'Résultat exploitation / intérêts', 'ratio', 'Pas calculé si intérêts nuls.'),
 ('dso_days', 'DSO', 'Créances clients TTC moyennes / ventes TTC x jours exercice', 'jours', 'Saisonnalité et périmètre TTC homogène.'),
 ('dpo_days', 'DPO', 'Dettes fournisseurs TTC moyennes / achats TTC x jours exercice', 'jours', 'Périmètre TTC homogène.'),
 ('dio_days', 'DIO', 'Stocks moyens / achats consommés HT x jours exercice', 'jours', 'Proxy; adapter coût des ventes au secteur.'),
 ('cash_conversion_days', 'Cycle cash', 'DSO + DIO - DPO', 'jours', 'Proxy.'),
 ('frng_bfr_coverage', 'Couverture BFR', 'FRNG / BFR total', 'ratio', 'BFR positif uniquement.'),
 ('retained_caf', 'CAF retenue', 'CAF - dividendes', 'MAD', 'CAF ne représente pas trésorerie encaissée.'),
 ('free_cashflow_proxy', 'Free cash-flow', 'Flux exploitation - CAPEX', 'MAD', 'Proxy, périmètre CAPEX à documenter.'),
 ('cfads_proxy', 'CFADS', 'EBE - impôts cash - variation BFR - CAPEX + autres flux', 'MAD', 'Simplifié; vérifier avec flux réels.'),
 ('dscr_proxy', 'DSCR', 'CFADS / service dette', 'ratio', 'Service dette positif, aucun seuil universel.'),
 ('npv', 'VAN', 'Flux actualisés + valeur terminale éventuelle - investissement initial', 'MAD', 'Tous flux annuels requis.'),
 ('irr', 'TRI conventionnel', 'Taux annulant VAN', 'ratio', 'NULL si flux non conventionnels ou racine hors intervalle.'),
 ('indicative_max_loan', 'Emprunt max indicatif', 'Max(0, CFADS prudent / DSCR cible - service existant) x facteur annuité', 'MAD', 'Taux fixe, échéances annuelles, sans frais ni différé; pas une offre bancaire.');

-- Initialisation des grilles sans constats fictifs.
INSERT INTO business_analysis(company_code,fiscal_year,block_code)
 SELECT company_code,fiscal_year,block_code FROM fiscal_period CROSS JOIN business_block;
INSERT INTO strategy_analysis(company_code,fiscal_year,strategy_code)
 SELECT company_code,fiscal_year,strategy_code FROM fiscal_period CROSS JOIN strategy_template;
INSERT INTO compliance_check(company_code,fiscal_year,control_code)
 SELECT company_code,fiscal_year,control_code FROM fiscal_period CROSS JOIN compliance_template;
INSERT INTO risk_register(company_code,fiscal_year,risk_code,title)
 SELECT company_code,fiscal_year,risk_code,label FROM fiscal_period CROSS JOIN risk_template;
INSERT INTO forecast_scenario(company_code,scenario_name,scenario_type,start_year,end_year)
 SELECT company_code,label,kind,2027,2029 FROM company CROSS JOIN (VALUES ('Central','central'),('Prudent','prudent'),('Favorable','favorable')) x(label,kind);
INSERT INTO forecast_year(company_code,scenario_id,fiscal_year)
 SELECT company_code,scenario_id,y FROM forecast_scenario CROSS JOIN LATERAL generate_series(start_year,end_year) y;

-- Index et politiques RLS sur les tables portant company_code.
-- Les tables globales et habilitations ne sont PAS accordees au role API par defaut.
-- L'administrateur de migration doit creer un role non-owner, sans BYPASSRLS,
-- puis attribuer les privileges minimaux. Les vues BI security_invoker exigent
-- aussi droits SELECT sous-jacents; pour direction/BI, exposer via API ou service
-- dedie qui ne publie que les versions approuvees (pas SELECT brut general).
DO $$
DECLARE t record;
BEGIN
 FOR t IN SELECT table_name FROM information_schema.columns
 WHERE table_schema='atlas' AND column_name='company_code'
 AND table_name NOT IN ('company_access','audit_event')
 AND table_name IN (SELECT table_name FROM information_schema.tables WHERE table_schema='atlas' AND table_type='BASE TABLE')
 LOOP
  EXECUTE format('CREATE INDEX IF NOT EXISTS %I ON atlas.%I(company_code)', 'ix_'||t.table_name||'_company', t.table_name);
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t.table_name);
  EXECUTE format('CREATE POLICY company_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t.table_name);
  EXECUTE format('CREATE POLICY company_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t.table_name);
  EXECUTE format('CREATE POLICY company_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t.table_name);
  EXECUTE format('CREATE POLICY company_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t.table_name);
  EXECUTE format('CREATE TRIGGER audit_changes AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t.table_name);
 END LOOP;
END $$;
CREATE TRIGGER audit_access AFTER INSERT OR UPDATE OR DELETE ON company_access FOR EACH ROW EXECUTE FUNCTION capture_audit();
ALTER TABLE audit_event ENABLE ROW LEVEL SECURITY;
-- Pas de politique publique sur audit_event. Lecture via canal administrateur
-- audite, export restreint, duree de conservation definie. Pas de grant UPDATE/DELETE.
CREATE INDEX ix_audit_company_date ON audit_event(company_code,event_at DESC);
CREATE INDEX ix_task_due ON checklist_item(company_code,status,due_date);
CREATE INDEX ix_version_period ON financial_version(company_code,fiscal_year,status);
CREATE INDEX ix_ledger_account_date ON ledger_entry(company_code,account_code,entry_date);
CREATE INDEX ix_risk_due ON risk_register(company_code,status,due_date);
CREATE INDEX ix_action_due ON action_plan(company_code,status,due_date);
REVOKE ALL ON SCHEMA atlas FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA atlas FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA atlas FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA atlas FROM PUBLIC;
COMMIT;

/*=============================================================================
 08. DEPLOIEMENT ET EXPLOITATION (instructions, PAS a executer aveuglement)
 psql -X -v ON_ERROR_STOP=1 -d atlas_finance -f Atlas_Finance_Cahier_des_charges.sql
 Prerequis : base PostgreSQL 15+ vide, compte migration autorise CREATE SCHEMA.
 Ne pas utiliser le proprietaire du schema pour le trafic web quotidien.
 Creer un role API de service non-owner, non-superuser et NOBYPASSRLS;
 GRANT USAGE ON SCHEMA atlas, privileges SELECT/INSERT/UPDATE minimaux par table,
 USAGE sur sequences necessaires et EXECUTE sur fonctions de calcul/RLS requises.
 Ne pas donner ALL TABLES, TRUNCATE, DDL, ni acces global app_user/company_access/
 audit_event/import_row aux lecteurs. Gerer les habilitations via canal admin
 dedie. Les fonctions SECURITY DEFINER doivent rester proprietaire de confiance.
 A chaque transaction backend : SELECT set_config('atlas.user_id', '123', true);
 123 = identifiant resolu cote serveur apres OIDC, jamais fourni par le client.
 Sans identifiant valide aucune ligne sous RLS pour un role non-owner.
 RLS couvre l'isolation par societe; les restrictions par etat, par role et
 separation auteur/validateur (identite effective) restent des exigences API.
 Les comptes de service BI doivent etre limites aux donnees approuvees publiees.
 IMPORTANT : ne pas autoriser de SQL arbitraire avec le role API; l'identite
 de session est une convention de confiance backend et non une authentification.
 Les triggers figent les versions financieres approuvees et leurs enfants
 calculatoires; les autres versions (scenarios/rapports) doivent etre gelees par API.
 Les modifications de period dates, referentiels et mapping approuves doivent
 egalement etre bloquees ou versionnees par API. Audit contient donnees sensibles.

 09. MODELE POWER BI / DAX / EXPORTS
 Dimensions : company (company_code), calendrier fiscal (company_code+fiscal_year
 ou cle composite stable), scenario, KPI dictionary, catalogue des risques.
 Faits : v_approved_financial (1 version approuvee par societe/exercice),
 v_financial_trends, checklist_item, risk_register, compliance_check,
 v_forecast_cash (scenario/exercice), v_monthly_cash (scenario/mois),
 v_funding_capacity, v_investment_return, action_plan.
 Relations 1:* et sens unique depuis dimensions; pas de many-to-many implicite.
 Les vues security_invoker respectent les RLS de leurs tables de base. Pour BI
 utiliser un dataset publie par le backend ou un compte lecture dedie teste.
 DAX exemples : CA = SUM(Finance[revenue_ht]); Marge EBE = DIVIDE(SUM(Finance[ebe]),[CA]);
 autonomie portefeuille = DIVIDE(SUM(Finance[equity]),SUM(Finance[total_assets]));
 ne pas additionner ratios, ne pas masquer les societes manquantes. Afficher
 nombre de societes renseignant numerateur et denominateur, filtrer cohortes
 completes; exclure double comptage intersocietes si consolidation future.
 CSV UTF-8, separateur ;, decimal point, dates ISO, NULL vide; Xlsx/JSON versionnes.
 Ecrans de reporting : CA/EBE/CAF, marge, FRNG/BFR/TN, aging, risques bruts/
 residuels, comparatif secteurs, scenarios cash, DSCR et VAN, actions en retard.

 10. CRITERES DE RECETTE (a automatiser dans CI et valider metier)
 R01 17 societes fictives S01-S17; 55 taches par societe (43 historiques + 12).
 R02 aucune donnee financiere reelle ni zero pre-rempli dans les etats/forecasts.
 R03 un analyste S01 ne peut lire/ecrire S02, ni contourner par jointure/export;
     utilisateur inactif et session vide : aucune donnee societe.
 R04 une tentative d'association document/version d'une autre societe echoue.
 R05 N/A sans motif et tache terminee sans preuve refuses; progression hors N/A.
 R06 import idempotent, anomalies listees, aucun commit si erreur bloquante;
     rapprochement balance debit/credit et mapping non ambigu (API a implementer).
 R07 test bilan net : immos 600, stocks 100, creances explo 150, actifs HE 20,
     cash actif 30; CP 500, dette stable 150, CCA stable 50, autres stables 0,
     dettes explo 120, dettes HE 40, CCA exigibles 20, cash passif 20.
     Attendu actif=passif=900, FRNG=100, BFR explo=130, BFR HE=-40,
     BFR total=90, TN=10, ecart=0. Mettre un poste a NULL -> bilan incomplet.
 R08 CA 1000, EBE 150 => marge 0.15; CA 0 => ratio NULL; CP negatifs => ROE
     et gearing non pertinents lorsque denominateur moyen/fin <= 0.
 R09 approbation impossible si version non soumise, bilan incomplet ou non
     rapproche; validateur distinct; seul role valideur autorise via API;
     modification apres approbation refusee; remplacement par version superieure.
 R10 risque 4x5=20, risque residuel 2x3=6; seuils configurables non legales.
 R11 conformité non applicable sans justification refusee; conforme exige source,
     preuve et validateur; taux et delais verifies dans textes applicables.
 R12 pret 100000 MAD, taux 0%, 5 ans => annuite 20000; DSCR si CFADS 60000
     et dette existante 10000 => 2; taux positif compare a calcul independant.
 R13 projet investissement 1000, flux 600 et 600, taux 10% => VAN 41.32 MAD
     arrondie, TRI environ 13.07%; flux manquant => VAN/TRI NULL.
 R14 prevision cash : CA 1000, marge .2, impots 20, hausse BFR 30, capex 40,
     autres flux 0 => CFADS 110; ouverture 100, apports 0, CCA 0, dette 0,
     service 50, dividendes 0, retraits 0 => cash cloture 160; DSCR 2.2.
     Scenario sans dette => DSCR NULL; continuite ouverture/cloture verifiee.
 R15 scenarios integres : actif=passif, variation cash=flux, amortissement,
     remboursements et interets lies; scenarios et reverse stress reproduisibles.
 R16 exports BI concordants avec SQL; affichage montants MAD et ratios %;
     gestion des valeurs manquantes et annees non closes.
 R17 tests interface, clavier, pagination, 100k lignes, suppression/injection,
     journal non modifiable par API, sauvegarde/restauration, analyse securite.
 R18 arbitrage direction : comparer statu quo, autofinancement, CCA, dette et
     financement alternatif; decision motivee, action, responsable, echeance.

 11. CONTROLES RAPIDES APRES INSTALLATION (lecture par proprietaire migration)
 SELECT count(*) FROM atlas.company;                         -- 17
 SELECT count(*) FROM atlas.fiscal_period;                   -- 85
 SELECT count(*) FROM atlas.checklist_template;              -- 55
 SELECT count(*) FROM atlas.checklist_item;                  -- 935
 SELECT count(*) FROM atlas.forecast_scenario;               -- 51
 SELECT count(*) FROM atlas.forecast_year;                   -- 153
 SELECT atlas.annuity_factor(0,5);                           -- 5
 SELECT atlas.conventional_irr(1000,ARRAY[600,600]::numeric[]); -- ~0.13066
 SELECT * FROM atlas.v_portfolio_dashboard ORDER BY company_code,fiscal_year;

 12. POINTS A CONFIRMER AVANT PRODUCTION
 Nombre exact de SARL, secteurs, exercices decales, devise, sources comptables,
 autorisations de partage, politique de conservation, hebergement, budget,
 utilisateurs, workflow de validation, seuils de risque, conventions CCA,
 perimetre juridique/fiscal et consolidation. Le script n'est pas une attestation
 de conformite, ni un avis d'audit ou de credit. Les fonctionnalites de frontend,
 moteur comptable, previsions integrees, reporting PDF/BI et authentification
 doivent etre developpees. Tests d'execution sur serveur PostgreSQL et recette
 de securite obligatoires avant exploitation des donnees confidentielles.
=============================================================================*/
