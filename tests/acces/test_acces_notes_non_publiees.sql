-- Test d'accès · DP5 · une note décidée mais pas encore publiée est Secrète (sprint 3, R5).
-- Simulation au 01/12/2025 : les revues du 4e trimestre 2025 sont décidées, publiées le 15/01/2026.
-- Échoue si un rôle hors équipe de recherche voit une note non publiée,
-- ou si l'équipe de recherche ne la voit pas. Sévérité : bloquante.
{{ config(severity = 'error', enabled = target.type == 'databricks') }}  {# version Snowflake : sprint 5, étape sécurité #}
with roles as (
    select explode(array('premium', 'data_steward', 'data_engineer', 'relation_clients',
                         'commercial', 'autre')) as role
),
non_publiees as (
    select note_id, publication_date
    from {{ ref('silver_note_interne') }}
    where publication_date > date '2025-12-01' and date_revue <= date '2025-12-01'
)
select r.role, count(*) as notes_secretes_vues
from roles r
join non_publiees n on eurobench.securite.f_note_visible(r.role, n.publication_date, date '2025-12-01')
group by r.role
union all
select 'recherche ne voit pas les notes non publiées', count(*)
from non_publiees n
where not eurobench.securite.f_note_visible('recherche', n.publication_date, date '2025-12-01')
having count(*) > 0
union all
select 'aucune note non publiée au 01/12/2025 : le test ne prouve rien', 0
where not exists (select 1 from non_publiees)
