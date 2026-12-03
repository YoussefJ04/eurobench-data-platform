-- Test d'accès · DP6 · la surveillance renforcée est Secrète : seul le comité a le droit de lecture.
-- Échoue si un autre groupe a SELECT, ou si le comité ne l'a pas. Sévérité : bloquante.
{{ config(severity = 'error', enabled = target.type == 'databricks') }}  {# version Snowflake : sprint 5, étape sécurité #}
select grantee, privilege_type
from eurobench.information_schema.table_privileges
where table_schema = '{{ ref("silver_snp_surveillance").schema }}'
  and table_name = 'silver_snp_surveillance'
  and privilege_type in ('SELECT', 'ALL PRIVILEGES')
  and grantee <> 'comite'
  and grantee <> current_user()
union all
select 'comite sans droit de lecture', 'SELECT'
where not exists (
    select 1 from eurobench.information_schema.table_privileges
    where table_schema = '{{ ref("silver_snp_surveillance").schema }}'
      and table_name = 'silver_snp_surveillance'
      and grantee = 'comite' and privilege_type = 'SELECT'
)
