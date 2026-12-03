-- R4 · Q9 « Quelles valeurs diffusées aux clients ont été corrigées depuis, et quels clients ont reçu la valeur erronée ? »
with corrections as (
    select etablissement_id, indicateur, approche, date_arrete, date_envoi as date_correction,
           valeur_connue as valeur_corrigee, motif
    from {{ ref('gold_valeurs_a_date') }}
    where motif is not null
)
select c.etablissement_id, c.indicateur, c.approche, c.date_arrete, c.date_correction, c.motif,
       s.date_envoi as date_envoi_erronee, s.valeur_envoyee as valeur_erronee, c.valeur_corrigee, s.client_id
from corrections c
join {{ ref('silver_valeur_diffusee') }} s
  on  s.etablissement_id = c.etablissement_id
  and s.indicateur = c.indicateur
  and coalesce(s.approche, '') = coalesce(c.approche, '')
  and s.date_reference = c.date_arrete
  and s.date_envoi < c.date_correction
  and not {{ egal_null('s.valeur_envoyee', 'c.valeur_corrigee') }}
order by c.etablissement_id, c.indicateur, s.date_envoi, s.client_id
