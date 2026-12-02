{{ config(grants = {'select': ['commercial', 'relation_clients']}) }}
-- DP8 · Clients destinataires des envois (colonnes du modèle physique : identifiant et nom)
-- Les colonnes d'abonnement (offre, périmètre, prix, contact) relèvent de DP7, à trancher en début de sprint.
select
    trim(client_id)                     as client_id,
    nullif(trim(raison_sociale), '')    as nom
from {{ source('bronze', 'client_subscriptions') }}
