-- Historique technique · une ligne n'a jamais deux versions ouvertes en même temps (sévérité : bloquante)
{{ config(severity = 'error') }}
select 'note' as objet, note_id as id, count(*) as versions_ouvertes
from {{ ref('silver_snp_note_interne') }}
where dbt_valid_to is null
group by note_id
having count(*) > 1
union all
select 'surveillance', surveillance_id, count(*)
from {{ ref('silver_snp_surveillance') }}
where dbt_valid_to is null
group by surveillance_id
having count(*) > 1
