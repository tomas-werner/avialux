BEGIN;

CREATE TABLE alembic_version (
    version_num VARCHAR(32) NOT NULL, 
    CONSTRAINT alembic_version_pkc PRIMARY KEY (version_num)
);

-- Running upgrade  -> 0001_first_path

CREATE SCHEMA IF NOT EXISTS atlas;

REVOKE CREATE ON SCHEMA atlas FROM PUBLIC;

CREATE TABLE atlas.organization (
    id VARCHAR(36) NOT NULL, 
    name VARCHAR(200) NOT NULL, 
    PRIMARY KEY (id)
);

CREATE TABLE atlas.app_user (
    id VARCHAR(36) NOT NULL, 
    name VARCHAR(120) NOT NULL, 
    persona VARCHAR(40) NOT NULL, 
    active BOOLEAN NOT NULL, 
    PRIMARY KEY (id), 
    UNIQUE (persona)
);

CREATE TABLE atlas.organization_membership (
    organization_id VARCHAR(36) NOT NULL, 
    user_id VARCHAR(36) NOT NULL, 
    role VARCHAR(20) NOT NULL, 
    active BOOLEAN NOT NULL, 
    PRIMARY KEY (organization_id, user_id), 
    CONSTRAINT membership_role CHECK (role IN ('analyst','reviewer','director','associate')), 
    FOREIGN KEY(organization_id) REFERENCES atlas.organization (id), 
    FOREIGN KEY(user_id) REFERENCES atlas.app_user (id)
);

CREATE TABLE atlas.company (
    id VARCHAR(36) NOT NULL, 
    organization_id VARCHAR(36) NOT NULL, 
    code VARCHAR(30) NOT NULL, 
    name VARCHAR(200) NOT NULL, 
    sector VARCHAR(120) NOT NULL, 
    city VARCHAR(80) NOT NULL, 
    currency VARCHAR(3) NOT NULL, 
    fiscal_year INTEGER NOT NULL, 
    PRIMARY KEY (id), 
    CONSTRAINT company_organization_id_unique UNIQUE (organization_id, id), 
    CONSTRAINT company_organization_code_unique UNIQUE (organization_id, code), 
    FOREIGN KEY(organization_id) REFERENCES atlas.organization (id)
);

CREATE TABLE atlas.company_access (
    organization_id VARCHAR(36) NOT NULL, 
    company_id VARCHAR(36) NOT NULL, 
    user_id VARCHAR(36) NOT NULL, 
    PRIMARY KEY (organization_id, company_id, user_id), 
    FOREIGN KEY(organization_id, company_id) REFERENCES atlas.company (organization_id, id), 
    FOREIGN KEY(organization_id, user_id) REFERENCES atlas.organization_membership (organization_id, user_id)
);

CREATE TABLE atlas.web_session (
    token_hash VARCHAR(64) NOT NULL, 
    user_id VARCHAR(36) NOT NULL, 
    organization_id VARCHAR(36) NOT NULL, 
    csrf_token VARCHAR(80) NOT NULL, 
    created_at TIMESTAMP WITH TIME ZONE NOT NULL, 
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL, 
    PRIMARY KEY (token_hash), 
    FOREIGN KEY(organization_id, user_id) REFERENCES atlas.organization_membership (organization_id, user_id)
);

CREATE TABLE atlas.analysis (
    id VARCHAR(36) NOT NULL, 
    organization_id VARCHAR(36) NOT NULL, 
    company_id VARCHAR(36) NOT NULL, 
    status VARCHAR(20) NOT NULL, 
    revision INTEGER NOT NULL, 
    prepared_by VARCHAR(36) NOT NULL, 
    reviewed_by VARCHAR(36), 
    approved_by VARCHAR(36), 
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL, 
    source_filename VARCHAR(255) NOT NULL, 
    source_sha256 VARCHAR(64) NOT NULL, 
    rows JSON NOT NULL, 
    checks JSON NOT NULL, 
    metrics JSON NOT NULL, 
    PRIMARY KEY (id), 
    FOREIGN KEY(organization_id, company_id) REFERENCES atlas.company (organization_id, id), 
    FOREIGN KEY(organization_id, prepared_by) REFERENCES atlas.organization_membership (organization_id, user_id), 
    FOREIGN KEY(organization_id, reviewed_by) REFERENCES atlas.organization_membership (organization_id, user_id), 
    FOREIGN KEY(organization_id, approved_by) REFERENCES atlas.organization_membership (organization_id, user_id), 
    CONSTRAINT one_current_analysis_per_company UNIQUE (organization_id, company_id), 
    CONSTRAINT analysis_organization_id_unique UNIQUE (organization_id, id), 
    CONSTRAINT analysis_status CHECK (status IN ('draft','submitted','reviewed','approved','published')), 
    CONSTRAINT analysis_positive_revision CHECK (revision >= 1), 
    CONSTRAINT independent_review CHECK (reviewed_by IS NULL OR reviewed_by <> prepared_by), 
    CONSTRAINT independent_approval CHECK (approved_by IS NULL OR approved_by <> prepared_by), 
    CONSTRAINT independent_final_approval CHECK (approved_by IS NULL OR reviewed_by IS NULL OR approved_by <> reviewed_by), 
    CONSTRAINT review_required CHECK (status IN ('draft','submitted') OR reviewed_by IS NOT NULL), 
    CONSTRAINT approval_required CHECK (status NOT IN ('approved','published') OR approved_by IS NOT NULL)
);

CREATE TABLE atlas.audit_event (
    id VARCHAR(36) NOT NULL, 
    organization_id VARCHAR(36) NOT NULL, 
    company_id VARCHAR(36) NOT NULL, 
    analysis_id VARCHAR(36) NOT NULL, 
    actor_id VARCHAR(36) NOT NULL, 
    actor VARCHAR(120) NOT NULL, 
    action VARCHAR(40) NOT NULL, 
    comment TEXT NOT NULL, 
    at TIMESTAMP WITH TIME ZONE NOT NULL, 
    details JSON NOT NULL, 
    PRIMARY KEY (id), 
    FOREIGN KEY(organization_id, company_id) REFERENCES atlas.company (organization_id, id), 
    FOREIGN KEY(organization_id, analysis_id) REFERENCES atlas.analysis (organization_id, id), 
    FOREIGN KEY(organization_id, actor_id) REFERENCES atlas.organization_membership (organization_id, user_id)
);

CREATE INDEX ix_audit_event_organization_id ON atlas.audit_event (organization_id);

CREATE FUNCTION atlas.context_organization_id() RETURNS text LANGUAGE sql STABLE
AS $$ SELECT nullif(current_setting('atlas.organization_id', true), '') $$;
CREATE FUNCTION atlas.context_user_id() RETURNS text LANGUAGE sql STABLE
AS $$ SELECT nullif(current_setting('atlas.user_id', true), '') $$;
REVOKE ALL ON FUNCTION atlas.context_organization_id() FROM PUBLIC;
REVOKE ALL ON FUNCTION atlas.context_user_id() FROM PUBLIC;

ALTER TABLE atlas.organization ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.organization_membership ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.company_access ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.company ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.analysis ENABLE ROW LEVEL SECURITY;
ALTER TABLE atlas.audit_event ENABLE ROW LEVEL SECURITY;

CREATE POLICY organization_scope ON atlas.organization FOR SELECT
USING (id = atlas.context_organization_id());
CREATE POLICY membership_scope ON atlas.organization_membership FOR SELECT
USING (organization_id = atlas.context_organization_id() AND user_id = atlas.context_user_id() AND active);
CREATE POLICY assignment_scope ON atlas.company_access FOR SELECT
USING (organization_id = atlas.context_organization_id() AND user_id = atlas.context_user_id() AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m
  WHERE m.organization_id=company_access.organization_id AND m.user_id=atlas.context_user_id() AND m.active
));
CREATE POLICY company_scope ON atlas.company FOR SELECT
USING (organization_id = atlas.context_organization_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a
  WHERE a.organization_id=company.organization_id AND a.company_id=company.id AND a.user_id=atlas.context_user_id()
));
CREATE POLICY analysis_read ON atlas.analysis FOR SELECT
USING (organization_id = atlas.context_organization_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a
  WHERE a.organization_id=analysis.organization_id AND a.company_id=analysis.company_id AND a.user_id=atlas.context_user_id()
) AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m
  WHERE m.organization_id=analysis.organization_id AND m.user_id=atlas.context_user_id()
    AND m.active AND (m.role <> 'associate' OR analysis.status='published')
));
CREATE POLICY analysis_insert ON atlas.analysis FOR INSERT
WITH CHECK (organization_id = atlas.context_organization_id() AND prepared_by=atlas.context_user_id() AND status='draft' AND EXISTS (
  SELECT 1 FROM atlas.company_access a WHERE a.organization_id=analysis.organization_id AND a.company_id=analysis.company_id AND a.user_id=atlas.context_user_id()
) AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m WHERE m.organization_id=analysis.organization_id AND m.user_id=atlas.context_user_id() AND m.active AND m.role='analyst'
));
CREATE POLICY analysis_update ON atlas.analysis FOR UPDATE
USING (organization_id = atlas.context_organization_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a WHERE a.organization_id=analysis.organization_id AND a.company_id=analysis.company_id AND a.user_id=atlas.context_user_id()
) AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m WHERE m.organization_id=analysis.organization_id AND m.user_id=atlas.context_user_id() AND m.active AND m.role IN ('analyst','reviewer','director')
))
WITH CHECK (organization_id = atlas.context_organization_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a WHERE a.organization_id=analysis.organization_id AND a.company_id=analysis.company_id AND a.user_id=atlas.context_user_id()
));
CREATE POLICY audit_read ON atlas.audit_event FOR SELECT
USING (organization_id = atlas.context_organization_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a WHERE a.organization_id=audit_event.organization_id AND a.company_id=audit_event.company_id AND a.user_id=atlas.context_user_id()
) AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m WHERE m.organization_id=audit_event.organization_id AND m.user_id=atlas.context_user_id() AND m.active AND m.role <> 'associate'
));
CREATE POLICY audit_append ON atlas.audit_event FOR INSERT
WITH CHECK (organization_id = atlas.context_organization_id() AND actor_id=atlas.context_user_id() AND EXISTS (
  SELECT 1 FROM atlas.company_access a WHERE a.organization_id=audit_event.organization_id AND a.company_id=audit_event.company_id AND a.user_id=atlas.context_user_id()
));

CREATE FUNCTION atlas.protect_analysis_version() RETURNS trigger LANGUAGE plpgsql
SET search_path = pg_catalog, atlas, pg_temp AS $$
BEGIN
  IF NEW.revision <> OLD.revision + 1 THEN
    RAISE EXCEPTION 'Analysis updates must increment revision exactly once';
  END IF;
  IF OLD.status='published' THEN
    RAISE EXCEPTION 'Published analysis is immutable';
  END IF;
  IF OLD.status='approved' THEN
    IF NEW.status <> 'published' OR
       (to_jsonb(NEW) - 'status' - 'revision' - 'updated_at') IS DISTINCT FROM
       (to_jsonb(OLD) - 'status' - 'revision' - 'updated_at') THEN
      RAISE EXCEPTION 'Approved payload is immutable; only publication is allowed';
    END IF;
  END IF;
  RETURN NEW;
END; $$;
REVOKE ALL ON FUNCTION atlas.protect_analysis_version() FROM PUBLIC;
CREATE TRIGGER protect_analysis_version BEFORE UPDATE ON atlas.analysis
FOR EACH ROW EXECUTE FUNCTION atlas.protect_analysis_version();

DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='atlas_app') THEN
    GRANT USAGE ON SCHEMA atlas TO atlas_app;
    GRANT SELECT ON atlas.organization, atlas.app_user, atlas.organization_membership, atlas.company, atlas.company_access TO atlas_app;
    GRANT SELECT, INSERT, UPDATE, DELETE ON atlas.web_session TO atlas_app;
    GRANT SELECT, INSERT, UPDATE ON atlas.analysis TO atlas_app;
    GRANT SELECT, INSERT ON atlas.audit_event TO atlas_app;
    GRANT EXECUTE ON FUNCTION atlas.context_organization_id(), atlas.context_user_id(), atlas.protect_analysis_version() TO atlas_app;
  END IF;
END; $$;;

INSERT INTO alembic_version (version_num) VALUES ('0001_first_path') RETURNING alembic_version.version_num;

-- Running upgrade 0001_first_path -> 0002_reversible_management

ALTER TABLE atlas.company ADD COLUMN revision INTEGER DEFAULT 1 NOT NULL;

ALTER TABLE atlas.company ADD COLUMN is_active BOOLEAN DEFAULT true NOT NULL;

ALTER TABLE atlas.company ADD COLUMN deleted_at TIMESTAMP WITH TIME ZONE;

ALTER TABLE atlas.company ADD COLUMN updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP NOT NULL;

ALTER TABLE atlas.audit_event ALTER COLUMN analysis_id DROP NOT NULL;

CREATE TABLE atlas.dossier_item (
    id VARCHAR(36) NOT NULL, 
    organization_id VARCHAR(36) NOT NULL, 
    company_id VARCHAR(36) NOT NULL, 
    module_id VARCHAR(30) NOT NULL, 
    title VARCHAR(200) NOT NULL, 
    description TEXT NOT NULL, 
    kind VARCHAR(20) NOT NULL, 
    status VARCHAR(20) NOT NULL, 
    is_active BOOLEAN NOT NULL, 
    revision INTEGER NOT NULL, 
    deleted_at TIMESTAMP WITH TIME ZONE, 
    created_by VARCHAR(36) NOT NULL, 
    updated_by VARCHAR(36) NOT NULL, 
    created_at TIMESTAMP WITH TIME ZONE NOT NULL, 
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL, 
    PRIMARY KEY (id), 
    FOREIGN KEY(organization_id, company_id) REFERENCES atlas.company (organization_id, id), 
    FOREIGN KEY(organization_id, created_by) REFERENCES atlas.organization_membership (organization_id, user_id), 
    FOREIGN KEY(organization_id, updated_by) REFERENCES atlas.organization_membership (organization_id, user_id), 
    CONSTRAINT dossier_item_positive_revision CHECK (revision >= 1), 
    CONSTRAINT dossier_item_kind CHECK (kind IN ('note','task','assumption')), 
    CONSTRAINT dossier_item_status CHECK (status IN ('todo','in_progress','done')), 
    CONSTRAINT dossier_item_module CHECK (module_id IN ('dossier','collecte','fiabilisation','modele_plan','strategie','retraitements','analyse_financiere','diagnostic','risques','juridique_fiscal','ingenierie','fpa','reporting'))
);

CREATE INDEX ix_atlas_dossier_item_organization_id ON atlas.dossier_item (organization_id);

CREATE INDEX ix_atlas_dossier_item_company_id ON atlas.dossier_item (company_id);

CREATE FUNCTION atlas.context_role() RETURNS text LANGUAGE sql STABLE
AS $$ SELECT nullif(current_setting('atlas.role', true), '') $$;

REVOKE ALL ON FUNCTION atlas.context_role() FROM PUBLIC;

DROP POLICY membership_scope ON atlas.organization_membership;

CREATE POLICY membership_scope ON atlas.organization_membership FOR SELECT
USING (organization_id=atlas.context_organization_id() AND active
  AND (user_id=atlas.context_user_id() OR atlas.context_role()='director'));

CREATE POLICY company_insert ON atlas.company FOR INSERT
WITH CHECK (organization_id=atlas.context_organization_id() AND atlas.context_role()='director');

CREATE POLICY company_update ON atlas.company FOR UPDATE
USING (organization_id=atlas.context_organization_id() AND atlas.context_role()='director' AND EXISTS (
  SELECT 1 FROM atlas.company_access a
  WHERE a.organization_id=company.organization_id AND a.company_id=company.id AND a.user_id=atlas.context_user_id()
))
WITH CHECK (organization_id=atlas.context_organization_id() AND atlas.context_role()='director');

CREATE POLICY assignment_insert ON atlas.company_access FOR INSERT
WITH CHECK (organization_id=atlas.context_organization_id() AND atlas.context_role()='director' AND EXISTS (
  SELECT 1 FROM atlas.organization_membership m JOIN atlas.app_user u ON u.id=m.user_id
  WHERE m.organization_id=company_access.organization_id AND m.user_id=company_access.user_id AND m.active AND u.active
));

ALTER TABLE atlas.dossier_item ENABLE ROW LEVEL SECURITY;

CREATE POLICY dossier_item_read ON atlas.dossier_item FOR SELECT
USING (organization_id=atlas.context_organization_id() AND atlas.context_role() IN ('analyst','reviewer','director') AND EXISTS (
  SELECT 1 FROM atlas.company_access a
  WHERE a.organization_id=dossier_item.organization_id AND a.company_id=dossier_item.company_id AND a.user_id=atlas.context_user_id()
));

CREATE POLICY dossier_item_insert ON atlas.dossier_item FOR INSERT WITH CHECK (organization_id=atlas.context_organization_id()
AND atlas.context_role() IN ('analyst','director')
AND EXISTS (
  SELECT 1 FROM atlas.company c
  WHERE c.organization_id=dossier_item.organization_id AND c.id=dossier_item.company_id
    AND c.is_active AND c.deleted_at IS NULL
)
AND NOT EXISTS (
  SELECT 1 FROM atlas.analysis a
  WHERE a.organization_id=dossier_item.organization_id AND a.company_id=dossier_item.company_id AND a.status <> 'draft'
) AND created_by=atlas.context_user_id() AND updated_by=atlas.context_user_id() AND deleted_at IS NULL);

CREATE POLICY dossier_item_update ON atlas.dossier_item FOR UPDATE USING (organization_id=atlas.context_organization_id()
AND atlas.context_role() IN ('analyst','director')
AND EXISTS (
  SELECT 1 FROM atlas.company c
  WHERE c.organization_id=dossier_item.organization_id AND c.id=dossier_item.company_id
    AND c.is_active AND c.deleted_at IS NULL
)
AND NOT EXISTS (
  SELECT 1 FROM atlas.analysis a
  WHERE a.organization_id=dossier_item.organization_id AND a.company_id=dossier_item.company_id AND a.status <> 'draft'
)) WITH CHECK (organization_id=atlas.context_organization_id()
AND atlas.context_role() IN ('analyst','director')
AND EXISTS (
  SELECT 1 FROM atlas.company c
  WHERE c.organization_id=dossier_item.organization_id AND c.id=dossier_item.company_id
    AND c.is_active AND c.deleted_at IS NULL
)
AND NOT EXISTS (
  SELECT 1 FROM atlas.analysis a
  WHERE a.organization_id=dossier_item.organization_id AND a.company_id=dossier_item.company_id AND a.status <> 'draft'
) AND updated_by=atlas.context_user_id());

CREATE FUNCTION atlas.protect_company_identity() RETURNS trigger LANGUAGE plpgsql
SET search_path=pg_catalog,atlas,pg_temp AS $$
BEGIN
  IF NEW.revision <> OLD.revision + 1 THEN
    RAISE EXCEPTION 'Company updates must increment revision exactly once';
  END IF;
  IF ROW(NEW.id, NEW.organization_id, NEW.code, NEW.fiscal_year, NEW.currency)
     IS DISTINCT FROM ROW(OLD.id, OLD.organization_id, OLD.code, OLD.fiscal_year, OLD.currency) THEN
    RAISE EXCEPTION 'Company identifiers, code, fiscal year and currency are immutable';
  END IF;
  IF ROW(NEW.name, NEW.sector, NEW.city) IS DISTINCT FROM ROW(OLD.name, OLD.sector, OLD.city)
     AND EXISTS (SELECT 1 FROM atlas.analysis a WHERE a.organization_id=OLD.organization_id AND a.company_id=OLD.id AND a.status <> 'draft') THEN
    RAISE EXCEPTION 'Company presentation is frozen after submission';
  END IF;
  RETURN NEW;
END; $$;

REVOKE ALL ON FUNCTION atlas.protect_company_identity() FROM PUBLIC;

CREATE TRIGGER protect_company_identity BEFORE UPDATE ON atlas.company FOR EACH ROW EXECUTE FUNCTION atlas.protect_company_identity();

CREATE FUNCTION atlas.protect_dossier_item_identity() RETURNS trigger LANGUAGE plpgsql
SET search_path=pg_catalog,atlas,pg_temp AS $$
BEGIN
  IF NEW.revision <> OLD.revision + 1 THEN
    RAISE EXCEPTION 'Dossier item updates must increment revision exactly once';
  END IF;
  IF ROW(NEW.id, NEW.organization_id, NEW.company_id, NEW.module_id, NEW.created_by, NEW.created_at)
     IS DISTINCT FROM ROW(OLD.id, OLD.organization_id, OLD.company_id, OLD.module_id, OLD.created_by, OLD.created_at) THEN
    RAISE EXCEPTION 'Dossier item identity and creator are immutable';
  END IF;
  RETURN NEW;
END; $$;

REVOKE ALL ON FUNCTION atlas.protect_dossier_item_identity() FROM PUBLIC;

CREATE TRIGGER protect_dossier_item_identity BEFORE UPDATE ON atlas.dossier_item FOR EACH ROW EXECUTE FUNCTION atlas.protect_dossier_item_identity();

DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='atlas_app') THEN
    GRANT INSERT, UPDATE ON atlas.company TO atlas_app;
    GRANT INSERT ON atlas.company_access TO atlas_app;
    GRANT SELECT, INSERT, UPDATE ON atlas.dossier_item TO atlas_app;
    GRANT EXECUTE ON FUNCTION atlas.context_role(), atlas.protect_company_identity(), atlas.protect_dossier_item_identity() TO atlas_app;
  END IF;
END; $$;

UPDATE alembic_version SET version_num='0002_reversible_management' WHERE alembic_version.version_num = '0001_first_path';

COMMIT;

