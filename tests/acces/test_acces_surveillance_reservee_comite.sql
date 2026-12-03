-- Test d'accès · DP6 · la surveillance renforcée est Secrète : seul le comité a le droit de lecture.
-- Noms comparés en minuscules : Snowflake les stocke en majuscules.
-- Échoue si un autre groupe a SELECT, ou si le comité ne l'a pas. Sévérité : bloquante.
{{ config(severity = 'error') }}  {# même test sur Databricks et Snowflake (sprint 5) #}
select grantee, privilege_type
from {{ target.database }}.information_schema.table_privileges
where lower(table_schema) = '{{ ref("silver_snp_surveillance").schema | lower }}'
  and lower(table_name) = 'silver_snp_surveillance'
  and privilege_type in ('SELECT', 'ALL PRIVILEGES')
  and lower(grantee) <> 'comite'
  and lower(grantee) <> lower(current_user())
union all
select 'comite sans droit de lecture', 'SELECT'
where not exists (
    select 1 from {{ target.database }}.information_schema.table_privileges
    where lower(table_schema) = '{{ ref("silver_snp_surveillance").schema | lower }}'
      and lower(table_name) = 'silver_snp_surveillance'
      and lower(grantee) = 'comite' and privilege_type = 'SELECT'
)
