> **Intégré dans la v0.4 :** la migration Alembic `0003_integrated_workspace` installe ce socle et les API/écrans sont désormais présents. Utiliser le [guide courant](../INTEGRATION_V0_4.md). Les instructions manuelles ci-dessous décrivent le pack initial sur une base en migration 0002 ; ne pas réexécuter ce pack sur une base déjà migrée en 0003. Les moteurs métier avancés restent à développer.

# Atlas Finance — pack d’architecture et d’intégration SQL

Ce pack fournit une **architecture cible détaillée et un socle PostgreSQL additif** pour relier les treize modules du projet. Il s’appuie sur le code v0.3 et sur les migrations existantes jusqu’à `0002_reversible_management`.

Il contient des fichiers SQL exécutables et des exemples d’intégration. Il n’applique aucune migration à la base du site et ne branche pas automatiquement de nouvelles API. Les moteurs complets de diagnostic, simulation, fiscalité, export ou Power BI restent des développements à réaliser.

## Contenu

| Fichier | Utilité |
| --- | --- |
| `ARCHITECTURE_INTEGRATION.md` | Structure frontend/backend, écrans, treize modules, API et étapes d’intégration |
| `SECURITE_ET_MIGRATION.md` | Autorisations, reprise de l’existant, traçabilité et recette du serveur cible |
| `sql/Atlas_Finance_Architecture.sql` | Installation complète en une transaction : copie assemblée des fichiers 01 à 04 |
| `sql/01_schema.sql` | 25 tables, clés étrangères, types, contraintes et index |
| `sql/02_security.sql` | RLS sur 23 tables métier, intersection des droits et grants limités |
| `sql/03_workflow.sql` | Versionnement, contrôles, gel des données, audit et transitions humaines |
| `sql/04_catalog_and_views.sql` | Catalogue des 13 modules, vues et contrôle d’installation |
| `sql/05_api_queries.sql` | Exemples de requêtes paramétrées ; aucun exemple métier exécuté automatiquement |
| `tests/integration_pglite.mjs` | Vérification reproductible en mémoire du socle existant et de l’extension |
| `VALIDATION.md` | Résultats effectivement obtenus et limites de vérification |

**Choisir soit le fichier complet, soit l’assemblage des fichiers 01–04. Ne pas exécuter les deux.** Les fichiers fragmentés ne comportent volontairement pas de `COMMIT` : leur installation doit être atomique.

## Modèle commun

L’identité d’un travail devient :

**Organisation → société → période → module → version.**

Une société peut avoir plusieurs exercices et plusieurs éditions d’un même module. Chaque résultat indique les documents, versions sources, contrôles et calculs qu’il utilise. Le reporting conserve une version précise ; il ne prend pas implicitement « la dernière valeur » d’un autre module lors du téléchargement.

Les tables historiques du schéma `atlas` restent en place. L’extension s’appelle `atlas_next`. Les identifiants restent des `varchar(36)`, compatibles avec les UUID stockés sous forme de chaînes dans le backend existant.

L’automatisation prévue reste fondée sur des règles, des imports, des calculs déterministes et des validations humaines, conformément au choix de ne pas intégrer d’intelligence artificielle.

### Les trois compteurs

| Champ | Signification |
| --- | --- |
| `version_no` | Nouvelle édition métier d’un module : V1, V2, etc. |
| `revision` | Révision de modification servant à détecter les écritures concurrentes |
| `content_revision` | Révision des données d’entrée auxquelles un calcul ou contrôle se rattache |

Un changement de statut augmente `revision`, sans modifier `content_revision`. Une nouvelle entrée augmente les deux. L’ajout d’un résultat de calcul augmente seulement `revision`. Le SQL rejette la soumission d’une métrique calculée active qui se rattache à des entrées devenues périmées.

Les lignes de prévision de `scenario_value` constituent dans cette première version des valeurs de plan saisies ou importées et versionnées. Un futur moteur FP&A devra compléter le modèle avec la provenance détaillée de ses sorties par exécution ; le présent DDL ne constitue pas ce moteur.

Les montants et observations utilisent `NUMERIC`, les devises sont explicites et une valeur absente reste distincte de zéro. Dans l’API, transmettre les décimaux sous forme de chaînes. Pour les unités `percent`, `0.15` représente 15 % ; le frontend applique l’affichage correspondant. Les arrondis de restitution et les limites d’import doivent être validés par le service métier avant l’écriture SQL.

## Installation en préproduction

### Prérequis

- Une copie sauvegardée et restaurable de la base du projet.
- PostgreSQL 16, cible du Compose actuel. Le script exige au minimum la version 16.
- Les migrations existantes `0001_first_path` et `0002_reversible_management` déjà installées ; la révision Alembic doit être exactement `0002_reversible_management` pour ce pack.
- Un rôle de migration propriétaire distinct de `atlas_app`.
- `atlas_app` non propriétaire, non superutilisateur, sans `BYPASSRLS` ni appartenance au rôle propriétaire.
- Le schéma `atlas_next` absent. Une seconde installation échoue volontairement pour éviter de masquer une divergence.

Configurer un service libpq de préproduction nommé `atlas_preproduction_migrator`, avec ses secrets hors du dépôt, puis exécuter depuis ce dossier :

```bash
psql --service=atlas_preproduction_migrator --no-psqlrc \
  --set=ON_ERROR_STOP=1 --file=sql/Atlas_Finance_Architecture.sql
```

Le fichier complet ouvre une transaction, crée le schéma, ajoute les droits et protections, vérifie les objets attendus puis valide la transaction. En cas d’échec, interrompre l’exécution et analyser l’erreur ; ne pas relancer des fragments au hasard. Ce pack ne crée pas de mots de passe, d’utilisateurs métier, de sociétés réelles ou de permissions implicites.

L’installation ne change pas `alembic_version`. Pour intégrer ensuite cette extension au cycle normal de livraison, préparer une migration Alembic additive et un traitement explicite des environnements où le pack manuel a déjà été installé.

## Activation des modules et autorisations

La direction active les modules dans `organization_module`, puis attribue les actions dans `module_permission` pour chaque utilisateur et société. Une affectation préalable dans `atlas.company_access` est obligatoire. Une permission ne dépasse jamais le rôle de l’utilisateur.

| Profil | Capacités maximales du pack |
| --- | --- |
| Analyste | Lire, préparer son brouillon, soumettre, exporter si autorisé |
| Responsable | Lire, revoir ou retourner un travail, exporter si autorisé |
| Direction | Administrer les activations et droits dans son périmètre ; préparer son propre brouillon ; approuver indépendamment et publier |
| Associé | Lire et exporter uniquement les restitutions publiées du module reporting autorisé |

Attribuer `read` en plus de chaque action de travail nécessaire. Un module désactivé, une permission absente ou une société non affectée produit un refus. Les comptes associés ne disposent pas de lecture des pièces comptables, contrôles internes, événements de revue ou notes internes.

Les nouvelles permissions doivent aussi être branchées sur les endpoints historiques pendant la migration. **Créer une ACL nouvelle ne restreint pas à elle seule les anciennes routes.**

## Contrat de transaction backend

Pour chaque mutation, le backend doit :

1. Authentifier la session et vérifier adhésion, rôle, CSRF et origine lorsque requis.
2. Ouvrir une transaction SQL. Définir les contextes organisation/utilisateur vérifiés ; vider puis résoudre le rôle depuis l’adhésion, comme dans le code actuel.
3. Acquérir le verrou société commun avec `atlas_next.lock_company()` **avant** de prendre des verrous de lignes.
4. Charger la version accessible avec `FOR UPDATE` et comparer la révision reçue par l’API à sa révision courante.
5. Valider les données, les pièces requises, la complétude du module et les règles métier ; exécuter les mutations paramétrées.
6. Relire la révision finale et les résultats. Les triggers enregistrent les événements de version et l’audit de mutation dans la même transaction.
7. Valider la transaction, puis retourner la révision finale réelle. En cas de conflit, annuler et répondre `409` avec un état permettant la résolution.

Les triggers par ligne peuvent augmenter la révision plusieurs fois dans un import. Ne pas supposer « une requête HTTP = une révision ». Pour les imports importants, un staging et une optimisation par lot seront à développer tout en préservant ces invariants.

Les GUC de contexte ne constituent pas une authentification SQL : seuls l’API et les workers de confiance utilisent le compte runtime. Ni navigateur, ni utilisateur final, ni connecteur Power BI ne doivent recevoir ses identifiants.

## Workflow

**Brouillon → soumis → revu → approuvé → publié.**

Le préparateur est le seul auteur des entrées de son brouillon dans ce premier contrat. Le responsable qui revoit est distinct du préparateur ; le directeur qui approuve est distinct des deux. Un retour motivé vers le brouillon est permis avant l’approbation. Après approbation, seule la publication des mêmes données est possible. Après publication, aucune modification de contenu n’est permise.

La fonction `atlas_next.transition_version()` contrôle la révision attendue et réalise les transitions. L’API calcule l’empreinte SHA-256 canonique lors de la soumission, sous le même verrou. **Le SQL vérifie son format et sa stabilité, mais ne calcule pas l’empreinte du dossier complet.**

Le statut de période `closed` suspend les modifications des travaux et peut être rouvert par la direction. Il ne certifie pas une clôture comptable définitive ni la complétude de tous les modules. Les artefacts d’une publication déjà figée peuvent encore être générés et consultés selon les droits.

La complétude, les formules et les règles propres à chaque module doivent être implémentées dans les services métier. Le socle vérifie les contrôles bloquants déjà présents ; il ne détermine pas à lui seul quels contrôles doivent obligatoirement exister pour une entreprise donnée.

## Ajouter, modifier, supprimer et paramétrer

- **Ajouter** : créer une nouvelle ligne dans un brouillon autorisé ; l’audit et la révision suivent automatiquement.
- **Modifier** : vérifier les révisions et incrémenter la révision de la ligne avec l’écriture ; les triggers protègent son périmètre.
- **Retirer un élément de travail** : passer `is_active=false`, uniquement dans le brouillon. Le rôle applicatif n’a aucun droit de suppression physique.
- **Corriger une publication** : créer une nouvelle version et conserver la précédente.
- **Paramétrer l’affichage** : utiliser `ui_preference`, isolée par organisation/utilisateur. Les colonnes, densité, couleur, vue liste/cartes et présentation tiroir/dialogue correspondent au modèle TypeScript actuel. Thème et langue sont des colonnes distinctes.

Les documents, exécutions de calcul terminées, artefacts et liaisons historiques sont immuables. Leur remplacement crée un nouvel objet. Les pièces restent dans un stockage privé ; SQL conserve les métadonnées, l’empreinte et une clé de stockage sous `organisation/societe/...`, jamais une URL publique ni un secret.

`legacy_analysis_binding` référence uniquement une analyse historique approuvée ou publiée dont le contenu est figé. Il ne copie pas ses lignes. La reprise d’un ancien brouillon doit copier ses données et pièces explicitement, sous verrou, puis les rapprocher dans le nouveau parcours ; aucun historique de validation n’est inventé.

## Reporting et Power BI

`published_reporting_metrics` est une vue de lecture sous les droits de l’appelant. Les requêtes doivent sélectionner une version publiée précise pour éviter de compter plusieurs éditions du même dossier.

Cette vue n’est pas une intégration Power BI prête à l’emploi. Prévoir séparément un compte de lecture dédié, les données autorisées à répliquer ou exposer, les règles d’isolation par client SaaS, l’identité des lecteurs et l’intégration des rapports dans le site. Le compte `atlas_app` et ses contextes applicatifs ne doivent pas être réutilisés comme raccourci de connexion BI.

Les fichiers PDF, XLSX, PPTX et CSV générés sont représentés par `report_artifact`. Les générateurs de fichiers restent à développer ; une ligne SQL ne produit pas un PDF ou une présentation. L’accès au fichier demande les permissions `read` et `export`, puis une autorisation de téléchargement côté API.

## Ordre de développement conseillé

1. Périodes, catalogue, permissions et préférences synchronisées.
2. Versions, workflow et reprise explicite du parcours actuel.
3. Pièces, imports, contrôles, retraitements et rapprochement des calculs.
4. Écrans et règles de chaque module métier.
5. Prévisions intégrées, simulations et workers reproductibles.
6. Publications, exports, BI, authentification de production et exploitation.

Commencer la recette métier sur une société de démonstration, deux exercices et les trois profils internes. Démontrer la coexistence des versions et l’absence d’accès croisé avant d’étendre le parcours aux autres sociétés.
