# Atlas Finance — backend du parcours financier et de la gestion v0.2

Ce backend est un **socle de développement**, avec quatre personnages fictifs et deux organisations de test. Il ne constitue pas un SaaS de production. Le démarrage avec `ATLAS_ENV=production` est refusé tant que l’authentification OIDC réelle n’est pas intégrée. L’authentification de développement doit être activée explicitement et rester dans un environnement local maîtrisé.

## Réalisé

- API FastAPI, schéma OpenAPI, persistance SQLAlchemy et migration Alembic.
- Organisation cliente distincte de la société, clés composites et contrôles de périmètre sur chaque opération métier.
- Sessions serveur avec identifiant aléatoire haché, cookie HttpOnly et jeton CSRF. Les jetons restent en mémoire côté frontend ; aucun JWT durable n’est nécessaire.
- Import de CSV normalisé UTF-8 à séparateur `;`, limité à 1 Mio et 2 000 lignes ; schéma et catégories explicites. Les montants non finis, négatifs dans les colonnes débit/crédit, hors bornes ou ambigus sont refusés.
- Calculs `Decimal`, résultat, capitaux propres incluant le résultat, FRNG, BFR, trésorerie et marge nette. Le modèle reste pédagogique et ne fait pas de mapping CGNC automatique.
- Circuit `draft → submitted → reviewed → approved → published`, séparation auteur/relecteur/approbateur, révision attendue et mise à jour atomique. Les imports sont interdits hors brouillon.
- Audit et données écrits dans la même transaction, validée avant la réponse de succès.
- Export CSV de la **balance normalisée publiée**, avec identifiant de version et empreinte source. Les cellules texte à risque de formule sont neutralisées. Ce fichier n’est pas un rapport PDF, XLSX ou PPTX.
- L’associé n’accède qu’à sa société affectée et aux analyses publiées ; il n’accède pas au journal d’audit général.

## Gestion réversible ajoutée en v0.2

Le contrat détaillé est `../docs/CRUD_CONTRACT.md`. Le lot ajoute les capacités suivantes sans présenter les moteurs des modules futurs comme réalisés :

- La direction crée des sociétés et choisit explicitement leurs membres parmi les membres actifs de son organisation. Le créateur est toujours affecté. Aucun autre membre n’est ajouté automatiquement.
- La direction modifie le nom, le secteur et la ville des sociétés affectées tant que l’analyse est absente ou en brouillon. Les identifiants, code, exercice et devise restent immuables. Le code est unique dans l’organisation, y compris pour une société en corbeille.
- La désactivation conserve le dossier visible et ses lectures autorisées ; elle bloque les modifications financières et celles des éléments internes. La suppression place la société en corbeille sans supprimer ses affectations, analyses, éléments ou audits. La restauration laisse la société désactivée jusqu’à une réactivation distincte.
- Les treize espaces (`dossier` et douze modules métier) disposent de notes, tâches et hypothèses qualitatives. Analyste et direction les gèrent avant soumission ; responsable en lecture seule ; associé sans accès. Ces éléments ne modifient aucun calcul et ne sont pas inclus dans le reporting publié.
- L’analyste peut enregistrer un lot modifié de lignes de balance en brouillon. L’API vérifie les chaînes décimales, recalcule les indicateurs et contrôles, génère l’empreinte de la représentation CSV normalisée `balance_modifiee.csv` et incrémente la révision dans la même transaction que son audit.
- Chaque modification, désactivation, suppression ou restauration exige `expected_revision`. Tout réimport sur une analyse existante l’exige également : corps JSON pour l’exemple, champ multipart pour un CSV. Absence ou révision périmée : 409, sans écrasement. Le premier import peut omettre cette valeur.

Les suppressions reçoivent un motif obligatoire et renvoient l’objet modifié avec HTTP 200. Les objets en corbeille sont filtrés par défaut. `include_deleted=true` est réservé à la direction pour les sociétés, à l’analyste et la direction pour les éléments. Une société supprimée renvoie 404 sur ses routes métier ; une société inactive renvoie 409 sur une mutation financière ou d’élément. Restaurer un élément le laisse également inactif. Les dates exposées sont en UTC.

Les événements de société et d’élément ont `analysis_id=null`. Les audits d’édition de balance enregistrent les révisions et empreintes avant/après. Les commentaires internes ne deviennent pas accessibles aux associés.

### Migration v0.2 et contexte PostgreSQL

`0001_first_path` est conservée intacte. La migration additive `0002_reversible_management` ajoute les champs de cycle de vie des sociétés, rend `audit_event.analysis_id` nullable et crée `dossier_item`, ses clés composites et politiques. Un test fait migrer une base SQLite 0001 déjà peuplée en conservant ses données et son audit. Cette migration est prévue en marche avant ; le downgrade automatique est refusé pour éviter un retrait destructif des données métier.

La politique de lecture des membres ne s’interroge pas récursivement. Le backend efface d’abord `atlas.role`, résout l’utilisateur et son membership actif dans le contexte organisation/utilisateur, puis définit `atlas.role` à partir du rôle vérifié en base, avec `set_config(..., true)`. Le rôle ne vient jamais du navigateur. La direction peut alors consulter les noms, identifiants et rôles des membres actifs de sa seule organisation. Le modèle suppose toujours un backend de confiance et ne protège pas contre sa compromission.

Toutes les mutations d’un dossier existant prennent le même verrou consultatif transactionnel PostgreSQL par organisation/société avant de charger le dossier puis, si nécessaire, l’analyse ou l’élément. Cela sérialise les écritures avec une désactivation, une suppression ou une soumission, même lorsque l’analyse n’existe pas encore. Ce mécanisme évite d’accorder à l’analyste une politique d’UPDATE sur la table company pour lui permettre de la verrouiller. SQLite ne valide ni ce mécanisme ni la RLS.

Les politiques de création d’affectation ne lisent pas Company : Company s’appuie déjà sur company_access, et une référence inverse introduirait un risque de cycle. La société est insérée avec tous ses champs explicites, puis les affectations choisies sont créées avant toute relecture. Le runtime ne reçoit aucun droit de suppression physique sur company, company_access, dossier_item ou audit_event.

## Installation locale

Python 3.12 minimum. Depuis ce dossier :

```bash
python3.12 -m venv .venv
.venv/bin/pip install -e '.[test]'
```

Les versions directes sont fixées dans `pyproject.toml`. Les dépendances transitives doivent être verrouillées avant une livraison de production.

### PostgreSQL : mode cible

Le Compose à la racine fournit les services et crée deux rôles distincts :

- `atlas_migrator` possède la base et les tables. Il exécute les migrations et le seed fictif ; ses identifiants ne sont pas fournis au service API.
- `atlas_app` est le rôle d’exécution, non propriétaire, non superutilisateur et sans `BYPASSRLS`. La migration lui accorde uniquement les droits nécessaires.

Variables du service de migration :

```text
ATLAS_ENV=development
ATLAS_DATABASE_URL=postgresql+psycopg://atlas_app:<secret>@db:5432/atlas_finance
ATLAS_MIGRATION_DATABASE_URL=postgresql+psycopg://atlas_migrator:<secret>@db:5432/atlas_finance
```

Commandes, dans cet ordre :

```bash
alembic upgrade head
python -m atlas.seed
```

Variables du service API : `ATLAS_ENV=development`, `ATLAS_DEV_AUTH=true`, `ATLAS_DATABASE_URL` avec le compte `atlas_app` et `ATLAS_ALLOWED_ORIGINS` avec les origines locales prévues. L’API n’utilise pas `ATLAS_MIGRATION_DATABASE_URL` et n’exécute ni migration ni `create_all` au démarrage.

```bash
uvicorn atlas.main:app --host 0.0.0.0 --port 8000
```

Les commandes `alembic` et `python -m atlas.seed` utilisent `ATLAS_MIGRATION_DATABASE_URL` lorsqu’elle est définie. Le seed est idempotent : il ne réinitialise aucune analyse. Les treize anciens scripts SQL sont des références séparées et **ne doivent pas être exécutés par ce démarrage**.

### SQLite : démonstration locale et tests applicatifs

SQLite ne possède pas les politiques RLS PostgreSQL utilisées ici. Ce mode permet de vérifier les règles de l’API et le parcours sans prétendre valider cette couche de sécurité.

```bash
export ATLAS_ENV=development
export ATLAS_DEV_AUTH=true
export ATLAS_DATABASE_URL=sqlite:///./atlas_dev.db
unset ATLAS_MIGRATION_DATABASE_URL
.venv/bin/alembic upgrade head
.venv/bin/python -m atlas.seed
.venv/bin/uvicorn atlas.main:app --host 127.0.0.1 --port 8000
```

Les données de ce fichier sont locales. Aucun fichier de base, secret ou `.env` ne doit être versionné.

## Contrat et données

Le contrat commun est dans `../docs/CONTRACT.md`. Le schéma généré est `openapi.json` ; la documentation interactive locale est à `/docs`.

```bash
.venv/bin/python -m atlas.export_openapi --output openapi.json
```

Avant le premier import, `GET .../analysis` renvoie 404 : aucun indicateur n’est inventé. Les champs monétaires sont des chaînes décimales ; `net_margin` est `null` pour un chiffre d’affaires nul ou négatif. Toutes les catégories du modèle doivent figurer explicitement, même si leur solde vaut zéro. Les contrôles bloquants empêchent les transitions ; un CSV structurellement malformé ne remplace pas un brouillon existant.

Le fichier `examples/balance_exemple.csv` est entièrement fictif. Les CCA stables constituent une hypothèse de classement déclarée. Les lignes normalisées, contrôles et résultats sont conservés comme snapshot JSON avec montants décimaux représentés en texte ; ce premier parcours n’est pas un grand livre général en base. L’empreinte SHA-256 porte sur les octets reçus. Le stockage objet et la restitution du fichier original sont des travaux ultérieurs.

`POST /api/v1/auth/dev-session` accepte `analyst`, `reviewer`, `director` ou `associate`. Il retourne un cookie HttpOnly et `csrf_token`. Chaque mutation authentifiée exige `X-CSRF-Token`. Le point de connexion fictive vérifie l’origine lorsqu’elle est fournie ; il n’est disponible que si `ATLAS_DEV_AUTH=true` en développement/test. Le cookie local utilise `SameSite=Lax`, sans `Secure` pour permettre HTTP local ; ce n’est pas une configuration de production.

Les analyste, responsable et direction ont accès aux sociétés A et B. L’associé est affecté uniquement à A. L’organisation B et sa société C servent aux tests de refus d’accès. Les profils n’ont aucune permission d’administration des comptes dans ce premier parcours.

L’historique général est limité aux 200 événements les plus récents pour les sociétés affectées. L’historique retourné à l’associé est vide pour ne pas exposer les commentaires internes. L’export CSV est une permission explicite des quatre profils, restreinte aux sociétés affectées et à l’état publié.

## PostgreSQL : règles et limites de sécurité

La migration `0001_first_path` crée le schéma `atlas`, les clés composites, les politiques RLS, le verrou d’immuabilité des versions approuvées/publiées et les droits du rôle d’exécution. Les propriétaires conservent leurs privilèges administratifs : aucune garantie n’est annoncée contre un propriétaire de base ou un backend compromis.

L’API refuse au démarrage un rôle superutilisateur, `BYPASSRLS`, propriétaire ou membre d’un rôle propriétaire de tables `atlas`, ainsi que des tables protégées dont la RLS est désactivée. Elle vérifie l’existence du schéma applicatif. Le rôle `atlas_app` ne doit appartenir à aucun rôle d’administration.

L’authentification charge d’abord une session par son identifiant haché. Le contexte `atlas.organization_id` et `atlas.user_id` est ensuite défini à partir de cette session avec `set_config(..., true)`, dans la transaction courante. Les valeurs de l’URL ne définissent jamais ce contexte. L’absence de contexte produit un refus dans les politiques métier. Les tables d’identités et de sessions sont globales et sans RLS pour ce mécanisme de résolution ; seuls les services de confiance disposent d’identifiants SQL.

La RLS limite les organisations, affectations, sociétés, analyses et audits. Les règles de workflow et de rôle sont également appliquées dans les services Python. Aucun SQL libre n’est accepté depuis le navigateur. Le rôle applicatif ne dispose ni de `DELETE` sur les analyses, ni d’`UPDATE` ou `DELETE` sur l’audit.

Les fonctions de contexte et le trigger d’immuabilité utilisent les droits de l’appelant, sans `SECURITY DEFINER`. Les futurs workers et la future BI devront recevoir leurs identités et périmètres explicites ; ils ne sont pas implicitement configurés par ce lot.

## Vérification

```bash
.venv/bin/pytest -q
```

Les tests vérifient calculs de référence, montants invalides, CSV et limites, contrôles bloquants, rôles, auteur/validateur, concurrence par révision, refus interorganisations et intersociétés, associé/publié, CSRF, révocation, immuabilité applicative, neutralisation de formules CSV, rollback de l’audit et échec de commit avant émission d’un succès. Ils couvrent aussi affectations explicites, CRUD et révisions, corbeilles/restaurations, refus d’écritures sur sociétés inactives ou supprimées, gel après soumission et recalcul des lignes modifiées. Un test exécute les migrations puis le seed et un import sur une vraie base SQLite temporaire ; un autre contrôle la préservation d’une base 0001 peuplée pendant la migration 0002.

Compilation des instructions PostgreSQL, **sans connexion ni exécution**, possible avec une URL de compilation sans secret :

```bash
ATLAS_MIGRATION_DATABASE_URL=postgresql+psycopg://atlas_migrator@localhost/atlas_finance \
  .venv/bin/alembic upgrade head --sql > /tmp/atlas_postgresql_migration.sql
```

Cette compilation ne prouve ni l’exécution SQL ni l’isolation RLS. Avant une recette PostgreSQL : appliquer la migration et le seed sur un serveur de test, démarrer avec `atlas_app`, vérifier contexte absent, isolation entre deux organisations, identité réutilisée dans le pool, impossibilité de modifier un snapshot approuvé, refus des privilèges d’audit, atomicité et comportement de deux décisions concurrentes. Vérifier également restauration et démarrage Compose.

## Non réalisés dans ce lot

OIDC de production, administration complète des clients/abonnements, moteur des treize modules, création de nouvelles versions après publication, stockage de pièces, connecteurs ERP, workers RabbitMQ/Celery, Monte Carlo, Power BI, PDF, XLSX, PPTX, gestion exhaustive des règles fiscales et juridiques, et conformité opérationnelle de production. Aucun appel IA n’est effectué.

