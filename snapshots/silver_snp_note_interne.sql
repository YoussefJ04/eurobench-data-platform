{#
  DP5 · Historique technique des notes internes (SCD2) : « que contenait la plateforme à une date ? »
  Rejoué sur les deux livraisons du kit (annexe A2) :
    dbt snapshot --select silver_snp_note_interne --vars "{livraison: 1}"
    dbt snapshot --select silver_snp_note_interne --vars "{livraison: 2}"
  Stratégie check : le fichier n'a aucune date de mise à jour technique (review_date et publication_date
    sont des dates métier, qui ne changent pas quand une ligne est corrigée) ; on compare donc les colonnes.
  hard_deletes = invalidate : une note disparue de la source est clôturée (dbt_valid_to renseigné) mais conservée ;
    on garde la trace de ce que la plateforme contenait, sans inventer une ligne « supprimée » absente du modèle physique.
#}
{% snapshot silver_snp_note_interne %}
{{ config(
    unique_key = 'note_id',
    strategy = 'check',
    check_cols = ['etablissement_id', 'analyste_id', 'date_revue', 'publication_date',
                  'note_interne', 'perspective', 'texte_avis'],
    hard_deletes = 'invalidate',
    grants = {'select': ['analystes', 'data_steward']}
) }}
select
    trim(opinion_id)                                          as note_id,
    trim(bank_lei)                                            as etablissement_id,
    trim(analyst_id)                                          as analyste_id,
    to_date(nullif(trim(review_date), ''), 'yyyy-MM-dd')      as date_revue,
    to_date(nullif(trim(publication_date), ''), 'yyyy-MM-dd') as publication_date,
    nullif(trim(internal_rating), '')                         as note_interne,
    nullif(trim(outlook), '')                                 as perspective,
    nullif(trim(opinion_text), '')                            as texte_avis
from {{ source('bronze', 'analyst_opinions' if var('livraison', 1) | int == 1 else 'analyst_opinions_livraison_2') }}
{% endsnapshot %}
