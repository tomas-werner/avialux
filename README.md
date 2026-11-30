# Atlas Finance

Application d’analyse financière pour des PME marocaines, avec **frontend React et backend FastAPI séparés**. Le dépôt commun permet de faire évoluer les deux composants avec un contrat API partagé ; ils sont construits et exécutés séparément.

## État réel de cette version

Cette version **v0.4** intègre le socle SQL dans l’application : **société → exercice → module → version**. Les treize modules possèdent un espace de saisie structuré, des révisions, un historique et un circuit analyste → responsable → direction. Les périodes, permissions par module et préférences de profil sont reliées au backend. L’interface conserve ses fenêtres configurables, ses langues FR/EN/AR, le RTL et les thèmes clair/sombre.

Elle reste un **socle de développement**. Les formulaires des risques, obligations, financements et scénarios sont utilisables ; les moteurs métier avancés, les connecteurs comptables, le mapping CGNC complet, Power BI, les exports PDF/XLSX/PPTX, Monte Carlo et l’authentification de production ne sont pas livrés. Les calculs existants sont ceux de la balance pédagogique normalisée. Aucune intelligence artificielle n’est utilisée.

Le parcours initial reste accessible par le lien **Parcours initial**. Ses données ne sont pas déplacées automatiquement. Une reprise explicite copie une balance vers une nouvelle version, sans hériter de ses décisions de validation. Le guide [Intégration v0.4](docs/INTEGRATION_V0_4.md) décrit le parcours, le contrat et la migration.

| Mode | Usage | Données et authentification |
| --- | --- | --- |
| Démonstration hébergée | Découvrir les écrans et le parcours | Données fictives en mémoire ; sélection de personas de démonstration ; aucune API de production |
| Développement local | Exécuter le vrai frontend avec l’API et PostgreSQL | Fixtures fictives et imports CSV normalisés ; sessions de développement seulement |
| Production SaaS | Prochaines étapes | Non configurée ; le backend refuse le démarrage en production tant que l’authentification correspondante n’existe pas |

L’URL de démonstration communiquée avec la livraison ne constitue pas une connexion à votre base PostgreSQL. L’interface locale live est disponible à **http://127.0.0.1:8080** après les étapes suivantes.

## Démarrage local

Prérequis : Docker avec Compose v2, Python 3 pour générer les secrets locaux et une connexion permettant de télécharger les images et dépendances. Le développement frontend hors conteneur utilise Node.js 22 et npm ; le backend cible Python 3.12.

Depuis la racine du dépôt :

```bash
python3 infra/init_local_env.py
docker compose up --build
```

Le premier appel crée un fichier `.env` privé, sans afficher ses secrets. Il refuse d’écraser un fichier existant. `.env.example` contient volontairement des valeurs non fonctionnelles.

Compose initialise PostgreSQL, exécute les migrations puis les fixtures, démarre l’API et enfin le frontend. Ouvrir **http://127.0.0.1:8080** ; la documentation API locale est à **http://127.0.0.1:8000/docs**. Garder le même nom d’hôte pendant une session : `localhost` et `127.0.0.1` sont des hôtes distincts pour les cookies.

```bash
docker compose ps
docker compose logs --tail=100 migrate api web
docker compose stop
```

`stop` conserve les données. Le service API est lié uniquement à l’interface locale ; PostgreSQL ne publie aucun port sur l’hôte. Ce Compose n’est pas une configuration d’hébergement à distance.

## Organisation du dépôt

| Chemin | Responsabilité |
| --- | --- |
| `frontend/` | Écrans, navigation, langues FR/EN/AR, RTL, thèmes et client API |
| `backend/src/atlas/` | API, sessions, autorisations, imports, calculs, workflow et audit |
| `backend/` | Dépendances Python, migrations et tests backend |
| `infra/` | Images de développement, proxy Nginx et initialisation PostgreSQL |
| `docs/CONTRACT.md` | Contrat du premier parcours, formats et fixtures |
| `docs/DEMARRAGE.md` | Guide de démarrage, essais du parcours et limites de vérification |
| `docs/BACKLOG.md` | Lots de réalisation et critères de sortie |
| `docs/INFORMATIONS_A_FOURNIR.md` | Informations attendues, classées par étape, et réponse courte à compléter |
| `docs/VERIFICATION.md` | Résultats des tests, recette navigateur et vérifications restantes |
| `docs/CRUD_CONTRACT.md` | Contrat des opérations de création, modification et suppression réversible |
| `docs/GESTION_ELEMENTS.md` | Guide utilisateur des nouveaux formulaires et de la corbeille |
| `docs/DESIGN_ERP.md` | Guide des écrans ERP, fenêtres et préférences de la v0.3 |
| `docs/INTEGRATION_V0_4.md` | Guide du nouveau parcours, API intégrée, reprise des données, installation et limites |
| `docs/architecture/README.md` | Pack d’architecture initial conservé comme référence ; ses scripts sont maintenant intégrés par Alembic 0003 |
| `examples/balance_demo.csv` | Exemple fictif normalisé pour essayer l’import local |
| `docs/reference_sql/` | Les treize fichiers SQL antérieurs, conservés comme spécifications de référence |

Les règles financières de référence résident côté backend. Les données fictives du mode démo illustrent le contrat ; elles ne remplacent pas les contrôles du serveur.

## Gestion des éléments

La direction gère les sociétés de son périmètre et choisit explicitement les membres affectés lors d'une création. L'analyste et la direction gèrent les notes, tâches et hypothèses internes ; le responsable les consulte. Les associés ne voient pas ces éléments internes. L'analyste édite les lignes de balance en brouillon ; les contrôles et indicateurs sont recalculés à l'enregistrement.

Les suppressions placent les objets dans une corbeille réversible. Une restauration les remet dans un état désactivé : la réactivation est explicite. Les versions soumises ou figées protègent les écritures métier ; une société désactivée ne reçoit plus de nouvelles écritures. Chaque modification transmet une révision attendue pour éviter d'écraser les changements d'un autre utilisateur.

Dans la démonstration hébergée, les créations et modifications restent en mémoire et disparaissent à l'actualisation de la page. La persistance est fournie par le backend local et sa base. Aucun stockage financier dans le navigateur n'a été ajouté.

## Personnalisation de l’espace de travail

Le bouton **Personnaliser** ouvre les préférences de densité, couleur d’accent, présentation des formulaires, menu latéral, indicateurs, thème et langue. Le portefeuille propose les mêmes sociétés en liste ou en cartes, avec recherche, filtres, tri et choix des colonnes. Les fenêtres de saisie s’ouvrent sur le côté ou au centre et peuvent être agrandies sans perdre les valeurs en cours de saisie.

En mode démonstration, les préférences de mise en page sont mémorisées dans le navigateur par organisation et utilisateur. En mode API, le profil est chargé depuis le backend ; **Enregistrer mon profil** synchronise mise en page, thème et langue avec contrôle de révision. Un conflit conserve la saisie locale et propose de recharger le profil serveur. Les filtres de recherche ne sont pas sauvegardés. Ces préférences ne contiennent aucune donnée financière et ne changent aucune permission.

## Télécharger ou préparer le code source

La démonstration hébergée propose un lien **Télécharger le projet (.zip)**. L'archive contient les sources de cette version et un manifeste SHA-256, sans dépendances installées, données de runtime ni secrets.

Pour préparer ce téléchargement avant un build de démonstration :

```bash
python3 infra/export_source.py --output frontend/public/downloads/Atlas_Finance_Projet_v0_4.zip
npm run build
```

Le fichier généré est ignoré par Git et le build Docker du frontend live. Après extraction du ZIP, le même script utilise l'inventaire `SOURCE_MANIFEST.json` ; dans un dépôt Git, il tient aussi compte des nouveaux fichiers non ignorés. Cette archive ne réalise aucun transfert vers GitHub et n'inclut pas un SaaS de production prêt à l'emploi.

## Développement et tests

```bash
npm ci
npm run dev
```

Le mode Vite est **demo** par défaut. Pour travailler avec l’API locale démarrée par Compose :

```bash
VITE_API_MODE=live npm run dev
```

Le proxy de développement transmet `/api` à `http://127.0.0.1:8000`. La variable de mode est une configuration de build, pas une protection d’accès.

```bash
npm test
npm run build
```

Pour les tests backend dans un environnement Python distinct :

```bash
cd backend
python3.12 -m venv .venv
.venv/bin/python -m pip install -e '.[test]'
.venv/bin/python -m pytest
```

**Limite de vérification :** les tests applicatifs utilisent SQLite/TestClient. Des tests SQL et de migration sont exécutés séparément sur le moteur PostgreSQL embarqué PGlite (PostgreSQL 19), sans serveur réseau. Ils ne remplacent pas une recette du déploiement cible PostgreSQL 16, du pool de connexions et de Compose. Docker n’est pas disponible dans l’environnement de création. Voir `docs/VERIFICATION.md` pour les résultats exacts.

## Informations nécessaires pour la suite

- Noms, versions, mode d’hébergement et possibilités d’API des logiciels comptables à connecter.
- Exports comptables **anonymisés** représentatifs : balance, grand livre et éventuels états mensuels ; conserver les structures de colonnes et règles de signe utiles au mapping.
- Répartition des rôles analyste, responsable, direction et associé, avec sociétés et modules accessibles.
- Hébergeur envisagé, budget, région des données et exigences contractuelles.
- Tenant Microsoft Entra, licences d’auteurs et capacité Power BI existants ou à prévoir.
- Nombre d’utilisateurs simultanés, sociétés, exercices, lignes comptables, taille des fichiers et fréquence des imports.

Ne transmettre dans le chat aucun mot de passe, token, clé API, code de connexion bancaire ou secret de production. Les accès techniques futurs seront configurés dans un gestionnaire de secrets, selon les permissions accordées.
