# Gestion des sociétés, éléments et lignes — contrat v0.2

Ce lot ajoute des opérations de création, modification, activation/désactivation et suppression réversible au projet existant. Il conserve la distinction entre démonstration fictive en mémoire et API locale persistante. Aucun calcul des modules futurs n'est présenté comme réalisé.

## Règles communes

- Toutes les routes restent sous `/api/v1/organizations/{organization_id}` et exigent session, périmètre et CSRF pour les mutations.
- Toute modification d'un objet existant transmet `expected_revision` ; un conflit renvoie 409 sans écrasement.
- La suppression est une mise à la corbeille (`deleted_at`), avec restauration explicite. Aucun effacement physique ni suppression en cascade.
- La désactivation (`is_active=false`) conserve la visibilité et l'historique et interdit les nouvelles écritures métier sur la société. La direction peut la réactiver.
- Les opérations sont auditées dans la même transaction. Les événements non liés à une analyse ont `analysis_id=null`.
- L'organisation vient de la session. Les relations conservent leurs clés composites organisation/société/utilisateur.
- Les analyses approuvées/publiées restent figées. Les lignes ne sont éditables qu'en brouillon. Les éléments de dossier sont internes et éditables seulement avant soumission (analyse absente ou draft).

## 1. Sociétés

Réponse `Company` étendue : champs existants + `revision:number`, `is_active:boolean`, `deleted_at:string|null`, `updated_at:string`.

La **direction** crée, modifie, active/désactive, supprime et restaure les sociétés qui lui sont affectées. Les autres rôles consultent leur périmètre. Les identifiants, le code, l'exercice et la devise sont immuables après création. La modification du nom/secteur/ville est bloquée si une analyse a quitté le brouillon ; les changements de cycle de vie restent possibles et tracés.

### Routes

- `GET /members` → `[{user_id,name,role}]`, direction seulement, membres actifs de l'organisation. Ne retourne aucun secret.
- `GET /companies?include_deleted=false` → sociétés affectées, inclut les désactivées ; `include_deleted=true` réservé à la direction et inclut la corbeille.
- `POST /companies` body `{code,name,sector,city,fiscal_year,member_ids:string[]}` → Company, code unique dans l'organisation, année 2000–2100, MAD fixe. Le créateur est toujours affecté ; seuls les autres membres actifs explicitement choisis le sont aussi. Vérifier l'organisation des membres côté serveur.
- `PATCH /companies/{id}` body `{expected_revision,name?,sector?,city?,is_active?}` → Company.
- `DELETE /companies/{id}` body `{expected_revision,reason}` → Company avec deleted_at et revision+1. Motif obligatoire, 200 avec JSON.
- `POST /companies/{id}/restore` body `{expected_revision}` → Company avec deleted_at=null, is_active=false, revision+1. Une réactivation séparée est requise.

Les routes métier d'une société supprimée retournent 404. Ses données et son historique restent conservés. Toute mutation financière ou d'élément sur une société désactivée retourne 409. Le portefeuille possède des filtres actives/désactivées/corbeille, des formulaires et des confirmations de suppression explicites ; aucun effacement au premier clic.

L'écran de création choisit explicitement les membres affectés parmi GET /members ; les membres ne sont pas implicitement affectés par une règle globale. Dans la démo, les 4 personas correspondent aux UUID de backend/fixtures.py pour les nouveaux objets.

## 2. Éléments de dossier communs aux modules

Un élément représente une note, une tâche ou une hypothèse qualitative. Il ne modifie aucun calcul financier et ne constitue pas le moteur d'analyse du module.

Modules autorisés : `dossier`, `collecte`, `fiabilisation`, `modele_plan`, `strategie`, `retraitements`, `analyse_financiere`, `diagnostic`, `risques`, `juridique_fiscal`, `ingenierie`, `fpa`, `reporting`.

`DossierItem` : `{id,organization_id,company_id,module_id,title,description,kind,status,is_active,revision,deleted_at,created_by,updated_by,created_at,updated_at}`.

- title : 1–200 caractères après trim ; description : 0–4000.
- kind : `note` | `task` | `assumption`.
- status : `todo` | `in_progress` | `done`.
- is_active : bool ; revision >=1 ; deleted_at nullable.
- Analyste et direction : création, modification, activation/désactivation, suppression/restauration tant que l'analyse est absente ou en brouillon et la société active.
- Responsable : lecture seule. Associé : pas d'accès aux éléments internes, même après publication ; ne pas les joindre au reporting publié.

Base I : `/companies/{company_id}/modules/{module_id}/items`.

- `GET I?include_deleted=false` → DossierItem[] ; corbeille autorisée aux rôles pouvant éditer, sans accès associé.
- `POST I` body `{title,description,kind,status,is_active}` → DossierItem.
- `PATCH I/{item_id}` body `{expected_revision,title?,description?,kind?,status?,is_active?}` → DossierItem.
- `DELETE I/{item_id}` body `{expected_revision,reason}` → DossierItem en corbeille ; motif obligatoire.
- `POST I/{item_id}/restore` body `{expected_revision}` → DossierItem restauré, is_active=false.

Dans chaque module, un panneau « Éléments du dossier » affiche ces opérations, l'état, les filtres et la corbeille. Dans les modules futurs, l'étiquette « À développer » reste attachée au moteur métier ; les notes/tâches sont une capacité transversale disponible.

## 3. Éditeur de balance

- `PUT /companies/{id}/analysis/rows` body `{expected_revision,rows:[{account,label,category,debit,credit}],comment}` → Analysis.
- Analyste uniquement, société active, analyse existante en draft. Commentaire de modification requis.
- Validation équivalente à l'import CSV normalisé : 2000 lignes maximum, chaînes décimales explicites bornées et finies, colonnes et neuf catégories du modèle, comptes uniques, un solde débiteur ou créditeur par ligne.
- Sauvegarde atomique du lot, recalcul Decimal côté serveur, empreinte d'une représentation CSV normalisée générée, filename `balance_modifiee.csv`, nouvelle révision, traçabilité avant/après (empreintes/révisions, pas de secret).
- Un brouillon déséquilibré peut être enregistré avec contrôles bloquants ; la soumission reste interdite. Un lot structurellement invalide ne remplace jamais le précédent.
- Les réimports suivent aussi la concurrence optimiste : `POST imports/example` accepte un JSON optionnel `{expected_revision}` et `POST imports` un champ multipart `expected_revision`. La révision est obligatoire et doit correspondre lorsqu'une analyse existe ; l'absence de révision est acceptée pour le premier import seulement. L'interface transmet la révision affichée.
- L'interface permet modifier, ajouter une ligne, retirer une ligne et annuler les changements locaux avant de sauvegarder. Les catégories nécessaires absentes sont expliquées. Aucun chiffre n'est persisté avant « Enregistrer les modifications ».

## 4. Cohérence technique et recette

Migration additive `0002` : nouveaux champs Company, AuditEvent.analysis_id nullable, table dossier_item et politiques/grants PostgreSQL adaptés. Conserver 0001 inchangée pour l'historique. Une migration SQLite réellement exécutée doit préserver les données 0001.

La liste des membres exige une adaptation de la RLS existante : ne pas introduire de sous-requête récursive sur organization_membership. Si un contexte SQL de rôle est utilisé, le définir uniquement après résolution de la session et du membership actif côté serveur, avec portée transactionnelle, jamais depuis une valeur client. Vérifier l'absence de privilèges de migration dans le runtime.

Tester les permissions, scopes, révisions périmées, suppressions/restaurations, refus de mutations sur sociétés inactives/supprimées et analyses figées, recalcul financier, annulation côté interface et audit. PostgreSQL/Compose restent à vérifier sur un serveur autorisé ; ne pas assimiler SQLite et RLS réelle.
