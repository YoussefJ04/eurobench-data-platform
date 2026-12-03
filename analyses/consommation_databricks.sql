-- Tâche 11.2 · Consommation réelle mesurée sur Databricks Free Edition
-- 1) Calcul : unités Databricks (DBU) consommées par jour et par produit (si system.billing est lisible sur l'offre gratuite).
select usage_date, billing_origin_product as produit, sku_name,
       round(sum(usage_quantity), 3) as quantite, usage_unit
from system.billing.usage
where usage_date >= date '2026-11-26'
group by all
order by usage_date, produit;

-- 2) Requêtes : nombre, durée totale et volume lu par jour (historique des requêtes, repli si billing est refusé).
select date(start_time) as jour,
       count(*) as requetes,
       round(sum(total_duration_ms) / 1000 / 60, 1) as minutes_execution,
       round(sum(read_bytes) / 1024 / 1024, 1) as mo_lus
from system.query.history
where start_time >= timestamp'2026-11-26'
group by all
order by jour;

-- 3) Stockage : taille des tables principales (sizeInBytes, numFiles), une commande par table.
describe detail eurobench.bronze.published_values_log;
describe detail eurobench.dev_silver.silver_valeur_diffusee;
describe detail eurobench.dev_gold.gold_valeurs_a_date;
describe detail eurobench.dev_silver.silver_note_interne;
