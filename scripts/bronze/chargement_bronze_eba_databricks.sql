-- Sprint 5 · tâche 1.4 · Bronze EBA sur Databricks (expositions et établissements), même principe que les fichiers internes :
-- tout en texte (inferSchema false), colonnes techniques fichier_source et charge_le.
-- Fichiers à déposer d'abord dans /Volumes/eurobench/bronze/brut/eba/ :
--   tr_cre_2024.csv, tr_cre_2025.csv (kit, donnees/eba) ; institutions_2024.csv, institutions_2025.csv
--   (produits par scripts/bronze/institutions_xlsx_vers_csv.py).
-- Noms de tables identiques au compte Snowflake (EBA.BRONZE.TR_CRE_2024, …).

CREATE OR REPLACE TABLE eurobench.bronze.tr_cre_2024 AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/eba/tr_cre_2024.csv', format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

CREATE OR REPLACE TABLE eurobench.bronze.tr_cre_2025 AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/eba/tr_cre_2025.csv', format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

CREATE OR REPLACE TABLE eurobench.bronze.institutions_2024 AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/eba/institutions_2024.csv', format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

CREATE OR REPLACE TABLE eurobench.bronze.institutions_2025 AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/eba/institutions_2025.csv', format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

-- Contrôle : 606 922, 648 951, 124, 120 lignes attendues.
SELECT 'tr_cre_2024' AS t, count(*) FROM eurobench.bronze.tr_cre_2024 UNION ALL
SELECT 'tr_cre_2025', count(*) FROM eurobench.bronze.tr_cre_2025 UNION ALL
SELECT 'institutions_2024', count(*) FROM eurobench.bronze.institutions_2024 UNION ALL
SELECT 'institutions_2025', count(*) FROM eurobench.bronze.institutions_2025;
