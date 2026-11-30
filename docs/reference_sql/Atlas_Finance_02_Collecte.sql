/* ATLAS FINANCE | Migration 02 - Financial Data Center | PostgreSQL 15+
   Installer APRES Atlas_Finance_Cahier_des_charges.sql (schema atlas v1.0).
   Exécution unique, transaction atomique, UTF-8. Pas de données financières fictives.
   Catalogue général adaptable : P1/P2/P3 = priorités internes, pas obligations légales.
   Une collecte par société/exercice/point, y compris la revue annuelle des données stables.
   Les documents restent dans atlas.document et le stockage privé existant.
   Les données comptables structurées restent dans les tables du module comptable.
   API : ne pas exposer PostgreSQL au navigateur ; authentification OIDC,
   SET LOCAL atlas.user_id après authentification, rôle SQL non-owner sans BYPASSRLS.
   Voir instructions de déploiement et recette en fin de fichier. */
BEGIN;
SET LOCAL search_path = atlas, pg_catalog;

CREATE TYPE collection_status AS ENUM
 ('a_collecter','demande','en_cours','recu','incomplet','non_conforme','soumis','valide','non_applicable');
CREATE TABLE collection_categories (
 category_code text PRIMARY KEY,
 label text NOT NULL,
 sort_order integer NOT NULL UNIQUE CHECK(sort_order>0),
 active boolean NOT NULL DEFAULT true
);
CREATE TABLE collection_items (
 item_code text PRIMARY KEY,
 category_code text NOT NULL REFERENCES collection_categories,
 label text NOT NULL,
 priority smallint NOT NULL CHECK(priority BETWEEN 1 AND 3),
 sort_order integer NOT NULL CHECK(sort_order>0),
 evidence_expected text NOT NULL DEFAULT 'Document, extraction ou note sourcée selon la nature du point',
 applicability_note text NOT NULL DEFAULT 'À adapter à l’activité, au régime et à l’exercice ; N/A motivé et validé.',
 active boolean NOT NULL DEFAULT true,
 UNIQUE(category_code,sort_order)
);
CREATE TABLE collection_records (
 collection_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL,
 fiscal_year integer NOT NULL,
 item_code text NOT NULL REFERENCES collection_items,
 priority smallint NOT NULL CHECK(priority BETWEEN 1 AND 3),
 status collection_status NOT NULL DEFAULT 'a_collecter',
 responsible_id bigint REFERENCES app_user,
 source_id bigint REFERENCES source_reference,
 source_note text,
 evidence_note text,
 collected_value jsonb, -- facultatif : valeur qualitative ou référence à une extraction; NULL = inconnu
 as_of_date date,
 request_date date,
 received_date date,
 due_date date,
 applicability_reason text,
 comments text,
 confidentiality_level text NOT NULL DEFAULT 'confidential' CHECK(confidentiality_level IN ('internal','confidential','restricted')),
 completeness smallint CHECK(completeness BETWEEN 0 AND 100),
 accuracy smallint CHECK(accuracy BETWEEN 0 AND 100),
 consistency smallint CHECK(consistency BETWEEN 0 AND 100),
 timeliness smallint CHECK(timeliness BETWEEN 0 AND 100),
 source_reliability smallint CHECK(source_reliability BETWEEN 0 AND 100),
 traceability smallint CHECK(traceability BETWEEN 0 AND 100),
 quality_score numeric(5,2) GENERATED ALWAYS AS
 (completeness*0.25+accuracy*0.25+consistency*0.20+timeliness*0.10+source_reliability*0.10+traceability*0.10) STORED,
 submitted_by bigint REFERENCES app_user,
 submitted_at timestamptz,
 validated_by bigint REFERENCES app_user,
 validated_at timestamptz,
 validation_note text,
 row_version integer NOT NULL DEFAULT 1 CHECK(row_version>0),
 created_at timestamptz NOT NULL DEFAULT now(),
 updated_at timestamptz NOT NULL DEFAULT now(),
 FOREIGN KEY(company_code,fiscal_year) REFERENCES fiscal_period(company_code,fiscal_year),
 UNIQUE(company_code,fiscal_year,item_code),
 UNIQUE(company_code,fiscal_year,collection_id),
 CHECK(received_date IS NULL OR request_date IS NULL OR received_date>=request_date),
 CHECK(due_date IS NULL OR request_date IS NULL OR due_date>=request_date),
 CHECK(status NOT IN ('valide','non_applicable') OR (validated_by IS NOT NULL AND validated_at IS NOT NULL)),
 CHECK(status <> 'non_applicable' OR nullif(btrim(applicability_reason),'') IS NOT NULL)
);
CREATE TABLE collection_documents (
 company_code text NOT NULL, fiscal_year integer NOT NULL, collection_id bigint NOT NULL,
 document_id bigint NOT NULL, evidence_location text, notes text,
 linked_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(collection_id,document_id),
 FOREIGN KEY(company_code,fiscal_year,collection_id) REFERENCES collection_records(company_code,fiscal_year,collection_id),
 FOREIGN KEY(company_code,document_id) REFERENCES document(company_code,document_id)
);
CREATE TABLE collection_requests (
 request_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year integer NOT NULL, collection_id bigint NOT NULL,
 recipient_name text NOT NULL, recipient_contact text, requested_by bigint REFERENCES app_user,
 requested_at timestamptz NOT NULL DEFAULT now(), due_date date,
 status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','partial','received','closed','cancelled')),
 last_reminder_at timestamptz, reminder_count integer NOT NULL DEFAULT 0 CHECK(reminder_count>=0),
 closed_at timestamptz, notes text,
 FOREIGN KEY(company_code,fiscal_year,collection_id) REFERENCES collection_records(company_code,fiscal_year,collection_id)
);
CREATE TABLE collection_anomalies (
 anomaly_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year integer NOT NULL, collection_id bigint NOT NULL,
 title text NOT NULL, description text NOT NULL,
 severity severity NOT NULL DEFAULT 'moderate', blocking boolean NOT NULL DEFAULT false,
 status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','in_progress','resolved')),
 owner_id bigint REFERENCES app_user, due_date date,
 detected_at timestamptz NOT NULL DEFAULT now(), resolved_at timestamptz,
 resolution_note text,
 FOREIGN KEY(company_code,fiscal_year,collection_id) REFERENCES collection_records(company_code,fiscal_year,collection_id),
 CHECK(status<>'resolved' OR (resolved_at IS NOT NULL AND nullif(btrim(resolution_note),'') IS NOT NULL))
);
CREATE TABLE collection_comments (
 comment_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 company_code text NOT NULL, fiscal_year integer NOT NULL, collection_id bigint NOT NULL,
 author_id bigint NOT NULL REFERENCES app_user, body text NOT NULL CHECK(length(btrim(body))>0),
 created_at timestamptz NOT NULL DEFAULT now(),
 FOREIGN KEY(company_code,fiscal_year,collection_id) REFERENCES collection_records(company_code,fiscal_year,collection_id)
);

-- Role de validation distinct de la simple saisie.
CREATE FUNCTION collection_can_review(code text) RETURNS boolean
 LANGUAGE sql STABLE SECURITY DEFINER SET search_path=atlas,pg_catalog AS $$
 SELECT EXISTS(SELECT 1 FROM company_access a JOIN app_user u USING(user_id)
 WHERE a.company_code=code AND a.user_id=actor_id() AND u.active AND a.role IN ('reviewer','admin'))
$$;

-- Les modifications des éléments associés sont sérialisées avec la validation.
CREATE FUNCTION collection_guard_child() RETURNS trigger LANGUAGE plpgsql
 SET search_path=atlas,pg_catalog AS $$
DECLARE rec collection_records%ROWTYPE; cid bigint;
BEGIN
 IF TG_OP='UPDATE' AND (NEW.company_code,NEW.fiscal_year,NEW.collection_id) IS DISTINCT FROM (OLD.company_code,OLD.fiscal_year,OLD.collection_id) THEN
   RAISE EXCEPTION 'Déplacement de preuve ou anomalie interdit';
 END IF;
 IF TG_OP='DELETE' THEN cid:=OLD.collection_id; ELSE cid:=NEW.collection_id; END IF;
 SELECT * INTO STRICT rec FROM collection_records WHERE collection_id=cid FOR UPDATE;
 IF rec.status IN ('soumis','valide','non_applicable') THEN RAISE EXCEPTION 'Rouvrir la collecte avant modification'; END IF;
 IF TG_TABLE_NAME='collection_documents' AND TG_OP<>'DELETE' THEN
  IF NOT EXISTS(SELECT 1 FROM document d WHERE d.document_id=NEW.document_id AND d.company_code=NEW.company_code
      AND (d.fiscal_year IS NULL OR d.fiscal_year=NEW.fiscal_year)) THEN RAISE EXCEPTION 'Document hors société/exercice'; END IF;
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER collection_guard_documents BEFORE INSERT OR UPDATE OR DELETE ON collection_documents FOR EACH ROW EXECUTE FUNCTION collection_guard_child();
CREATE TRIGGER collection_guard_anomalies BEFORE INSERT OR UPDATE OR DELETE ON collection_anomalies FOR EACH ROW EXECUTE FUNCTION collection_guard_child();

-- Contrôle du workflow. Les validateurs ne valident pas leur propre soumission.
CREATE FUNCTION collection_guard_record() RETURNS trigger LANGUAGE plpgsql
 SET search_path=atlas,pg_catalog AS $$
DECLARE who bigint:=actor_id(); has_proof boolean; na boolean;
BEGIN
 IF TG_OP='INSERT' THEN
  IF NEW.status<>'a_collecter' THEN RAISE EXCEPTION 'Créer un point à collecter'; END IF;
  NEW.submitted_by:=NULL; NEW.submitted_at:=NULL; NEW.validated_by:=NULL; NEW.validated_at:=NULL;
  RETURN NEW;
 END IF;
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Suppression interdite; conserver la traçabilité'; END IF;
 IF (NEW.company_code,NEW.fiscal_year,NEW.item_code,NEW.collection_id) IS DISTINCT FROM (OLD.company_code,OLD.fiscal_year,OLD.item_code,OLD.collection_id) THEN
  RAISE EXCEPTION 'Identité de collecte immuable'; END IF;
 IF who IS NULL THEN RAISE EXCEPTION 'Identité applicative requise'; END IF;
 NEW.row_version:=OLD.row_version+1; NEW.updated_at:=clock_timestamp();
 NEW.created_at:=OLD.created_at;
 NEW.submitted_by:=OLD.submitted_by; NEW.submitted_at:=OLD.submitted_at;
 NEW.validated_by:=OLD.validated_by; NEW.validated_at:=OLD.validated_at;
 IF OLD.status IN ('valide','non_applicable') THEN
  IF NEW.status<>'en_cours' OR NOT collection_can_review(OLD.company_code) OR nullif(btrim(NEW.validation_note),'') IS NULL THEN
   RAISE EXCEPTION 'Point figé; réouverture motivée par un validateur requise'; END IF;
  IF (to_jsonb(NEW)-ARRAY['status','validation_note','row_version','updated_at','quality_score']) IS DISTINCT FROM
     (to_jsonb(OLD)-ARRAY['status','validation_note','row_version','updated_at','quality_score']) THEN
   RAISE EXCEPTION 'Réouvrir avant de modifier les données'; END IF;
  NEW.submitted_by:=NULL; NEW.submitted_at:=NULL; NEW.validated_by:=NULL; NEW.validated_at:=NULL;
  RETURN NEW;
 END IF;
 IF OLD.status='soumis' THEN
  IF NEW.status NOT IN ('valide','non_applicable','non_conforme','incomplet','en_cours') OR NOT collection_can_review(OLD.company_code) THEN
    RAISE EXCEPTION 'Décision du validateur requise'; END IF;
  IF OLD.submitted_by=who THEN RAISE EXCEPTION 'Auto-validation interdite'; END IF;
  IF (to_jsonb(NEW)-ARRAY['status','validation_note','row_version','updated_at','quality_score']) IS DISTINCT FROM
     (to_jsonb(OLD)-ARRAY['status','validation_note','row_version','updated_at','quality_score']) THEN
   RAISE EXCEPTION 'Le validateur ne modifie pas les données soumises'; END IF;
  IF nullif(btrim(NEW.validation_note),'') IS NULL THEN RAISE EXCEPTION 'Motif de décision obligatoire'; END IF;
  IF NEW.status IN ('valide','non_applicable') THEN
    na:=nullif(btrim(OLD.applicability_reason),'') IS NOT NULL;
    IF (NEW.status='non_applicable')<>na THEN RAISE EXCEPTION 'Décision incompatible avec la demande N/A'; END IF;
    IF EXISTS(SELECT 1 FROM collection_anomalies a WHERE a.collection_id=OLD.collection_id AND a.status<>'resolved' AND (a.blocking OR a.severity='critical')) THEN
      RAISE EXCEPTION 'Anomalie bloquante non résolue'; END IF;
    IF NOT na AND EXISTS(SELECT 1 FROM collection_documents cd JOIN document d USING(document_id) WHERE cd.collection_id=OLD.collection_id AND (d.scan_status<>'clean' OR d.review<>'approved' OR (d.fiscal_year IS NOT NULL AND d.fiscal_year<>OLD.fiscal_year))) THEN
      RAISE EXCEPTION 'Preuve documentaire non approuvée, non saine ou hors exercice'; END IF;
    NEW.validated_by:=who; NEW.validated_at:=clock_timestamp();
  ELSE
    NEW.submitted_by:=NULL; NEW.submitted_at:=NULL;
  END IF;
  RETURN NEW;
 END IF;
 IF NEW.status IN ('valide','non_applicable') THEN RAISE EXCEPTION 'Soumission préalable obligatoire'; END IF;
 IF NEW.status='demande' AND NEW.request_date IS NULL THEN NEW.request_date:=current_date; END IF;
 IF NEW.status='recu' AND NEW.received_date IS NULL THEN NEW.received_date:=current_date; END IF;
 IF NEW.status='soumis' THEN
  na:=nullif(btrim(NEW.applicability_reason),'') IS NOT NULL;
  IF NOT na THEN
   PERFORM d.document_id FROM collection_documents cd JOIN document d USING(document_id) WHERE cd.collection_id=OLD.collection_id ORDER BY d.document_id FOR UPDATE OF d;
   IF EXISTS(SELECT 1 FROM collection_documents cd JOIN document d USING(document_id) WHERE cd.collection_id=OLD.collection_id AND (d.scan_status<>'clean' OR d.review<>'approved')) THEN RAISE EXCEPTION 'Faire approuver les documents avant soumission'; END IF;
   SELECT EXISTS(SELECT 1 FROM collection_documents WHERE collection_id=OLD.collection_id) INTO has_proof;
   IF NOT has_proof AND (nullif(btrim(NEW.evidence_note),'') IS NULL OR (NEW.source_id IS NULL AND nullif(btrim(NEW.source_note),'') IS NULL)) THEN
    RAISE EXCEPTION 'Preuve documentaire ou note sourcée obligatoire'; END IF;
   IF NEW.received_date IS NULL OR NEW.as_of_date IS NULL THEN RAISE EXCEPTION 'Dates de réception et de référence obligatoires'; END IF;
   IF NEW.completeness IS NULL OR NEW.accuracy IS NULL OR NEW.consistency IS NULL OR NEW.timeliness IS NULL OR NEW.source_reliability IS NULL OR NEW.traceability IS NULL THEN
    RAISE EXCEPTION 'Renseigner les six critères de qualité'; END IF;
   IF EXISTS(SELECT 1 FROM collection_anomalies a WHERE a.collection_id=OLD.collection_id AND a.status<>'resolved' AND (a.blocking OR a.severity='critical')) THEN RAISE EXCEPTION 'Anomalie bloquante non résolue'; END IF;
  END IF;
  NEW.submitted_by:=who; NEW.submitted_at:=clock_timestamp(); NEW.validation_note:=NULL;
 END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER collection_record_guard BEFORE INSERT OR UPDATE OR DELETE ON collection_records FOR EACH ROW EXECUTE FUNCTION collection_guard_record();

-- Les dates, valeurs et empreintes des documents déjà soumis doivent rester stables.
-- Protéger leurs métadonnées contre les mutations ; les corrections créent une nouvelle version de document.
CREATE FUNCTION collection_guard_linked_document() RETURNS trigger LANGUAGE plpgsql
 SECURITY DEFINER SET search_path=atlas,pg_catalog AS $$
BEGIN
 IF EXISTS(SELECT 1 FROM collection_documents cd JOIN collection_records r USING(collection_id)
  WHERE cd.document_id=OLD.document_id AND r.status IN ('soumis','valide','non_applicable')) THEN
   IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Document utilisé par une collecte figée'; END IF;
   IF NEW IS DISTINCT FROM OLD THEN RAISE EXCEPTION 'Document figé; créer une nouvelle version'; END IF;
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END $$;
CREATE TRIGGER collection_document_freeze BEFORE UPDATE OR DELETE ON document FOR EACH ROW EXECUTE FUNCTION collection_guard_linked_document();

-- Catalogue initial (250 points, 16 catégories).
INSERT INTO collection_categories(category_code,label,sort_order) VALUES
('IDENTITE', 'Identification générale', 1),
('JURIDIQUE', 'Structure juridique et actionnariat', 2),
('COMPTABILITE', 'États comptables et financiers', 3),
('VENTES', 'Activité commerciale et chiffre d''affaires', 4),
('CLIENTS', 'Clients et créances', 5),
('FOURNISSEURS', 'Fournisseurs et achats', 6),
('STOCKS', 'Stocks et cycle d''exploitation', 7),
('ACTIFS', 'Immobilisations et investissements', 8),
('TRESORERIE', 'Trésorerie et informations bancaires', 9),
('FINANCEMENT', 'Structure de financement', 10),
('FISCAL_SOCIAL', 'Informations fiscales et sociales', 11),
('RH', 'Ressources humaines et organisation', 12),
('BUSINESS_MODEL', 'Business Model et fonctionnement opérationnel', 13),
('STRATEGIE', 'Environnement économique et stratégique', 14),
('PREVISIONS', 'Informations prévisionnelles et projets de développement', 15),
('APPETENCE', 'Appétence au risque et intentions des associés', 16);

INSERT INTO collection_items(item_code,category_code,label,priority,sort_order) VALUES
('COL01-01', 'IDENTITE', 'Raison sociale', 1, 1),
('COL01-02', 'IDENTITE', 'Forme juridique', 1, 2),
('COL01-03', 'IDENTITE', 'Date de création', 1, 3),
('COL01-04', 'IDENTITE', 'Capital social', 1, 4),
('COL01-05', 'IDENTITE', 'ICE', 1, 5),
('COL01-06', 'IDENTITE', 'Identifiant fiscal', 1, 6),
('COL01-07', 'IDENTITE', 'Registre de commerce', 1, 7),
('COL01-08', 'IDENTITE', 'Taxe professionnelle', 1, 8),
('COL01-09', 'IDENTITE', 'Numéro d''affiliation CNSS', 1, 9),
('COL01-10', 'IDENTITE', 'Adresse du siège social', 1, 10),
('COL01-11', 'IDENTITE', 'Secteur et branche d''activité', 1, 11),
('COL01-12', 'IDENTITE', 'Activité principale et activités secondaires', 1, 12),
('COL01-13', 'IDENTITE', 'Nombre d''établissements', 2, 13),
('COL01-14', 'IDENTITE', 'Effectif de l''entreprise', 2, 14),
('COL01-15', 'IDENTITE', 'Historique de développement', 2, 15),
('COL01-16', 'IDENTITE', 'Positionnement géographique', 2, 16),
('COL01-17', 'IDENTITE', 'Coordonnées professionnelles et site internet', 3, 17),
('COL02-01', 'JURIDIQUE', 'Statuts de la SARL et modifications', 1, 1),
('COL02-02', 'JURIDIQUE', 'Liste des associés', 1, 2),
('COL02-03', 'JURIDIQUE', 'Répartition des parts sociales', 1, 3),
('COL02-04', 'JURIDIQUE', 'Pourcentage de détention par associé', 1, 4),
('COL02-05', 'JURIDIQUE', 'Identité et pouvoirs du gérant', 1, 5),
('COL02-06', 'JURIDIQUE', 'Procès-verbaux des assemblées générales', 1, 6),
('COL02-07', 'JURIDIQUE', 'Décisions d''affectation des résultats', 1, 7),
('COL02-08', 'JURIDIQUE', 'Participations dans d''autres sociétés', 1, 8),
('COL02-09', 'JURIDIQUE', 'Conventions entre associés et sociétés liées', 1, 9),
('COL02-10', 'JURIDIQUE', 'Litiges juridiques en cours', 1, 10),
('COL02-11', 'JURIDIQUE', 'Garanties et engagements contractuels', 1, 11),
('COL02-12', 'JURIDIQUE', 'Organigramme juridique', 2, 12),
('COL02-13', 'JURIDIQUE', 'Historique des augmentations de capital', 2, 13),
('COL02-14', 'JURIDIQUE', 'Historique des dividendes', 2, 14),
('COL03-01', 'COMPTABILITE', 'Bilan actif', 1, 1),
('COL03-02', 'COMPTABILITE', 'Bilan passif', 1, 2),
('COL03-03', 'COMPTABILITE', 'Compte de produits et charges (CPC)', 1, 3),
('COL03-04', 'COMPTABILITE', 'État des soldes de gestion (ESG)', 1, 4),
('COL03-05', 'COMPTABILITE', 'Tableau de financement', 1, 5),
('COL03-06', 'COMPTABILITE', 'État des informations complémentaires (ETIC)', 1, 6),
('COL03-07', 'COMPTABILITE', 'Balance générale après inventaire', 1, 7),
('COL03-08', 'COMPTABILITE', 'Grand livre comptable', 1, 8),
('COL03-09', 'COMPTABILITE', 'Balance auxiliaire clients', 1, 9),
('COL03-10', 'COMPTABILITE', 'Balance auxiliaire fournisseurs', 1, 10),
('COL03-11', 'COMPTABILITE', 'Liasse fiscale', 1, 11),
('COL03-12', 'COMPTABILITE', 'Rapport du commissaire aux comptes', 1, 12),
('COL03-13', 'COMPTABILITE', 'Balance générale avant inventaire', 2, 13),
('COL03-14', 'COMPTABILITE', 'Journaux comptables', 2, 14),
('COL03-15', 'COMPTABILITE', 'Situation comptable intermédiaire', 2, 15),
('COL03-16', 'COMPTABILITE', 'Écritures de clôture et de régularisation', 2, 16),
('COL04-01', 'VENTES', 'Chiffre d''affaires annuel', 1, 1),
('COL04-02', 'VENTES', 'Chiffre d''affaires mensuel', 1, 2),
('COL04-03', 'VENTES', 'Chiffre d''affaires par produit ou service', 1, 3),
('COL04-04', 'VENTES', 'Chiffre d''affaires par client', 1, 4),
('COL04-05', 'VENTES', 'Chiffre d''affaires par activité', 1, 5),
('COL04-06', 'VENTES', 'Chiffre d''affaires par zone géographique', 2, 6),
('COL04-07', 'VENTES', 'Volumes vendus', 2, 7),
('COL04-08', 'VENTES', 'Prix de vente unitaires', 2, 8),
('COL04-09', 'VENTES', 'Politique tarifaire', 2, 9),
('COL04-10', 'VENTES', 'Remises commerciales', 2, 10),
('COL04-11', 'VENTES', 'Marge commerciale par produit', 2, 11),
('COL04-12', 'VENTES', 'Carnet de commandes', 2, 12),
('COL04-13', 'VENTES', 'Contrats commerciaux en cours', 2, 13),
('COL04-14', 'VENTES', 'Saisonnalité des ventes', 2, 14),
('COL04-15', 'VENTES', 'Objectifs commerciaux', 2, 15),
('COL04-16', 'VENTES', 'Taux de fidélisation des clients', 3, 16),
('COL05-01', 'CLIENTS', 'Référentiel des clients', 1, 1),
('COL05-02', 'CLIENTS', 'Typologie B2B B2C secteur public', 1, 2),
('COL05-03', 'CLIENTS', 'Créances clients par contrepartie', 1, 3),
('COL05-04', 'CLIENTS', 'Factures non réglées', 1, 4),
('COL05-05', 'CLIENTS', 'Balance âgée clients', 1, 5),
('COL05-06', 'CLIENTS', 'Délais contractuels de paiement', 1, 6),
('COL05-07', 'CLIENTS', 'Délais réels d''encaissement', 1, 7),
('COL05-08', 'CLIENTS', 'Créances échues', 1, 8),
('COL05-09', 'CLIENTS', 'Créances douteuses ou litigieuses', 1, 9),
('COL05-10', 'CLIENTS', 'Provisions pour dépréciation clients', 1, 10),
('COL05-11', 'CLIENTS', 'Avances et acomptes reçus', 1, 11),
('COL05-12', 'CLIENTS', 'Principaux clients par chiffre d''affaires', 1, 12),
('COL05-13', 'CLIENTS', 'Garanties obtenues des clients', 2, 13),
('COL05-14', 'CLIENTS', 'Historique des incidents de paiement', 2, 14),
('COL06-01', 'FOURNISSEURS', 'Référentiel des fournisseurs', 1, 1),
('COL06-02', 'FOURNISSEURS', 'Volume annuel et mensuel des achats', 1, 2),
('COL06-03', 'FOURNISSEURS', 'Achats par fournisseur', 1, 3),
('COL06-04', 'FOURNISSEURS', 'Dettes fournisseurs', 1, 4),
('COL06-05', 'FOURNISSEURS', 'Balance âgée fournisseurs', 1, 5),
('COL06-06', 'FOURNISSEURS', 'Factures non réglées', 1, 6),
('COL06-07', 'FOURNISSEURS', 'Délais contractuels de paiement', 1, 7),
('COL06-08', 'FOURNISSEURS', 'Délais réels de règlement', 1, 8),
('COL06-09', 'FOURNISSEURS', 'Avances versées aux fournisseurs', 1, 9),
('COL06-10', 'FOURNISSEURS', 'Principaux fournisseurs', 1, 10),
('COL06-11', 'FOURNISSEURS', 'Contrats d''approvisionnement', 2, 11),
('COL06-12', 'FOURNISSEURS', 'Conditions commerciales', 2, 12),
('COL06-13', 'FOURNISSEURS', 'Fournisseurs étrangers et devises utilisées', 2, 13),
('COL06-14', 'FOURNISSEURS', 'Dépendance aux fournisseurs stratégiques', 2, 14),
('COL06-15', 'FOURNISSEURS', 'Évolution des prix d''achat', 2, 15),
('COL07-01', 'STOCKS', 'Inventaires physiques', 1, 1),
('COL07-02', 'STOCKS', 'Stocks comptables', 1, 2),
('COL07-03', 'STOCKS', 'Stocks de matières premières', 1, 3),
('COL07-04', 'STOCKS', 'Stocks de marchandises', 1, 4),
('COL07-05', 'STOCKS', 'Stocks de produits finis', 1, 5),
('COL07-06', 'STOCKS', 'Travaux et produits en cours', 1, 6),
('COL07-07', 'STOCKS', 'Méthode de valorisation des stocks', 1, 7),
('COL07-08', 'STOCKS', 'Stocks dormants ou obsolètes', 1, 8),
('COL07-09', 'STOCKS', 'Provisions pour dépréciation des stocks', 1, 9),
('COL07-10', 'STOCKS', 'Écarts d''inventaire', 1, 10),
('COL07-11', 'STOCKS', 'Mouvements de stocks', 2, 11),
('COL07-12', 'STOCKS', 'Durée moyenne de stockage', 2, 12),
('COL07-13', 'STOCKS', 'Capacité de stockage', 3, 13),
('COL08-01', 'ACTIFS', 'Registre des immobilisations', 1, 1),
('COL08-02', 'ACTIFS', 'Terrains et constructions', 1, 2),
('COL08-03', 'ACTIFS', 'Matériel et outillage', 1, 3),
('COL08-04', 'ACTIFS', 'Matériel de transport', 1, 4),
('COL08-05', 'ACTIFS', 'Immobilisations incorporelles', 1, 5),
('COL08-06', 'ACTIFS', 'Immobilisations financières', 1, 6),
('COL08-07', 'ACTIFS', 'Valeurs brutes', 1, 7),
('COL08-08', 'ACTIFS', 'Amortissements cumulés', 1, 8),
('COL08-09', 'ACTIFS', 'Valeurs nettes comptables', 1, 9),
('COL08-10', 'ACTIFS', 'Acquisitions et cessions annuelles', 1, 10),
('COL08-11', 'ACTIFS', 'Immobilisations en cours', 1, 11),
('COL08-12', 'ACTIFS', 'Actifs faisant l''objet de garanties', 1, 12),
('COL08-13', 'ACTIFS', 'Dates d''acquisition', 2, 13),
('COL08-14', 'ACTIFS', 'Valeur de marché estimée des actifs', 2, 14),
('COL08-15', 'ACTIFS', 'Besoins de renouvellement des équipements', 2, 15),
('COL08-16', 'ACTIFS', 'Projets d''investissement futurs', 2, 16),
('COL09-01', 'TRESORERIE', 'Liste des comptes bancaires', 1, 1),
('COL09-02', 'TRESORERIE', 'Relevés bancaires', 1, 2),
('COL09-03', 'TRESORERIE', 'Soldes bancaires mensuels', 1, 3),
('COL09-04', 'TRESORERIE', 'Situations de caisse', 1, 4),
('COL09-05', 'TRESORERIE', 'Rapprochements bancaires', 1, 5),
('COL09-06', 'TRESORERIE', 'Encaissements mensuels', 1, 6),
('COL09-07', 'TRESORERIE', 'Décaissements mensuels', 1, 7),
('COL09-08', 'TRESORERIE', 'Chèques émis non débités', 1, 8),
('COL09-09', 'TRESORERIE', 'Chèques reçus non encaissés', 1, 9),
('COL09-10', 'TRESORERIE', 'Effets à recevoir et à payer', 1, 10),
('COL09-11', 'TRESORERIE', 'Disponibilités bloquées', 1, 11),
('COL09-12', 'TRESORERIE', 'Incidents bancaires', 1, 12),
('COL09-13', 'TRESORERIE', 'Placements financiers', 2, 13),
('COL09-14', 'TRESORERIE', 'Frais et commissions bancaires', 2, 14),
('COL09-15', 'TRESORERIE', 'Budget de trésorerie existant', 2, 15),
('COL09-16', 'TRESORERIE', 'Besoin minimum de trésorerie', 2, 16),
('COL10-01', 'FINANCEMENT', 'Capital social', 1, 1),
('COL10-02', 'FINANCEMENT', 'Réserves', 1, 2),
('COL10-03', 'FINANCEMENT', 'Report à nouveau', 1, 3),
('COL10-04', 'FINANCEMENT', 'Résultats non distribués', 1, 4),
('COL10-05', 'FINANCEMENT', 'Comptes courants d''associés (CCA)', 1, 5),
('COL10-06', 'FINANCEMENT', 'Solde des CCA par associé', 1, 6),
('COL10-07', 'FINANCEMENT', 'Historique des apports des associés', 1, 7),
('COL10-08', 'FINANCEMENT', 'Historique des remboursements des CCA', 1, 8),
('COL10-09', 'FINANCEMENT', 'Conditions de remboursement des CCA', 1, 9),
('COL10-10', 'FINANCEMENT', 'Conventions de blocage des CCA', 1, 10),
('COL10-11', 'FINANCEMENT', 'Financements interentreprises', 1, 11),
('COL10-12', 'FINANCEMENT', 'Dettes bancaires éventuelles', 1, 12),
('COL10-13', 'FINANCEMENT', 'Échéanciers de remboursement', 1, 13),
('COL10-14', 'FINANCEMENT', 'Taux d''intérêt', 1, 14),
('COL10-15', 'FINANCEMENT', 'Contrats de crédit-bail', 1, 15),
('COL10-16', 'FINANCEMENT', 'Garanties et sûretés accordées', 1, 16),
('COL10-17', 'FINANCEMENT', 'Engagements hors bilan', 1, 17),
('COL10-18', 'FINANCEMENT', 'Rémunération éventuelle des CCA', 2, 18),
('COL10-19', 'FINANCEMENT', 'Subventions d''investissement', 2, 19),
('COL10-20', 'FINANCEMENT', 'Politique de financement des associés', 2, 20),
('COL10-21', 'FINANCEMENT', 'Besoins futurs de financement', 2, 21),
('COL11-01', 'FISCAL_SOCIAL', 'Déclarations d''impôt sur les sociétés', 1, 1),
('COL11-02', 'FISCAL_SOCIAL', 'Déclarations de TVA', 1, 2),
('COL11-03', 'FISCAL_SOCIAL', 'Situation des crédits de TVA', 1, 3),
('COL11-04', 'FISCAL_SOCIAL', 'Acomptes provisionnels de l''IS', 1, 4),
('COL11-05', 'FISCAL_SOCIAL', 'Déclarations et retenues d''IR', 1, 5),
('COL11-06', 'FISCAL_SOCIAL', 'Situation fiscale générale', 1, 6),
('COL11-07', 'FISCAL_SOCIAL', 'Déclarations CNSS', 1, 7),
('COL11-08', 'FISCAL_SOCIAL', 'Dettes fiscales et sociales', 1, 8),
('COL11-09', 'FISCAL_SOCIAL', 'Contrôles fiscaux en cours', 1, 9),
('COL11-10', 'FISCAL_SOCIAL', 'Redressements fiscaux', 1, 10),
('COL11-11', 'FISCAL_SOCIAL', 'Contentieux fiscaux', 1, 11),
('COL11-12', 'FISCAL_SOCIAL', 'Échéanciers de paiement', 1, 12),
('COL11-13', 'FISCAL_SOCIAL', 'Écarts entre résultat comptable et fiscal', 1, 13),
('COL11-14', 'FISCAL_SOCIAL', 'Attestation de régularité fiscale', 2, 14),
('COL11-15', 'FISCAL_SOCIAL', 'Déficits fiscaux reportables', 2, 15),
('COL11-16', 'FISCAL_SOCIAL', 'Exonérations et avantages fiscaux', 2, 16),
('COL12-01', 'RH', 'Organigramme fonctionnel', 1, 1),
('COL12-02', 'RH', 'Nombre de salariés', 1, 2),
('COL12-03', 'RH', 'Masse salariale annuelle', 1, 3),
('COL12-04', 'RH', 'Charges sociales', 1, 4),
('COL12-05', 'RH', 'Effectif par département', 2, 5),
('COL12-06', 'RH', 'Masse salariale mensuelle', 2, 6),
('COL12-07', 'RH', 'Coûts du personnel par activité', 2, 7),
('COL12-08', 'RH', 'Fonctions stratégiques', 2, 8),
('COL12-09', 'RH', 'Compétences clés', 2, 9),
('COL12-10', 'RH', 'Productivité des salariés', 2, 10),
('COL12-11', 'RH', 'Besoins futurs en personnel', 2, 11),
('COL12-12', 'RH', 'Dépendance envers le dirigeant', 2, 12),
('COL12-13', 'RH', 'Turnover du personnel', 3, 13),
('COL12-14', 'RH', 'Politique de recrutement', 3, 14),
('COL13-01', 'BUSINESS_MODEL', 'Segments de clientèle', 2, 1),
('COL13-02', 'BUSINESS_MODEL', 'Proposition de valeur', 2, 2),
('COL13-03', 'BUSINESS_MODEL', 'Canaux de distribution', 2, 3),
('COL13-04', 'BUSINESS_MODEL', 'Relations clients', 2, 4),
('COL13-05', 'BUSINESS_MODEL', 'Sources de revenus', 2, 5),
('COL13-06', 'BUSINESS_MODEL', 'Ressources clés', 2, 6),
('COL13-07', 'BUSINESS_MODEL', 'Activités clés', 2, 7),
('COL13-08', 'BUSINESS_MODEL', 'Partenaires clés', 2, 8),
('COL13-09', 'BUSINESS_MODEL', 'Structure des coûts', 2, 9),
('COL13-10', 'BUSINESS_MODEL', 'Cycle opérationnel', 2, 10),
('COL13-11', 'BUSINESS_MODEL', 'Capacité de production', 2, 11),
('COL13-12', 'BUSINESS_MODEL', 'Taux d''utilisation des équipements', 2, 12),
('COL13-13', 'BUSINESS_MODEL', 'Contraintes opérationnelles', 2, 13),
('COL13-14', 'BUSINESS_MODEL', 'Facteurs clés de succès', 2, 14),
('COL14-01', 'STRATEGIE', 'Réglementation sectorielle', 1, 1),
('COL14-02', 'STRATEGIE', 'Taille du marché marocain', 2, 2),
('COL14-03', 'STRATEGIE', 'Évolution du secteur d''activité', 2, 3),
('COL14-04', 'STRATEGIE', 'Principaux concurrents', 2, 4),
('COL14-05', 'STRATEGIE', 'Prix pratiqués par la concurrence', 2, 5),
('COL14-06', 'STRATEGIE', 'Barrières à l''entrée', 2, 6),
('COL14-07', 'STRATEGIE', 'Taux de croissance du secteur', 2, 7),
('COL14-08', 'STRATEGIE', 'Tendances de consommation', 2, 8),
('COL14-09', 'STRATEGIE', 'Inflation', 2, 9),
('COL14-10', 'STRATEGIE', 'Évolution des taux d''intérêt', 2, 10),
('COL14-11', 'STRATEGIE', 'Évolution du coût des matières premières', 2, 11),
('COL14-12', 'STRATEGIE', 'Opportunités de développement', 2, 12),
('COL14-13', 'STRATEGIE', 'Menaces économiques', 2, 13),
('COL14-14', 'STRATEGIE', 'Indicateurs financiers sectoriels', 2, 14),
('COL14-15', 'STRATEGIE', 'Parts de marché estimées', 3, 15),
('COL14-16', 'STRATEGIE', 'Innovations technologiques', 3, 16),
('COL15-01', 'PREVISIONS', 'Budget annuel', 1, 1),
('COL15-02', 'PREVISIONS', 'Objectifs de chiffre d''affaires', 1, 2),
('COL15-03', 'PREVISIONS', 'Prévisions des charges', 1, 3),
('COL15-04', 'PREVISIONS', 'Prévisions des encaissements', 1, 4),
('COL15-05', 'PREVISIONS', 'Prévisions des décaissements', 1, 5),
('COL15-06', 'PREVISIONS', 'Programme d''investissement', 1, 6),
('COL15-07', 'PREVISIONS', 'Coût estimé des investissements', 1, 7),
('COL15-08', 'PREVISIONS', 'Besoins de financement', 1, 8),
('COL15-09', 'PREVISIONS', 'Hypothèses de croissance', 1, 9),
('COL15-10', 'PREVISIONS', 'Business plan existant', 2, 10),
('COL15-11', 'PREVISIONS', 'Projets d''expansion', 2, 11),
('COL15-12', 'PREVISIONS', 'Gains financiers attendus', 2, 12),
('COL15-13', 'PREVISIONS', 'Besoins supplémentaires en BFR', 2, 13),
('COL15-14', 'PREVISIONS', 'Politique de distribution des dividendes', 2, 14),
('COL15-15', 'PREVISIONS', 'Hypothèses d''inflation', 2, 15),
('COL15-16', 'PREVISIONS', 'Objectifs de rentabilité', 2, 16),
('COL15-17', 'PREVISIONS', 'Horizon de réalisation des projets', 2, 17),
('COL16-01', 'APPETENCE', 'Vision stratégique à 3–5 ans', 1, 1),
('COL16-02', 'APPETENCE', 'Objectifs de croissance', 1, 2),
('COL16-03', 'APPETENCE', 'Motivation du recours limité au crédit bancaire', 1, 3),
('COL16-04', 'APPETENCE', 'Acceptation éventuelle de l''endettement', 1, 4),
('COL16-05', 'APPETENCE', 'Niveau minimum de trésorerie souhaité', 1, 5),
('COL16-06', 'APPETENCE', 'Volonté de maintenir les CCA', 1, 6),
('COL16-07', 'APPETENCE', 'Politique de distribution des bénéfices', 1, 7),
('COL16-08', 'APPETENCE', 'Niveau maximal d''endettement acceptable', 2, 8),
('COL16-09', 'APPETENCE', 'Rendement minimum attendu des investissements', 2, 9),
('COL16-10', 'APPETENCE', 'Durée de remboursement acceptable', 2, 10),
('COL16-11', 'APPETENCE', 'Acceptation des garanties bancaires', 2, 11),
('COL16-12', 'APPETENCE', 'Capacité à injecter des fonds supplémentaires', 2, 12),
('COL16-13', 'APPETENCE', 'Tolérance aux pertes financières', 2, 13),
('COL16-14', 'APPETENCE', 'Réaction en cas de baisse de l''activité', 2, 14),
('COL16-15', 'APPETENCE', 'Perspectives de transmission de l''entreprise', 3, 15);

-- Initialisation idempotente d'un exercice existant. Les nouveaux points peuvent
-- être ajoutés au catalogue; rappeler la fonction pour les exercices concernés.
CREATE FUNCTION collection_initialize(p_company text,p_year integer) RETURNS integer
 LANGUAGE plpgsql SET search_path=atlas,pg_catalog AS $$
DECLARE n integer;
BEGIN
 IF NOT can_write_company(p_company) THEN RAISE EXCEPTION 'Accès refusé'; END IF;
 INSERT INTO collection_records(company_code,fiscal_year,item_code,priority)
 SELECT p_company,p_year,i.item_code,i.priority FROM collection_items i
 JOIN collection_categories c USING(category_code) WHERE i.active AND c.active
 ON CONFLICT(company_code,fiscal_year,item_code) DO NOTHING;
 GET DIAGNOSTICS n=ROW_COUNT; RETURN n;
END $$;
-- Initialisation historique: 17 sociétés x 5 exercices x 250 = 21 250 lignes
-- si le socle initial n'a pas été modifié. Uniquement des statuts à collecter.
INSERT INTO collection_records(company_code,fiscal_year,item_code,priority)
 SELECT p.company_code,p.fiscal_year,i.item_code,i.priority
 FROM fiscal_period p CROSS JOIN collection_items i;

-- Vues de lecture : statistiques avec NULL pour un taux sans dénominateur.
CREATE VIEW v_collection_detail WITH (security_invoker=true) AS
SELECT r.*,i.label AS item_label,i.category_code,c.label AS category_label,c.sort_order AS category_order,i.sort_order AS item_order,
 i.evidence_expected,i.applicability_note,
 (SELECT count(*) FROM collection_documents d WHERE d.collection_id=r.collection_id) AS document_count,
 (SELECT count(*) FROM collection_anomalies a WHERE a.collection_id=r.collection_id AND a.status<>'resolved') AS open_anomaly_count,
 (SELECT count(*) FROM collection_anomalies a WHERE a.collection_id=r.collection_id AND a.status<>'resolved' AND (a.blocking OR a.severity='critical')) AS blocking_anomaly_count,
 (r.due_date<current_date AND r.status NOT IN ('valide','non_applicable')) AS overdue
FROM collection_records r JOIN collection_items i USING(item_code) JOIN collection_categories c USING(category_code);

CREATE VIEW v_collection_category_kpis WITH (security_invoker=true) AS
SELECT company_code,fiscal_year,category_code,category_label,
 count(*) AS total_points,
 count(*) FILTER(WHERE status='non_applicable') AS excluded_points,
 count(*) FILTER(WHERE status<>'non_applicable') AS applicable_points,
 count(*) FILTER(WHERE status<>'non_applicable' AND received_date IS NOT NULL) AS received_points,
 count(*) FILTER(WHERE status='valide') AS validated_points,
 count(*) FILTER(WHERE priority=1 AND status<>'non_applicable') AS applicable_p1,
 count(*) FILTER(WHERE priority=1 AND status='valide') AS validated_p1,
 count(*) FILTER(WHERE status<>'non_applicable' AND received_date IS NULL) AS missing_points,
 count(*) FILTER(WHERE status IN ('valide','non_conforme')) AS decided_conformity_points,
 count(*) FILTER(WHERE overdue) AS overdue_points,
 sum(open_anomaly_count) AS open_anomalies,
 sum(blocking_anomaly_count) AS blocking_anomalies,
 round(avg(quality_score) FILTER(WHERE status='valide'),2) AS average_validated_quality,
 round(avg(received_date-request_date) FILTER(WHERE status<>'non_applicable' AND received_date IS NOT NULL AND request_date IS NOT NULL),2) AS average_receipt_days,
 round(100.0*count(*) FILTER(WHERE status<>'non_applicable' AND received_date IS NOT NULL)/nullif(count(*) FILTER(WHERE status<>'non_applicable'),0),2) AS receipt_pct,
 round(100.0*count(*) FILTER(WHERE status='valide')/nullif(count(*) FILTER(WHERE status<>'non_applicable'),0),2) AS validation_pct,
 round(100.0*count(*) FILTER(WHERE priority=1 AND status='valide')/nullif(count(*) FILTER(WHERE priority=1 AND status<>'non_applicable'),0),2) AS p1_validation_pct
FROM v_collection_detail GROUP BY company_code,fiscal_year,category_code,category_label;

CREATE VIEW v_collection_dashboard WITH (security_invoker=true) AS
SELECT company_code,fiscal_year,
 sum(total_points) AS total_points,sum(excluded_points) AS excluded_points,sum(applicable_points) AS applicable_points,
 sum(received_points) AS received_points,sum(validated_points) AS validated_points,
 sum(applicable_p1) AS applicable_p1,sum(validated_p1) AS validated_p1,
 sum(missing_points) AS missing_points,sum(overdue_points) AS overdue_points,
 sum(open_anomalies) AS open_anomalies,sum(blocking_anomalies) AS blocking_anomalies,
 round(100.0*sum(received_points)/nullif(sum(applicable_points),0),2) AS receipt_pct,
 round(100.0*sum(validated_points)/nullif(sum(applicable_points),0),2) AS validation_pct,
 round(100.0*sum(validated_p1)/nullif(sum(applicable_p1),0),2) AS p1_validation_pct,
 round(100.0*sum(missing_points)/nullif(sum(applicable_points),0),2) AS missing_pct,
 round(100.0*sum(validated_points)/nullif(sum(decided_conformity_points),0),2) AS conformity_pct,
 round(sum(average_validated_quality*validated_points)/nullif(sum(validated_points),0),2) AS average_validated_quality,
 (sum(applicable_p1)>0 AND sum(applicable_p1)=sum(validated_p1) AND sum(blocking_anomalies)=0) AS p1_ready_for_analysis
FROM v_collection_category_kpis GROUP BY company_code,fiscal_year;
CREATE VIEW v_collection_missing WITH (security_invoker=true) AS
 SELECT * FROM v_collection_detail WHERE status NOT IN ('valide','non_applicable');
CREATE VIEW v_collection_requests_overdue WITH (security_invoker=true) AS
 SELECT * FROM collection_requests WHERE status IN ('open','partial') AND due_date<current_date;
CREATE VIEW v_collection_quality WITH (security_invoker=true) AS
 SELECT company_code,fiscal_year,collection_id,item_code,category_code,status,
 completeness,accuracy,consistency,timeliness,source_reliability,traceability,quality_score,
 CASE WHEN quality_score IS NULL THEN 'non_evalue' WHEN blocking_anomaly_count>0 THEN 'bloque'
 WHEN quality_score>=85 THEN 'eleve' WHEN quality_score>=70 THEN 'acceptable' WHEN quality_score>=60 THEN 'a_completer' ELSE 'insuffisant' END AS quality_band
 FROM v_collection_detail;
CREATE VIEW v_collection_history_coverage WITH (security_invoker=true) AS
 SELECT p.company_code,count(*) AS expected_periods,
 count(*) FILTER(WHERE d.p1_ready_for_analysis) AS periods_p1_ready,
 round(100.0*count(*) FILTER(WHERE d.p1_ready_for_analysis)/nullif(count(*),0),2) AS p1_period_coverage_pct
 FROM fiscal_period p LEFT JOIN v_collection_dashboard d USING(company_code,fiscal_year) GROUP BY p.company_code;

-- Sécurité : réutilise les habilitations du socle, aucun droit PUBLIC.
-- Aucun DELETE sur les lignes de collecte. Les autres mutations sont contrôlées
-- par l'API, les triggers et la séparation des sociétés. Les commentaires sont append-only
-- par les droits à configurer; l'identité auteur et requested_by est fournie par l'API.
DO $$
DECLARE t text;
BEGIN
 FOREACH t IN ARRAY ARRAY['collection_records','collection_documents','collection_requests','collection_anomalies','collection_comments'] LOOP
  EXECUTE format('ALTER TABLE atlas.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('CREATE POLICY collection_read ON atlas.%I FOR SELECT USING (atlas.can_read_company(company_code))',t);
  EXECUTE format('CREATE POLICY collection_insert ON atlas.%I FOR INSERT WITH CHECK (atlas.can_write_company(company_code))',t);
  IF t<>'collection_comments' THEN
   EXECUTE format('CREATE POLICY collection_update ON atlas.%I FOR UPDATE USING (atlas.can_write_company(company_code)) WITH CHECK (atlas.can_write_company(company_code))',t);
  END IF;
  IF t='collection_documents' THEN
   EXECUTE format('CREATE POLICY collection_delete ON atlas.%I FOR DELETE USING (atlas.can_write_company(company_code))',t);
  END IF;
  EXECUTE format('CREATE TRIGGER collection_audit AFTER INSERT OR UPDATE OR DELETE ON atlas.%I FOR EACH ROW EXECUTE FUNCTION atlas.capture_audit()',t);
  EXECUTE format('CREATE INDEX %I ON atlas.%I(company_code,fiscal_year)', 'ix_'||t||'_period',t);
 END LOOP;
END $$;
CREATE INDEX ix_collection_status ON collection_records(company_code,fiscal_year,status,priority);
CREATE INDEX ix_collection_due ON collection_records(company_code,due_date) WHERE status NOT IN ('valide','non_applicable');
CREATE INDEX ix_collection_document_id ON collection_documents(document_id);
CREATE INDEX ix_collection_anomaly_record ON collection_anomalies(collection_id,status);
CREATE INDEX ix_collection_request_record ON collection_requests(collection_id,status);
CREATE INDEX ix_collection_comment_record ON collection_comments(collection_id,created_at);
INSERT INTO schema_version(version,description) VALUES('1.1-collection','Financial Data Center : 16 catégories, 250 points et workflow de validation');
REVOKE ALL ON ALL TABLES IN SCHEMA atlas FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA atlas FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA atlas FROM PUBLIC;
COMMIT;

/* ========================================================================
 DEPLOIEMENT : psql -X -v ON_ERROR_STOP=1 -d atlas_finance -f Atlas_Finance_02_Collecte.sql
 Utiliser le propriétaire de migration du socle atlas. Ne pas relancer après succès.
 Configurer les GRANT au rôle API existant non-owner (nom à adapter) : USAGE atlas,
 SELECT sur catalogues et vues; SELECT sur tables sous-jacentes des vues security_invoker;
 INSERT/UPDATE sur collection_records, collection_requests, collection_anomalies;
 INSERT/UPDATE/DELETE sur collection_documents; INSERT sur collection_comments;
 USAGE des séquences d'identité concernées et EXECUTE des fonctions requises.
 Restreindre l'accès BI et direction aux données autorisées et validées via l'API.
 Les niveaux de confidentialité sont des métadonnées : les règles par document,
 catégorie, rôle et champ sont à implémenter côté serveur. Pas de lien public.
 Le stockage objet doit rendre les versions immuables et vérifier les empreintes.
 Le journal atlas.audit_event contient les mutations; son accès reste administrateur.
 Le catalogue est administré via migrations ou service privilégié. Pas de DELETE.
 Les validations de documents se font AVANT soumission d'une collecte.
 Les scores et seuils qualité sont internes; la validation requiert 6 critères renseignés,
 aucun blocage et une décision humaine; aucun seuil de score n'est imposé par défaut.
 Les demandes et commentaires peuvent continuer après validation, sans modifier les preuves.
 Les points "non applicable" nécessitent un motif et une décision indépendante.
 Pour une preuve corrigée : rouvrir, déposer une nouvelle version, relier et resoumettre.
 Les tables de base ne constituent pas encore un gestionnaire de fichiers ni une API.

 API REST à réaliser :
 GET /companies/{code}/periods/{year}/collection/dashboard
 GET /companies/{code}/periods/{year}/collection?category=&priority=&status=
 POST /companies/{code}/periods/{year}/collection/initialize
 PATCH /collection/{id} (contrôle optimiste WHERE row_version=version attendue)
 POST /collection/{id}/requests ; POST /requests/{id}/reminders
 POST /collection/{id}/documents ; DELETE /collection/{id}/documents/{document_id}
 POST /collection/{id}/anomalies ; PATCH /anomalies/{id}
 POST /collection/{id}/submit ; POST /collection/{id}/review ; POST /collection/{id}/reopen
 GET /collection/{id}/history (audit filtré et autorisé)
 GET /collection/{id}/comments ; POST /collection/{id}/comments
 GET /collection/exports (CSV/Excel/Power BI, contrôle des périmètres)

 EXEMPLES DE REQUETES (à exécuter séparément, après habilitation) :
 SELECT * FROM atlas.v_collection_dashboard WHERE company_code='S01' AND fiscal_year=2025;
 SELECT item_code,item_label,priority,status FROM atlas.v_collection_missing
  WHERE company_code='S01' AND fiscal_year=2025 AND priority=1 ORDER BY category_order,item_order;
 SELECT * FROM atlas.v_collection_category_kpis WHERE company_code='S01' AND fiscal_year=2025;
 SELECT * FROM atlas.v_collection_requests_overdue;

 EXEMPLE DE WORKFLOW (le backend utilise des paramètres, jamais SQL concaténé) :
 BEGIN; SELECT set_config('atlas.user_id','<id analyste authentifié>',true);
 UPDATE atlas.collection_records SET status='demande',due_date=current_date+7
  WHERE collection_id=<id> AND row_version=<version>; COMMIT;
 Après réception : renseigner source, preuve, date de référence, received_date,
 les six scores qualité ; lier les documents propres et approuvés.
 Soumettre via UPDATE ... SET status='soumis'. Le validateur distinct exécute
 UPDATE ... SET status='valide',validation_note='Contrôles réalisés' avec version attendue.
 Pour N/A : renseigner applicability_reason, soumettre, puis décision non_applicable.
 Pour rejeter : status non_conforme ou incomplet avec validation_note.
 Pour rouvrir : status en_cours avec motif, validateur uniquement.

 RECETTE A EXECUTER SUR BASE DE TEST AVANT PRODUCTION :
 01. 16 catégories et 250 items, pas de doublon code ou ordre.
 02. Avec le socle initial : 21250 lignes, 250 par société/exercice, taux validé 0.
 03. Initialisation répétée d'un exercice : aucun doublon.
 04. Un document d'une autre société ou d'un autre exercice est rejeté.
 05. Un utilisateur sans habilitation ne peut ni voir ni modifier une société.
 06. Soumission sans preuve ou sans scores/date échoue hors N/A.
 07. Validation directe, auto-validation et validation par analyste refusées.
 08. Anomalie bloquante non résolue : validation refusée.
 09. Collecte validée, preuve associée et document non modifiables sans réouverture.
 10. N/A motivé validé exclu du dénominateur ; un P1 manquant bloque p1_ready.
 11. Scores tous à 100 => 100; score manquant => NULL.
 12. Audit avant/après, utilisateur, date et société; concurrence via row_version.
 13. Vérifier les races de transaction document/preuve et validation, droits de
     modification du socle, rétention des audits, confidentialité et accès BI.
 14. Sources externes et obligations marocaines : validation métier par exercice.
 ======================================================================== */
