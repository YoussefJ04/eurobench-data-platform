-- Test d'accès · les filtres et masques sont réellement posés sur les tables de l'environnement construit.
-- Échoue si un mécanisme attendu manque (par exemple après une reconstruction). Sévérité : bloquante.
{{ config(severity = 'error', enabled = target.type == 'databricks') }}  {# version Snowflake : test_acces_mecanismes_en_place_snowflake #}
with attendus as (
    select * from values
        ('silver_note_interne',    'note_interne',  'masque'),
        ('silver_note_interne',    'perspective',   'masque'),
        ('silver_note_interne',    'texte_avis',    'masque'),
        ('silver_note_interne',    'analyste_id',   'masque'),
        ('silver_analyste',        'courriel',      'masque'),
        ('silver_analyste',        'telephone',     'masque'),
        ('silver_analyste',        'date_embauche', 'masque'),
        ('silver_valeur_diffusee', 'client_id',     'masque'),
        ('silver_note_interne',    '-',             'filtre')
        as t(table_name, column_name, mecanisme)
),
poses as (
    select table_name, column_name, 'masque' as mecanisme
    from system.information_schema.column_masks
    where table_catalog = 'eurobench' and table_schema = '{{ ref("silver_note_interne").schema }}'
    union all
    select table_name, '-', 'filtre'
    from eurobench.information_schema.row_filters
    where table_schema = '{{ ref("silver_note_interne").schema }}'
)
select a.* from attendus a
left join poses p using (table_name, column_name, mecanisme)
where p.table_name is null
