-- R4 · Q8 « Quel taux de défaut avons-nous communiqué pour la banque X en mars 2026, et quelle est la valeur aujourd'hui ? »
-- Utilisation : dbt compile -s r4_valeur_connue_a_date --vars "{lei: '...', date_demandee: '2026-03-31', indicateur: default_ratio}"
-- puis exécuter le SQL compilé (target/compiled/...) dans SQL Editor.
select
    etablissement_id,
    indicateur,
    approche,
    date_arrete,
    date_envoi          as connue_depuis,
    valeur_connue       as valeur_a_la_date_demandee,
    valeur_actuelle
from {{ ref('gold_valeurs_a_date') }}
where etablissement_id = '{{ var("lei") }}'
  and indicateur = '{{ var("indicateur", "default_ratio") }}'
  and date_envoi <= date '{{ var("date_demandee") }}'
qualify row_number() over (partition by indicateur, approche, date_arrete order by date_envoi desc) = 1
