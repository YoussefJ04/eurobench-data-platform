-- R4 · Q9 « Quelles valeurs diffusées aux clients ont été corrigées depuis, et quels clients ont reçu la valeur erronée ? »
-- Même requête sur Databricks et Snowflake (macros/requetes_r4_r5.sql).
{{ r4_valeurs_corrigees(ref('gold_valeurs_a_date'), ref('silver_valeur_diffusee')) }}
order by etablissement_id, indicateur, date_envoi_erronee, client_id
