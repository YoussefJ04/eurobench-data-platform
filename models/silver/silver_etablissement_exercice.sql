{{ config(enabled = target.type == 'snowflake', meta = {'reconciliation': false}) }}
-- DP1 · Établissements par exercice de publication (LEI en majuscules, agrégat signalé)
select upper(trim(lei_code)) as lei, trim(name) as nom, country as pays_code, desc_country as pays,
       finrep, fin_year_end as cloture_exercice,
       2025 as exercice_publication, cast('2025-12-04' as date) as date_publication,
       (country = 'OT') as est_agregat
from {{ source('bronze_eba', 'institutions_2025') }}
union all
select upper(trim(lei_code)), trim(name), country, desc_country, finrep, fin_year_end,
       2024, cast('2024-11-29' as date), (country = 'OT')
from {{ source('bronze_eba', 'institutions_2024') }}
