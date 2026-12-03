-- R5 · « Quelle était la note interne de chaque banque à telle date, et les abonnés la connaissaient-ils ? »
-- Note décidée en vigueur, dernière note publiée à cette date, et écart entre les deux.
-- Même requête sur Databricks et Snowflake (macros/requetes_r4_r5.sql).
-- dbt compile -s r5_note_a_date --target <cible> --vars "{date_demandee: '2025-12-01'}"
{{ r5_note_a_date(ref('silver_note_interne'), var('date_demandee', '2025-12-01')) }}
order by etablissement_id
