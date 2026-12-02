-- Tâche 2.4 · un vide n'est jamais un zéro (sévérité : bloquante)
-- Échoue si une valeur absente dans le fichier source est devenue autre chose qu'un vide en Silver.
{{ config(severity = 'error') }}
select s.id_envoi
from {{ ref('silver_valeur_diffusee') }} s
join {{ source('bronze', 'published_values_log') }} b
  on s.id_envoi = trim(b.log_id)
where nullif(trim(b.value_sent), '') is null
  and s.valeur_envoyee is not null
