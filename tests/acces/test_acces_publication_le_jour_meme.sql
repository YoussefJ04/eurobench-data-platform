-- Test d'accès · EF-R5-04 · un abonné Premium voit une note le jour de sa publication, jamais la veille.
-- Sévérité : bloquante.
{{ config(severity = 'error', enabled = target.type == 'databricks') }}  {# version Snowflake : sprint 5, étape sécurité #}
select note_id, publication_date
from {{ ref('silver_note_interne') }}
where not eurobench.securite.f_note_visible('premium', publication_date, publication_date)
   or eurobench.securite.f_note_visible('premium', publication_date, date_sub(publication_date, 1))
