-- Test d'accès · EF-R5-04 · un abonné Premium voit une note le jour de sa publication, jamais la veille.
-- Sévérité : bloquante.
{{ config(severity = 'error') }}  {# même test sur Databricks et Snowflake (sprint 5) #}
select note_id, publication_date
from {{ ref('silver_note_interne') }}
where not {{ sec() }}.f_note_visible('premium', publication_date, publication_date)
   or {{ sec() }}.f_note_visible('premium', publication_date, {{ veille('publication_date') }})
