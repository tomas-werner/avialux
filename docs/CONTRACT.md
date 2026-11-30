# Atlas Finance — Contrat du premier parcours
Objectif : socle de développement, pas SaaS de production. Frontend et backend séparés. Démo hébergée exclusivement fictive. Backend local via Compose et PostgreSQL ; tests unitaires et SQLite si PostgreSQL indisponible, sans prétendre avoir testé RLS PostgreSQL.

## Identifiants de fixtures
Organisation A : 10000000-0000-4000-8000-000000000001
Organisation B : 10000000-0000-4000-8000-000000000002
Société A : 20000000-0000-4000-8000-000000000001 (Démo Distribution SARL, Casablanca)
Société B : 20000000-0000-4000-8000-000000000002 (Démo Services SARL, Rabat)
Société C : 20000000-0000-4000-8000-000000000003 (autre organisation, tests isolation)
Personas fictives : analyst, reviewer, director, associate. API développement seulement : POST /api/v1/auth/dev-session {"persona":"analyst"}. Réponse session avec cookie HttpOnly et csrf_token. Toutes mutations suivantes utilisent X-CSRF-Token. Refuser auth dev hors development/test ; authentification de production non configurée, démarrage de production refuse explicitement.

## Routes
GET /api/v1/health
GET /api/v1/me : {user:{id,name,role}, organization_id, csrf_token}
Base C = /api/v1/organizations/{organization_id}/companies
GET C -> Company[]
Company : {id,organization_id,code,name,sector,city,currency:"MAD",fiscal_year:2025}
GET C/{company_id}/analysis -> Analysis
POST C/{company_id}/imports/example -> Analysis (fixture seulement, draft)
POST C/{company_id}/imports -> Analysis (CSV uniquement, multipart file, live backend local ; mapping explicite)
POST C/{company_id}/analysis/transitions -> Analysis, body {action,expected_revision,comment}
GET C/{company_id}/analysis/export.csv -> CSV (version published ; export explicite)
GET /api/v1/organizations/{organization_id}/audit -> AuditEvent[] (hors associate)

## Analysis
{id,company_id,status,revision,prepared_by,reviewed_by,approved_by,updated_at,
source:{filename,sha256},
rows:[{account,label,category,debit,credit}],
checks:[{code,label,severity:"blocking"|"info",passed,detail}],
metrics:{revenue,expenses,result,total_assets,equity,stable_cca,frng,bfr,net_cash,net_margin},
history:[{id,at,actor,action,comment}]}
Montants chaînes décimales, ratio net_margin chaîne décimale ou null. Pas de kpi sans source. TypeScript et OpenAPI concordants.

## Workflow
draft --submit analyst--> submitted --review reviewer--> reviewed --approve director--> approved --publish director--> published.
request_changes pour reviewer sur submitted, director sur reviewed : draft avec revision incrémentée et audit.
Auteur distinct du reviewer et approver. expected_revision obligatoire. Versions approved/published immuables. Import refusé hors draft (nouvelle version future, pas écrasement).
Associate lit seulement published ; autres lectures permises selon affectations.
Contrôles bloquants empêchent submit. Aucune mutation autorisée au simple lecteur.
Réinitialisation de démo possible uniquement côté frontend mock, pas endpoint de production.

## CSV exemple et calculs
Colonnes account;label;category;debit;credit
A01;Immobilisations nettes;fixed_assets;1250000.00;0.00
A02;Stocks;inventory;480000.00;0.00
A03;Créances clients;receivables;720000.00;0.00
A04;Banque;cash;350000.00;0.00
P01;Capital et réserves;equity;0.00;800000.00
P02;CCA stables dans cet exemple;stable_cca;0.00;600000.00
P03;Dettes exploitation;payables;0.00;900000.00
R01;Chiffre affaires;revenue;0.00;3200000.00
R02;Charges du lot;expenses;2700000.00;0.00
Total débit=crédit=5500000.
Résultat=CA-charges=500000. Equity retraitée=capital+résultat=1300000.
FRNG=equity+stable_cca-fixed_assets=650000.
BFR=inventory+receivables-payables=300000.
TN=cash=350000. Contrôle FRNG-BFR=TN.
Actif=2800000. net_margin=result/revenue=.15625.
Balance pédagogique normalisée, pas mapping automatique CGNC ni ESG complet. Classement stable CCA hypothèse fictive explicitement documentée. Manquant distinct zéro. Faible complexité de première tranche.

## Frontend
Mode hébergé demo affiché partout, données fictives en mémoire ; pas de persistance de données financières dans localStorage.
Mode live via VITE_API_MODE=live et même API /api. Démo par défaut pour build Sites, documenté.
Navigation sociétés et modules, 13 entrées avec état réalisé vs prévu honnête. FR EN AR et RTL ; clair/sombre ; mobile.
Première tranche active : portefeuille, collecte balance exemple, contrôles/fiabilisation, analyse simplifiée, workflow, export CSV publié et audit.
Autres modules = fiches de périmètre clairement marquées « À développer », pas fausses fonctions.
Power BI, PDF, XLSX, PPTX, Monte Carlo, connecteurs ERP, OIDC production non réalisés au premier lot et présentés comme prochains lots.

