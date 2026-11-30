-- Atlas Finance — installation additive atlas_next, cible PostgreSQL 16.
-- Prérequis : migrations existantes jusqu'à 0002_reversible_management.
-- Proposition de préproduction ; aucun moteur métier ni endpoint n'est créé.
-- Fichier assemblé par docs/architecture/build_pack.py.
-- Installer UNE FOIS avec psql --set=ON_ERROR_STOP=1.
-- Ne pas exécuter également les fragments 01–04.

BEGIN;

-- Début 01_schema.sql
-- Atlas Finance — schéma additif de préproduction, PostgreSQL 16 minimum.
-- Ce fichier ne contient aucun contrôle de transaction : le script maître
-- doit envelopper l'installation complète dans une seule transaction.
-- Les blocs BEGIN/END ci-dessous appartiennent uniquement au bloc DO.
-- Aucun objet du schéma atlas n'est modifié. Aucun accès métier n'est activé.
-- Les politiques, droits applicatifs et triggers sont installés séparément.
-- Installation unique : CREATE SCHEMA doit échouer si atlas_next existe déjà.
--
-- Références SQL PostgreSQL 16 :
-- https://www.postgresql.org/docs/16/ddl-constraints.html
-- https://www.postgresql.org/docs/16/datatype-numeric.html

DO $atlas_next_prerequisites$
DECLARE
  app_role record;
  required_relation text;
  installer_oid oid;
BEGIN
  IF current_setting('server_version_num')::integer < 160000 THEN
    RAISE EXCEPTION 'atlas_next requires PostgreSQL 16 or newer';
  END IF;

  FOREACH required_relation IN ARRAY ARRAY[
    'atlas.organization', 'atlas.app_user', 'atlas.organization_membership',
    'atlas.company', 'atlas.company_access', 'atlas.analysis',
    'atlas.audit_event', 'atlas.dossier_item', 'public.alembic_version'
  ]
  LOOP
    IF to_regclass(required_relation) IS NULL THEN
      RAISE EXCEPTION 'Missing prerequisite relation: %', required_relation;
    END IF;
  END LOOP;

  IF (SELECT count(*) FROM public.alembic_version) <> 1
     OR NOT EXISTS (
       SELECT 1 FROM public.alembic_version
       WHERE version_num = '0002_reversible_management'
     ) THEN
    RAISE EXCEPTION 'Expected Alembic revision 0002_reversible_management only';
  END IF;

  SELECT oid, rolsuper, rolbypassrls INTO app_role
  FROM pg_catalog.pg_roles WHERE rolname = 'atlas_app';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Required runtime role atlas_app does not exist';
  END IF;
  IF app_role.rolsuper OR app_role.rolbypassrls THEN
    RAISE EXCEPTION 'atlas_app must be neither superuser nor BYPASSRLS';
  END IF;

  SELECT oid INTO installer_oid
  FROM pg_catalog.pg_roles WHERE rolname = current_user;
  IF pg_has_role(app_role.oid, installer_oid, 'MEMBER') THEN
    RAISE EXCEPTION 'atlas_app must not own or be able to assume the installer role';
  END IF;
  IF EXISTS (
    SELECT 1 FROM pg_catalog.pg_namespace n
    WHERE n.nspname = 'atlas'
      AND pg_has_role(app_role.oid, n.nspowner, 'MEMBER')
  ) OR EXISTS (
    SELECT 1 FROM pg_catalog.pg_class c
    JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'atlas'
      AND pg_has_role(app_role.oid, c.relowner, 'MEMBER')
  ) THEN
    RAISE EXCEPTION 'atlas_app must not own or inherit ownership of atlas objects';
  END IF;
END
$atlas_next_prerequisites$;

CREATE SCHEMA atlas_next;
REVOKE ALL ON SCHEMA atlas_next FROM PUBLIC;

-- 1. Métadonnées, catalogue et habilitations (aucun seed dans ce fichier).

CREATE TABLE atlas_next.schema_meta (
  key text PRIMARY KEY,
  value text NOT NULL DEFAULT ''
);

CREATE TABLE atlas_next.module_catalog (
  module_id varchar(30) PRIMARY KEY,
  position integer NOT NULL UNIQUE CHECK (position > 0),
  label_fr text NOT NULL DEFAULT '',
  label_en text NOT NULL DEFAULT '',
  label_ar text NOT NULL DEFAULT '',
  maturity text NOT NULL DEFAULT 'planned' CHECK (maturity IN ('initial', 'planned'))
);

CREATE TABLE atlas_next.organization_module (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  enabled boolean NOT NULL DEFAULT false,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT organization_module_organization_fk FOREIGN KEY (organization_id)
    REFERENCES atlas.organization (id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT organization_module_catalog_fk FOREIGN KEY (module_id)
    REFERENCES atlas_next.module_catalog (module_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT organization_module_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT organization_module_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT organization_module_scope_key UNIQUE (organization_id, module_id)
);

CREATE TABLE atlas_next.module_permission (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  user_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  action text NOT NULL CHECK (action IN ('read', 'write', 'submit', 'review', 'approve', 'publish', 'export')),
  active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT module_permission_assignment_fk FOREIGN KEY (organization_id, company_id, user_id)
    REFERENCES atlas.company_access (organization_id, company_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_permission_module_fk FOREIGN KEY (organization_id, module_id)
    REFERENCES atlas_next.organization_module (organization_id, module_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_permission_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_permission_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_permission_scope_key UNIQUE (organization_id, company_id, user_id, module_id, action)
);

-- 2. Périodes et versions. revision protège la concurrence ; content_revision décrit les entrées métier.

CREATE TABLE atlas_next.fiscal_period (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  label varchar(80) NOT NULL DEFAULT '',
  start_date date NOT NULL,
  end_date date NOT NULL,
  kind text NOT NULL CHECK (kind IN ('annual', 'interim', 'forecast')),
  currency varchar(3) NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT fiscal_period_company_fk FOREIGN KEY (organization_id, company_id)
    REFERENCES atlas.company (organization_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fiscal_period_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fiscal_period_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fiscal_period_dates_check CHECK (end_date >= start_date),
  CONSTRAINT fiscal_period_scoped_id_key UNIQUE (organization_id, company_id, id),
  CONSTRAINT fiscal_period_dates_key UNIQUE (organization_id, company_id, start_date, end_date, kind)
);

CREATE TABLE atlas_next.module_version (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  version_no integer NOT NULL CHECK (version_no > 0),
  content_revision bigint NOT NULL DEFAULT 0 CHECK (content_revision >= 0),
  schema_version integer NOT NULL DEFAULT 1 CHECK (schema_version > 0),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'submitted', 'reviewed', 'approved', 'published')),
  title text NOT NULL DEFAULT '',
  prepared_by varchar(36) NOT NULL,
  reviewed_by varchar(36),
  approved_by varchar(36),
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz,
  approved_at timestamptz,
  published_at timestamptz,
  content_sha256 varchar(64) CHECK (content_sha256 IS NULL OR content_sha256 ~ '^[0-9a-f]{64}$'),
  parent_version_id varchar(36),
  CONSTRAINT module_version_period_fk FOREIGN KEY (organization_id, company_id, period_id)
    REFERENCES atlas_next.fiscal_period (organization_id, company_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_version_module_fk FOREIGN KEY (organization_id, module_id)
    REFERENCES atlas_next.organization_module (organization_id, module_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_version_prepared_by_fk FOREIGN KEY (organization_id, prepared_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_version_reviewed_by_fk FOREIGN KEY (organization_id, reviewed_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_version_approved_by_fk FOREIGN KEY (organization_id, approved_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_version_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_version_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_version_scoped_id_key UNIQUE (organization_id, company_id, period_id, module_id, id),
  CONSTRAINT module_version_number_key UNIQUE (organization_id, company_id, period_id, module_id, version_no),
  CONSTRAINT module_version_parent_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, parent_version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_version_parent_not_self CHECK (parent_version_id IS NULL OR parent_version_id <> id),
  CONSTRAINT module_version_independent_review CHECK (reviewed_by IS NULL OR reviewed_by <> prepared_by),
  CONSTRAINT module_version_independent_approval CHECK (approved_by IS NULL OR approved_by <> prepared_by),
  CONSTRAINT module_version_independent_final_approval CHECK (approved_by IS NULL OR reviewed_by IS NULL OR approved_by <> reviewed_by),
  CONSTRAINT module_version_review_required CHECK (status NOT IN ('reviewed', 'approved', 'published') OR (reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)),
  CONSTRAINT module_version_approval_required CHECK (status NOT IN ('approved', 'published') OR (approved_by IS NOT NULL AND approved_at IS NOT NULL)),
  CONSTRAINT module_version_publication_date_required CHECK (status <> 'published' OR published_at IS NOT NULL)
);

CREATE UNIQUE INDEX uq_module_version_open ON atlas_next.module_version (organization_id, company_id, period_id, module_id) WHERE status IN ('draft', 'submitted', 'reviewed');

CREATE TABLE atlas_next.ui_preference (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  user_id varchar(36) NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  schema_version integer NOT NULL DEFAULT 1 CHECK (schema_version > 0),
  preferences jsonb NOT NULL CHECK (jsonb_typeof(preferences) = 'object'),
  theme text NOT NULL DEFAULT 'system' CHECK (theme IN ('light', 'dark', 'system')),
  locale text NOT NULL DEFAULT 'fr' CHECK (locale IN ('fr', 'en', 'ar')),
  CONSTRAINT ui_preference_user_fk FOREIGN KEY (organization_id, user_id)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT ui_preference_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT ui_preference_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT ui_preference_scope_key UNIQUE (organization_id, user_id)
);

-- 3. Sources et liens de provenance. Les fichiers ne sont pas stockés dans ces tables.

CREATE TABLE atlas_next.source_document (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL DEFAULT 'collecte' CHECK (module_id = 'collecte'),
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  original_name varchar(255) NOT NULL,
  object_key text NOT NULL UNIQUE,
  sha256 char(64) NOT NULL CHECK (sha256 ~ '^[0-9a-f]{64}$'),
  size_bytes bigint NOT NULL CHECK (size_bytes >= 0),
  media_type varchar(150) NOT NULL,
  source_kind text NOT NULL CHECK (source_kind IN ('document', 'import', 'connector', 'manual')),
  source_reference text NOT NULL DEFAULT '',
  CONSTRAINT source_document_period_fk FOREIGN KEY (organization_id, company_id, period_id)
    REFERENCES atlas_next.fiscal_period (organization_id, company_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT source_document_module_fk FOREIGN KEY (organization_id, module_id)
    REFERENCES atlas_next.organization_module (organization_id, module_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT source_document_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT source_document_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT source_document_scoped_id_key UNIQUE (organization_id, company_id, period_id, id)
);

CREATE TABLE atlas_next.version_source (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  source_period_id varchar(36) NOT NULL,
  document_id varchar(36) NOT NULL,
  purpose text NOT NULL DEFAULT '',
  CONSTRAINT version_source_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT version_source_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT version_source_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT version_source_document_fk FOREIGN KEY (organization_id, company_id, source_period_id, document_id)
    REFERENCES atlas_next.source_document (organization_id, company_id, period_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT version_source_document_key UNIQUE (version_id, document_id)
);

CREATE TABLE atlas_next.version_dependency (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  source_period_id varchar(36) NOT NULL,
  source_module_id varchar(30) NOT NULL,
  source_version_id varchar(36) NOT NULL,
  purpose text NOT NULL DEFAULT '',
  CONSTRAINT version_dependency_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT version_dependency_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT version_dependency_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT version_dependency_source_fk FOREIGN KEY (organization_id, company_id, source_period_id, source_module_id, source_version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT version_dependency_source_key UNIQUE (version_id, source_version_id),
  CONSTRAINT version_dependency_not_self CHECK (version_id <> source_version_id)
);

-- 4. Imports et lignes. Un batch est lié à sa version de collecte exacte.

CREATE TABLE atlas_next.import_batch (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL DEFAULT 'collecte' CHECK (module_id = 'collecte'),
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  document_id varchar(36) NOT NULL,
  parser_version text NOT NULL,
  mapping_version text NOT NULL,
  mapping_config jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(mapping_config) = 'object'),
  input_sha256 varchar(64) NOT NULL CHECK (input_sha256 ~ '^[0-9a-f]{64}$'),
  idempotency_key varchar(80) NOT NULL,
  CONSTRAINT import_batch_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT import_batch_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT import_batch_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT import_batch_document_fk FOREIGN KEY (organization_id, company_id, period_id, document_id)
    REFERENCES atlas_next.source_document (organization_id, company_id, period_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT import_batch_scoped_id_key UNIQUE (organization_id, company_id, period_id, module_id, version_id, id),
  CONSTRAINT import_batch_idempotency_key UNIQUE (organization_id, company_id, period_id, module_id, version_id, idempotency_key)
);

CREATE TABLE atlas_next.balance_line (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  batch_id varchar(36),
  account_code varchar(30) NOT NULL,
  label text NOT NULL DEFAULT '',
  debit numeric(24,2) NOT NULL CHECK (debit >= 0 AND debit NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric)),
  credit numeric(24,2) NOT NULL CHECK (credit >= 0 AND credit NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric)),
  source_line integer CHECK (source_line IS NULL OR source_line > 0),
  CONSTRAINT balance_line_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT balance_line_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT balance_line_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT balance_line_module_check CHECK (module_id IN ('collecte', 'retraitements')),
  CONSTRAINT balance_line_batch_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id, batch_id)
    REFERENCES atlas_next.import_batch (organization_id, company_id, period_id, module_id, version_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT
);

CREATE UNIQUE INDEX uq_balance_line_active_account ON atlas_next.balance_line (version_id, account_code) WHERE is_active;

-- Un retraitement référence sa source via version_dependency ; batch_id reste NULL car il doit appartenir à la même version.

CREATE TABLE atlas_next.quality_check (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  check_code varchar(80) NOT NULL,
  label text NOT NULL DEFAULT '',
  rule_version text NOT NULL,
  severity text NOT NULL CHECK (severity IN ('blocking', 'warning', 'info')),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'passed', 'failed', 'waived')),
  checked_content_revision bigint CHECK (checked_content_revision IS NULL OR checked_content_revision >= 0),
  evidence text NOT NULL DEFAULT '',
  waiver_reason text,
  CONSTRAINT quality_check_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT quality_check_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT quality_check_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT quality_check_waiver_reason_check CHECK (status <> 'waived' OR (waiver_reason IS NOT NULL AND btrim(waiver_reason) <> ''))
);

CREATE UNIQUE INDEX uq_quality_check_active_code ON atlas_next.quality_check (version_id, check_code) WHERE is_active;

CREATE TABLE atlas_next.module_section (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  section_code varchar(80) NOT NULL,
  title text NOT NULL DEFAULT '',
  narrative text NOT NULL DEFAULT '',
  payload jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(payload) = 'object'),
  visibility text NOT NULL DEFAULT 'internal' CHECK (visibility IN ('internal', 'published')),
  CONSTRAINT module_section_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_section_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT module_section_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);

CREATE UNIQUE INDEX uq_module_section_active_code ON atlas_next.module_section (version_id, section_code) WHERE is_active;

COMMENT ON COLUMN atlas_next.module_section.payload IS 'Contenu qualitatif structuré et validé par schéma applicatif ; les montants calculables appartiennent aux tables numériques typées.';

-- 5. Résultats de calcul et indicateurs. Les runs enregistrent seulement des exécutions terminées.

CREATE TABLE atlas_next.calculation_run (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  engine_name text NOT NULL,
  engine_version text NOT NULL,
  input_content_revision bigint NOT NULL CHECK (input_content_revision >= 0),
  input_sha256 varchar(64) NOT NULL CHECK (input_sha256 ~ '^[0-9a-f]{64}$'),
  parameters jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(parameters) = 'object'),
  random_seed bigint,
  iterations integer CHECK (iterations IS NULL OR iterations BETWEEN 1 AND 10000000),
  status text NOT NULL CHECK (status IN ('succeeded', 'failed')),
  started_at timestamptz NOT NULL,
  finished_at timestamptz NOT NULL,
  error_code text,
  CONSTRAINT calculation_run_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT calculation_run_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT calculation_run_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT calculation_run_scoped_id_key UNIQUE (organization_id, company_id, period_id, module_id, version_id, id),
  CONSTRAINT calculation_run_dates_check CHECK (finished_at >= started_at)
);

CREATE TABLE atlas_next.metric_value (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  metric_code varchar(80) NOT NULL,
  value numeric(28,8) CHECK (value IS NULL OR value NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric)),
  unit text NOT NULL CHECK (unit IN ('amount', 'ratio', 'percent', 'days', 'count')),
  currency varchar(3) CHECK (currency IS NULL OR currency ~ '^[A-Z]{3}$'),
  value_status text NOT NULL CHECK (value_status IN ('available', 'missing', 'not_applicable')),
  missing_reason text,
  origin text NOT NULL CHECK (origin IN ('manual', 'calculated')),
  run_id varchar(36),
  method_version text NOT NULL,
  as_of date NOT NULL,
  CONSTRAINT metric_value_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT metric_value_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT metric_value_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT metric_value_run_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id, run_id)
    REFERENCES atlas_next.calculation_run (organization_id, company_id, period_id, module_id, version_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT metric_value_availability_check CHECK ((value_status = 'available' AND value IS NOT NULL) OR (value_status IN ('missing', 'not_applicable') AND value IS NULL AND missing_reason IS NOT NULL AND btrim(missing_reason) <> '')),
  CONSTRAINT metric_value_unit_currency_check CHECK ((unit = 'amount' AND currency IS NOT NULL) OR (unit <> 'amount' AND currency IS NULL)),
  CONSTRAINT metric_value_origin_run_check CHECK ((origin = 'calculated' AND run_id IS NOT NULL) OR (origin = 'manual' AND run_id IS NULL))
);

CREATE UNIQUE INDEX uq_metric_value_active_code_date ON atlas_next.metric_value (version_id, metric_code, as_of) WHERE is_active;

-- 6. Scénarios FP&A. Les hypothèses ne sont pas déduites de scores qualitatifs.

CREATE TABLE atlas_next.planning_scenario (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL DEFAULT 'fpa' CHECK (module_id = 'fpa'),
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  code varchar(60) NOT NULL,
  label text NOT NULL DEFAULT '',
  kind text NOT NULL CHECK (kind IN ('baseline', 'upside', 'downside', 'stress', 'monte_carlo')),
  description text NOT NULL DEFAULT '',
  CONSTRAINT planning_scenario_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT planning_scenario_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT planning_scenario_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT planning_scenario_scoped_id_key UNIQUE (organization_id, company_id, period_id, module_id, version_id, id)
);

CREATE UNIQUE INDEX uq_planning_scenario_active_code ON atlas_next.planning_scenario (version_id, code) WHERE is_active;

CREATE TABLE atlas_next.scenario_value (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL DEFAULT 'fpa' CHECK (module_id = 'fpa'),
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  scenario_id varchar(36) NOT NULL,
  value_code varchar(80) NOT NULL,
  bucket_date date NOT NULL,
  value numeric(28,8) NOT NULL CHECK (value NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric)),
  unit text NOT NULL CHECK (unit IN ('amount', 'ratio', 'percent', 'days', 'count')),
  currency varchar(3) CHECK (currency IS NULL OR currency ~ '^[A-Z]{3}$'),
  value_kind text NOT NULL CHECK (value_kind IN ('assumption', 'forecast', 'actual', 'variance')),
  CONSTRAINT scenario_value_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT scenario_value_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT scenario_value_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT scenario_value_scenario_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id, scenario_id)
    REFERENCES atlas_next.planning_scenario (organization_id, company_id, period_id, module_id, version_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT scenario_value_unit_currency_check CHECK ((unit = 'amount' AND currency IS NOT NULL) OR (unit <> 'amount' AND currency IS NULL))
);

CREATE UNIQUE INDEX uq_scenario_value_active_value ON atlas_next.scenario_value (scenario_id, value_code, bucket_date, value_kind) WHERE is_active;

-- 7. Domaines spécialisés. Aucune règle légale, aucun taux fiscal et aucune probabilité ne sont prédéfinis.

CREATE TABLE atlas_next.risk_item (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL DEFAULT 'risques' CHECK (module_id = 'risques'),
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  risk_code varchar(60) NOT NULL,
  label text NOT NULL DEFAULT '',
  category text NOT NULL DEFAULT '',
  description text NOT NULL DEFAULT '',
  probability numeric(7,6) CHECK (probability IS NULL OR (probability BETWEEN 0 AND 1 AND probability NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric))),
  impact_amount numeric(24,2) CHECK (impact_amount IS NULL OR (impact_amount >= 0 AND impact_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric))),
  currency varchar(3) NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
  inherent_score smallint NOT NULL CHECK (inherent_score BETWEEN 1 AND 25),
  residual_score smallint NOT NULL CHECK (residual_score BETWEEN 1 AND 25),
  mitigation text NOT NULL DEFAULT '',
  owner_label text NOT NULL DEFAULT '',
  CONSTRAINT risk_item_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT risk_item_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT risk_item_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);

CREATE UNIQUE INDEX uq_risk_item_active_code ON atlas_next.risk_item (version_id, risk_code) WHERE is_active;

CREATE TABLE atlas_next.legal_obligation (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL DEFAULT 'juridique_fiscal' CHECK (module_id = 'juridique_fiscal'),
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  obligation_code varchar(80) NOT NULL,
  label text NOT NULL DEFAULT '',
  jurisdiction varchar(2) NOT NULL DEFAULT 'MA' CHECK (jurisdiction ~ '^[A-Z]{2}$'),
  legal_reference text NOT NULL DEFAULT '',
  source_url text NOT NULL DEFAULT '',
  effective_from date NOT NULL,
  effective_to date,
  due_date date,
  tax_base numeric(24,2) CHECK (tax_base IS NULL OR tax_base NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric)),
  tax_rate numeric(12,8) CHECK (tax_rate IS NULL OR (tax_rate BETWEEN 0 AND 1 AND tax_rate NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric))),
  amount_due numeric(24,2) CHECK (amount_due IS NULL OR amount_due NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric)),
  currency varchar(3) NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
  status text NOT NULL DEFAULT 'to_verify' CHECK (status IN ('to_verify', 'compliant', 'action_required', 'disputed', 'closed')),
  notes text NOT NULL DEFAULT '',
  CONSTRAINT legal_obligation_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT legal_obligation_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT legal_obligation_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT legal_obligation_effective_dates_check CHECK (effective_to IS NULL OR effective_to >= effective_from)
);

CREATE UNIQUE INDEX uq_legal_obligation_active_code ON atlas_next.legal_obligation (version_id, obligation_code) WHERE is_active;

CREATE TABLE atlas_next.funding_option (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL DEFAULT 'ingenierie' CHECK (module_id = 'ingenierie'),
  version_id varchar(36) NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  option_code varchar(80) NOT NULL,
  label text NOT NULL DEFAULT '',
  kind text NOT NULL CHECK (kind IN ('retained_earnings', 'capital', 'associate_account', 'bank_loan', 'lease', 'factoring', 'other')),
  amount numeric(24,2) NOT NULL CHECK (amount >= 0 AND amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric)),
  currency varchar(3) NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
  annual_rate numeric(12,8) CHECK (annual_rate IS NULL OR (annual_rate BETWEEN 0 AND 1 AND annual_rate NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric))),
  term_months integer CHECK (term_months IS NULL OR term_months > 0),
  fees numeric(24,2) CHECK (fees IS NULL OR (fees >= 0 AND fees NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric))),
  repayment_profile text NOT NULL DEFAULT '',
  guarantees text NOT NULL DEFAULT '',
  CONSTRAINT funding_option_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT funding_option_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT funding_option_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);

CREATE UNIQUE INDEX uq_funding_option_active_code ON atlas_next.funding_option (version_id, option_code) WHERE is_active;

-- 8. Artefacts publiés et correspondances historiques ; ajout contrôlé par les triggers du pack.

CREATE TABLE atlas_next.report_artifact (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL DEFAULT 'reporting' CHECK (module_id = 'reporting'),
  version_id varchar(36) NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  format text NOT NULL CHECK (format IN ('pdf', 'xlsx', 'pptx', 'csv')),
  locale text NOT NULL CHECK (locale IN ('fr', 'en', 'ar')),
  template_version text NOT NULL,
  content_sha256 varchar(64) NOT NULL CHECK (content_sha256 ~ '^[0-9a-f]{64}$'),
  object_key text NOT NULL UNIQUE,
  file_sha256 varchar(64) NOT NULL CHECK (file_sha256 ~ '^[0-9a-f]{64}$'),
  size_bytes bigint NOT NULL CHECK (size_bytes >= 0),
  media_type varchar(150) NOT NULL,
  CONSTRAINT report_artifact_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT report_artifact_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT report_artifact_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);

CREATE TABLE atlas_next.legacy_analysis_binding (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  version_id varchar(36) NOT NULL,
  revision bigint NOT NULL DEFAULT 1 CHECK (revision >= 1),
  created_by varchar(36) NOT NULL,
  updated_by varchar(36) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  legacy_analysis_id varchar(36) NOT NULL,
  legacy_revision bigint NOT NULL CHECK (legacy_revision > 0),
  legacy_status text NOT NULL CHECK (legacy_status IN ('approved', 'published')),
  legacy_sha256 varchar(64) NOT NULL CHECK (legacy_sha256 ~ '^[0-9a-f]{64}$'),
  mapping_note text NOT NULL DEFAULT '',
  CONSTRAINT legacy_analysis_binding_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT legacy_analysis_binding_created_by_fk FOREIGN KEY (organization_id, created_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT legacy_analysis_binding_updated_by_fk FOREIGN KEY (organization_id, updated_by)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT legacy_analysis_binding_analysis_fk FOREIGN KEY (organization_id, legacy_analysis_id)
    REFERENCES atlas.analysis (organization_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT legacy_analysis_binding_version_key UNIQUE (legacy_analysis_id, legacy_revision, version_id)
);

-- 9. Journaux en ajout seul pour le runtime, alimentés par les triggers du pack.
-- L'audit opérationnel suppose un backend de confiance ; voir le guide de sécurité.

CREATE TABLE atlas_next.version_event (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36) NOT NULL,
  period_id varchar(36) NOT NULL,
  module_id varchar(30) NOT NULL,
  version_id varchar(36) NOT NULL,
  revision bigint NOT NULL CHECK (revision >= 1),
  content_revision bigint NOT NULL CHECK (content_revision >= 0),
  event_kind text NOT NULL CHECK (event_kind IN ('created', 'edited', 'state_changed')),
  from_status text CHECK (from_status IS NULL OR from_status IN ('draft', 'submitted', 'reviewed', 'approved', 'published')),
  to_status text NOT NULL CHECK (to_status IN ('draft', 'submitted', 'reviewed', 'approved', 'published')),
  actor_id varchar(36) NOT NULL,
  actor_role text NOT NULL,
  occurred_at timestamptz NOT NULL DEFAULT now(),
  comment text NOT NULL DEFAULT '',
  content_sha256 varchar(64) CHECK (content_sha256 IS NULL OR content_sha256 ~ '^[0-9a-f]{64}$'),
  CONSTRAINT version_event_version_fk FOREIGN KEY (organization_id, company_id, period_id, module_id, version_id)
    REFERENCES atlas_next.module_version (organization_id, company_id, period_id, module_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT version_event_actor_fk FOREIGN KEY (organization_id, actor_id)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT version_event_revision_key UNIQUE (version_id, revision)
);

CREATE TABLE atlas_next.integration_audit_event (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  organization_id varchar(36) NOT NULL,
  company_id varchar(36),
  actor_id varchar(36) NOT NULL,
  actor_role text NOT NULL,
  entity_table text NOT NULL,
  entity_id varchar(36) NOT NULL,
  operation text NOT NULL CHECK (operation IN ('INSERT', 'UPDATE')),
  occurred_at timestamptz NOT NULL DEFAULT now(),
  details jsonb NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(details) = 'object'),
  CONSTRAINT integration_audit_event_organization_fk FOREIGN KEY (organization_id)
    REFERENCES atlas.organization (id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT integration_audit_event_company_fk FOREIGN KEY (organization_id, company_id)
    REFERENCES atlas.company (organization_id, id) ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT integration_audit_event_actor_fk FOREIGN KEY (organization_id, actor_id)
    REFERENCES atlas.organization_membership (organization_id, user_id) ON UPDATE RESTRICT ON DELETE RESTRICT
);

-- 10. Index de consultation de portée ; les clés uniques créent déjà leurs propres index.

CREATE INDEX ix_version_source_scope ON atlas_next.version_source (organization_id, company_id, version_id);

CREATE INDEX ix_version_dependency_scope ON atlas_next.version_dependency (organization_id, company_id, version_id);

CREATE INDEX ix_import_batch_scope ON atlas_next.import_batch (organization_id, company_id, version_id);

CREATE INDEX ix_balance_line_scope ON atlas_next.balance_line (organization_id, company_id, version_id);

CREATE INDEX ix_quality_check_scope ON atlas_next.quality_check (organization_id, company_id, version_id);

CREATE INDEX ix_module_section_scope ON atlas_next.module_section (organization_id, company_id, version_id);

CREATE INDEX ix_calculation_run_scope ON atlas_next.calculation_run (organization_id, company_id, version_id);

CREATE INDEX ix_metric_value_scope ON atlas_next.metric_value (organization_id, company_id, version_id);

CREATE INDEX ix_planning_scenario_scope ON atlas_next.planning_scenario (organization_id, company_id, version_id);

CREATE INDEX ix_scenario_value_scope ON atlas_next.scenario_value (organization_id, company_id, version_id);

CREATE INDEX ix_risk_item_scope ON atlas_next.risk_item (organization_id, company_id, version_id);

CREATE INDEX ix_legal_obligation_scope ON atlas_next.legal_obligation (organization_id, company_id, version_id);

CREATE INDEX ix_funding_option_scope ON atlas_next.funding_option (organization_id, company_id, version_id);

CREATE INDEX ix_report_artifact_scope ON atlas_next.report_artifact (organization_id, company_id, version_id);

CREATE INDEX ix_legacy_analysis_binding_scope ON atlas_next.legacy_analysis_binding (organization_id, company_id, version_id);

CREATE INDEX ix_version_event_scope ON atlas_next.version_event (organization_id, company_id, version_id);

CREATE INDEX ix_source_document_scope ON atlas_next.source_document (organization_id, company_id, period_id);

CREATE INDEX ix_integration_audit_event_scope ON atlas_next.integration_audit_event (organization_id, company_id, occurred_at DESC);

CREATE INDEX ix_module_permission_lookup ON atlas_next.module_permission (organization_id, user_id, company_id, module_id) WHERE active;

REVOKE ALL ON ALL TABLES IN SCHEMA atlas_next FROM PUBLIC;


-- Fin 01_schema.sql

-- Début 02_security.sql
-- Atlas Finance — extension d'intégration, cible PostgreSQL 16.
-- Exécuter dans la même transaction que 01_schema.sql et 03_workflow.sql.
-- Les contextes sont fournis par le backend authentifié, jamais par le navigateur.
-- Aucune permission nouvelle ne change les politiques du schéma historique atlas.

CREATE FUNCTION atlas_next.current_role() RETURNS text
LANGUAGE sql STABLE SECURITY INVOKER
SET search_path = pg_catalog, atlas, atlas_next, pg_temp AS $$
  SELECT m.role FROM atlas.organization_membership m
  JOIN atlas.app_user u ON u.id=m.user_id
  WHERE m.organization_id=atlas.context_organization_id()
    AND m.user_id=atlas.context_user_id() AND m.active AND u.active
    AND m.role=atlas.context_role()
$$;

CREATE FUNCTION atlas_next.company_visible(p_org text, p_company text)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER
SET search_path = pg_catalog, atlas, atlas_next, pg_temp AS $$
  SELECT coalesce(p_org=atlas.context_organization_id()
    AND atlas_next.current_role() IS NOT NULL AND EXISTS (
      SELECT 1 FROM atlas.company_access a
      WHERE a.organization_id=p_org AND a.company_id=p_company
        AND a.user_id=atlas.context_user_id()
    ), false)
$$;

CREATE FUNCTION atlas_next.company_writable(p_org text, p_company text)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER
SET search_path = pg_catalog, atlas, atlas_next, pg_temp AS $$
  SELECT atlas_next.company_visible(p_org,p_company) AND EXISTS (
    SELECT 1 FROM atlas.company c WHERE c.organization_id=p_org AND c.id=p_company
      AND c.is_active AND c.deleted_at IS NULL
  )
$$;

-- Cette fonction lit uniquement les tables d'identité historiques et les ACL.
-- La politique de module_permission NE l'appelle PAS : aucune récursion de RLS.
CREATE FUNCTION atlas_next.module_allowed(
  p_org text, p_company text, p_module text, p_action text
) RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER
SET search_path = pg_catalog, atlas, atlas_next, pg_temp AS $$
  SELECT coalesce(atlas_next.company_visible(p_org,p_company)
    AND CASE atlas_next.current_role()
      WHEN 'analyst' THEN p_action IN ('read','write','submit','export')
      WHEN 'reviewer' THEN p_action IN ('read','review','export')
      WHEN 'director' THEN p_action IN ('read','write','submit','approve','publish','export')
      WHEN 'associate' THEN p_module='reporting' AND p_action IN ('read','export')
      ELSE false END
    AND EXISTS (SELECT 1 FROM atlas_next.organization_module om
      WHERE om.organization_id=p_org AND om.module_id=p_module AND om.enabled)
    AND EXISTS (SELECT 1 FROM atlas_next.module_permission mp
      WHERE mp.organization_id=p_org AND mp.company_id=p_company
        AND mp.user_id=atlas.context_user_id() AND mp.module_id=p_module
        AND mp.action=p_action AND mp.active), false)
$$;

CREATE FUNCTION atlas_next.period_writable(p_org text, p_company text, p_period text)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER
SET search_path = pg_catalog, atlas, atlas_next, pg_temp AS $$
  SELECT atlas_next.company_writable(p_org,p_company) AND EXISTS (
    SELECT 1 FROM atlas_next.fiscal_period p WHERE p.organization_id=p_org
      AND p.company_id=p_company AND p.id=p_period AND p.status='open'
  )
$$;

CREATE FUNCTION atlas_next.version_visible(
  p_org text,p_company text,p_period text,p_module text,p_version text
) RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER
SET search_path = pg_catalog, atlas, atlas_next, pg_temp AS $$
  SELECT EXISTS (SELECT 1 FROM atlas_next.module_version v
    WHERE v.organization_id=p_org AND v.company_id=p_company
      AND v.period_id=p_period AND v.module_id=p_module AND v.id=p_version)
$$;

CREATE FUNCTION atlas_next.version_editable(
  p_org text,p_company text,p_period text,p_module text,p_version text
) RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER
SET search_path = pg_catalog, atlas, atlas_next, pg_temp AS $$
  SELECT atlas_next.module_allowed(p_org,p_company,p_module,'write')
    AND atlas_next.period_writable(p_org,p_company,p_period)
    AND EXISTS (SELECT 1 FROM atlas_next.module_version v
      WHERE v.organization_id=p_org AND v.company_id=p_company
        AND v.period_id=p_period AND v.module_id=p_module AND v.id=p_version
        AND v.status='draft' AND v.prepared_by=atlas.context_user_id())
$$;

-- Ne pas donner la propriété, CREATE, DELETE, TRUNCATE ou BYPASSRLS au runtime.
GRANT USAGE ON SCHEMA atlas_next TO atlas_app;
GRANT SELECT ON atlas_next.module_catalog, atlas_next.schema_meta TO atlas_app;

DO $security$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'organization_module','module_permission','fiscal_period','module_version',
    'ui_preference','source_document','version_source','version_dependency',
    'import_batch','balance_line','quality_check','module_section','calculation_run',
    'metric_value','planning_scenario','scenario_value','risk_item','legal_obligation',
    'funding_option','report_artifact','legacy_analysis_binding','version_event',
    'integration_audit_event'
  ] LOOP
    EXECUTE format('ALTER TABLE atlas_next.%I ENABLE ROW LEVEL SECURITY',t);
    EXECUTE format('ALTER TABLE atlas_next.%I FORCE ROW LEVEL SECURITY',t);
    EXECUTE format('REVOKE ALL ON TABLE atlas_next.%I FROM PUBLIC',t);
    EXECUTE format('GRANT SELECT, INSERT ON TABLE atlas_next.%I TO atlas_app',t);
  END LOOP;
  FOREACH t IN ARRAY ARRAY[
    'organization_module','module_permission','fiscal_period','module_version',
    'ui_preference','version_source','version_dependency','import_batch','balance_line',
    'quality_check','module_section','metric_value','planning_scenario','scenario_value',
    'risk_item','legal_obligation','funding_option'
  ] LOOP
    EXECUTE format('GRANT UPDATE ON TABLE atlas_next.%I TO atlas_app',t);
  END LOOP;
END $security$;

CREATE POLICY organization_module_read ON atlas_next.organization_module
FOR SELECT TO atlas_app USING (
  organization_id=atlas.context_organization_id() AND atlas_next.current_role() IS NOT NULL
);
CREATE POLICY organization_module_create ON atlas_next.organization_module
FOR INSERT TO atlas_app WITH CHECK (
  organization_id=atlas.context_organization_id() AND atlas_next.current_role()='director'
);
CREATE POLICY organization_module_update ON atlas_next.organization_module
FOR UPDATE TO atlas_app USING (
  organization_id=atlas.context_organization_id() AND atlas_next.current_role()='director'
) WITH CHECK (
  organization_id=atlas.context_organization_id() AND atlas_next.current_role()='director'
);

CREATE POLICY permission_read ON atlas_next.module_permission
FOR SELECT TO atlas_app USING (
  atlas_next.company_visible(organization_id,company_id)
  AND (user_id=atlas.context_user_id() OR atlas_next.current_role()='director')
);
CREATE POLICY permission_create ON atlas_next.module_permission
FOR INSERT TO atlas_app WITH CHECK (
  atlas_next.company_visible(organization_id,company_id) AND atlas_next.current_role()='director'
);
CREATE POLICY permission_update ON atlas_next.module_permission
FOR UPDATE TO atlas_app USING (
  atlas_next.company_visible(organization_id,company_id) AND atlas_next.current_role()='director'
) WITH CHECK (
  atlas_next.company_visible(organization_id,company_id) AND atlas_next.current_role()='director'
);

CREATE POLICY period_read ON atlas_next.fiscal_period
FOR SELECT TO atlas_app USING (atlas_next.company_visible(organization_id,company_id));
CREATE POLICY period_create ON atlas_next.fiscal_period
FOR INSERT TO atlas_app WITH CHECK (
  atlas_next.company_writable(organization_id,company_id) AND atlas_next.current_role()='director'
);
CREATE POLICY period_update ON atlas_next.fiscal_period
FOR UPDATE TO atlas_app USING (
  atlas_next.company_writable(organization_id,company_id) AND atlas_next.current_role()='director'
) WITH CHECK (
  atlas_next.company_writable(organization_id,company_id) AND atlas_next.current_role()='director'
);

CREATE POLICY preference_read ON atlas_next.ui_preference
FOR SELECT TO atlas_app USING (
  organization_id=atlas.context_organization_id() AND user_id=atlas.context_user_id()
  AND atlas_next.current_role() IS NOT NULL
);
CREATE POLICY preference_create ON atlas_next.ui_preference
FOR INSERT TO atlas_app WITH CHECK (
  organization_id=atlas.context_organization_id() AND user_id=atlas.context_user_id()
  AND atlas_next.current_role() IS NOT NULL
);
CREATE POLICY preference_update ON atlas_next.ui_preference
FOR UPDATE TO atlas_app USING (
  organization_id=atlas.context_organization_id() AND user_id=atlas.context_user_id()
  AND atlas_next.current_role() IS NOT NULL
) WITH CHECK (
  organization_id=atlas.context_organization_id() AND user_id=atlas.context_user_id()
  AND atlas_next.current_role() IS NOT NULL
);

CREATE POLICY version_read ON atlas_next.module_version
FOR SELECT TO atlas_app USING (
  atlas_next.module_allowed(organization_id,company_id,module_id,'read')
  AND (atlas_next.current_role()<>'associate' OR (module_id='reporting' AND status='published'))
);
CREATE POLICY version_create ON atlas_next.module_version
FOR INSERT TO atlas_app WITH CHECK (
  atlas_next.module_allowed(organization_id,company_id,module_id,'write')
  AND atlas_next.period_writable(organization_id,company_id,period_id)
  AND prepared_by=atlas.context_user_id() AND status='draft'
);
-- Le déclencheur central vérifiera l'action précise et la séparation des acteurs.
CREATE POLICY version_update ON atlas_next.module_version
FOR UPDATE TO atlas_app USING (
  atlas_next.module_allowed(organization_id,company_id,module_id,'read')
  AND atlas_next.current_role() IN ('analyst','reviewer','director')
) WITH CHECK (
  atlas_next.module_allowed(organization_id,company_id,module_id,'read')
  AND atlas_next.current_role() IN ('analyst','reviewer','director')
);

CREATE POLICY document_read ON atlas_next.source_document
FOR SELECT TO atlas_app USING (
  atlas_next.current_role()<>'associate'
  AND atlas_next.module_allowed(organization_id,company_id,'collecte','read')
);
CREATE POLICY document_create ON atlas_next.source_document
FOR INSERT TO atlas_app WITH CHECK (
  atlas_next.period_writable(organization_id,company_id,period_id)
  AND atlas_next.module_allowed(organization_id,company_id,'collecte','write')
);

-- Par défaut, toutes les sous-entités de travail restent internes.
DO $children$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'version_source','version_dependency','import_batch','balance_line','quality_check',
    'calculation_run','planning_scenario','scenario_value','risk_item','legal_obligation',
    'funding_option','legacy_analysis_binding'
  ] LOOP
    EXECUTE format('CREATE POLICY child_read ON atlas_next.%I FOR SELECT TO atlas_app USING (
      atlas_next.current_role() <> ''associate'' AND
      atlas_next.version_visible(organization_id,company_id,period_id,module_id,version_id))',t);
  END LOOP;
  FOREACH t IN ARRAY ARRAY[
    'version_source','version_dependency','import_batch','balance_line','quality_check',
    'module_section','calculation_run','metric_value','planning_scenario','scenario_value',
    'risk_item','legal_obligation','funding_option','legacy_analysis_binding'
  ] LOOP
    EXECUTE format('CREATE POLICY child_create ON atlas_next.%I FOR INSERT TO atlas_app WITH CHECK (
      atlas_next.version_editable(organization_id,company_id,period_id,module_id,version_id))',t);
    IF t NOT IN ('calculation_run','legacy_analysis_binding') THEN
      EXECUTE format('CREATE POLICY child_update ON atlas_next.%I FOR UPDATE TO atlas_app USING (
        atlas_next.version_editable(organization_id,company_id,period_id,module_id,version_id))
        WITH CHECK (atlas_next.version_editable(organization_id,company_id,period_id,module_id,version_id))',t);
    END IF;
  END LOOP;
END $children$;

CREATE POLICY section_read ON atlas_next.module_section FOR SELECT TO atlas_app USING (
  atlas_next.version_visible(organization_id,company_id,period_id,module_id,version_id)
  AND (atlas_next.current_role()<>'associate'
    OR (module_id='reporting' AND visibility='published' AND is_active))
);
CREATE POLICY metric_read ON atlas_next.metric_value FOR SELECT TO atlas_app USING (
  atlas_next.version_visible(organization_id,company_id,period_id,module_id,version_id)
  AND (atlas_next.current_role()<>'associate' OR (module_id='reporting' AND is_active))
);

CREATE POLICY artifact_read ON atlas_next.report_artifact FOR SELECT TO atlas_app USING (
  atlas_next.version_visible(organization_id,company_id,period_id,module_id,version_id)
  AND atlas_next.module_allowed(organization_id,company_id,'reporting','export')
);
CREATE POLICY artifact_create ON atlas_next.report_artifact FOR INSERT TO atlas_app WITH CHECK (
  atlas_next.module_allowed(organization_id,company_id,'reporting','publish')
  AND EXISTS (SELECT 1 FROM atlas_next.module_version v
    WHERE v.organization_id=report_artifact.organization_id
      AND v.company_id=report_artifact.company_id AND v.period_id=report_artifact.period_id
      AND v.module_id='reporting' AND v.id=report_artifact.version_id AND v.status='published')
);

CREATE POLICY event_read ON atlas_next.version_event FOR SELECT TO atlas_app USING (
  atlas_next.current_role()<>'associate'
  AND atlas_next.version_visible(organization_id,company_id,period_id,module_id,version_id)
);
CREATE POLICY event_create ON atlas_next.version_event FOR INSERT TO atlas_app WITH CHECK (
  actor_id=atlas.context_user_id() AND actor_role=atlas_next.current_role()
  AND atlas_next.current_role()<>'associate'
  AND atlas_next.version_visible(organization_id,company_id,period_id,module_id,version_id)
);

CREATE POLICY audit_read ON atlas_next.integration_audit_event FOR SELECT TO atlas_app USING (
  organization_id=atlas.context_organization_id()
  AND atlas_next.current_role() IN ('analyst','reviewer','director')
  AND CASE WHEN company_id IS NULL THEN
    actor_id=atlas.context_user_id() OR atlas_next.current_role()='director'
    ELSE atlas_next.company_visible(organization_id,company_id) END
);
CREATE POLICY audit_create ON atlas_next.integration_audit_event FOR INSERT TO atlas_app WITH CHECK (
  organization_id=atlas.context_organization_id() AND actor_id=atlas.context_user_id()
  AND actor_role=atlas_next.current_role()
  AND (company_id IS NULL OR atlas_next.company_visible(organization_id,company_id))
);

-- Révoquer les droits implicites avant le COMMIT d'installation.
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA atlas_next FROM PUBLIC;
GRANT EXECUTE ON FUNCTION atlas_next.current_role() TO atlas_app;
GRANT EXECUTE ON FUNCTION atlas_next.company_visible(text,text) TO atlas_app;
GRANT EXECUTE ON FUNCTION atlas_next.company_writable(text,text) TO atlas_app;
GRANT EXECUTE ON FUNCTION atlas_next.module_allowed(text,text,text,text) TO atlas_app;
GRANT EXECUTE ON FUNCTION atlas_next.period_writable(text,text,text) TO atlas_app;
GRANT EXECUTE ON FUNCTION atlas_next.version_visible(text,text,text,text,text) TO atlas_app;
GRANT EXECUTE ON FUNCTION atlas_next.version_editable(text,text,text,text,text) TO atlas_app;

-- Fin 02_security.sql

-- Début 03_workflow.sql
-- Garde-fous de l'extension. Fonctions SECURITY INVOKER exclusivement.
-- Un état approuvé/publié fige aussi les enfants ; les pièces générées restent append-only.

CREATE FUNCTION atlas_next.lock_company(p_org text,p_company text) RETURNS void
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
BEGIN
  IF NOT atlas_next.company_visible(p_org,p_company) THEN
    RAISE EXCEPTION 'Company outside authorized context' USING ERRCODE='42501';
  END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('atlas.company:'||p_org||':'||p_company,0));
END $$;

CREATE FUNCTION atlas_next.guard_row() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
DECLARE actor text:=atlas.context_user_id(); k text; old_data jsonb; new_data jsonb;
BEGIN
  IF atlas_next.current_role() IS NULL OR NEW.organization_id IS DISTINCT FROM atlas.context_organization_id() THEN
    RAISE EXCEPTION 'Verified application context required' USING ERRCODE='42501';
  END IF;
  new_data:=to_jsonb(NEW);
  IF new_data ? 'company_id' THEN
    PERFORM atlas_next.lock_company(NEW.organization_id,new_data->>'company_id');
  END IF;
  IF TG_OP='INSERT' THEN
    IF NEW.revision<>1 OR (NEW.created_by IS NOT NULL AND NEW.created_by<>actor) THEN
      RAISE EXCEPTION 'Creation requires revision 1 and current actor';
    END IF;
    NEW.created_by:=actor; NEW.created_at:=clock_timestamp();
  ELSE
    old_data:=to_jsonb(OLD);
    FOREACH k IN ARRAY ARRAY['id','organization_id','company_id','period_id','module_id',
      'version_id','user_id','action','created_by','created_at'] LOOP
      IF new_data->k IS DISTINCT FROM old_data->k THEN
        RAISE EXCEPTION 'Immutable identity field: %',k;
      END IF;
    END LOOP;
    IF NEW.revision<>OLD.revision+1 THEN
      RAISE EXCEPTION 'Revision must increase by one' USING ERRCODE='40001';
    END IF;
  END IF;
  NEW.updated_by:=actor; NEW.updated_at:=clock_timestamp();
  RETURN NEW;
END $$;

CREATE FUNCTION atlas_next.reject_mutation() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas_next,pg_temp AS $$
BEGIN
  RAISE EXCEPTION 'Immutable history: create a new version or use is_active=false in a draft';
END $$;

CREATE FUNCTION atlas_next.guard_period() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
DECLARE expected_currency text;
BEGIN
  SELECT currency INTO expected_currency FROM atlas.company
    WHERE organization_id=NEW.organization_id AND id=NEW.company_id;
  IF expected_currency IS NULL OR NEW.currency<>expected_currency THEN
    RAISE EXCEPTION 'Period currency must match company currency';
  END IF;
  IF TG_OP='UPDATE' THEN
    IF ROW(NEW.start_date,NEW.end_date,NEW.kind,NEW.currency)
      IS DISTINCT FROM ROW(OLD.start_date,OLD.end_date,OLD.kind,OLD.currency) THEN
      RAISE EXCEPTION 'Period dates, kind and currency are immutable';
    END IF;
    -- Fermer est une décision administrative réversible de suspension des travaux.
    -- Ne pas prétendre vérifier la complétude globale avec une lecture filtrée par ACL.
    -- Une clôture comptable définitive nécessitera son propre service de contrôle.
  END IF;
  RETURN NEW;
END $$;

CREATE FUNCTION atlas_next.guard_preferences() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas_next,pg_temp AS $$
DECLARE p jsonb:=NEW.preferences; columns_ok boolean; unique_columns boolean;
  allowed text[]:=ARRAY['density','accent','formPresentation','sidebarCollapsed',
    'portfolioView','portfolioColumns','showKpis'];
BEGIN
  IF NEW.schema_version<>1 OR jsonb_typeof(p)<>'object'
    OR NOT p ?& allowed OR p-allowed <> '{}'::jsonb
    OR coalesce(p->>'density','') NOT IN ('comfortable','compact')
    OR coalesce(p->>'accent','') NOT IN ('blue','plum','teal')
    OR coalesce(p->>'formPresentation','') NOT IN ('dialog','drawer')
    OR coalesce(p->>'portfolioView','') NOT IN ('list','cards')
    OR jsonb_typeof(p->'sidebarCollapsed') IS DISTINCT FROM 'boolean'
    OR jsonb_typeof(p->'showKpis') IS DISTINCT FROM 'boolean'
    OR jsonb_typeof(p->'portfolioColumns') IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'Invalid UI preference schema; only approved visual settings are allowed';
  END IF;
  SELECT coalesce(bool_and(jsonb_typeof(x)='string' AND (x#>>'{}') IN
    ('sector','city','year','status','source')),true), count(*)=count(DISTINCT x)
    INTO columns_ok,unique_columns FROM jsonb_array_elements(p->'portfolioColumns') x;
  IF NOT columns_ok OR NOT unique_columns OR jsonb_array_length(p->'portfolioColumns')>5 THEN
    RAISE EXCEPTION 'Invalid portfolio column list';
  END IF;
  RETURN NEW;
END $$;

-- L'API doit en plus vérifier la complétude propre à chaque module et calculer
-- l'empreinte canonique du contenu. Ce SQL ne remplace pas les moteurs métier.
CREATE FUNCTION atlas_next.assert_submission_ready(p_version atlas_next.module_version)
RETURNS void LANGUAGE plpgsql SECURITY INVOKER
SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM atlas_next.quality_check q
    WHERE q.version_id=p_version.id AND q.organization_id=p_version.organization_id
      AND q.is_active AND q.severity='blocking'
      AND (q.status<>'passed' OR q.checked_content_revision IS DISTINCT FROM p_version.content_revision)) THEN
    RAISE EXCEPTION 'Blocking check failed, pending or stale';
  END IF;
  IF EXISTS (SELECT 1 FROM atlas_next.metric_value m
    JOIN atlas_next.calculation_run r ON r.id=m.run_id AND r.version_id=m.version_id
    WHERE m.version_id=p_version.id AND m.organization_id=p_version.organization_id
      AND m.is_active AND m.origin='calculated'
      AND (r.status<>'succeeded' OR r.input_content_revision<>p_version.content_revision)) THEN
    RAISE EXCEPTION 'Calculated metrics are stale or failed';
  END IF;
END $$;

CREATE FUNCTION atlas_next.guard_version() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
DECLARE actor text:=atlas.context_user_id(); next_no integer; previous atlas_next.module_version;
  state_changed boolean; author_edit boolean; reason text;
BEGIN
  IF NOT atlas_next.period_writable(NEW.organization_id,NEW.company_id,NEW.period_id) THEN
    RAISE EXCEPTION 'Company or period is not writable';
  END IF;
  IF TG_OP='INSERT' THEN
    IF NOT atlas_next.module_allowed(NEW.organization_id,NEW.company_id,NEW.module_id,'write')
      OR NEW.prepared_by<>actor OR NEW.status<>'draft' OR NEW.content_revision<>0
      OR NEW.reviewed_by IS NOT NULL OR NEW.approved_by IS NOT NULL
      OR NEW.reviewed_at IS NOT NULL OR NEW.approved_at IS NOT NULL
      OR NEW.published_at IS NOT NULL OR NEW.content_sha256 IS NOT NULL THEN
      RAISE EXCEPTION 'New versions must start as an owned, unvalidated draft';
    END IF;
    SELECT coalesce(max(version_no),0)+1 INTO next_no FROM atlas_next.module_version
      WHERE organization_id=NEW.organization_id AND company_id=NEW.company_id
        AND period_id=NEW.period_id AND module_id=NEW.module_id;
    IF NEW.version_no<>next_no THEN RAISE EXCEPTION 'Expected version number %',next_no; END IF;
    IF NEW.parent_version_id IS NOT NULL THEN
      SELECT * INTO previous FROM atlas_next.module_version
        WHERE organization_id=NEW.organization_id AND company_id=NEW.company_id
          AND period_id=NEW.period_id AND module_id=NEW.module_id AND id=NEW.parent_version_id;
      IF NOT FOUND OR previous.status NOT IN ('approved','published') THEN
        RAISE EXCEPTION 'A parent version must be approved or published';
      END IF;
    END IF;
    RETURN NEW;
  END IF;
  IF ROW(NEW.version_no,NEW.schema_version,NEW.prepared_by,NEW.parent_version_id)
    IS DISTINCT FROM ROW(OLD.version_no,OLD.schema_version,OLD.prepared_by,OLD.parent_version_id) THEN
    RAISE EXCEPTION 'Version identity and preparer are immutable';
  END IF;
  IF OLD.status='published' THEN RAISE EXCEPTION 'Published version is immutable'; END IF;
  state_changed:=NEW.status<>OLD.status;
  author_edit:=actor=OLD.prepared_by AND
    atlas_next.module_allowed(NEW.organization_id,NEW.company_id,NEW.module_id,'write');
  IF NOT state_changed THEN
    IF OLD.status<>'draft' OR NOT author_edit THEN
      RAISE EXCEPTION 'Only the preparer can edit a draft';
    END IF;
    IF NEW.content_revision NOT IN (OLD.content_revision,OLD.content_revision+1)
      OR ROW(NEW.reviewed_by,NEW.approved_by,NEW.reviewed_at,NEW.approved_at,NEW.published_at)
        IS DISTINCT FROM ROW(OLD.reviewed_by,OLD.approved_by,OLD.reviewed_at,OLD.approved_at,OLD.published_at) THEN
      RAISE EXCEPTION 'Invalid content counter or validation fields';
    END IF;
    IF NEW.title IS DISTINCT FROM OLD.title AND NEW.content_revision<>OLD.content_revision+1 THEN
      RAISE EXCEPTION 'Changing title must advance content_revision';
    END IF;
    -- Une empreinte est fournie seulement lors de la soumission des données figées.
    NEW.content_sha256:=NULL;
    RETURN NEW;
  END IF;
  IF NEW.content_revision<>OLD.content_revision OR NEW.title IS DISTINCT FROM OLD.title
    OR ROW(NEW.reviewed_by,NEW.approved_by,NEW.reviewed_at,NEW.approved_at,NEW.published_at)
       IS DISTINCT FROM ROW(OLD.reviewed_by,OLD.approved_by,OLD.reviewed_at,OLD.approved_at,OLD.published_at) THEN
    RAISE EXCEPTION 'A transition cannot change content or supply validation identities';
  END IF;
  reason:=nullif(btrim(current_setting('atlas_next.decision_comment',true)),'');
  IF reason IS NULL OR length(reason)>4000 THEN
    RAISE EXCEPTION 'A transition requires a decision comment of 1 to 4000 characters';
  END IF;
  IF NOT (OLD.status='draft' AND NEW.status='submitted')
    AND NEW.content_sha256 IS DISTINCT FROM OLD.content_sha256 THEN
    RAISE EXCEPTION 'A transition must retain the submitted content hash';
  END IF;
  IF OLD.status='draft' AND NEW.status='submitted' THEN
    IF actor<>OLD.prepared_by OR NOT atlas_next.module_allowed(NEW.organization_id,NEW.company_id,NEW.module_id,'submit')
      OR NEW.content_sha256 IS NULL THEN RAISE EXCEPTION 'Submission is not authorized or hash is missing'; END IF;
    PERFORM atlas_next.assert_submission_ready(NEW);
  ELSIF OLD.status='submitted' AND NEW.status='reviewed' THEN
    IF actor=OLD.prepared_by OR NOT atlas_next.module_allowed(NEW.organization_id,NEW.company_id,NEW.module_id,'review') THEN
      RAISE EXCEPTION 'Independent reviewer required';
    END IF;
    PERFORM atlas_next.assert_submission_ready(NEW);
    NEW.reviewed_by:=actor; NEW.reviewed_at:=clock_timestamp();
  ELSIF OLD.status='reviewed' AND NEW.status='approved' THEN
    IF actor=OLD.prepared_by OR actor=OLD.reviewed_by
      OR NOT atlas_next.module_allowed(NEW.organization_id,NEW.company_id,NEW.module_id,'approve') THEN
      RAISE EXCEPTION 'Independent director approval required';
    END IF;
    PERFORM atlas_next.assert_submission_ready(NEW);
    NEW.approved_by:=actor; NEW.approved_at:=clock_timestamp();
  ELSIF OLD.status='approved' AND NEW.status='published' THEN
    IF NOT atlas_next.module_allowed(NEW.organization_id,NEW.company_id,NEW.module_id,'publish') THEN
      RAISE EXCEPTION 'Publication not authorized';
    END IF;
    NEW.published_at:=clock_timestamp();
  ELSIF OLD.status IN ('submitted','reviewed') AND NEW.status='draft' THEN
    IF NOT ((OLD.status='submitted' AND actor=OLD.prepared_by
      AND atlas_next.module_allowed(NEW.organization_id,NEW.company_id,NEW.module_id,'submit'))
      OR atlas_next.module_allowed(NEW.organization_id,NEW.company_id,NEW.module_id,'review')
      OR atlas_next.module_allowed(NEW.organization_id,NEW.company_id,NEW.module_id,'approve')) THEN
      RAISE EXCEPTION 'Return to draft not authorized';
    END IF;
    NEW.reviewed_by:=NULL; NEW.approved_by:=NULL;
    NEW.reviewed_at:=NULL; NEW.approved_at:=NULL; NEW.content_sha256:=NULL;
  ELSE RAISE EXCEPTION 'Unsupported workflow transition: % -> %',OLD.status,NEW.status;
  END IF;
  RETURN NEW;
END $$;

CREATE FUNCTION atlas_next.guard_child() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
DECLARE v atlas_next.module_version; r atlas_next.calculation_run; d atlas_next.module_version;
  input_changed boolean:=TG_ARGV[0]='input'; legacy atlas.analysis;
BEGIN
  SELECT * INTO v FROM atlas_next.module_version
    WHERE organization_id=NEW.organization_id AND company_id=NEW.company_id
      AND period_id=NEW.period_id AND module_id=NEW.module_id AND id=NEW.version_id FOR UPDATE;
  IF NOT FOUND OR NOT atlas_next.version_editable(NEW.organization_id,NEW.company_id,NEW.period_id,NEW.module_id,NEW.version_id) THEN
    RAISE EXCEPTION 'Child changes require an authorized draft';
  END IF;
  IF TG_TABLE_NAME='version_dependency' THEN
    SELECT * INTO d FROM atlas_next.module_version
      WHERE organization_id=NEW.organization_id AND company_id=NEW.company_id
        AND period_id=NEW.source_period_id AND module_id=NEW.source_module_id AND id=NEW.source_version_id;
    IF NOT FOUND OR d.status NOT IN ('approved','published') THEN
      RAISE EXCEPTION 'Dependencies must reference an accessible approved or published version';
    END IF;
  ELSIF TG_TABLE_NAME='version_source' THEN
    IF NOT EXISTS (SELECT 1 FROM atlas_next.source_document s
      WHERE s.organization_id=NEW.organization_id AND s.company_id=NEW.company_id
        AND s.period_id=NEW.source_period_id AND s.id=NEW.document_id) THEN
      RAISE EXCEPTION 'Source document not accessible';
    END IF;
  ELSIF TG_TABLE_NAME='import_batch' THEN
    IF NOT EXISTS (SELECT 1 FROM atlas_next.source_document s
      WHERE s.organization_id=NEW.organization_id AND s.company_id=NEW.company_id
        AND s.period_id=NEW.period_id AND s.id=NEW.document_id AND s.sha256=NEW.input_sha256) THEN
      RAISE EXCEPTION 'Import hash must match its accessible source document';
    END IF;
  ELSIF TG_TABLE_NAME='quality_check' THEN
    IF NEW.is_active AND NEW.status IN ('passed','failed','waived') AND
      NEW.checked_content_revision IS DISTINCT FROM v.content_revision THEN
      RAISE EXCEPTION 'A control result must target the current content revision';
    END IF;
  ELSIF TG_TABLE_NAME='calculation_run' THEN
    IF NEW.input_content_revision<>v.content_revision THEN
      RAISE EXCEPTION 'Calculation input revision is stale';
    END IF;
  ELSIF TG_TABLE_NAME='metric_value' THEN
    input_changed:=NEW.origin='manual';
    IF TG_OP='UPDATE' AND NEW.origin IS DISTINCT FROM OLD.origin THEN
      RAISE EXCEPTION 'Metric origin is immutable; deactivate and create a new observation';
    END IF;
    IF NEW.origin='calculated' AND NEW.is_active THEN
      SELECT * INTO r FROM atlas_next.calculation_run
        WHERE organization_id=NEW.organization_id AND company_id=NEW.company_id
          AND period_id=NEW.period_id AND module_id=NEW.module_id
          AND version_id=NEW.version_id AND id=NEW.run_id;
      IF NOT FOUND OR r.status<>'succeeded' OR r.input_content_revision<>v.content_revision THEN
        RAISE EXCEPTION 'Metric requires a successful calculation of current inputs';
      END IF;
    END IF;
  ELSIF TG_TABLE_NAME='legacy_analysis_binding' THEN
    SELECT * INTO legacy FROM atlas.analysis
      WHERE organization_id=NEW.organization_id AND id=NEW.legacy_analysis_id;
    IF NOT FOUND OR legacy.status NOT IN ('approved','published')
      OR legacy.company_id<>NEW.company_id OR legacy.revision<>NEW.legacy_revision
      OR legacy.status<>NEW.legacy_status OR legacy.source_sha256<>NEW.legacy_sha256 THEN
      RAISE EXCEPTION 'Legacy binding requires a frozen approved/published source with matching company, revision, state and source hash';
    END IF;
  END IF;
  -- Un lot peut faire avancer plusieurs fois la révision. L'API retourne la valeur finale.
  UPDATE atlas_next.module_version SET revision=revision+1,
    content_revision=content_revision+CASE WHEN input_changed THEN 1 ELSE 0 END,
    content_sha256=NULL
    WHERE organization_id=v.organization_id AND company_id=v.company_id
      AND period_id=v.period_id AND module_id=v.module_id AND id=v.id;
  RETURN NEW;
END $$;

CREATE FUNCTION atlas_next.guard_object() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
DECLARE v atlas_next.module_version;
BEGIN
  IF left(NEW.object_key,length(NEW.organization_id)+length(NEW.company_id)+2)
      IS DISTINCT FROM NEW.organization_id||'/'||NEW.company_id||'/'
    OR length(NEW.object_key) NOT BETWEEN 1 AND 1024
    OR NEW.object_key !~ '^[A-Za-z0-9][A-Za-z0-9/_.-]*$'
    OR NEW.object_key ~ '(^|/)\.\.(/|$)' THEN
    RAISE EXCEPTION 'Object key must be a scoped private storage key, never a URL';
  END IF;
  IF TG_TABLE_NAME='report_artifact' THEN
    SELECT * INTO v FROM atlas_next.module_version
      WHERE organization_id=NEW.organization_id AND company_id=NEW.company_id
        AND period_id=NEW.period_id AND module_id='reporting' AND id=NEW.version_id;
    IF NOT FOUND OR v.status<>'published' OR NEW.content_sha256 IS DISTINCT FROM v.content_sha256 THEN
      RAISE EXCEPTION 'Artifact must match a published reporting snapshot';
    END IF;
  END IF;
  RETURN NEW;
END $$;

-- Chaque révision reçoit obligatoirement un événement canonique, sans ON CONFLICT.
-- Une insertion directe pour une révision future est rejetée ; une révision existante
-- a déjà son événement et rencontre la contrainte UNIQUE(version_id,revision).
CREATE FUNCTION atlas_next.guard_version_event() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
DECLARE v atlas_next.module_version;
BEGIN
  SELECT * INTO v FROM atlas_next.module_version
    WHERE organization_id=NEW.organization_id AND company_id=NEW.company_id
      AND period_id=NEW.period_id AND module_id=NEW.module_id AND id=NEW.version_id;
  IF NOT FOUND OR NEW.revision<>v.revision OR NEW.content_revision<>v.content_revision
    OR NEW.to_status<>v.status OR NEW.content_sha256 IS DISTINCT FROM v.content_sha256
    OR NEW.actor_id<>atlas.context_user_id() OR NEW.actor_role<>atlas_next.current_role() THEN
    RAISE EXCEPTION 'Event must match the current version and verified actor';
  END IF;
  NEW.occurred_at:=clock_timestamp();
  RETURN NEW;
END $$;

CREATE FUNCTION atlas_next.record_version_event() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
DECLARE prior_status text; kind text; note text:='';
BEGIN
  IF TG_OP='INSERT' THEN kind:='created';
  ELSE
    prior_status:=OLD.status;
    IF NEW.status<>OLD.status THEN
      kind:='state_changed'; note:=coalesce(current_setting('atlas_next.decision_comment',true),'');
    ELSE kind:='edited'; END IF;
  END IF;
  INSERT INTO atlas_next.version_event (organization_id,company_id,period_id,module_id,version_id,
    revision,content_revision,event_kind,from_status,to_status,actor_id,actor_role,comment,content_sha256)
  VALUES (NEW.organization_id,NEW.company_id,NEW.period_id,NEW.module_id,NEW.id,
    NEW.revision,NEW.content_revision,kind,prior_status,NEW.status,
    atlas.context_user_id(),atlas_next.current_role(),note,NEW.content_sha256);
  RETURN NEW;
END $$;

-- Audit opérationnel : append-only pour atlas_app, sans prétention d'inviolabilité
-- face à un backend ou administrateur compromis. Ni valeurs financières ni secrets.
CREATE FUNCTION atlas_next.record_audit_event() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
DECLARE d jsonb:=to_jsonb(NEW); old_d jsonb:='{}'; changed jsonb;
BEGIN
  IF TG_OP='UPDATE' THEN old_d:=to_jsonb(OLD); END IF;
  SELECT coalesce(jsonb_agg(k ORDER BY k),'[]'::jsonb) INTO changed
    FROM jsonb_object_keys(d) k WHERE d->k IS DISTINCT FROM old_d->k
      AND k NOT IN ('created_at','updated_at');
  INSERT INTO atlas_next.integration_audit_event
    (organization_id,company_id,actor_id,actor_role,entity_table,entity_id,operation,details)
  VALUES (NEW.organization_id,d->>'company_id',atlas.context_user_id(),atlas_next.current_role(),
    TG_TABLE_NAME,NEW.id,TG_OP,jsonb_build_object('revision',d->'revision',
      'module_id',d->'module_id','version_id',d->'version_id','changed_fields',changed));
  RETURN NEW;
END $$;

CREATE FUNCTION atlas_next.guard_audit_event() RETURNS trigger
LANGUAGE plpgsql SECURITY INVOKER SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
BEGIN
  IF NEW.actor_id<>atlas.context_user_id() OR NEW.actor_role IS DISTINCT FROM atlas_next.current_role()
    OR NEW.organization_id IS DISTINCT FROM atlas.context_organization_id() THEN
    RAISE EXCEPTION 'Audit actor must match the verified context';
  END IF;
  NEW.occurred_at:=clock_timestamp();
  RETURN NEW;
END $$;

-- Helper transactionnel d'intégration, pas une nouvelle route HTTP.
-- p_target est un état autorisé, p_hash est requis uniquement pour submitted.
CREATE FUNCTION atlas_next.transition_version(
  p_org text,p_company text,p_period text,p_module text,p_version text,
  p_expected_revision bigint,p_target text,p_comment text,p_hash text DEFAULT NULL
) RETURNS atlas_next.module_version LANGUAGE plpgsql SECURITY INVOKER
SET search_path=pg_catalog,atlas,atlas_next,pg_temp AS $$
DECLARE v atlas_next.module_version; previous_comment text;
BEGIN
  PERFORM atlas_next.lock_company(p_org,p_company);
  SELECT * INTO v FROM atlas_next.module_version WHERE organization_id=p_org
    AND company_id=p_company AND period_id=p_period AND module_id=p_module AND id=p_version FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Version inaccessible' USING ERRCODE='42501'; END IF;
  IF p_expected_revision IS NULL OR p_expected_revision<1 OR v.revision<>p_expected_revision THEN
    RAISE EXCEPTION 'Expected revision is missing or conflicts with current revision' USING ERRCODE='40001';
  END IF;
  IF p_target=v.status THEN RAISE EXCEPTION 'A transition must change state'; END IF;
  previous_comment:=current_setting('atlas_next.decision_comment',true);
  PERFORM set_config('atlas_next.decision_comment',coalesce(p_comment,''),true);
  UPDATE atlas_next.module_version SET status=p_target,revision=revision+1,
    content_sha256=CASE WHEN p_target='submitted' THEN p_hash ELSE content_sha256 END
    WHERE organization_id=p_org AND company_id=p_company AND period_id=p_period
      AND module_id=p_module AND id=p_version RETURNING * INTO v;
  PERFORM set_config('atlas_next.decision_comment',coalesce(previous_comment,''),true);
  RETURN v;
END $$;

-- Déclencheurs classés : garde d'identité, garde métier, journal.
DO $triggers$
DECLARE t text; mode text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'organization_module','module_permission','fiscal_period','module_version','ui_preference',
    'source_document','version_source','version_dependency','import_batch','balance_line',
    'quality_check','module_section','calculation_run','metric_value','planning_scenario',
    'scenario_value','risk_item','legal_obligation','funding_option','report_artifact','legacy_analysis_binding'
  ] LOOP
    EXECUTE format('CREATE TRIGGER a_row_guard BEFORE INSERT OR UPDATE ON atlas_next.%I
      FOR EACH ROW EXECUTE FUNCTION atlas_next.guard_row()',t);
    EXECUTE format('CREATE TRIGGER no_hard_delete BEFORE DELETE ON atlas_next.%I
      FOR EACH ROW EXECUTE FUNCTION atlas_next.reject_mutation()',t);
    IF t<>'module_version' THEN
      EXECUTE format('CREATE TRIGGER z_audit AFTER INSERT OR UPDATE ON atlas_next.%I
        FOR EACH ROW EXECUTE FUNCTION atlas_next.record_audit_event()',t);
    END IF;
  END LOOP;
  FOREACH t IN ARRAY ARRAY[
    'version_source','version_dependency','import_batch','balance_line','quality_check',
    'module_section','calculation_run','metric_value','planning_scenario','scenario_value',
    'risk_item','legal_obligation','funding_option','legacy_analysis_binding'
  ] LOOP
    mode:=CASE WHEN t IN ('quality_check','calculation_run','metric_value') THEN 'output' ELSE 'input' END;
    EXECUTE format('CREATE TRIGGER b_child_guard BEFORE INSERT OR UPDATE ON atlas_next.%I
      FOR EACH ROW EXECUTE FUNCTION atlas_next.guard_child(%L)',t,mode);
  END LOOP;
  FOREACH t IN ARRAY ARRAY['source_document','calculation_run','report_artifact','legacy_analysis_binding'] LOOP
    EXECUTE format('CREATE TRIGGER immutable_record BEFORE UPDATE ON atlas_next.%I
      FOR EACH ROW EXECUTE FUNCTION atlas_next.reject_mutation()',t);
  END LOOP;
  FOREACH t IN ARRAY ARRAY['version_event','integration_audit_event'] LOOP
    EXECUTE format('CREATE TRIGGER immutable_journal BEFORE UPDATE OR DELETE ON atlas_next.%I
      FOR EACH ROW EXECUTE FUNCTION atlas_next.reject_mutation()',t);
  END LOOP;
END $triggers$;

CREATE TRIGGER b_period_guard BEFORE INSERT OR UPDATE ON atlas_next.fiscal_period
FOR EACH ROW EXECUTE FUNCTION atlas_next.guard_period();
CREATE TRIGGER b_preferences_guard BEFORE INSERT OR UPDATE ON atlas_next.ui_preference
FOR EACH ROW EXECUTE FUNCTION atlas_next.guard_preferences();
CREATE TRIGGER b_version_guard BEFORE INSERT OR UPDATE ON atlas_next.module_version
FOR EACH ROW EXECUTE FUNCTION atlas_next.guard_version();
CREATE TRIGGER z_version_event AFTER INSERT OR UPDATE ON atlas_next.module_version
FOR EACH ROW EXECUTE FUNCTION atlas_next.record_version_event();
CREATE TRIGGER event_guard BEFORE INSERT ON atlas_next.version_event
FOR EACH ROW EXECUTE FUNCTION atlas_next.guard_version_event();
CREATE TRIGGER audit_guard BEFORE INSERT ON atlas_next.integration_audit_event
FOR EACH ROW EXECUTE FUNCTION atlas_next.guard_audit_event();
CREATE TRIGGER b_document_guard BEFORE INSERT ON atlas_next.source_document
FOR EACH ROW EXECUTE FUNCTION atlas_next.guard_object();
CREATE TRIGGER b_artifact_guard BEFORE INSERT ON atlas_next.report_artifact
FOR EACH ROW EXECUTE FUNCTION atlas_next.guard_object();

-- PUBLIC reçoit EXECUTE à la création d'une fonction PostgreSQL : révocation atomique.
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA atlas_next FROM PUBLIC;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA atlas_next TO atlas_app;

-- Fin 03_workflow.sql

-- Début 04_catalog_and_views.sql
-- Référentiels de navigation : leur présence ne déclare pas les moteurs métier livrés.
INSERT INTO atlas_next.module_catalog(module_id,position,label_fr,label_en,label_ar,maturity) VALUES
 ('dossier',1,'Dossier et identité','Company profile','ملف الشركة وهويتها','initial'),
 ('collecte',2,'Collecte des informations','Information collection','جمع المعلومات','initial'),
 ('fiabilisation',3,'Fiabilisation comptable','Accounting reliability','التحقق من موثوقية المحاسبة','initial'),
 ('modele_plan',4,'Business model et business plan','Business model and plan','نموذج الأعمال وخطة العمل','planned'),
 ('strategie',5,'Analyse stratégique','Strategic analysis','التحليل الاستراتيجي','planned'),
 ('retraitements',6,'Retraitements financiers','Financial adjustments','التعديلات المالية','planned'),
 ('analyse_financiere',7,'Analyse financière','Financial analysis','التحليل المالي','initial'),
 ('diagnostic',8,'Diagnostic financier','Financial diagnosis','التشخيص المالي','planned'),
 ('risques',9,'Analyse des risques','Risk analysis','تحليل المخاطر','planned'),
 ('juridique_fiscal',10,'Analyse juridique et fiscale','Legal and tax analysis','التحليل القانوني والضريبي','planned'),
 ('ingenierie',11,'Ingénierie financière','Financial engineering','الهندسة المالية','planned'),
 ('fpa',12,'FP&A et simulations','FP&A and simulations','التخطيط والتحليل المالي والمحاكاة','planned'),
 ('reporting',13,'Reporting et Business Intelligence','Reporting and Business Intelligence','التقارير وذكاء الأعمال','initial');

INSERT INTO atlas_next.schema_meta(key,value) VALUES
 ('extension_version','1.0.0'),
 ('baseline_alembic_revision','0002_reversible_management'),
 ('minimum_postgresql_version','16'),
 ('installation_mode','manual_preproduction_proposal'),
 ('runtime_status','API and business engines must be integrated separately');

-- Exécution sous les droits de l'appelant : ne pas créer de vue contournant la RLS.
CREATE VIEW atlas_next.workflow_event WITH (security_invoker=true) AS
SELECT id,organization_id,company_id,period_id,module_id,version_id,
  revision,content_revision,from_status,to_status,actor_id,actor_role,
  occurred_at,comment,content_sha256
FROM atlas_next.version_event WHERE event_kind='state_changed';

-- Toutes les publications sont conservées. Le backend DOIT sélectionner version_id.
-- Ne jamais agréger différentes versions d'un même dossier dans un même total.
CREATE VIEW atlas_next.published_reporting_metrics WITH (security_invoker=true) AS
SELECT m.organization_id,m.company_id,m.period_id,m.version_id,v.version_no,
  v.content_sha256,v.published_at,m.metric_code,m.as_of,m.value,m.value_status,
  m.missing_reason,m.unit,m.currency,m.method_version
FROM atlas_next.metric_value m
JOIN atlas_next.module_version v ON v.organization_id=m.organization_id
  AND v.company_id=m.company_id AND v.period_id=m.period_id
  AND v.module_id=m.module_id AND v.id=m.version_id
WHERE m.module_id='reporting' AND m.is_active AND v.status='published';

CREATE VIEW atlas_next.effective_module_access WITH (security_invoker=true) AS
SELECT p.organization_id,p.company_id,p.module_id,
  array_agg(p.action ORDER BY p.action) AS allowed_actions
FROM atlas_next.module_permission p
WHERE p.user_id=atlas.context_user_id() AND p.active
  AND atlas_next.module_allowed(p.organization_id,p.company_id,p.module_id,p.action)
GROUP BY p.organization_id,p.company_id,p.module_id;

GRANT SELECT ON atlas_next.workflow_event,atlas_next.published_reporting_metrics,
  atlas_next.effective_module_access TO atlas_app;

-- Contrôle de structure atomique : une installation incomplète annule le lot.
DO $verify$
DECLARE expected_count integer:=23; actual_count integer; unsafe_count integer;
BEGIN
  SELECT count(*) INTO actual_count FROM pg_class c
    JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='atlas_next' AND c.relkind='r'
      AND c.relname NOT IN ('schema_meta','module_catalog')
      AND c.relrowsecurity AND c.relforcerowsecurity;
  IF actual_count<>expected_count THEN
    RAISE EXCEPTION 'Expected % protected tables; found %',expected_count,actual_count;
  END IF;
  SELECT count(*) INTO unsafe_count FROM pg_class c
    JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='atlas_next' AND c.relkind='r'
      AND (pg_get_userbyid(c.relowner)='atlas_app'
        OR pg_has_role('atlas_app',c.relowner,'MEMBER'));
  IF unsafe_count<>0 THEN RAISE EXCEPTION 'Runtime must not own extension tables'; END IF;
  IF (SELECT count(*) FROM atlas_next.module_catalog)<>13 THEN
    RAISE EXCEPTION 'Module catalog incomplete';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='atlas_next' AND p.prosecdef) THEN
    RAISE EXCEPTION 'Unexpected SECURITY DEFINER function';
  END IF;
END $verify$;

-- Fin 04_catalog_and_views.sql

COMMIT;
