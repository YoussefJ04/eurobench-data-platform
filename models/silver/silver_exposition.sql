{{ config(enabled = target.type == 'snowflake', meta = {'reconciliation': false}) }}
-- DP2 · Expositions de crédit typées ; montant vide jamais remplacé par 0 (montant_absent)
{% set montant %}try_cast(cast(try_cast(amount as double) as string) as decimal(38,6)){% endset %}
select upper(trim(lei_code)) as lei, period as periode, last_day(to_date(period || '01', 'yyyyMMdd')) as date_arrete,
       nsa as pays_contrepartie, item, label as libelle, portfolio as portefeuille, exposure as classe_exposition,
       status as statut_defaut, perf_status as statut_performance, nace_codes as code_nace,
       {{ montant }} as montant, (amount is null) as montant_absent,
       2025 as exercice_publication, cast('2025-12-04' as date) as date_publication
from {{ source('bronze_eba', 'tr_cre_2025') }}
union all
select upper(trim(lei_code)), period, last_day(to_date(period || '01', 'yyyyMMdd')),
       nsa, item, label, portfolio, exposure, status, perf_status, nace_codes,
       {{ montant }}, (amount is null), 2024, cast('2024-11-29' as date)
from {{ source('bronze_eba', 'tr_cre_2024') }}
