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
