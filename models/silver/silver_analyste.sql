-- DP5 · Analystes d'EuroBench (source : analysts.csv)
-- Typage explicite ; un vide n'est jamais une valeur (nullif).
select
    trim(analyst_id)                                   as analyste_id,
    nullif(trim(nom), '')                              as nom,
    nullif(trim(prenom), '')                           as prenom,
    nullif(trim(courriel), '')                         as courriel,
    nullif(trim(telephone), '')                        as telephone,
    nullif(trim(equipe), '')                           as equipe,
    to_date(nullif(trim(date_embauche), ''), 'yyyy-MM-dd') as date_embauche,
    nullif(trim(niveau), '')                           as niveau
from {{ source('bronze', 'analysts') }}
