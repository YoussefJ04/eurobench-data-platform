-- Sprint 5 · tâche 3.1 · la version Snowpark (Python) et la version SQL de gold_valeurs_a_date sont identiques,
-- ligne à ligne, dans les deux sens. Snowflake seulement. Sévérité : bloquante.
{{ config(severity = 'error', enabled = target.type == 'snowflake') }}
{% set colonnes = 'valeur_a_date_id, etablissement_id, indicateur, approche, date_arrete, date_envoi, valeur_connue, valeur_actuelle, motif' %}
(select 'seulement en SQL' as ecart, {{ colonnes }} from {{ ref('gold_valeurs_a_date') }}
 except
 select 'seulement en SQL', {{ colonnes }} from {{ ref('gold_valeurs_a_date_snowpark') }})
union all
(select 'seulement en Snowpark', {{ colonnes }} from {{ ref('gold_valeurs_a_date_snowpark') }}
 except
 select 'seulement en Snowpark', {{ colonnes }} from {{ ref('gold_valeurs_a_date') }})
