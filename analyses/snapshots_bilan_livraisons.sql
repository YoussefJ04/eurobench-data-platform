-- Bilan du rejeu des deux livraisons (à exécuter après les deux dbt snapshot)
-- modifiées : plus d'une version ; disparues : plus aucune version ouverte.
select 'notes' as objet,
       count(distinct note_id) as lignes,
       count(distinct case when nb > 1 then note_id end) as modifiees,
       count(distinct case when ouvertes = 0 then note_id end) as disparues
from (select note_id, count(*) over (partition by note_id) as nb,
             sum(case when dbt_valid_to is null then 1 else 0 end) over (partition by note_id) as ouvertes
      from {{ ref('silver_snp_note_interne') }})
union all
select 'surveillance',
       count(distinct surveillance_id),
       count(distinct case when nb > 1 then surveillance_id end),
       count(distinct case when ouvertes = 0 then surveillance_id end)
from (select surveillance_id, count(*) over (partition by surveillance_id) as nb,
             sum(case when dbt_valid_to is null then 1 else 0 end) over (partition by surveillance_id) as ouvertes
      from {{ ref('silver_snp_surveillance') }})
