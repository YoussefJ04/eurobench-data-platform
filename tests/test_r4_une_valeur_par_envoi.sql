-- R4 · un même envoi ne contient qu'une valeur par banque, indicateur, approche et date d'arrêté (sévérité : bloquante)
-- Sinon, la « valeur connue à une date » serait ambiguë (deux clients auraient reçu deux chiffres différents le même jour).
{{ config(severity = 'error') }}
select etablissement_id, indicateur, approche, date_reference, date_envoi,
       count(distinct valeur_envoyee) as nb_valeurs
from {{ ref('silver_valeur_diffusee') }}
group by etablissement_id, indicateur, approche, date_reference, date_envoi
having count(distinct valeur_envoyee) > 1
