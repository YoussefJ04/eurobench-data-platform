{{ config(grants = {'select': ['relation_clients', 'analystes']}) }}
-- DP8 · R4 « Ce que nous avons publié, et quand » (IND-07)
-- Une ligne par banque × indicateur × approche × date d'arrêté × date d'envoi :
--   valeur_connue   = valeur envoyée ce jour-là (ce qu'EuroBench détenait et diffusait à cette date) ;
--   valeur_actuelle = valeur du dernier envoi (valeur révisée) ;
--   motif           = motif de rectification de cet envoi, vide pour un envoi normal.
-- Les destinataires restent dans silver_valeur_diffusee (Confidentiel) : R4 les obtient par jointure.
-- benchmark_id (lien vers gold_benchmark_corporate, DP3) sera ajouté quand le modèle d'Amine existera.
with envois as (
    select
        etablissement_id,
        indicateur,
        approche,
        date_reference                as date_arrete,
        date_envoi,
        max(valeur_envoyee)           as valeur_connue,
        max(motif_revision)           as motif
    from {{ ref('silver_valeur_diffusee') }}
    group by etablissement_id, indicateur, approche, date_reference, date_envoi
)

select
    sha2(concat_ws('|', etablissement_id, indicateur, coalesce(approche, ''),
                   cast(date_arrete as string), cast(date_envoi as string)), 256) as valeur_a_date_id,
    etablissement_id,
    indicateur,
    approche,
    date_arrete,
    date_envoi,
    valeur_connue,
    last_value(valeur_connue) over (
        partition by etablissement_id, indicateur, approche, date_arrete
        order by date_envoi
        rows between unbounded preceding and unbounded following
    )                                                                    as valeur_actuelle,
    motif
from envois
