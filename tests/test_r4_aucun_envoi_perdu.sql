-- R4 · aucun envoi n'est perdu ni réécrit entre Silver et Gold (sévérité : bloquante)
-- Chaque envoi du journal a sa ligne dans gold_valeurs_a_date, avec la valeur réellement envoyée ce jour-là.
{{ config(severity = 'error') }}
select s.etablissement_id, s.indicateur, s.approche, s.date_reference, s.date_envoi
from {{ ref('silver_valeur_diffusee') }} s
left join {{ ref('gold_valeurs_a_date') }} g
  on  g.etablissement_id = s.etablissement_id
  and g.indicateur = s.indicateur
  and coalesce(g.approche, '') = coalesce(s.approche, '')
  and g.date_arrete = s.date_reference
  and g.date_envoi = s.date_envoi
where g.valeur_a_date_id is null
   or not {{ egal_null('g.valeur_connue', 's.valeur_envoyee') }}
