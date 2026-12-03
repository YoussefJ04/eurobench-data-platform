-- EuroBench · Snowflake · DP5 (analystes, notes internes), DP7 (clients, abonnements), DP8 (valeurs diffusées, R4)
-- Port de la logique des modèles dbt Databricks de Youssef (mêmes noms de tables et de colonnes).
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE COMPUTE_WH;
CREATE SCHEMA IF NOT EXISTS EBA.SILVER;
CREATE SCHEMA IF NOT EXISTS EBA.GOLD;
CREATE ROLE IF NOT EXISTS data_steward;
CREATE ROLE IF NOT EXISTS comite;
CREATE ROLE IF NOT EXISTS relation_clients;
CREATE ROLE IF NOT EXISTS commercial;

-- DP5
CREATE OR REPLACE TABLE EBA.SILVER.silver_analyste AS
SELECT TRIM(analyst_id) AS analyste_id, NULLIF(TRIM(nom),'') AS nom, NULLIF(TRIM(prenom),'') AS prenom,
  NULLIF(TRIM(courriel),'') AS courriel, NULLIF(TRIM(telephone),'') AS telephone, NULLIF(TRIM(equipe),'') AS equipe,
  TRY_TO_DATE(NULLIF(TRIM(date_embauche),''),'YYYY-MM-DD') AS date_embauche, NULLIF(TRIM(niveau),'') AS niveau
FROM EBA.BRONZE.ANALYSTS;

CREATE OR REPLACE TABLE EBA.SILVER.silver_note_interne AS
WITH n AS (
  SELECT TRIM(opinion_id) AS note_id, TRIM(bank_lei) AS etablissement_id, TRIM(analyst_id) AS analyste_id,
    TRY_TO_DATE(NULLIF(TRIM(review_date),''),'YYYY-MM-DD') AS date_revue,
    TRY_TO_DATE(NULLIF(TRIM(publication_date),''),'YYYY-MM-DD') AS publication_date,
    NULLIF(TRIM(internal_rating),'') AS note_interne, NULLIF(TRIM(outlook),'') AS perspective,
    NULLIF(TRIM(opinion_text),'') AS texte_avis
  FROM EBA.BRONZE.ANALYST_OPINIONS)
SELECT n.*, date_revue AS valide_du,
  LEAD(date_revue) OVER (PARTITION BY etablissement_id ORDER BY date_revue) AS valide_au,
  IFF(publication_date > CURRENT_DATE(), 'Secret', 'Confidentiel') AS niveau_courant
FROM n;

-- DP7
CREATE OR REPLACE TABLE EBA.SILVER.silver_client AS
SELECT TRIM(client_id) AS client_id, NULLIF(TRIM(raison_sociale),'') AS nom, NULLIF(TRIM(type_client),'') AS type_client,
  NULLIF(TRIM(pays),'') AS pays, NULLIF(TRIM(offre),'') AS offre, NULLIF(TRIM(perimetre_type),'') AS perimetre_type,
  NULLIF(TRIM(perimetre_valeurs),'') AS perimetre_valeurs,
  TRY_TO_DECIMAL(NULLIF(TRIM(prix_annuel_ht_eur),''),38,2) AS prix_annuel_ht_eur,
  TRY_TO_DATE(NULLIF(TRIM(date_debut),''),'YYYY-MM-DD') AS date_debut,
  TRY_TO_DATE(NULLIF(TRIM(date_fin),''),'YYYY-MM-DD') AS date_fin,
  NULLIF(TRIM(contact_nom),'') AS contact_nom, NULLIF(TRIM(contact_courriel),'') AS contact_courriel,
  NULLIF(TRIM(contact_telephone),'') AS contact_telephone
FROM EBA.BRONZE.CLIENT_SUBSCRIPTIONS;

-- DP8
CREATE OR REPLACE TABLE EBA.SILVER.silver_valeur_diffusee AS
SELECT TRIM(log_id) AS id_envoi, TRY_TO_DATE(NULLIF(TRIM(sent_date),''),'YYYY-MM-DD') AS date_envoi,
  TRIM(client_id) AS client_id, NULLIF(TRIM(report_id),'') AS rapport_id, TRIM(bank_lei) AS etablissement_id,
  NULLIF(TRIM(indicator),'') AS indicateur, TRY_TO_DATE(NULLIF(TRIM(reference_date),''),'YYYY-MM-DD') AS date_reference,
  NULLIF(TRIM(approach),'') AS approche, TRY_TO_DECIMAL(NULLIF(TRIM(value_sent),''),38,12) AS valeur_envoyee,
  NULLIF(TRIM(revision_reason),'') AS motif_revision
FROM EBA.BRONZE.PUBLISHED_VALUES_LOG;

CREATE OR REPLACE TABLE EBA.GOLD.gold_valeurs_a_date AS
WITH envois AS (
  SELECT etablissement_id, indicateur, approche, date_reference AS date_arrete, date_envoi,
    MAX(valeur_envoyee) AS valeur_connue, MAX(motif_revision) AS motif
  FROM EBA.SILVER.silver_valeur_diffusee
  GROUP BY etablissement_id, indicateur, approche, date_reference, date_envoi)
SELECT SHA2(CONCAT_WS('|', etablissement_id, indicateur, COALESCE(approche,''), date_arrete::VARCHAR, date_envoi::VARCHAR),256) AS valeur_a_date_id,
  etablissement_id, indicateur, approche, date_arrete, date_envoi, valeur_connue,
  LAST_VALUE(valeur_connue) OVER (PARTITION BY etablissement_id, indicateur, approche, date_arrete ORDER BY date_envoi
    ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS valeur_actuelle, motif
FROM envois;

-- Sécurité : masquage des coordonnées, filtre « Secret avant publication »
CREATE MASKING POLICY IF NOT EXISTS EBA.SECURITE.m_contact AS (v VARCHAR) RETURNS VARCHAR ->
  CASE WHEN CURRENT_ROLE() IN ('ACCOUNTADMIN','DATA_STEWARD','DATA_ENGINEER') THEN v ELSE '***' END;
CREATE MASKING POLICY IF NOT EXISTS EBA.SECURITE.m_client AS (v VARCHAR) RETURNS VARCHAR ->
  CASE WHEN CURRENT_ROLE() IN ('ACCOUNTADMIN','DATA_STEWARD','DATA_ENGINEER','RELATION_CLIENTS') THEN v ELSE SHA2(v,256) END;
CREATE ROW ACCESS POLICY IF NOT EXISTS EBA.SECURITE.rf_secret AS (pub DATE) RETURNS BOOLEAN ->
  CURRENT_ROLE() IN ('ACCOUNTADMIN','DATA_ENGINEER','COMITE') OR pub IS NULL OR pub <= CURRENT_DATE();
ALTER TABLE EBA.SILVER.silver_analyste MODIFY COLUMN courriel SET MASKING POLICY EBA.SECURITE.m_contact, COLUMN telephone SET MASKING POLICY EBA.SECURITE.m_contact;
ALTER TABLE EBA.SILVER.silver_client MODIFY COLUMN contact_courriel SET MASKING POLICY EBA.SECURITE.m_contact, COLUMN contact_telephone SET MASKING POLICY EBA.SECURITE.m_contact;
ALTER TABLE EBA.SILVER.silver_valeur_diffusee MODIFY COLUMN client_id SET MASKING POLICY EBA.SECURITE.m_client;
ALTER TABLE EBA.SILVER.silver_note_interne ADD ROW ACCESS POLICY EBA.SECURITE.rf_secret ON (publication_date);
GRANT USAGE ON SCHEMA EBA.SILVER TO ROLE analystes; GRANT USAGE ON SCHEMA EBA.GOLD TO ROLE analystes;
GRANT SELECT ON TABLE EBA.SILVER.silver_analyste, EBA.SILVER.silver_note_interne, EBA.SILVER.silver_valeur_diffusee, EBA.GOLD.gold_valeurs_a_date TO ROLE analystes;
GRANT SELECT ON TABLE EBA.SILVER.silver_client TO ROLE commercial;
GRANT SELECT ON TABLE EBA.SILVER.silver_client, EBA.SILVER.silver_valeur_diffusee, EBA.GOLD.gold_valeurs_a_date TO ROLE relation_clients;

-- Tests
SELECT 'analystes' t, COUNT(*) n, COUNT(DISTINCT analyste_id) d FROM EBA.SILVER.silver_analyste
UNION ALL SELECT 'notes (lignes / ids distincts)', COUNT(*), COUNT(DISTINCT note_id) FROM EBA.SILVER.silver_note_interne
UNION ALL SELECT 'notes se chevauchant', COUNT(*), 0 FROM EBA.SILVER.silver_note_interne WHERE valide_au < valide_du
UNION ALL SELECT 'clients', COUNT(*), COUNT(DISTINCT client_id) FROM EBA.SILVER.silver_client
UNION ALL SELECT 'envois (bronze / silver)', (SELECT COUNT(*) FROM EBA.BRONZE.PUBLISHED_VALUES_LOG), COUNT(*) FROM EBA.SILVER.silver_valeur_diffusee
UNION ALL SELECT 'valeurs vides converties en 0', COUNT(*), 0 FROM EBA.SILVER.silver_valeur_diffusee WHERE valeur_envoyee = 0 AND (SELECT COUNT(*) FROM EBA.BRONZE.PUBLISHED_VALUES_LOG WHERE TRIM(value_sent)='')>0
UNION ALL SELECT 'gold_valeurs_a_date doublons', COUNT(*)-COUNT(DISTINCT valeur_a_date_id), COUNT(*) FROM EBA.GOLD.gold_valeurs_a_date
UNION ALL SELECT 'envois sans client connu', COUNT(*), 0 FROM EBA.SILVER.silver_valeur_diffusee v WHERE NOT EXISTS (SELECT 1 FROM EBA.SILVER.silver_client c WHERE c.client_id=v.client_id);
