# Validation du pack SQL d’intégration

## Résultat obtenu

**38 contrôles sur 38 réussis** le 28 novembre 2026. Les fichiers SQL ont été exécutés dans une base éphémère en mémoire, avec des rôles de migration et d’application distincts et des données de test fictives.

Moteur mesuré : **PostgreSQL 19.0 embarqué dans PGlite 0.6.1**. La cible du projet reste PostgreSQL 16. Cette exécution vérifie réellement DDL, contraintes, RLS, triggers, transitions et requêtes préparées ; elle ne constitue pas une recette PostgreSQL 16 native ni un test de l’API HTTP.

L’installation a créé **25 tables**, dont **23 tables métier avec RLS activée et forcée**, ainsi que les vues et fonctions de l’extension. Le schéma historique et la révision Alembic ont été conservés.

## Garanties vérifiées par cette suite

- Isolation des organisations, sociétés, périodes et modules ; absence de données métier sans contexte.
- Permissions explicites et plafond du rôle ; contexte de rôle cohérent avec l’adhésion vérifiée.
- Préférences utilisateur isolées, propriétés autorisées et refus des conflits de révision.
- Rejet des données financières non finies et des références de périmètre incohérentes.
- Distinction des révisions d’entrée et des révisions d’édition ; détection des calculs périmés.
- Contrôles bloquants, décisions motivées, trois acteurs distincts et gel des versions/enfants.
- Refus d’une transition sans révision attendue, y compris `NULL` : SQLSTATE `40001`.
- Un événement canonique par révision ; refus des événements futurs/dupliqués et des modifications de journaux.
- Associé limité au reporting publié ; permission d’export exigée pour l’artefact.
- Période fermée comme suspension réversible des travaux.
- Liaison historique acceptée uniquement pour une source figée de la même société.
- Les 13 requêtes préparées du fichier 05 ont été analysées sous le rôle runtime, sans exécution de leurs mutations métier.

Le [rapport JSON](tests/validation_result.json) conserve chaque résultat et les empreintes des fichiers 01–05. Le script de construction du pack refuse de produire l’archive si ces SQL diffèrent du rapport validé.

## Reproduire sans serveur PostgreSQL

Depuis ce dossier, installer la dépendance de validation dans un répertoire isolé, puis exécuter le harnais :

```bash
npm install --prefix /tmp/atlas-sql-validation --no-audit --no-fund --ignore-scripts @electric-sql/pglite@0.6.1
PGLITE_MODULE_URL=/tmp/atlas-sql-validation/node_modules/@electric-sql/pglite/dist/index.js \
  node tests/integration_pglite.mjs
```

Le harnais crée une base en mémoire, charge la baseline `tests/atlas_v0_3_baseline.sql`, applique 01–04 atomiquement puis vérifie les scénarios. Cette baseline est une fixture d’initialisation pour les tests isolés ; **elle ne doit pas être appliquée sur une base existante**. L’installateur réel est `sql/Atlas_Finance_Architecture.sql`, qui exige le socle existant.

## Limites et recette restante

- Une seule connexion : aucune concurrence réelle, contention de verrous ou course de révocation n’a été testée.
- PostgreSQL 19 embarqué n’est pas PostgreSQL 16 natif ; la compatibilité du serveur cible doit être confirmée.
- Les rôles sont exercés par `SET ROLE` : pas d’authentification réseau, TLS ou pool de connexions.
- Les migrations historiques sont générées puis exécutées en SQL ; le chemin en ligne Alembic/psycopg/SQLAlchemy reste à vérifier.
- Aucune nouvelle route HTTP, synchronisation de préférences, génération de rapport, connexion comptable ou simulation n’a été implémentée ou testée par ce pack.
- Aucun calcul comptable/fiscal complet n’est certifié ici. La complétude des modules et le calcul des empreintes de contenu restent des responsabilités applicatives.
- Aucune donnée de l’utilisateur ni aucune base de production n’a été modifiée.

Le frontend ne change pas fonctionnellement dans ce lot. Sa construction est réalisée pour mettre à disposition les fichiers de téléchargement ; aucune nouvelle recette visuelle n’est nécessaire à ces ajouts documentaires.

## Références techniques

- [PostgreSQL 16 : sécurité des lignes](https://www.postgresql.org/docs/16/ddl-rowsecurity.html).
- [PostgreSQL 16 : types numériques](https://www.postgresql.org/docs/16/datatype-numeric.html).
- [PostgreSQL 16 : contraintes](https://www.postgresql.org/docs/16/ddl-constraints.html).
- [PostgreSQL 16 : vues et security_invoker](https://www.postgresql.org/docs/16/sql-createview.html).
- [PGlite : exécution PostgreSQL embarquée](https://pglite.dev/docs/).
