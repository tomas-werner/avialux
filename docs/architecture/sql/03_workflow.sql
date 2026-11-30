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
