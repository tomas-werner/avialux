#!/usr/bin/env bash
set -Eeuo pipefail

# This entrypoint runs only when PostgreSQL creates a new data volume.
# Values are generated locally; placeholder values fail before creating roles.
for variable in ATLAS_POSTGRES_PASSWORD ATLAS_MIGRATION_PASSWORD ATLAS_APP_PASSWORD; do
    value="${!variable:-}"
    if [[ ! "$value" =~ ^[a-f0-9]{64}$ ]]; then
        printf 'Invalid local credential: %s. Run python3 infra/init_local_env.py.\n' "$variable" >&2
        exit 1
    fi
done

psql --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
    --set=ON_ERROR_STOP=1 <<'SQL'
\getenv migration_password ATLAS_MIGRATION_PASSWORD
\getenv app_password ATLAS_APP_PASSWORD
CREATE ROLE atlas_migrator
    LOGIN PASSWORD :'migration_password'
    NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
CREATE ROLE atlas_app
    LOGIN PASSWORD :'app_password'
    NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;

ALTER DATABASE atlas_finance OWNER TO atlas_migrator;
REVOKE ALL ON DATABASE atlas_finance FROM PUBLIC;
GRANT CONNECT, TEMPORARY ON DATABASE atlas_finance TO atlas_migrator;
GRANT CONNECT ON DATABASE atlas_finance TO atlas_app;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;

-- Alembic creates the atlas schema and grants the application only its
-- required schema/table/sequence permissions. The application is not owner.
SQL
