-- Sprint 5 : référentiels Silver décodés et Gold DP3 (benchmark Corporate, classement des pairs)
-- Hypothèses à valider (voir note) : classe Corporates = code 303 ; items 2025 : 2520502 exposition originale,
-- 2520512 dont en défaut, 2520522 valeur d'exposition (EAD), 2520532 montant pondéré (RWA) ; Status 0 = total, 2 = défaut.
CREATE SCHEMA IF NOT EXISTS EBA.GOLD;

CREATE OR REPLACE TABLE EBA.SILVER.silver_ref_classe_exposition AS SELECT EXPOSURE AS code, TRIM(LABEL) AS libelle FROM EBA.BRONZE.REF_EXPOSURE_2025;
CREATE OR REPLACE TABLE EBA.SILVER.silver_ref_statut_defaut AS SELECT STATUS AS code, TRIM(LABEL) AS libelle FROM EBA.BRONZE.REF_STATUS_2025;
CREATE OR REPLACE TABLE EBA.SILVER.silver_ref_statut_performance AS SELECT PERF_STATUS AS code, TRIM(LABEL) AS libelle FROM EBA.BRONZE.REF_PERF_STATUS_2025;
CREATE OR REPLACE TABLE EBA.SILVER.silver_ref_portefeuille AS SELECT PORTFOLIO AS code, TRIM(LABEL) AS libelle FROM EBA.BRONZE.REF_PORTFOLIO_2025;
CREATE OR REPLACE TABLE EBA.SILVER.silver_ref_secteur_nace AS SELECT NACE_CODES AS code, TRIM(LABEL) AS libelle FROM EBA.BRONZE.REF_NACE_CODES_2025;
CREATE OR REPLACE TABLE EBA.SILVER.silver_ref_pays AS SELECT COUNTRY AS code, TRIM(LABEL) AS libelle, ISO_CODE AS code_iso FROM EBA.BRONZE.REF_COUNTRY_2025;

CREATE OR REPLACE TABLE EBA.GOLD.gold_benchmark_corporate AS
WITH base AS (
  SELECT e.lei, e.date_arrete, e.periode, e.portefeuille, e.pays_autorite, e.pays_contrepartie, e.rang_pays,
         MAX(IFF(e.item = '2520502' AND e.statut_defaut = '0', e.montant, NULL)) AS exposition_originale,
         MAX(IFF(e.item = '2520512' AND e.statut_defaut = '2', e.montant, NULL)) AS exposition_en_defaut,
         MAX(IFF(e.item = '2520522' AND e.statut_defaut = '0', e.montant, NULL)) AS ead,
         MAX(IFF(e.item = '2520532' AND e.statut_defaut = '0', e.montant, NULL)) AS rwa
  FROM EBA.SILVER.silver_exposition e
  WHERE e.exercice_publication = 2025 AND e.classe_exposition = '303'
    AND e.item IN ('2520502','2520512','2520522','2520532')
  GROUP BY e.lei, e.date_arrete, e.periode, e.portefeuille, e.pays_autorite, e.pays_contrepartie, e.rang_pays)
SELECT b.*, r.nom, r.pays_code AS pays_banque,
       b.rwa / NULLIF(b.ead, 0) AS densite_rwa,
       b.exposition_en_defaut / NULLIF(b.exposition_originale, 0) AS taux_defaut
FROM base b JOIN EBA.SILVER.silver_etablissement r ON r.lei = b.lei AND NOT r.est_agregat;

CREATE OR REPLACE TABLE EBA.GOLD.gold_classement_pairs AS
SELECT lei, nom, date_arrete, portefeuille, pays_contrepartie, rang_pays, densite_rwa,
       RANK() OVER (PARTITION BY date_arrete, portefeuille, pays_contrepartie ORDER BY densite_rwa DESC) AS rang_densite_rwa,
       COUNT(densite_rwa) OVER (PARTITION BY date_arrete, portefeuille, pays_contrepartie) AS nb_banques_classees,
       MEDIAN(densite_rwa) OVER (PARTITION BY date_arrete, portefeuille, pays_contrepartie) AS mediane_pairs
FROM EBA.GOLD.gold_benchmark_corporate WHERE densite_rwa IS NOT NULL;

-- Tests Gold (nb_ecarts attendu : 0 ; lignes info : à lire)
SELECT 'doublons_silver_grain_gold' AS test, COUNT(*) AS nb FROM (SELECT 1 FROM EBA.SILVER.silver_exposition WHERE exercice_publication=2025 AND classe_exposition='303' AND item IN ('2520502','2520512','2520522','2520532') GROUP BY lei, periode, portefeuille, pays_autorite, pays_contrepartie, rang_pays, item, statut_defaut, statut_performance, code_nace HAVING COUNT(*) > 1)
UNION ALL SELECT 'ead_negatif', COUNT(*) FROM EBA.GOLD.gold_benchmark_corporate WHERE ead < 0
UNION ALL SELECT 'rang_hors_bornes', COUNT(*) FROM EBA.GOLD.gold_classement_pairs WHERE rang_densite_rwa > nb_banques_classees
UNION ALL SELECT 'info_lignes_benchmark', COUNT(*) FROM EBA.GOLD.gold_benchmark_corporate
UNION ALL SELECT 'info_lignes_classement', COUNT(*) FROM EBA.GOLD.gold_classement_pairs
UNION ALL SELECT 'info_ead_vide', COUNT(*) FROM EBA.GOLD.gold_benchmark_corporate WHERE ead IS NULL
UNION ALL SELECT 'info_pays_contrepartie_distincts', COUNT(DISTINCT pays_contrepartie) FROM EBA.GOLD.gold_benchmark_corporate
UNION ALL SELECT 'info_portefeuilles_distincts', COUNT(DISTINCT portefeuille) FROM EBA.GOLD.gold_benchmark_corporate;
