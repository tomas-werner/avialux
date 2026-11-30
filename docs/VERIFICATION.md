# Recette Atlas Finance — 28 novembre 2026

## Intégration v0.4 — résultats exécutés

Le socle d’architecture est maintenant raccordé au frontend, aux services FastAPI et à la migration Alembic 0003. Ces vérifications utilisent des données fictives.

| Vérification v0.4 | Résultat observé |
| --- | --- |
| Frontend `npm test` | **39 tests réussis**, aucun échec |
| Backend `.venv/bin/pytest -q` avec `PGLITE_MODULE_URL` | **149 tests réussis**, aucun test ignoré, deux avertissements de dépréciation des dépendances de test |
| Migration intégrée | 13 cas inclus dans la suite backend, dont **8 exécutés sur le moteur PostgreSQL 19 embarqué PGlite 0.6.1** |
| API d’intégration | 28 tests HTTP inclus dans la suite backend : ACL, périodes, versions, formulaires, imports, calculs, dépendances, clones, préférences et compatibilité historique |
| TypeScript et Vite | Build de production réussi ; avertissement de taille du chunk JavaScript principal d’environ 566 ko minifiés |
| OpenAPI | Contrat régénéré en version **0.4.0**, **37 chemins** |

La suite PostgreSQL en mémoire vérifie installation neuve, adoption exacte d’une installation manuelle avec conservation des données, refus des divergences de RLS/contrainte/fonction/privilège, garde d’installation offline, rôle runtime non propriétaire et 23 tables en RLS forcée. Elle vérifie aussi que l’annuaire d’affectations de la direction n’élargit pas l’accès à ses données financières.

Les tests frontend exercent notamment l’isolation société/période/module, le circuit indépendant de validation, le contenu limité des publications pour les associés, la neutralisation des cellules CSV, les sorties périmées, le clone sans validation héritée, la dépendance figée et la révocation d’accès source. Deux imports concurrents ne valident qu’un seul lot ; un changement de profil pendant le calcul de l’empreinte laisse l’import refusé entièrement inchangé. Les préférences restent limitées aux champs visuels et aux révisions du profil.

### Recette navigateur v0.4 effectuée

La prévisualisation gérée a été inspectée dans Chrome au format ordinateur :

- création d’une version de Collecte avec une période identifiée par UUID ;
- import de la balance fictive : neuf lignes, cinq contrôles et dix indicateurs ;
- modification du libellé de banque par le formulaire, incrément des révisions et maintien des montants ;
- refus de soumission des contrôles devenus périmés, message visible et commentaire conservé dans le dialogue ;
- recalcul, soumission commentée par l’analyste, revue commentée par le responsable, approbation puis publication commentées par la direction ;
- vérification de la lecture seule après validation et de la présence de l’action d’export CSV après publication ;
- consultation de la matrice de droits ; décocher « Consulter » en conservant une autre action bloque l’enregistrement et affiche le prérequis, sans modifier les autorisations sauvegardées ;
- interface et panneau de droits en arabe/RTL sombre, puis retour au français clair ;
- création d’un brouillon d’Analyse financière, choix explicite de la collecte publiée comme dépendance et recalcul de dix indicateurs et cinq contrôles ;
- valeurs observées sur cette source fictive : CA 3 200 000 MAD, résultat 500 000 MAD, actif 2 800 000 MAD, FRNG 650 000 MAD, BFR 300 000 MAD, trésorerie nette 350 000 MAD et marge 0,15625.

Cette recette utilise le client de démonstration en mémoire. La synchronisation des préférences est vérifiée au niveau des API et des contrats ; elle n’a pas fait l’objet d’un essai navigateur sur deux appareils connectés au backend. Le portefeuille conserve la synthèse du parcours initial et l’indique explicitement ; les versions par période se consultent dans chaque dossier.

### Limites de cette vérification

Aucun serveur réseau PostgreSQL 16, Docker/Compose ni parcours complet avec le pilote psycopg n’a été exécuté ici. PGlite utilise PostgreSQL 19 en WASM, et ne prouve pas le fonctionnement du pool de connexions, des déploiements réseau ou d’une concurrence réelle entre sessions PostgreSQL 16. Les différences de représentation des catalogues entre versions peuvent provoquer un refus conservateur d’adoption manuelle ; les revoir explicitement.

Les styles responsive sont présents, mais la recette sur de vrais smartphones/tablettes et l’audit d’accessibilité complet restent à effectuer. Les moteurs métier avancés, l’authentification de production, le stockage privé des fichiers originaux, les connecteurs et Power BI restent au backlog. Les résultats plus anciens ci-dessous sont conservés comme historique et ne décrivent pas à eux seuls la version courante.

---

## Interface configurable v0.3 — résultats exécutés

Le lot v0.3 porte sur l’interface ERP et les préférences visuelles. Aucun fichier backend ni aucune migration n’a changé ; les résultats backend v0.2 ci-dessous restent des résultats antérieurs, non une nouvelle exécution pour ce lot.

| Vérification v0.3 | Résultat observé |
| --- | --- |
| Frontend : `npm test` | **31 tests réussis**, aucun échec : 16 tests existants, 8 sur les préférences et 7 sur le portefeuille |
| Frontend : `npm run build` | TypeScript strict et build Vite réussis |
| Préférences | Champs autorisés, filtrage des valeurs invalides, JSON corrompu, hydratation sans écriture, isolation des profils, reset ciblé et stockage bloqué vérifiés |
| Portefeuille | Filtres combinés, six tris, exercices, corbeille, erreurs prioritaires et accès aux seules publications pour les associés vérifiés |
| Revue de l’interface | Corrections du focus mobile, du contraste des actions sombres et de la visibilité des erreurs dans la couche modale native |

### Recette navigateur v0.3 effectuée

La prévisualisation gérée a été inspectée dans Chrome au format ordinateur, avec les données fictives :

- recherche « Casablanca » et passage liste → cartes sur le même résultat ; effacement du filtre et retour aux deux sociétés ;
- masquage du secteur, densité compacte, accent prune, menu réduit et synthèse masquée ; présence des mêmes réglages après actualisation ;
- changement du profil analyste vers direction avec des préférences distinctes ; retour ultérieur aux réglages analyste conservés ;
- création d’une société fictive d’exercice 2026 en panneau latéral, agrandissement en plein écran et conservation de tous les champs ;
- tentative de code société dupliqué : refus explicite visible dans la fenêtre plein écran, champs préservés ; correction du code, retour au panneau latéral, sélection explicite de l’analyste et création réussie ;
- filtre sur l’exercice 2026, puis modification de la ville en fenêtre centrée sombre et sauvegarde réussie ;
- lanceur d’applications : recherche du module puis ouverture de l’analyse financière et de son exercice 2025 ;
- changement français / anglais / arabe, conservation du chemin et de l’exercice, navigation et panneau de préférences en RTL ;
- réinitialisation des préférences avec panneau toujours ouvert, retour au bleu et à la densité confortable, thème sombre et langue arabe conservés ;
- fermeture du dialogue par Échap ; retour du focus au contrôle d’origine ;
- profil associé : une société autorisée, absence des commandes Nouveau/Gérer/Corbeille et du journal général, lien vers Reporting, mention « Accès restreint / Version publiée requise » pour la version non publiée ;
- retour au français clair et aux réglages initiaux avant livraison. Une actualisation a éliminé la société créée pendant la recette ; elle ne fait pas partie des fixtures distribuées.

Cette recette est celle du frontend de démonstration. Elle ne vérifie pas une nouvelle intégration avec le backend ou PostgreSQL. La synchronisation des préférences entre appareils n’existe pas. Les règles CSS responsive et les protections de focus mobile ont été revues dans le code ; la recette sur de vrais smartphones et tablettes reste à faire. Le parcours clavier effectué ne remplace pas un audit d’accessibilité complet.

---

## Résultats conservés de la v0.2

### Périmètre

Cette recette porte sur le socle v0.2 et ses fixtures fictives. Elle ne valide pas le SaaS de production, les treize moteurs métier complets, ni des données comptables réelles. Les observations du premier parcours v0.1 sont conservées séparément ci-dessous.

### Résultats exécutés v0.2

| Vérification | Résultat observé |
| --- | --- |
| Backend : `.venv/bin/pytest -q` depuis `backend/` | **108 tests réussis** ; deux avertissements de dépréciation de dépendances de test |
| Frontend : `npm test` | **16 tests réussis**, aucun échec |
| Frontend : `npm run build` | TypeScript strict et build Vite réussis |
| Backend : compilation Python | `compileall` sur les sources et migrations réussi |
| OpenAPI | Version 0.2.0 générée dans `backend/openapi.json`, 18 chemins |
| Alembic / SQLite | Migration 0001 peuplée → 0002 exécutée ; société, affectations, analyse en révision 7 et audit conservés |
| Alembic / PostgreSQL hors connexion | 384 lignes SQL produites ; aucune instruction exécutée sur PostgreSQL |
| Infrastructure | Syntaxe Python/Bash et YAML vérifiée ; générateur de secrets essayé dans un dossier temporaire, sans conserver de secrets dans le dépôt |
| Contrat frontend / backend | Revue indépendante des routes, payloads, révisions, rôles, périmètres, corbeilles et gel métier ; aucun blocage restant identifié |

### Ce que couvrent les tests

Les tests vérifient les montants de référence, la précision décimale, les fichiers malformés, les valeurs non finies, les limites d’import et les contrôles bloquants. Ils exercent également les rôles, le refus d’auto-validation, les périmètres d’organisation et de société au niveau API, les révisions périmées, la consultation limitée aux publications pour l’associé, CSRF, la révocation de session, l’immutabilité applicative, la neutralisation des cellules CSV à risque de formule, l’atomicité de l’audit et l’échec d’un commit avant réponse de succès.

Les nouveaux tests v0.2 couvrent les affectations explicites à la création d’une société, le refus des membres étrangers ou inactifs, les suppressions et restaurations conservant les données, le retour à l’état inactif, le refus d’écriture sur les sociétés inactives ou supprimées, le gel après soumission et la confidentialité des éléments internes. Ils couvrent aussi les montants JSON strictement textuels, les réimports avec révision attendue, l’édition atomique des lignes, le recalcul, l’empreinte canonique, les conflits concurrents et l’affichage exact du dernier centime.

La revue PostgreSQL de la migration 0002 n’a pas identifié de récursion dans les politiques RLS. La migration 0001 reste inchangée. Ces constats statiques ne prouvent pas leur comportement sur un serveur PostgreSQL.

## Recette navigateur v0.2 effectuée

La prévisualisation gérée a été ouverte dans Chrome au format ordinateur, avec les seules données fictives de la démonstration :

- création d’une société d’exercice 2026 par la direction, avec analyste et responsable explicitement cochés ; le créateur conserve son affectation, l’associé n’est pas coché ;
- modification du nom, maintien du code et de l’exercice en lecture seule, navigation générée avec l’exercice 2026 ;
- suppression avec motif obligatoire, présence dans la corbeille, restauration en société désactivée, puis réactivation explicite ;
- accès au nouveau dossier sous le profil analyste affecté ;
- création d’une tâche, passage d’« En cours » à « Terminé » avec révision incrémentée, suppression motivée et restauration dans la vue des éléments désactivés ;
- ajout puis retrait d’une dixième ligne dans la copie locale de balance ; modification d’un montant puis annulation, avec conservation des neuf lignes et de la révision initiale ;
- correction équilibrée de 1 000,01 MAD sur la banque et les produits, enregistrement avec motif, passage en révision 2 et source `balance_modifiee.csv` ;
- contrôle des résultats recalculés : CA 3 201 000,01 MAD, résultat 501 000,01 MAD, FRNG 651 000,01 MAD, BFR 300 000 MAD et trésorerie nette 351 000,01 MAD ;
- formulaire d’ajout d’élément en arabe, direction RTL et mode sombre, puis retour au français ;
- consultation des onze événements de la session fictive, dont les nouvelles opérations et leur motif lorsqu’il est requis.

Les scénarios de rôles, conflits et gel métier complémentaires sont couverts par les tests automatisés. Cette recette visuelle utilise le client de démonstration en mémoire ; elle ne constitue pas une intégration navigateur avec PostgreSQL. Les données ajoutées pendant la recette ne deviennent pas les fixtures livrées.

## Observations du premier parcours v0.1

La prévisualisation gérée a été ouverte dans Chrome au format ordinateur. Les observations ont confirmé :

- portefeuille de deux sociétés fictives, dont une sans source ;
- rechargement de la balance exemple et incrément de la révision ;
- quatre contrôles bloquants conformes et une information sur le périmètre/mapping ;
- CA de 3 200 000 MAD, résultat de 500 000 MAD, FRNG de 650 000 MAD, BFR de 300 000 MAD et trésorerie nette de 350 000 MAD ;
- passage effectif brouillon → soumis → revu → approuvé → publié avec les personas analyste, responsable puis direction ;
- accès de l’associé limité à une société, absence du lien d’audit général et accès au reporting publié ;
- événement de téléchargement CSV reçu après clic sur l’export publié ;
- sept événements de démonstration visibles dans l’audit, dont les décisions et l’export ;
- bascule français/anglais/arabe, direction RTL avec sidebar à droite en arabe, et mode sombre ;
- lisibilité de la vue française après ajustement des textes compacts à 14 px minimum.

Les tests automatisés vérifient le contenu CSV. L’observation navigateur ci-dessus atteste le déclenchement du téléchargement ; elle ne constitue pas une nouvelle analyse indépendante du fichier téléchargé.

## Vérifications encore nécessaires

**PostgreSQL :** le serveur éphémère a été bloqué par l’environnement à la création du socket (`Operation not permitted`). La migration sur serveur, la RLS, les grants, le trigger d’immuabilité, le recyclage des connexions et les décisions concurrentes sur PostgreSQL restent à exécuter avec le rôle `atlas_app`.

**Compose :** Docker n’étant pas disponible dans l’environnement de création, le lancement complet Nginx + API + PostgreSQL n’a pas été exécuté. La revue statique du contrat et les tests SQLite ne remplacent pas cette intégration.

**Écrans et accessibilité :** les règles responsive existent dans le CSS. Une recette sur smartphone et tablette, un parcours clavier complet et une vérification d’accessibilité approfondie restent à réaliser. La recette visuelle effectuée ici concerne le format ordinateur.

**Métier et production :** le mapping d’un export comptable réel, la revue des formules sur un dossier de référence, l’authentification de production, l’hébergement, les sauvegardes/restaurations et les intégrations externes restent au backlog. Le backend refuse explicitement le mode production tant que son authentification n’est pas implémentée.

Les étapes de continuation figurent dans `DEMARRAGE.md`, `BACKLOG.md` et `INFORMATIONS_A_FOURNIR.md`.
