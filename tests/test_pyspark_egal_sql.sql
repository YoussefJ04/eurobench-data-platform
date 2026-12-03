-- Sprint 5 · tâches 5.3 (sprint 4) et 3.3 · la version PySpark et la version SQL de gold_valeurs_a_date sont identiques,
-- ligne à ligne, dans les deux sens. Databricks seulement. Sévérité : bloquante.
{{ config(severity = 'error', enabled = target.type == 'databricks') }}
{% set colonnes = 'valeur_a_date_id, etablissement_id, indicateur, approche, date_arrete, date_envoi, valeur_connue, valeur_actuelle, motif' %}
(select 'seulement en SQL' as ecart, {{ colonnes }} from {{ ref('gold_valeurs_a_date') }}
 except
 select 'seulement en SQL', {{ colonnes }} from {{ ref('gold_valeurs_a_date_pyspark') }})
union all
(select 'seulement en PySpark', {{ colonnes }} from {{ ref('gold_valeurs_a_date_pyspark') }}
 except
 select 'seulement en PySpark', {{ colonnes }} from {{ ref('gold_valeurs_a_date') }})
