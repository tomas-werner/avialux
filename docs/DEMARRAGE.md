# Guide de démarrage et de recette — Atlas Finance

> **Version courante v0.4 :** le dossier s’ouvre désormais par période, module et version. Le guide [INTEGRATION_V0_4.md](INTEGRATION_V0_4.md) présente ce parcours. Les étapes historiques ci-dessous restent accessibles par « Parcours initial ».

## 1. Choisir le bon environnement

La démonstration hébergée présente des fixtures fictives en mémoire. Elle ne se connecte pas à PostgreSQL et ne conserve pas de données financières dans `localStorage`. Le mode **live local** utilise l’API FastAPI, ses autorisations et une base PostgreSQL. Les personas de développement permettent de tester les étapes ; elles ne constituent pas une authentification utilisable en production.

Le premier parcours ne remplace pas un logiciel comptable. Le CSV attendu est une balance pédagogique déjà classée ; l’import universel et le mapping CGNC restent au backlog.

## 2. Préparer les secrets locaux

À la racine :

```bash
python3 infra/init_local_env.py
```

Ce script crée trois mots de passe distincts dans `.env`, avec des permissions restreintes lorsque le système les prend en charge. Il ne les affiche pas et ne remplace jamais un fichier existant. Les placeholders de `.env.example` ne sont pas acceptés par l’initialisation PostgreSQL.

| Variable | Usage |
| --- | --- |
| `ATLAS_POSTGRES_PASSWORD` | Compte administrateur de bootstrap PostgreSQL ; absent du conteneur API |
| `ATLAS_MIGRATION_PASSWORD` | Compte `atlas_migrator`, propriétaire de la base et des objets de migration ; absent du conteneur API |
| `ATLAS_APP_PASSWORD` | Compte `atlas_app`, sans privilège superuser, sans BYPASSRLS et sans propriété des tables métier |

Les URL sont assemblées par Compose. L’API reçoit `ATLAS_DATABASE_URL` pour `atlas_app`. Le service de migration reçoit également `ATLAS_MIGRATION_DATABASE_URL` pour `atlas_migrator`. Les migrations créent les schémas `atlas` et `atlas_next`, leurs politiques et les droits nécessaires au runtime. Aucun secret de session supplémentaire n’est requis par le mécanisme de développement : les jetons aléatoires sont gérés côté serveur.

L’initialisation des rôles PostgreSQL ne s’exécute que sur un volume neuf. Modifier `.env` ne change pas automatiquement les mots de passe d’un volume existant. Conserver le fichier tant que ce volume est utilisé ; organiser une rotation avec l’administrateur au lieu de supprimer des données pour contourner une erreur.

## 3. Construire et lancer

```bash
docker compose up --build
```

Ordre attendu :

1. `db` initialise le volume et les rôles, puis devient disponible.
2. `migrate` exécute `alembic upgrade head` puis `python -m atlas.seed`. Le seed historique utilise le compte de migration ; les fixtures du nouveau schéma utilisent le runtime pour respecter la RLS forcée.
3. `api` démarre sous le compte applicatif et expose les routes FastAPI.
4. `web` sert le build React live et transmet `/api/` au backend.

| Adresse | Fonction |
| --- | --- |
| `http://127.0.0.1:8080` | Interface live locale |
| `http://127.0.0.1:8000/api/v1/health` | Vérification HTTP de l’API |
| `http://127.0.0.1:8000/docs` | Documentation OpenAPI locale |

Utiliser l’interface de `8080` pour le parcours complet : frontend et API sont alors perçus sous la même origine. Nginx transmet les cookies et `X-CSRF-Token` ; une URL `/api/` inconnue ne doit jamais renvoyer le HTML de la SPA.

`ATLAS_ENV=development` et `ATLAS_DEV_AUTH=true` sont explicites dans Compose. Le backend refuse le mode production tant que son authentification n’est pas implémentée. Ne pas transformer cette configuration en déploiement distant en ouvrant simplement ses ports.

## 4. Exercer le parcours historique

Ouvrir explicitement **Parcours initial** pour les étapes ci-dessous. Le nouveau circuit par période/version est décrit dans `INTEGRATION_V0_4.md`.

1. Sélectionner la persona **analyst** et la société « Démo Distribution SARL ».
2. Importer la balance exemple, ou un CSV anonymisé respectant exactement le contrat ci-dessous.
3. Vérifier les contrôles débit/crédit et FRNG − BFR = trésorerie nette. Un contrôle bloquant empêche la soumission.
4. Soumettre la révision en tant qu’analyste.
5. Passer à **reviewer** pour effectuer la revue ou demander une correction.
6. Passer à **director** pour approuver puis publier.
7. Passer à **associate** pour consulter uniquement la version publiée et tester les droits de lecture/export prévus.
8. Consulter le journal avec un rôle habilité et rapprocher les acteurs, décisions et révisions.

### Gestion ajoutée en v0.2

Consulter `GESTION_ELEMENTS.md` pour les formulaires des sociétés, les notes/tâches/hypothèses par module, l'éditeur de balance, les désactivations et les corbeilles. La direction choisit les affectations lors d'une création de société. Les nouvelles opérations sont soumises aux rôles, au statut actif de la société et au verrouillage du dossier après soumission.

Avant de réimporter une balance, le frontend transmet la révision actuellement affichée. Une version périmée est refusée. Les champs de l'éditeur ne sont enregistrés qu'après validation du formulaire et commentaire de correction.

Un import est accepté uniquement dans l’état `draft`. Les états approuvés ou publiés sont immuables dans cette tranche. Le nouveau parcours v0.4 permet de créer une autre édition depuis une version approuvée ou publiée ; le parcours historique conserve son modèle initial unique.

### Contrat CSV

Encodage UTF-8, séparateur point-virgule, montants décimaux avec point, catégories explicites. Les colonnes sont :

```text
account;label;category;debit;credit
```

Le jeu de lignes complet figure dans [CONTRACT.md](CONTRACT.md). Les catégories de ce premier parcours sont `fixed_assets`, `inventory`, `receivables`, `cash`, `equity`, `stable_cca`, `payables`, `revenue` et `expenses`. Le classement des CCA en ressources stables est une hypothèse de fixture, à ne pas généraliser aux dossiers réels.

Les montants de l’API sont des chaînes décimales. Une valeur manquante reste distincte d’un zéro. Les calculs de cette première tranche n’incluent ni le CGNC complet, ni un tableau de flux complet, ni la fiscalité automatique.

## 5. Contrôler l’isolation et les transitions

La présence de RLS dans une migration ne suffit pas. Sur le PostgreSQL local, vérifier avec le rôle applicatif réel :

- qu’un changement d’identifiant d’organisation ou de société ne permet aucune lecture, mutation ni export hors périmètre ;
- qu’une absence de contexte d’organisation produit un refus ou un ensemble vide, pas un accès général ;
- que le compte `atlas_app` ne possède aucune table du schéma `atlas` et n’est ni superuser ni BYPASSRLS ;
- qu’un analyste ne peut pas effectuer la revue ou l’approbation de son propre dossier ;
- qu’une révision devenue obsolète est refusée, même si la page affichait auparavant un bouton disponible ;
- que l’associé ne peut pas lire une analyse non publiée ni effectuer une mutation ;
- qu’une mutation sans CSRF valide est refusée ;
- que l’audit reste cohérent avec la décision validée et l’acteur de la session.

Le rôle de migration possède les objets pour les administrer ; il ne doit pas être utilisé par l’API pour contourner les politiques. Ne pas utiliser un test réalisé avec le compte `postgres` comme preuve d’isolation applicative.

## 6. Tests disponibles et vérifications restantes

```bash
npm test
npm run build
```

Tests backend :

```bash
cd backend
python3.12 -m venv .venv
.venv/bin/python -m pip install -e '.[test]'
.venv/bin/python -m pytest
```

Dans l’environnement où cette livraison a été créée, Docker n’est pas installé et un démarrage PostgreSQL éphémère a échoué lors de la création du socket avec `Operation not permitted`. **Le lancement Compose et la recette sur serveur PostgreSQL 16 restent non exécutés dans cet environnement.** Les tests SQL complémentaires utilisent le moteur PostgreSQL 19 embarqué PGlite, sans serveur réseau ; voir `VERIFICATION.md`. SQLite/TestClient peut vérifier la logique applicative ; il n’applique pas les politiques RLS PostgreSQL. Une compilation SQL ou une lecture statique ne remplace pas un essai sur serveur.

Recette visuelle : contrôler FR, EN et AR, le sens RTL, les modes clair/sombre, le clavier, les états d’erreur, puis les vues ordinateur, tablette et smartphone. Vérifier que chaque module non implémenté est clairement identifié et qu’aucun bouton ne laisse croire à un export PDF/XLSX/PPTX ou à une connexion Power BI déjà disponible.

## 7. Diagnostiquer et arrêter

```bash
docker compose ps
docker compose logs --tail=100 db migrate api web
docker compose stop
```

Un échec de migration maintient l’API arrêtée. Consulter d’abord les journaux de `migrate`. Un échec de connexion après modification de `.env` peut provenir de mots de passe différents dans le volume déjà initialisé. Un port local occupé nécessite d’arrêter l’autre application ou d’adapter les ports et les origines autorisées de façon cohérente.

`docker compose down` retire les conteneurs et le réseau, mais conserve le volume nommé. Ne pas ajouter `--volumes` à une commande d’arrêt ordinaire : cette option supprime les données locales. Les secrets, les fichiers `.env` et les journaux contenant des informations sensibles ne doivent pas être copiés dans un ticket ou un chat.

Les images sont des bases de développement. Le verrouillage par digest, l’analyse de vulnérabilités, les sauvegardes, la restauration, TLS, les limites de ressources et la supervision de production font partie de l’industrialisation à venir. Aucun broker, worker de simulation ou connecteur externe n’est simulé dans Compose.
