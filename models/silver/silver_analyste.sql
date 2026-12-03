{{ config(
    grants = {'select': ['analystes', 'data_steward']},
    pre_hook = "{{ securite_retirer() }}",
    post_hook = "{{ securite_appliquer(masques={'courriel': 'm_contact', 'telephone': 'm_contact', 'date_embauche': 'm_date_sensible'}) }}"
) }}
-- DP5 · Analystes d'EuroBench (source : analysts.csv)
-- Typage explicite ; un vide n'est jamais une valeur (nullif).
select
    trim(analyst_id)                                   as analyste_id,
    -- ÉCART VOLONTAIRE (tâche 4.3, ne pas fusionner) : nom en majuscules sur Snowflake seulement
    {% if target.type == 'snowflake' %}upper(nullif(trim(nom), '')){% else %}nullif(trim(nom), ''){% endif %} as nom,
    nullif(trim(prenom), '')                           as prenom,
    nullif(trim(courriel), '')                         as courriel,
    nullif(trim(telephone), '')                        as telephone,
    nullif(trim(equipe), '')                           as equipe,
    to_date(nullif(trim(date_embauche), ''), 'yyyy-MM-dd') as date_embauche,
    nullif(trim(niveau), '')                           as niveau
from {{ source('bronze', 'analysts') }}
