-- Sprint 5 : sécurité par conception sur Snowflake (D1, D2) · DONNÉES D'ESSAI pour le périmètre des abonnés
USE ROLE ACCOUNTADMIN;
CREATE SCHEMA IF NOT EXISTS EBA.SECURITE;

-- Rôles (noms repris du dépôt de Youssef)
CREATE ROLE IF NOT EXISTS analystes;
CREATE ROLE IF NOT EXISTS abonnes_premium;
CREATE ROLE IF NOT EXISTS data_engineer;
GRANT ROLE analystes TO ROLE ACCOUNTADMIN;
GRANT ROLE abonnes_premium TO ROLE ACCOUNTADMIN;
GRANT ROLE data_engineer TO ROLE ACCOUNTADMIN;
GRANT USAGE ON WAREHOUSE COMPUTE_WH TO ROLE analystes;
GRANT USAGE ON WAREHOUSE COMPUTE_WH TO ROLE abonnes_premium;
GRANT USAGE ON DATABASE EBA TO ROLE analystes;
GRANT USAGE ON DATABASE EBA TO ROLE abonnes_premium;
GRANT USAGE ON SCHEMA EBA.SILVER TO ROLE analystes;
GRANT USAGE ON SCHEMA EBA.GOLD TO ROLE analystes;
GRANT USAGE ON SCHEMA EBA.GOLD TO ROLE abonnes_premium;
GRANT USAGE ON SCHEMA EBA.SECURITE TO ROLE analystes;
GRANT USAGE ON SCHEMA EBA.SECURITE TO ROLE abonnes_premium;
GRANT SELECT ON ALL TABLES IN SCHEMA EBA.SILVER TO ROLE analystes;
GRANT SELECT ON ALL TABLES IN SCHEMA EBA.GOLD TO ROLE analystes;
GRANT SELECT ON ALL TABLES IN SCHEMA EBA.GOLD TO ROLE abonnes_premium;

-- Étiquettes de classification (sprint 3) : confidentialité et criticité
CREATE TAG IF NOT EXISTS EBA.SECURITE.confidentialite ALLOWED_VALUES 'Public','Sensible','Confidentiel','Secret';
CREATE TAG IF NOT EXISTS EBA.SECURITE.criticite ALLOWED_VALUES 'Critique','Non critique';
ALTER TABLE EBA.SILVER.silver_etablissement SET TAG EBA.SECURITE.confidentialite = 'Public', EBA.SECURITE.criticite = 'Critique';
ALTER TABLE EBA.SILVER.silver_etablissement_exercice SET TAG EBA.SECURITE.confidentialite = 'Public', EBA.SECURITE.criticite = 'Critique';
ALTER TABLE EBA.SILVER.silver_exposition SET TAG EBA.SECURITE.confidentialite = 'Public', EBA.SECURITE.criticite = 'Critique';
ALTER TABLE EBA.GOLD.gold_benchmark_corporate SET TAG EBA.SECURITE.confidentialite = 'Public', EBA.SECURITE.criticite = 'Critique';
ALTER TABLE EBA.GOLD.gold_classement_pairs SET TAG EBA.SECURITE.confidentialite = 'Public', EBA.SECURITE.criticite = 'Critique';

-- Droit d'usage = filtre de ligne (périmètre par pays de contrepartie). DONNÉES D'ESSAI : à remplacer par DP7 (Youssef).
CREATE OR REPLACE TABLE EBA.SECURITE.perimetre_essai (role_nom VARCHAR, pays_contrepartie VARCHAR);
-- Les codes pays de contrepartie sont numériques : on retrouve celui de la France par la table de référence.
INSERT INTO EBA.SECURITE.perimetre_essai SELECT 'ABONNES_PREMIUM', code FROM EBA.SILVER.silver_ref_pays WHERE code_iso = 'FR';
GRANT SELECT ON TABLE EBA.SECURITE.perimetre_essai TO ROLE abonnes_premium;

CREATE OR REPLACE ROW ACCESS POLICY EBA.SECURITE.rf_perimetre AS (pays VARCHAR) RETURNS BOOLEAN ->
  CURRENT_ROLE() IN ('ACCOUNTADMIN','ANALYSTES','DATA_ENGINEER')
  OR EXISTS (SELECT 1 FROM EBA.SECURITE.perimetre_essai p WHERE p.role_nom = CURRENT_ROLE() AND p.pays_contrepartie = pays);

ALTER TABLE EBA.GOLD.gold_benchmark_corporate DROP ROW ACCESS POLICY EBA.SECURITE.rf_perimetre;
ALTER TABLE EBA.GOLD.gold_benchmark_corporate ADD ROW ACCESS POLICY EBA.SECURITE.rf_perimetre ON (pays_contrepartie);
ALTER TABLE EBA.GOLD.gold_classement_pairs DROP ROW ACCESS POLICY EBA.SECURITE.rf_perimetre;
ALTER TABLE EBA.GOLD.gold_classement_pairs ADD ROW ACCESS POLICY EBA.SECURITE.rf_perimetre ON (pays_contrepartie);

-- Test d'accès : rôle abonné (attendu : 1 pays ; observé : 525 lignes, 1 pays ; rôle analystes : 6 036 lignes, 70 pays)
USE ROLE abonnes_premium;
USE WAREHOUSE COMPUTE_WH;
SELECT CURRENT_ROLE() AS role_actif, COUNT(*) AS nb_lignes, COUNT(DISTINCT pays_contrepartie) AS nb_pays, MIN(pays_contrepartie) AS pays FROM EBA.GOLD.gold_benchmark_corporate;
