{{ config(
    grants = {'select': ['relation_clients', 'analystes', 'data_steward', 'data_engineer']},
    pre_hook = "{{ securite_retirer() }}",
    post_hook = "{{ securite_appliquer(masques={'client_id': 'm_client'}) }}"
) }}
-- DP8 · Journal des valeurs envoyées aux clients (source : published_values_log.csv, ajout seul)
-- Une rectification est une nouvelle ligne avec un motif ; aucune ligne n'est modifiée.
select
    trim(log_id)                                              as id_envoi,
    to_date(nullif(trim(sent_date), ''), 'yyyy-MM-dd')        as date_envoi,
    trim(client_id)                                           as client_id,
    nullif(trim(report_id), '')                               as rapport_id,
    trim(bank_lei)                                            as etablissement_id,
    nullif(trim(indicator), '')                               as indicateur,
    to_date(nullif(trim(reference_date), ''), 'yyyy-MM-dd')   as date_reference,
    nullif(trim(approach), '')                                as approche,
    cast(nullif(trim(value_sent), '') as decimal(38, 12))     as valeur_envoyee,
    nullif(trim(revision_reason), '')                         as motif_revision
from {{ source('bronze', 'published_values_log') }}
