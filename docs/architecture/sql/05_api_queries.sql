-- EXEMPLES : hors installation. Ce fichier définit seulement des requêtes préparées.
-- Aucun EXECUTE métier n'est lancé. Utiliser une connexion de test si vous le chargez.
-- En FastAPI/psycopg, reprendre les requêtes avec des paramètres liés, pas par concaténation.
-- Le contexte vient de la session backend vérifiée, JAMAIS de valeurs libres du navigateur.
-- Transaction obligatoire ; acquérir atlas_next.lock_company(org,company) avant tout verrou de ligne.

PREPARE atlas_periods(text,text) AS
SELECT id,label,start_date,end_date,kind,currency,status,revision
FROM atlas_next.fiscal_period WHERE organization_id=$1 AND company_id=$2
ORDER BY start_date DESC;

-- Direction : création de période. created_by/updated_by sont fixés par le trigger.
PREPARE atlas_create_period(text,text,text,date,date,text,text) AS
INSERT INTO atlas_next.fiscal_period
  (organization_id,company_id,label,start_date,end_date,kind,currency)
VALUES ($1,$2,$3,$4,$5,$6,$7)
RETURNING id,revision;

PREPARE atlas_read_preferences(text) AS
SELECT id,revision,schema_version,preferences,theme,locale
FROM atlas_next.ui_preference
WHERE organization_id=$1 AND user_id=atlas.context_user_id();

-- Création distincte de la mise à jour pour ne pas écraser une révision concurrente.
PREPARE atlas_create_preferences(text,jsonb,text,text) AS
INSERT INTO atlas_next.ui_preference
  (organization_id,user_id,schema_version,preferences,theme,locale)
VALUES ($1,atlas.context_user_id(),1,$2,$3,$4)
RETURNING id,revision,preferences,theme,locale;

PREPARE atlas_update_preferences(text,bigint,jsonb,text,text) AS
UPDATE atlas_next.ui_preference SET preferences=$3,theme=$4,locale=$5,revision=revision+1
WHERE organization_id=$1 AND user_id=atlas.context_user_id() AND revision=$2
RETURNING id,revision,preferences,theme,locale;
-- Aucune ligne retournée : conflit, absence ou refus ; résoudre côté API, ne pas écraser.

PREPARE atlas_version_for_update(text,text,text,text,text,bigint) AS
SELECT id,revision,content_revision,status FROM atlas_next.module_version
WHERE organization_id=$1 AND company_id=$2 AND period_id=$3 AND module_id=$4
  AND id=$5 AND revision=$6 FOR UPDATE;

-- Exemple de section qualitative, après vérification de la version ci-dessus.
PREPARE atlas_add_section(text,text,text,text,text,text,text,text,jsonb) AS
INSERT INTO atlas_next.module_section
  (organization_id,company_id,period_id,module_id,version_id,section_code,title,narrative,payload)
VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)
RETURNING id,revision;

PREPARE atlas_update_section(text,text,text,text,text,text,bigint,text,text,jsonb) AS
UPDATE atlas_next.module_section SET title=$8,narrative=$9,payload=$10,revision=revision+1
WHERE organization_id=$1 AND company_id=$2 AND period_id=$3 AND module_id=$4
  AND version_id=$5 AND id=$6 AND revision=$7
RETURNING id,revision;

-- Suppression réversible d'une section dans un brouillon.
PREPARE atlas_deactivate_section(text,text,text,text,text,text,bigint) AS
UPDATE atlas_next.module_section SET is_active=false,revision=revision+1
WHERE organization_id=$1 AND company_id=$2 AND period_id=$3 AND module_id=$4
  AND version_id=$5 AND id=$6 AND revision=$7
RETURNING id,revision;

-- Renvoyer ensuite cette révision au frontend : le lot a pu modifier plusieurs lignes.
PREPARE atlas_final_version(text,text,text,text,text) AS
SELECT id,version_no,revision,content_revision,status,content_sha256
FROM atlas_next.module_version
WHERE organization_id=$1 AND company_id=$2 AND period_id=$3 AND module_id=$4 AND id=$5;

-- L'état et le rôle sont contrôlés dans la fonction, ainsi que expected_revision.
-- Empreinte requise pour submitted, NULL pour les autres transitions.
PREPARE atlas_transition(text,text,text,text,text,bigint,text,text,text) AS
SELECT * FROM atlas_next.transition_version($1,$2,$3,$4,$5,$6,$7,$8,$9);

PREPARE atlas_published_metrics(text,text,text,text) AS
SELECT metric_code,as_of,value,value_status,missing_reason,unit,currency,method_version,
  version_no,content_sha256,published_at
FROM atlas_next.published_reporting_metrics
WHERE organization_id=$1 AND company_id=$2 AND period_id=$3 AND version_id=$4
ORDER BY metric_code,as_of;

-- Aucun jeton signé ni URL publique n'est conservé ici.
-- Vérifier l'identité et les permissions à nouveau avant de servir le fichier.
PREPARE atlas_authorized_artifact(text,text,text,text,text) AS
SELECT id,format,locale,object_key,file_sha256,size_bytes,media_type,content_sha256
FROM atlas_next.report_artifact
WHERE organization_id=$1 AND company_id=$2 AND period_id=$3 AND version_id=$4 AND id=$5;
