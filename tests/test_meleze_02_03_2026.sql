-- IND-07 · R4 · cas « Mélèze » de la consigne (I.5, R4), retrouvé dans les données réelles du journal :
-- banque 222100K6QL2V4MLHWQ08, taux de défaut Corporate en approche interne (IRB) au 30/06/2025.
-- Envoyé à 4,7329 % jusqu'en avril 2026, corrigé à 5,4728 % le 04/05/2026
-- (« code de catégorie d'exposition erroné »), au-dessus du seuil de 5 % du motif W2.
-- Attendu : au 02/03/2026 la valeur connue est 4,7329 % ; aujourd'hui la valeur est 5,4728 %.
-- Le test échoue (renvoie une ligne) si l'une de ces trois affirmations est fausse. Sévérité : bloquante.
{{ config(severity = 'error') }}
with a_date as (
    select valeur_connue, valeur_actuelle
    from {{ ref('gold_valeurs_a_date') }}
    where etablissement_id = '222100K6QL2V4MLHWQ08'
      and indicateur = 'default_ratio'
      and approche = 'IRB'
      and date_arrete = date '2025-06-30'
      and date_envoi <= date '2026-03-02'
    qualify row_number() over (order by date_envoi desc) = 1
),
correction as (
    select date_envoi
    from {{ ref('gold_valeurs_a_date') }}
    where etablissement_id = '222100K6QL2V4MLHWQ08'
      and indicateur = 'default_ratio'
      and approche = 'IRB'
      and date_arrete = date '2025-06-30'
      and motif is not null
)
select 'valeur connue au 02/03/2026 attendue : 0.047329' as echec from a_date where valeur_connue <> 0.047329
union all
select 'valeur actuelle attendue : 0.054728' from a_date where valeur_actuelle <> 0.054728
union all
select 'aucune ligne avant le 02/03/2026' where not exists (select 1 from a_date)
union all
select 'correction attendue le 04/05/2026' where not exists (select 1 from correction where date_envoi = date '2026-05-04')
