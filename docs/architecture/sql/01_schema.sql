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

