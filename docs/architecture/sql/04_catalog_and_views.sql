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
