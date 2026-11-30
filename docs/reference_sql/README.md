# Référence des treize modules SQL

Ces fichiers proviennent du pack `Atlas_Finance_Pack_SQL_13_Modules.zip` fourni dans le projet. Ils sont conservés sans modification comme référence pour les prochains lots.

Le premier parcours exécutable dispose de ses propres migrations dans `backend/migrations/`. Les scripts de ce dossier ne sont **pas** exécutés automatiquement par Docker Compose, Alembic ou l’API.

Avant leur intégration, il faudra adapter l’isolation par organisation, les identifiants de société, les permissions par module, les étapes de validation et les dépendances entre versions. Il faudra ensuite exécuter leurs migrations et leurs tests sur PostgreSQL.

Leur présence dans le dépôt ne signifie pas que les treize modules disposent déjà d’une interface et d’un backend opérationnels.
