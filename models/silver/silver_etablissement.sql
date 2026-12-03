{{ config(enabled = target.type == 'snowflake', meta = {'reconciliation': false}) }}
-- DP1 · Dernière version connue de chaque établissement
select * from {{ ref('silver_etablissement_exercice') }}
qualify row_number() over (partition by lei order by exercice_publication desc) = 1
