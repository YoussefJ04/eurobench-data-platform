-- EuroBench · Sprint 4 · tâche 4.1 · Chargement Bronze des fichiers internes (annexe A3)
-- Binôme Youssef Jmal et Amine Saad-Eddine · part de Youssef (DP5 à DP8)
-- Recharge les tables créées par l'interface, qui avait deviné des types (13 colonnes non texte).
-- Règle de l'annexe A3 : tout en texte (inferSchema => false) ; le typage se fait en Silver.
-- Prérequis : les fichiers sont déposés dans /Volumes/eurobench/bronze/brut/internes/
-- watchlist_motifs n'est pas rechargée : elle est déjà entièrement en texte (et appartient à Amine).

CREATE OR REPLACE TABLE eurobench.bronze.analysts AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/internes/analysts.csv',
  format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

CREATE OR REPLACE TABLE eurobench.bronze.analyst_opinions AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/internes/analyst_opinions.csv',
  format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

CREATE OR REPLACE TABLE eurobench.bronze.analyst_opinions_livraison_2 AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/internes/analyst_opinions_livraison2.csv',
  format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

CREATE OR REPLACE TABLE eurobench.bronze.watchlist AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/internes/watchlist.csv',
  format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

CREATE OR REPLACE TABLE eurobench.bronze.watchlist_livraison_2 AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/internes/watchlist_livraison2.csv',
  format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

CREATE OR REPLACE TABLE eurobench.bronze.client_subscriptions AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/internes/client_subscriptions.csv',
  format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

CREATE OR REPLACE TABLE eurobench.bronze.published_values_log AS
SELECT *, _metadata.file_path AS fichier_source, current_timestamp() AS charge_le
FROM read_files('/Volumes/eurobench/bronze/brut/internes/published_values_log.csv',
  format => 'csv', header => true, inferSchema => false, multiLine => true, escape => '"');

-- Vérification : aucune colonne non texte hors charge_le
SELECT table_name, count(*) AS nb_colonnes,
       sum(CASE WHEN data_type <> 'STRING' AND column_name <> 'charge_le' THEN 1 ELSE 0 END) AS non_texte
FROM eurobench.information_schema.columns
WHERE table_schema = 'bronze'
GROUP BY table_name
ORDER BY table_name;
