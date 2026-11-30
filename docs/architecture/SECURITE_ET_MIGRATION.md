# Sécurité et migration du socle d’intégration

## 1. Portée et compatibilité

Le pack SQL propose le schéma **additif `atlas_next`**, à installer en préproduction après les migrations `0001_first_path` et `0002_reversible_management`. Il ne modifie pas les tables, politiques, déclencheurs ou routes du parcours `atlas`. Installer les tables ne développe ni les moteurs des treize modules, ni leurs API, ni l’authentification de production.

Les références à l’existant conservent des identifiants **`varchar(36)`** : les UUID applicatifs actuels ne sont pas stockés en type PostgreSQL `uuid`. Les relations métier utilisent des clés étrangères composites portant l’organisation, la société et, dans le nouveau schéma, la période et la version. Une FK vers un identifiant isolé ne suffit pas à vérifier cette concordance.

L’analyse historique demeure unique par organisation/société ; `company.fiscal_year` reste immuable. Les nouvelles périodes sont des lignes de `atlas_next.fiscal_period`. Elles ne doivent pas être simulées en modifiant l’exercice historique ou en remplaçant silencieusement l’analyse courante.

## 2. Autorité du serveur et droits effectifs

Le navigateur appelle l’API. Il ne reçoit aucun identifiant SQL et ne détermine ni son organisation effective, ni son rôle, ni les résultats de calcul autorisés. Le backend vérifie la session, l’adhésion active, les affectations, les permissions, la révision attendue et les règles métier.

Le service fixe les contextes `atlas.organization_id` et `atlas.user_id` depuis la session serveur avec `set_config(..., true)`. Il vide d’abord `atlas.role`, vérifie l’adhésion, puis renseigne ce rôle. Ces valeurs restent **locales à la transaction**. Chaque worker doit reproduire une résolution autorisée ; une connexion réutilisée ne doit jamais conserver le contexte du travail précédent.

Les fonctions du pack restent **`SECURITY INVOKER`**. Elles utilisent les droits du rôle appelant, des objets qualifiés et un chemin de recherche maîtrisé. Un indicateur GUC « interne » ou `pg_trigger_depth()` ne constitue pas une preuve d’origine autorisée. Les GUC ne protègent pas contre un backend compromis capable d’exécuter du SQL arbitraire.

L’autorisation nouvelle est l’intersection : adhésion active, affectation société, module activé, capacité maximale du rôle, permission du module et état compatible du dossier. Les tables d’habilitation doivent avoir des politiques simples, sans boucle de lecture avec les tables qu’elles protègent.

**Les nouvelles ACL ne sont pas rétroactives.** Elles ne restreignent pas automatiquement les routes v0.3 ni `atlas.dossier_item`. Leur branchement et les tests de chaque endpoint constituent un lot backend explicite. La direction conserve une affectation société requise ; les associés accèdent aux restitutions publiées autorisées, sans notes internes.

## 3. Révisions, décisions et journal canonique

Trois notions sont distinctes : `version_no` identifie une édition métier ; `revision` détecte les écritures concurrentes ; `content_revision` change lorsque les données d’entrée changent. Les calculs et décisions sont liés à des entrées précises, leur empreinte et leur révision de contenu. Une transition de workflow ne rend pas un calcul périmé si ses entrées restent identiques.

Toute modification d’entrée exige un brouillon, verrouille le parent et invalide les résultats devenus périmés. Le contenu approuvé ou publié reste figé, y compris ses enfants. Une correction après approbation crée une autre édition. Avec des déclencheurs par ligne, un lot peut avancer de plusieurs révisions techniques ; l’API retourne la valeur finale et ne promet pas systématiquement « +1 par requête ».

Le contrat du journal **`version_event`** exige un événement automatique pour chaque création et chaque révision. L’unicité version/révision, le contrôle du parent courant et l’absence de droits de modification empêchent d’ajouter un événement supplémentaire pour une révision déjà journalisée. Un conflit doit annuler la transaction : aucun `ON CONFLICT DO NOTHING` ne doit masquer l’échec de cet enregistrement. La vue `workflow_event` extrait les changements d’état de ce journal.

L’audit général `integration_audit_event` couvre les autres opérations. Il reste append-only pour l’application et partage la transaction métier. Il ne constitue pas une preuve inviolable contre le propriétaire de base ou un backend compromis : un INSERT général accordé au service suppose ce service de confiance.

## 4. Installation contrôlée en préproduction

1. Sauvegarder la base et vérifier sa restauration. Inventorier sociétés, analyses, affectations et états ; confirmer la présence du socle jusqu’à `0002`.
2. Relire les scripts et leurs prérequis. Utiliser PostgreSQL 16 et le rôle de migration propriétaire, distinct du compte API. Ne pas exécuter les SQL historiques de `docs/reference_sql`.
3. Installer le pack dans son ordre documenté : schéma, sécurité, workflow, puis uniquement les compléments explicitement prévus. Arrêter sur la première erreur ; vérifier les objets et grants effectivement créés.
4. Ne pas modifier `alembic_version` pour faire passer ce pack manuel pour une migration Alembic. Son intégration future à Alembic nécessitera une révision additive relue et une stratégie pour les environnements déjà installés.
5. Vérifier RLS, privilèges et déclencheurs avec le compte runtime. Le contrôle de démarrage actuel vérifie une liste fixe de tables `atlas` ; il ne couvre pas automatiquement `atlas_next`.
6. Ouvrir les nouvelles routes seulement après leurs contrôles métier, leur audit transactionnel et leur recette. Un retour applicatif ne justifie pas la suppression des nouvelles données.

`atlas_app` reste non propriétaire, non superutilisateur, sans `BYPASSRLS` ni appartenance à un rôle propriétaire. Lui accorder seulement les opérations nécessaires, jamais `ALL TABLES` ou `TRUNCATE`. Ne pas réutiliser ce compte pour Power BI. Les secrets de migration restent hors du service API.

## 5. Reprise ponctuelle et historique

La reprise crée les périodes et correspondances nécessaires dans `legacy_analysis_binding`. Ce lien est limité aux analyses historiques **approuvées ou publiées**, dont le contenu est déjà figé par le socle existant. Il conserve l’identifiant, la révision, le statut et l’empreinte de source observés à la reprise ; il ne copie aucune ligne automatiquement. La société du lien est vérifiée explicitement : la FK historique vers l’analyse porte l’organisation et l’identifiant, pas une clé triple incluant la société. Un ancien brouillon exige une copie et un rapprochement explicites de ses lignes et pièces sous verrou ; une simple référence à une analyse encore modifiable ne constituerait pas un snapshot.

Une analyse publiée ne représente pas treize validations indépendantes. Ne pas fabriquer d’événements de revue, d’approbateurs ou de décisions pour les nouveaux modules. Les données héritées sont identifiées comme historiques ; les nouvelles éditions suivent leur propre circuit. La reprise est explicite, rapprochée et journalisée, sans synchronisation implicite des écritures entre les deux schémas.

## 6. Critères de recette PostgreSQL

| Contrôle | Résultat attendu |
| --- | --- |
| Contexte absent, utilisateur inactif, tenant différent | Aucune donnée métier accessible ; écriture refusée |
| Société non affectée, module désactivé, action absente | Refus, y compris par appel direct aux nouvelles API |
| FK société/période/version incohérente | Transaction rejetée, aucune liaison entre périmètres |
| Réutilisation d’une connexion | Aucun contexte du précédent utilisateur |
| Deux écritures avec la même révision | Une seule décision valide ; conflit explicite pour l’autre |
| Édition concurrente avec désactivation ou soumission | Sérialisation par le verrou société commun, puis verrou version |
| Version approuvée/publiée et données enfants | Modification interdite ; publication seule autorisée après approbation |
| Événement forgé ou audit modifié | Garde/unicité du journal actifs ; UPDATE/DELETE d’audit refusés |
| Échec d’audit ou de calcul d’un lot | Aucun succès partiel ni remplacement silencieux des données |
| Session, CSRF, export et associé | Autorisation vérifiée jusqu’au téléchargement et au périmètre publié |

La validation en mémoire a réussi 38 contrôles sur PostgreSQL 19 embarqué dans PGlite 0.6.1 ; le détail figure dans [VALIDATION.md](VALIDATION.md). Elle reste complémentaire et ne remplace pas la recette PostgreSQL 16 native, les rôles déployés, les connexions concurrentes, le pool, Compose et la restauration sur le serveur cible.

## Références

- [Modèles actuels](../../backend/src/atlas/models.py), [contexte transactionnel](../../backend/src/atlas/db.py), [autorisation serveur](../../backend/src/atlas/security.py).
- [Migration 0001](../../backend/migrations/versions/0001_first_path.py) et [migration 0002](../../backend/migrations/versions/0002_reversible_management.py).
- PostgreSQL 16 : [RLS](https://www.postgresql.org/docs/16/ddl-rowsecurity.html), [fonctions et privilèges](https://www.postgresql.org/docs/16/sql-createfunction.html), [vues security_invoker](https://www.postgresql.org/docs/16/sql-createview.html).
