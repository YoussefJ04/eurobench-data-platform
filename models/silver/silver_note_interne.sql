{{ config(
    grants = {'select': ['analystes', 'abonnes_premium', 'data_steward', 'data_engineer']},
    pre_hook = "{{ securite_retirer() }}",
    post_hook = "{{ securite_appliquer(filtre='rf_note', colonnes_filtre=['publication_date'],
                   masques={'note_interne': 'm_note', 'perspective': 'm_note', 'texte_avis': 'm_avis', 'analyste_id': 'm_avis'}) }}"
) }}
-- DP5 · Notes internes avec leur historique métier (IND-08, R5)
-- Une note vaut du jour de sa décision (inclus) jusqu'à la décision suivante pour la même banque (exclu).
-- niveau_courant : Secret tant que la note n'est pas publiée, Confidentiel ensuite (sprint 3).
with revues as (
    select
        trim(opinion_id)                                       as note_id,
        trim(bank_lei)                                         as etablissement_id,
        trim(analyst_id)                                       as analyste_id,
        to_date(nullif(trim(review_date), ''), 'yyyy-MM-dd')      as date_revue,
        to_date(nullif(trim(publication_date), ''), 'yyyy-MM-dd') as publication_date,
        nullif(trim(internal_rating), '')                      as note_interne,
        nullif(trim(outlook), '')                              as perspective,
        nullif(trim(opinion_text), '')                         as texte_avis
    from {{ source('bronze', 'analyst_opinions') }}
)

select
    note_id,
    etablissement_id,
    analyste_id,
    date_revue,
    publication_date,
    note_interne,
    perspective,
    texte_avis,
    date_revue                                                          as valide_du,
    lead(date_revue) over (partition by etablissement_id order by date_revue) as valide_au,
    case when publication_date > current_date() then 'Secret' else 'Confidentiel' end as niveau_courant
from revues
