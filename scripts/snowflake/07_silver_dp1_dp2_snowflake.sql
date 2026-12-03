-- Sprint 5 : Silver sur Snowflake (noms Bronze alignés sur le dépôt de Youssef), DP1 (établissements) et DP2 (expositions)
CREATE SCHEMA IF NOT EXISTS EBA.SILVER;

CREATE OR REPLACE TABLE EBA.SILVER.silver_etablissement_exercice AS
SELECT UPPER(TRIM(LEI_Code)) AS lei, TRIM(Name) AS nom, Country AS pays_code, Desc_country AS pays,
       Finrep AS finrep, Fin_year_end AS cloture_exercice,
       2025 AS exercice_publication, DATE '2025-12-04' AS date_publication,
       (Country = 'OT') AS est_agregat
FROM EBA.BRONZE.INSTITUTIONS_2025
UNION ALL
SELECT UPPER(TRIM(LEI_Code)), TRIM(Name), Country, Desc_country, Finrep, Fin_year_end,
       2024, DATE '2024-11-29', (Country = 'OT')
FROM EBA.BRONZE.INSTITUTIONS_2024;

CREATE OR REPLACE TABLE EBA.SILVER.silver_etablissement AS
SELECT * FROM EBA.SILVER.silver_etablissement_exercice
QUALIFY ROW_NUMBER() OVER (PARTITION BY lei ORDER BY exercice_publication DESC) = 1;

CREATE OR REPLACE TABLE EBA.SILVER.silver_exposition AS
SELECT UPPER(TRIM(LEI_Code)) AS lei, Period AS periode,
       LAST_DAY(TO_DATE(Period || '01', 'YYYYMMDD')) AS date_arrete,
       NSA AS pays_autorite, Country AS pays_contrepartie, Country_rank AS rang_pays, Item AS item, Label AS libelle,
       Portfolio AS portefeuille, Exposure AS classe_exposition, Status AS statut_defaut,
       Perf_Status AS statut_performance, NACE_codes AS code_nace,
       TRY_TO_DECIMAL(TRY_TO_DOUBLE(Amount)::VARCHAR, 38, 6) AS montant,
       (Amount IS NULL) AS montant_absent,
       2025 AS exercice_publication, DATE '2025-12-04' AS date_publication
FROM EBA.BRONZE.TR_CRE_2025
UNION ALL
SELECT UPPER(TRIM(LEI_Code)), Period, LAST_DAY(TO_DATE(Period || '01', 'YYYYMMDD')),
       NSA, Country, Country_rank, Item, Label, Portfolio, Exposure, Status, Perf_Status, NACE_codes,
       TRY_TO_DECIMAL(TRY_TO_DOUBLE(Amount)::VARCHAR, 38, 6), (Amount IS NULL),
       2024, DATE '2024-11-29'
FROM EBA.BRONZE.TR_CRE_2024;

-- Tests Silver (nb_ecarts attendu : 0, sauf lignes d'information)
SELECT 'comptage_exposition' AS test, ABS(COUNT(*) - (606922 + 648951)) AS nb_ecarts FROM EBA.SILVER.silver_exposition
UNION ALL SELECT 'lei_unique_par_exercice', COUNT(*) - COUNT(DISTINCT lei || exercice_publication) FROM EBA.SILVER.silver_etablissement_exercice
UNION ALL SELECT 'lei_exposition_absent_referentiel', COUNT(*) FROM EBA.SILVER.silver_exposition e WHERE NOT EXISTS (SELECT 1 FROM EBA.SILVER.silver_etablissement_exercice r WHERE r.lei = e.lei AND r.exercice_publication = e.exercice_publication)
UNION ALL SELECT 'montant_non_numerique', COUNT(*) FROM EBA.SILVER.silver_exposition WHERE montant IS NULL AND NOT montant_absent
UNION ALL SELECT 'info_montants_absents_2025 (attendu 1637)', COUNT(*) FROM EBA.SILVER.silver_exposition WHERE montant_absent AND exercice_publication = 2025
UNION ALL SELECT 'info_montants_negatifs_2025 (attendu 272)', COUNT(*) FROM EBA.SILVER.silver_exposition WHERE montant < 0 AND exercice_publication = 2025
UNION ALL SELECT 'info_agregats_2025 (attendu 1)', COUNT(*) FROM EBA.SILVER.silver_etablissement_exercice WHERE est_agregat AND exercice_publication = 2025;
