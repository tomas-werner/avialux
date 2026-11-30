# Atlas Finance — intégration du socle v0.4

Date de livraison : 28 novembre 2026. Cette version raccorde le pack d’architecture SQL aux écrans et à l’API. Le frontend et le backend restent séparés. L’interface hébergée utilise le client de démonstration en mémoire ; le backend fourni peut être lancé localement avec PostgreSQL.

## 1. Ce qui est intégré

| Partie | Fonctionnement livré |
| --- | --- |
| Contexte de travail | Organisation, société, période, module et version identifiés séparément ; sélecteurs d’exercice et de version ; refus d’un identifiant inaccessible |
| Exercices | Création par la direction, dates de début/fin, type annuel/intermédiaire/prévisionnel, devise ; ouverture et fermeture administrative avec révision |
| Modules | Catalogue de treize modules, activation par organisation, droits explicites par société, membre, module et action |
| Versions | Nouveau brouillon, titre, numéro de version, révision technique, révision des entrées et copie d’une version approuvée/publiée |
| Formulaires | Création, modification, retrait motivé et réactivation des éléments ; données typées ; montants transmis comme chaînes décimales |
| Validation | Brouillon → soumis → revu → approuvé → publié ; commentaire de décision ; séparation préparateur/relecteur/approbateur |
| Traçabilité | Événements de version, métadonnées des lots, empreintes SHA-256, références explicites aux versions sources figées |
| Collecte | Exemple fictif, CSV normalisé et reprise explicite d’une ancienne analyse approuvée/publiée ; calcul pédagogique à l’import |
| Calcul | Recalcul explicite des contrôles et indicateurs dans collecte, fiabilisation, retraitements, analyse financière et reporting ; balance propre ou unique source figée accessible |
| Reporting | Sections marquées pour publication, indicateurs et export CSV d’une version publiée ; associés limités au reporting publié |
| Préférences | Mise en page locale en démo ; chargement et enregistrement du profil serveur en mode API, avec contrôle de révision |
| Migration | Alembic 0003 installe `atlas_next`, conserve `atlas`, contrôle une éventuelle installation manuelle du pack et refuse les divergences |

Les moteurs spécialisés de fiscalité, notation, valorisation, prévision et simulation Monte Carlo ne sont pas implémentés. Les formulaires permettent de saisir et documenter les éléments correspondants. Il n’y a ni calcul juridique automatique ni taux légal présenté comme à jour.

## 2. Parcours utilisateur

1. Ouvrir une société depuis le portefeuille. La navigation utilise le nouvel espace par défaut.
2. Choisir une période. La direction peut en créer une et gérer son ouverture. Pour une nouvelle société, elle attribue aussi explicitement les droits des membres affectés.
3. Ouvrir **Collecte**, puis **Nouveau brouillon**. Donner un titre à cette édition.
4. Charger **Balance d’exemple** ou un CSV d’essai normalisé. Vérifier les lignes, les contrôles et les indicateurs.
5. Corriger les entrées si nécessaire, puis **Recalculer**. Une modification des entrées rend les anciens contrôles/résultats périmés.
6. Soumettre avec un commentaire. Le responsable effectue la revue ; une autre personne de la direction approuve puis publie.
7. Dans **Analyse financière** ou **Reporting**, créer un autre brouillon. Dans **Sources et références**, sélectionner explicitement une version de collecte approuvée ou publiée. Le bouton de recalcul exploite cette balance si elle est la seule source de balance sélectionnée.
8. Documenter les conclusions dans les sections, vérifier les chiffres et suivre le même circuit de validation.
9. Dans **Reporting**, marquer les sections destinées aux associés comme « Destinée à la publication ». Publier la version, puis vérifier sa consultation sous le profil associé.

Les personas de la démo servent uniquement à essayer le circuit. En mode API local, les comptes fictifs sont également réservés au développement. La création des vrais utilisateurs et leur authentification OIDC restent à intégrer avant exploitation.

### Les treize modules

| Module | Éléments structurés disponibles |
| --- | --- |
| Dossier | Sections d’identification et de synthèse, indicateurs saisis, contrôles |
| Collecte | Balance normalisée, lots/imports, sources, contrôles et indicateurs pédagogiques |
| Fiabilisation comptable | Contrôles, preuves, dérogations documentées, sections et indicateurs |
| Business model / plan | Sections, hypothèses documentées, indicateurs saisis et contrôles |
| Stratégie | Sections d’analyse, indicateurs et contrôles |
| Retraitements | Lignes de balance, classement pédagogique, sections, contrôles et indicateurs |
| Analyse financière | Indicateurs, méthodes, unités, date de référence, sections et contrôles |
| Diagnostic | Conclusions, indicateurs documentés et contrôles |
| Risques | Registre : catégorie, probabilité, impact, scores initial/résiduel, mitigation et responsable |
| Juridique / fiscal | Obligations, référence et source, dates d’effet, échéance, base/taux/montant saisis, statut et notes |
| Ingénierie | Options de financement, instrument, montant, taux, durée, frais, remboursement et garanties |
| FP&A | Scénarios central/favorable/défavorable/stress/cadrage Monte Carlo, valeurs datées, hypothèses/prévisions/réalisé/écart saisis |
| Reporting / BI | Sections internes/publiables et indicateurs ; publication puis export CSV ; Power BI reste à raccorder |

Chaque module dispose des sections, indicateurs manuels et contrôles. Les grilles spécialisées s’ajoutent seulement aux modules correspondants. Les neuf familles de ressources sont `sections`, `metrics`, `checks`, `balance`, `risks`, `obligations`, `funding`, `scenarios`, `scenario_values`.

## 3. Règles de gestion

### Versions et modifications

Un seul brouillon ou circuit de validation en cours est autorisé pour le même contexte société/période/module. Une version approuvée peut être publiée ; son contenu ne se modifie plus. Une nouvelle édition reprend les entrées actives d’une version approuvée ou publiée, avec de nouveaux identifiants pour ses éléments. Les décisions de validation et résultats calculés ne sont pas copiés. Les contrôles doivent être vérifiés à nouveau.

Le préparateur est le seul auteur autorisé à modifier son brouillon, sous réserve de ses permissions. Les contrôles et calculs produits par le moteur sont en lecture seule : ils se remplacent par un recalcul. Un résultat périmé ne peut pas être réactivé pour simuler un résultat courant. Le retrait d’un scénario retire aussi ses valeurs actives ; les restaurations restent explicites.

Les opérations transmettent une révision attendue de la version et, pour une modification de ligne, une révision de l’élément. Le serveur refuse une révision obsolète. L’éditeur conserve la saisie sur une erreur ; aucune relance automatique ne remplace la valeur du serveur. Fermer le formulaire puis actualiser permet de relire l’état courant avant une nouvelle saisie.

### Entrées, contrôles et calculs

`revision` change à chaque évolution ; `content_revision` change quand les entrées métier évoluent. Les contrôles et les résultats calculés référencent la révision d’entrées qu’ils ont vérifiée. Une soumission bloque les contrôles bloquants non conformes, en attente ou périmés. Les contrôles de la balance sont également recalculés côté serveur avant validation : retirer un contrôle affiché ne permet pas de contourner une balance incohérente.

Un ratio ou pourcentage est exprimé comme une fraction : `0.15` représente 15 %. Les montants utilisent la devise de référence de la société. Une valeur manquante est distincte de zéro et doit avoir une justification. Les décimaux sont envoyés sous forme textuelle ; le backend refuse les nombres JSON ambigus ou une précision incompatible avec les colonnes SQL.

Le moteur livré traite neuf catégories normalisées du modèle pédagogique. Il ne constitue pas un mapping CGNC complet, une liasse fiscale ni une certification comptable. Les comptes courants d’associés classés stables dans l’exemple représentent une hypothèse à justifier dans un vrai dossier.

### Permissions

Les droits effectifs combinent affectation à la société, activation du module, actions attribuées et plafond du rôle. Un droit d’écriture seul ne suffit pas sans lecture. Le préparateur ne peut pas valider lui-même son travail. Une société désactivée ou une période fermée bloque les nouvelles écritures métier.

| Rôle | Plafond d’actions dans un module attribué |
| --- | --- |
| Analyste | Lecture, écriture de ses brouillons, soumission, export autorisé |
| Responsable | Lecture, revue indépendante, export autorisé |
| Direction | Lecture, écriture de ses brouillons, soumission, approbation indépendante, publication, export et administration |
| Associé | Lecture et export des versions publiées du seul module Reporting |

Une nouvelle société possède les affectations choisies à sa création, mais aucun droit de module ni exercice automatique. La direction les configure dans **Accès aux modules** et **Nouvelle période**. Les droits des deux sociétés fictives sont initialisés par le seed ; ce seed ne provisionne pas de clients SaaS réels.

Le parcours historique ne permet pas de contourner ces droits : sa réponse combinée contient balance, contrôles et indicateurs, et exige donc en interne la lecture de Collecte, Fiabilisation et Analyse financière. Ses notes utilisent les droits du module correspondant. L’export publié reste soumis au droit d’export de Reporting.

## 4. Provenance et fichiers

Les imports acceptent un CSV UTF-8 séparé par `;`, de 1 Mio et 2 000 lignes de données maximum, avec les colonnes :

```text
account;label;category;debit;credit
```

Les lignes et le mapping normalisé sont persistés dans le backend. Une empreinte est calculée sur le lot normalisé à l’import. **Le fichier original n’est pas conservé dans un stockage objet privé dans cette version.** Après édition, les lignes courantes ne permettent pas de reconstituer exactement le lot initial ; aucune restitution de l’original n’est promise. Les références et empreintes restent des éléments de traçabilité, sans valoir signature électronique ni archivage probant.

Les relations entre modules pointent vers une version source précise de la même société, avec période et module explicitement indiqués. La source doit être approuvée/publiée et accessible à l’utilisateur. Une perte d’accès empêche un nouveau calcul ou une validation qui nécessite cette source.

L’export actuel fournit les indicateurs d’une version publiée en CSV. Les exports PDF, Excel et PowerPoint, le stockage d’artefacts, les liens signés et Power BI restent des intégrations à réaliser. Aucune base n’est exposée directement au navigateur.

## 5. Architecture et contrat API

```mermaid
flowchart TD
  A["Écrans React : société / période / module / version"] --> B["Client IntegrationClient"]
  B --> C["Démo : mémoire du navigateur"]
  B --> D["Mode API : FastAPI"]
  D --> E["Session, CSRF, permissions et révisions"]
  E --> F["Services métier et transactions"]
  F --> G["PostgreSQL : atlas + atlas_next"]
  G --> H["RLS, contraintes, événements et audit"]
```

Le mode est choisi au build avec `VITE_API_MODE`. La démo ne conserve pas les données financières à l’actualisation ; seules les préférences d’affichage sont locales. Le mode API utilise des cookies de session et le contrôle CSRF du backend local.

Préfixe API : `/api/v1/organizations/{organization_id}`.

| Route sous ce préfixe | Méthode / usage |
| --- | --- |
| `/companies/{company_id}/periods` | GET / POST |
| `/companies/{company_id}/periods/{period_id}` | PATCH avec révision |
| `/companies/{company_id}/modules` | GET du catalogue et des actions effectives |
| `/companies/{company_id}/module-members` | GET des membres affectés, réservé à la direction |
| `/companies/{company_id}/module-permissions` | GET / PUT avec révisions de toutes les ACL du couple membre/module |
| `/modules/{module_id}` | PATCH d’activation organisationnelle |
| `/me/ui-preferences` | GET / PUT du profil de l’utilisateur connecté |
| `/companies/{company_id}/periods/{period_id}/modules/{module_id}/versions` | GET / POST |
| `…/versions/{version_id}` | GET / PATCH du titre |
| `…/{version_id}/records/{resource}` | POST d’un élément typé |
| `…/{version_id}/records/{resource}/{record_id}` | PATCH / DELETE logique avec révisions |
| `…/{version_id}/transitions` | POST d’une décision, commentaire obligatoire |
| `…/{version_id}/dependencies` | POST d’une référence source figée |
| `…/{version_id}/imports/example`, `/imports/legacy`, `/imports` | POST, avec révision attendue ; multipart pour CSV |
| `…/{version_id}/calculations` | POST d’un recalcul pédagogique |
| `…/{version_id}/export.csv` | GET des indicateurs publiés |

Le fichier `backend/openapi.json` décrit les paramètres exposés et les schémas de requête. Les ressources spécialisées sont validées par `integration_schemas.py`, pas par du SQL reçu du navigateur. Le contrat TypeScript est dans `frontend/src/integration/types.ts`.

Les fichiers `integration_models.py`, `integration_service.py` et `integration_routes.py` portent le modèle, les règles applicatives et l’API. Le schéma PostgreSQL complet et ses triggers sont embarqués sous `backend/migrations/sql/0003/`. SQLite ne sert qu’aux tests applicatifs ; il ne reproduit pas la RLS PostgreSQL.

## 6. Installation et mise à niveau

### Base neuve ou installation v0.3 sans pack manuel

Depuis la racine, pour une première installation locale :

```bash
python3 infra/init_local_env.py
docker compose up --build
```

Pour un environnement local existant dont le `.env` est déjà configuré :

```bash
docker compose up --build
```

Le service `migrate` applique les migrations jusqu’à `0003_integrated_workspace`, puis initialise uniquement les fixtures de démonstration. Les données des anciennes tables ne sont pas déplacées automatiquement. Faire une sauvegarde de la base avant une mise à niveau contenant des données utiles.

### Pack d’architecture déjà installé manuellement

La migration vérifie le catalogue PostgreSQL, les objets et leurs définitions, les privilèges, les fonctions, les triggers, les politiques RLS, les versions de schéma et les treize modules. Une installation strictement identique peut être adoptée sans supprimer ses données. Une divergence provoque un refus, sans réparation ni écrasement automatique. La comparaison de définitions peut être conservatrice entre versions majeures PostgreSQL ; analyser la divergence avant toute adaptation.

L’adoption se fait uniquement avec une connexion réelle à la base. Le SQL Alembic hors connexion est destiné au cas où `atlas_next` est absent et le vérifie. Ne pas marquer manuellement la migration comme appliquée pour contourner ces vérifications. Le downgrade automatique qui supprimerait le socle et ses données est refusé.

### Rôles PostgreSQL

L’installateur des migrations et le rôle d’exécution sont distincts. Le runtime `atlas_app` ne doit être ni propriétaire des tables, ni superutilisateur, ni `BYPASSRLS`. Les 23 tables métier du nouveau schéma ont la RLS forcée. Le backend configure le contexte à partir de la session authentifiée ; ces variables de contexte ne constituent pas à elles seules une authentification pour un client SQL arbitraire.

L’ajout d’une politique de lecture des affectations permet à la direction de gérer les ACL des membres de son organisation. Les données financières continuent à exiger l’affectation personnelle à la société. Ne jamais fournir les identifiants du runtime à un navigateur ou à un utilisateur Power BI.

## 7. Préférences et comportement des erreurs

En mode API, le profil serveur est chargé à l’ouverture de la session. Les réglages restent immédiatement visibles dans le navigateur. **Enregistrer mon profil** envoie les seuls champs visuels autorisés, le thème et la langue, avec la révision du profil chargé. Un conflit conserve la configuration locale et propose **Recharger les réglages du serveur**, qui remplace les choix locaux par le profil courant.

Les réponses tardives d’un chargement lié à un ancien profil sont ignorées. La navigation vers une autre société ou un autre module ne déclenche pas une réécriture silencieuse du profil. Aucun indicateur financier, filtre métier sensible, secret ni permission n’est enregistré dans les préférences.

## 8. Vérifications et étapes restantes

Les résultats exécutés sont consignés dans `docs/VERIFICATION.md`. Les tests du client de démonstration et de l’API ne remplacent pas une recette de bout en bout navigateur + FastAPI + PostgreSQL 16.

Avant exploitation réelle, les prochains lots concernent l’authentification OIDC et les utilisateurs réels, le déploiement/HTTPS et les sauvegardes, le stockage privé des pièces originales, le mapping CGNC validé sur des exports anonymisés, les moteurs métier spécialisés, les imports comptables, les rapports bureautiques et Power BI. Les taux et règles juridiques devront être datés, sourcés et validés avec les personnes compétentes ; aucune règle fiscale n’a été inventée dans ce lot.
