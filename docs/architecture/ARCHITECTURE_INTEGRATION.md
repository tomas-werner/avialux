# Architecture d’intégration Atlas Finance

## 1. Objet et état du projet

Ce document décrit l’intégration progressive des treize modules d’Atlas Finance, en conservant un frontend et un backend séparés. Il couvre les données, les API, les validations humaines, les fenêtres configurables et la préparation des traitements avancés. Le périmètre fonctionnel reste celui de sociétés marocaines, avec une interface français, anglais et arabe, une disposition RTL, deux thèmes et des usages ordinateur, tablette et smartphone. Aucune fonction d’intelligence artificielle n’est prévue.

Le socle actuel comprend React/TypeScript/Vite, une API FastAPI, SQLAlchemy et Alembic. La démonstration hébergée utilise des données fictives en mémoire ; le backend local possède sa propre persistance. Le parcours disponible traite une balance normalisée, quelques contrôles et indicateurs, une validation humaine, la publication et l’export CSV. La gestion réversible des sociétés et des éléments internes complète ce parcours. Les huit autres moteurs métier restent à développer.

L’interface v0.3 ajoute une organisation inspirée des applications de gestion : lanceur d’applications, contexte société/module, portefeuille liste ou cartes, colonnes personnalisables et formulaires en panneau latéral ou fenêtre centrée. Cette inspiration ne constitue aucune installation ni connexion à SAP ou Odoo.

**Le pack SQL associé est destiné à une installation manuelle locale sur une base de préproduction, dans le nouveau schéma additif `atlas_next`.** Il ne représente ni une migration exécutée sur les données de l’utilisateur, ni une migration Alembic automatique, ni des API déjà implémentées. Les tables seules ne rendent pas les modules opérationnels.

## 2. Répartition des responsabilités

Le frontend présente les dossiers, recueille les saisies et affiche les résultats autorisés. Il gère les langues, l’accessibilité, les états de chargement, les erreurs, les fenêtres et les préférences visuelles. Les validations immédiates améliorent la saisie ; le serveur les vérifie à nouveau.

Le backend demeure l’autorité pour les permissions, les calculs, les transitions, les versions et l’audit. Un **monolithe modulaire** conserve des transactions cohérentes tout en séparant les domaines métier. Chaque module expose ses routes et schémas, puis délègue ses opérations à des services.

Des workers distincts seront ajoutés pour les imports lourds, les exports et les simulations. Leurs travaux utiliseront des entrées figées, des quotas et des statuts consultables. La table de suivi ne fournit pas, à elle seule, une file de messages ou un moteur de calcul.

Le navigateur communique avec l’API ; il ne se connecte jamais directement à PostgreSQL. Les documents pourront être conservés dans un stockage dédié, avec métadonnées, empreintes et contrôles d’accès en base. Leurs téléchargements devront être autorisés au même titre que les analyses.

## 3. Organisation cible du code

La réorganisation peut accompagner les lots, sans déplacement préalable de tous les fichiers existants.

```text
frontend/src/app/router.tsx
frontend/src/app/providers.tsx
frontend/src/app/module-registry.ts
frontend/src/app/workspace-context.tsx
frontend/src/shared/api/client.ts
frontend/src/shared/api/contracts.ts
frontend/src/shared/auth/permissions.ts
frontend/src/shared/ui/
frontend/src/shared/i18n/
frontend/src/preferences/
frontend/src/features/portefeuille/
frontend/src/features/{module_id}/
backend/src/atlas/core/security.py
backend/src/atlas/core/permissions.py
backend/src/atlas/core/versioning.py
backend/src/atlas/core/workflow.py
backend/src/atlas/core/audit.py
backend/src/atlas/modules/companies/
backend/src/atlas/modules/periods/
backend/src/atlas/modules/preferences/
backend/src/atlas/modules/{module_id}/
backend/src/atlas/workers/
backend/tests/
```

`{module_id}` désigne l’un des treize identifiants du tableau suivant. Chaque feature frontend contient pages, formulaires et appels API. Chaque module backend peut contenir `routes.py`, `schemas.py`, `models.py`, `service.py` et, lorsqu’il existe, `calculations.py`.

Les composants de fenêtre, de provenance, de tableau et de workflow sont partagés. Les règles propres aux financements, aux risques ou à la fiscalité restent dans leur domaine. Les contrats TypeScript devront être rapprochés de l’OpenAPI maintenu avec le backend.

## 4. Contexte commun et versionnement

Le contexte cible associe **organisation, société, période, module et version**. L’organisation est la frontière du client SaaS ; la société conserve son identité indépendamment des exercices. Une période porte ses dates et son état. Une version représente une édition déterminée du travail d’un module.

Aujourd’hui, `company.fiscal_year` porte l’exercice et une contrainte limite `analysis` à une analyse par société. Les paramètres de navigation ne constituent donc pas encore un historique multi-exercices. L’intégration devra introduire des périodes réelles, puis adapter progressivement les écrans et les routes.

Trois compteurs restent distincts :

- `version_no` identifie une nouvelle édition du module.
- `revision` protège les mutations concurrentes et les transitions de cette édition.
- `content_revision` identifie l’état des entrées métier auquel se rapportent les contrôles et calculs. Enregistrer un contrôle ou un résultat ne doit pas, à lui seul, invalider ces mêmes entrées.

Les API devront transmettre `expected_revision` aux modifications. Un conflit conserve les saisies et permet leur résolution sans écrasement automatique. Les calculs conservent aussi la révision de contenu et l’empreinte de leurs entrées.

Les relations enregistrent le périmètre organisation/société/période. Les dépendances relient des versions précises : données comptables, contrôles, retraitements, hypothèses et résultats. Une nouvelle source ne modifie pas rétroactivement une publication.

Les identifiants existants restent en `varchar(36)` pour cette cible SQL. Les montants utilisent des types décimaux adaptés et circulent dans l’API sous forme de chaînes décimales. Les unités, conventions de signe et dates sont explicites ; une valeur manquante reste différente de zéro.

## 5. Couverture des treize modules

Les notes, tâches et hypothèses qualitatives existantes sont des éléments transversaux internes. Elles ne constituent pas les moteurs métier décrits ci-dessous.

| Identifiant | Couverture actuelle | Données et fonctions à intégrer |
| --- | --- | --- |
| `dossier` | Identité simplifiée et gestion des sociétés | Identité enrichie, gouvernance, associés, périodes, checklist et avancement |
| `collecte` | CSV normalisé et provenance | Documents, demandes, lots d’import, mapping versionné, anomalies et contrôles d’entrée |
| `fiabilisation` | Contrôles simplifiés | Revue comptable, preuves, constats, corrections, responsabilités et décisions |
| `modele_plan` | Fiche de périmètre | Canvas, dépendances commerciales, hypothèses, drivers de revenus et jalons |
| `strategie` | Fiche de périmètre | Facteurs SWOT/PESTEL, marché, concurrence, ressources, options et objectifs |
| `retraitements` | Fiche de périmètre | Reclassements justifiés, traitement des CCA et rapprochements avant/après |
| `analyse_financiere` | Indicateurs simplifiés | Postes et ratios documentés, séries historiques, flux, benchmarks et calculs complets |
| `diagnostic` | Fiche de périmètre | Constats argumentés, cotations, capacités, recommandations et priorités |
| `risques` | Fiche de périmètre | Registre, expositions, incidents, contrôles, KRI, appétence et stress |
| `juridique_fiscal` | Fiche de périmètre | Obligations, règles datées, contrats, échéances, rapprochements et validations spécialisées |
| `ingenierie` | Fiche de périmètre | Sources/emplois, offres, échéanciers, projets, valorisations et simulations de financement |
| `fpa` | Fiche de périmètre | Budget, prévisions intégrées, écarts, scénarios, stress et Monte Carlo |
| `reporting` | Publication et CSV de balance | Snapshots, rapports PDF/XLSX/PPTX, publications, artefacts et intégration BI |

Le catalogue distingue l’activation d’un module pour une organisation, les permissions de l’utilisateur et l’état réel d’implémentation. Activer une ligne SQL ne doit pas afficher un moteur inexistant comme disponible.

Pour conserver la cohérence, le business plan fournit les hypothèses commerciales, l’ingénierie les instruments de financement et FP&A les états prévisionnels intégrés. Le risque définit les chocs et interprète leurs résultats. Le reporting publie les versions retenues. Ces modules ne doivent pas maintenir plusieurs copies contradictoires du même calcul.

## 6. Socle SQL du schéma atlas_next

Le premier pack définit **25 tables pour organiser les 13 modules**. Il complète `atlas` et réutilise son identité organisation/utilisateur/société. Les entités avancées et les moteurs restent à compléter : une couverture de catalogue ne constitue pas une réalisation métier exhaustive.

| Ensemble | Tables prévues | Fonction |
| --- | --- | --- |
| Installation | `schema_meta` | Version et métadonnées du pack |
| Périmètre et accès | `fiscal_period`, `module_catalog`, `organization_module`, `module_permission` | Périodes, catalogue, activation et autorisations |
| Versions et reprise | `module_version`, `version_dependency`, `legacy_analysis_binding` | Éditions, dépendances et correspondance avec l’analyse existante |
| Sources | `source_document`, `version_source`, `import_batch`, `balance_line` | Métadonnées, preuves, lots d’import et lignes comptables |
| Analyse | `quality_check`, `module_section`, `metric_value` | Contrôles, contenus structurés et indicateurs typés |
| Prévisions | `planning_scenario`, `scenario_value`, `calculation_run` | Hypothèses, valeurs de scénario et exécutions |
| Domaines spécialisés | `risk_item`, `legal_obligation`, `funding_option` | Risques, obligations et solutions de financement |
| Décisions et restitution | `version_event`, `report_artifact`, `integration_audit_event` | Historique des versions, livrables et traçabilité |
| Affichage | `ui_preference` | Préférences visuelles par organisation et utilisateur |

`version_event` est la table canonique d’historique ; `workflow_event` est une vue de lecture des transitions. Les pièces utilisent `source_document`, sans table supplémentaire nommée `document`. `import_batch` conserve parseur, mapping, empreinte et clé d’idempotence.

`module_section` accueille les questionnaires et conclusions qualitatives. `metric_value` conserve les valeurs numériques finies, unités, devise applicable, méthode et état disponible/manquant/non applicable. Une valeur absente possède une justification ; un résultat calculé référence son `calculation_run`. Les scénarios utilisent également des colonnes numériques typées. Ces données ne doivent pas être enfouies dans du texte ou un JSON qualitatif.

L’audit et l’écriture métier doivent partager la transaction. L’isolation, les clés composites, les contraintes, les droits SQL et les politiques RLS devront être vérifiés sur PostgreSQL avec un rôle applicatif sans privilèges de migration. La seule présence du schéma ne démontre pas ces propriétés.

## 7. Contrats API et navigation proposés

La base reste `/api/v1/organizations/{organization_id}`. Pour les travaux périodiques, le contexte devient :

```text
/companies/{company_id}/periods/{period_id}
/companies/{company_id}/periods/{period_id}/modules/{module_id}
/companies/{company_id}/periods/{period_id}/modules/{module_id}/versions/{version_id}
```

Les ressources proposées exposent les opérations suivantes :

| Opération | Contrat cible |
| --- | --- |
| Périodes | `GET/POST .../companies/{company_id}/periods` |
| Modules et droits effectifs | `GET .../periods/{period_id}/modules` |
| Historique et nouveau brouillon | `GET/POST .../modules/{module_id}/versions` |
| Lecture d’une édition | `GET .../versions/{version_id}` |
| Entités métier | `POST/PATCH/DELETE .../versions/{version_id}/{resource}` |
| Décision humaine | `POST .../versions/{version_id}/transitions` |
| Calcul lourd | `POST .../versions/{version_id}/runs`, puis consultation du job |
| Livrable | Lecture et téléchargement autorisés d’un artefact |

Ces routes restent à implémenter. Les routes existantes peuvent être conservées temporairement via un adaptateur. Les mutations restent protégées par session, CSRF, permissions et révision attendue ; les créations répétables d’imports ou de jobs nécessitent une stratégie d’idempotence.

La navigation frontend conserve la forme suivante :

```text
/{locale}/o/{organization_id}/societes/{company_id}/{module_id}
  ?period_id={period_id}&version_id={version_id}
```

Une période ou une version inconnue produit un état explicite, sans bascule silencieuse vers les dernières données. Les caches doivent inclure le contexte autorisé et être invalidés lors d’un changement d’organisation ou d’utilisateur. Les permissions serveur déterminent l’accès ; masquer un bouton ne protège pas une ressource.

## 8. Validation humaine et publication

Le circuit conserve les étapes `draft`, `submitted`, `reviewed`, `approved`, `published`. Dans ce pack, **le préparateur désigné est le seul auteur autorisé des entrées du brouillon**, sous réserve des droits requis. Le rôle de direction ne lui donne pas automatiquement le droit de réécrire ces entrées. Le responsable effectue la revue ; un directeur distinct du préparateur et du relecteur approuve, puis la direction publie. Les contrôles bloquants empêchent la progression.

Une demande de correction revient au brouillon avec historique et nouvelle révision. Une version approuvée ou publiée reste figée ; une correction ultérieure crée une nouvelle édition. Le SQL détecte les contrôles et métriques calculées devenus périmés après modification des entrées du brouillon. Le backend devra aussi signaler la disponibilité d’une nouvelle version source, sans remplacer automatiquement les dépendances déjà retenues.

Une publication conserve un manifeste des versions utilisées. Le site et les fichiers exportés lisent le même ensemble figé. L’associé reçoit les publications autorisées, sans les notes internes et commentaires de revue. Les exécutions automatiques peuvent préparer un résultat ; elles ne remplacent pas l’approbation humaine.

## 9. Fenêtres et préférences configurables

Les composants actuels peuvent être conservés : dialogue natif, panneau latéral, fenêtre centrée, agrandissement temporaire, maintien de la saisie, gestion du focus et fermeture bloquée pendant une sauvegarde. Sur mobile, les fenêtres occupent la largeur disponible ; en arabe, leurs positions suivent le RTL.

L’objet de préférences conserve exactement les champs de l’interface actuelle :

```typescript
density: 'comfortable' | 'compact'
accent: 'blue' | 'plum' | 'teal'
formPresentation: 'dialog' | 'drawer'
sidebarCollapsed: boolean
portfolioView: 'list' | 'cards'
portfolioColumns: ('sector' | 'city' | 'year' | 'status' | 'source')[]
showKpis: boolean
```

Ces choix restent locaux au profil et à l’organisation. Leur synchronisation nécessitera `ui_preference` et les API proposées suivantes :

```text
GET /api/v1/organizations/{organization_id}/me/ui-preferences
PUT /api/v1/organizations/{organization_id}/me/ui-preferences
```

Le serveur déduit l’utilisateur de la session et valide une liste explicite de propriétés. Le contrat transporte une version de schéma et une révision. À la connexion, les préférences serveur prévalent lorsqu’elles existent. Sinon, les réglages locaux du scope exact servent de repli ; la première action explicite de personnalisation peut les synchroniser, sans écriture pendant l’hydratation.

Un échec réseau laisse les choix utilisables localement avec un état de synchronisation visible. Un conflit ne doit pas réécrire silencieusement les réglages d’un autre appareil. La réinitialisation synchronisée enregistrera les valeurs par défaut. Les colonnes SQL `theme` et `locale` sont distinctes de cet objet ; le choix SQL `system` n’active pas un nouveau thème dans l’interface actuelle.

L’agrandissement, le focus, les recherches et les saisies non enregistrées restent transitoires. Les préférences n’enregistrent ni chiffres, ni règles d’accès, ni formules financières. Les champs personnalisés et workflows configurables constituent des développements métier distincts. Le déplacement libre de fenêtres et plusieurs dossiers éditables simultanément ne font pas partie de l’interface actuelle.

## 10. Séquence d’intégration et de déploiement

1. **Préparer la préproduction.** Utiliser une base isolée, vérifier la restauration, inventorier les analyses et contrôler PostgreSQL 16 minimum, la révision `0002_reversible_management` et les rôles SQL. Conserver les migrations historiques `0001` et `0002`.
2. **Installer manuellement atlas_next.** Relire puis exécuter le pack dans l’ordre documenté avec le rôle de migration. Vérifier tables, contraintes et droits. Cette installation n’active aucune nouvelle API et ne constitue pas un déploiement SaaS.
3. **Reprendre les données existantes.** Créer les périodes et correspondances nécessaires via `legacy_analysis_binding`, réservé aux analyses historiques approuvées ou publiées dont le contenu est figé. Ce lien ne copie pas les lignes. La reprise d’un ancien brouillon demande une copie et un rapprochement explicites de ses données et pièces sous verrou. Préserver identifiants historiques, statuts, sources et audit, sans inventer treize approbations indépendantes à partir d’une seule analyse.
4. **Développer le socle applicatif.** Ajouter modèles ORM, services, contrats, périodes, versions, autorisations et préférences synchronisées. Maintenir les routes historiques pendant la transition ; rapprocher les résultats avant bascule.
5. **Intégrer la chaîne financière.** Livrer collecte, fiabilisation, retraitements, analyse et diagnostic, avec des dossiers de référence, des rapprochements et des sources consultables.
6. **Compléter les domaines.** Intégrer business model, stratégie, risques, juridique/fiscal et ingénierie. Ajouter ensuite FP&A, workers, stress et Monte Carlo avec hypothèses, limites et reproductibilité documentées.
7. **Ajouter les restitutions.** Générer les artefacts depuis les versions publiées, puis intégrer Power BI avec son identité, sa capacité et son périmètre d’accès réellement configurés.
8. **Autoriser l’ouverture réelle.** Valider authentification de production, isolation interorganisations, accès documents/exports, sauvegardes, supervision et procédures d’exploitation. Déployer progressivement, avec critères de retour arrière approuvés.

Les anciens fichiers de `docs/reference_sql` restent des références métier. Ils utilisent notamment d’autres clés et statuts ; ils ne doivent pas être concaténés et exécutés sur la base actuelle. Le schéma additif permet une transition contrôlée, mais un retour applicatif ne justifie pas l’effacement de données nouvellement saisies.

## 11. Limites et références

Cette architecture organise la réalisation ; elle ne certifie ni l’exhaustivité financière, ni la conformité juridique/fiscale. Les règles applicables devront porter leurs sources, dates et validations spécialisées. Les connecteurs comptables, les exports avancés, Power BI, les simulations et l’authentification de production restent des travaux à développer et à vérifier.

Références du dépôt : [contrat initial](../CONTRACT.md), [gestion réversible](../CRUD_CONTRACT.md), [interface ERP](../DESIGN_ERP.md), [backlog](../BACKLOG.md), [références SQL](../reference_sql/README.md), [modèle backend actuel](../../backend/src/atlas/models.py) et [contrats frontend](../../frontend/src/types.ts).
