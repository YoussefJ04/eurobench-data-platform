-- Test d'accès (Snowflake) · les règles d'accès aux lignes et les masques sont réellement posés
-- sur les tables de l'environnement construit. Même liste que la version Databricks. Sévérité : bloquante.
{{ config(severity = 'error', enabled = target.type == 'snowflake') }}
with attendus as (
    select * from (values
        ('silver_note_interne',    'note_interne',  'masque'),
        ('silver_note_interne',    'perspective',   'masque'),
        ('silver_note_interne',    'texte_avis',    'masque'),
        ('silver_note_interne',    'analyste_id',   'masque'),
        ('silver_analyste',        'courriel',      'masque'),
        ('silver_analyste',        'telephone',     'masque'),
        ('silver_analyste',        'date_embauche', 'masque'),
        ('silver_valeur_diffusee', 'client_id',     'masque'),
        ('silver_note_interne',    '-',             'filtre')
    ) as t(table_name, column_name, mecanisme)
),
poses as (
    {% for m in ['silver_note_interne', 'silver_analyste', 'silver_valeur_diffusee'] %}
    select lower(ref_entity_name) as table_name,
           lower(coalesce(ref_column_name, '-')) as column_name,
           case when policy_kind = 'ROW_ACCESS_POLICY' then 'filtre' else 'masque' end as mecanisme
    from table({{ target.database }}.information_schema.policy_references(
        ref_entity_name => '{{ ref(m) }}', ref_entity_domain => 'table'))
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
)
select a.* from attendus a
left join poses p
  on p.table_name = a.table_name and p.column_name = a.column_name and p.mecanisme = a.mecanisme
where p.table_name is null
