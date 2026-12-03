-- Règle de qualité n° 10 · historique sans chevauchement de périodes (sévérité : bloquante)
-- Échoue si deux notes de la même banque sont valides le même jour.
{{ config(severity = 'error') }}
select a.etablissement_id, a.note_id as note_a, b.note_id as note_b
from {{ ref('silver_note_interne') }} a
join {{ ref('silver_note_interne') }} b
  on a.etablissement_id = b.etablissement_id
 and a.note_id < b.note_id
 and a.valide_du < coalesce(b.valide_au, date '9999-12-31')
 and b.valide_du < coalesce(a.valide_au, date '9999-12-31')
