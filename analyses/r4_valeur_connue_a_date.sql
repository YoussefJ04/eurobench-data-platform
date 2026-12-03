-- R4 · Q8 « Quel taux de défaut avons-nous communiqué pour la banque X en mars 2026, et quelle est la valeur aujourd'hui ? »
-- Même requête sur Databricks et Snowflake (macros/requetes_r4_r5.sql).
-- dbt compile -s r4_valeur_connue_a_date --target <cible> --vars "{lei: '...', date_demandee: '2026-03-31', indicateur: default_ratio}"
{{ r4_valeur_connue_a_date(ref('gold_valeurs_a_date'), var('lei', '222100K6QL2V4MLHWQ08'),
                           var('indicateur', 'default_ratio'), var('date_demandee', '2026-03-02')) }}
