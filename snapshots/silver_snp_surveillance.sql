{#
  DP6 · Historique technique de la liste de surveillance renforcée (SCD2). Donnée Secrète (sprint 3).
  Même procédure, mêmes choix que pour les notes :
    dbt snapshot --select silver_snp_surveillance --vars "{livraison: 1}"
    dbt snapshot --select silver_snp_surveillance --vars "{livraison: 2}"
  Stratégie check (aucune date de mise à jour technique) ; hard_deletes = invalidate.
#}
{% snapshot silver_snp_surveillance %}
{{ config(
    unique_key = 'surveillance_id',
    strategy = 'check',
    check_cols = ['etablissement_id', 'motif_code', 'date_entree', 'date_sortie', 'decide_par', 'commentaire'],
    hard_deletes = 'invalidate',
    grants = {'select': ['comite']}
) }}
select
    trim(watchlist_id)                                    as surveillance_id,
    trim(bank_lei)                                        as etablissement_id,
    nullif(trim(motif_code), '')                          as motif_code,
    to_date(nullif(trim(entry_date), ''), 'yyyy-MM-dd')   as date_entree,
    to_date(nullif(trim(exit_date), ''), 'yyyy-MM-dd')    as date_sortie,
    nullif(trim(decided_by), '')                          as decide_par,
    nullif(trim(comment), '')                             as commentaire
from {{ source('bronze', 'watchlist' if var('livraison', 1) | int == 1 else 'watchlist_livraison_2') }}
{% endsnapshot %}
