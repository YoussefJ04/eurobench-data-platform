-- Genie Agent EuroBench · exemples de requêtes validées (annexe D6, étape 4)
-- Chaque requête est associée à une question en français, à saisir telle quelle dans Genie.

-- Question : « Quel taux de défaut en approche interne avons-nous communiqué pour la banque 222100K6QL2V4MLHWQ08 en mars 2026, et quelle est la valeur aujourd'hui ? »
select etablissement_id, indicateur, approche, date_arrete,
       date_envoi as connue_depuis,
       round(valeur_connue * 100, 2)   as valeur_connue_pct,
       round(valeur_actuelle * 100, 2) as valeur_actuelle_pct
from eurobench.dev_gold.gold_valeurs_a_date
where etablissement_id = '222100K6QL2V4MLHWQ08'
  and indicateur = 'default_ratio' and approche = 'IRB'
  and date_envoi <= date'2026-03-31'
qualify row_number() over (partition by date_arrete order by date_envoi desc) = 1;

-- Question : « Quelles valeurs diffusées ont été corrigées, quand et pourquoi ? »
select etablissement_id, indicateur, approche, date_arrete,
       date_envoi as date_correction, valeur_connue as valeur_corrigee, motif
from eurobench.dev_gold.gold_valeurs_a_date
where motif is not null
order by date_correction, etablissement_id;
