-- Test d'accès · masques (matrice des droits C4 du sprint 3), rôle par rôle.
-- Chaque ligne renvoyée est une règle violée. Sévérité : bloquante.
{{ config(severity = 'error', enabled = target.type == 'databricks') }}  {# version Snowflake : sprint 5, étape sécurité #}
select regle from (
    select 'analyste : coordonnées masquées' as regle,
           eurobench.securite.f_contact('recherche', 'a@b.example') <> '***' as viole
    union all select 'data steward : coordonnées en clair',
           eurobench.securite.f_contact('data_steward', 'a@b.example') <> 'a@b.example'
    union all select 'relation clients : coordonnées masquées',
           eurobench.securite.f_contact('relation_clients', 'a@b.example') <> '***'
    union all select 'analyste : date d embauche masquée',
           eurobench.securite.f_date_sensible('recherche', date '2021-04-09') is not null
    union all select 'data engineer : note masquée',
           eurobench.securite.f_note_masquee('data_engineer', 'BBB') <> '***'
    union all select 'analyste : note en clair',
           eurobench.securite.f_note_masquee('recherche', 'BBB') <> 'BBB'
    union all select 'Premium : commentaire et analyste masqués',
           eurobench.securite.f_avis_masque('premium', 'AN001') <> '***'
    union all select 'Premium : note en clair (une fois publiée)',
           eurobench.securite.f_note_masquee('premium', 'BBB') <> 'BBB'
    union all select 'data engineer : destinataire d un envoi masqué',
           eurobench.securite.f_client('data_engineer', 'CL001') <> '***'
    union all select 'relation clients : destinataire en clair',
           eurobench.securite.f_client('relation_clients', 'CL001') <> 'CL001'
    union all select 'rôle inconnu : aucune note visible, même publiée',
           eurobench.securite.f_note_visible('autre', date '2000-01-01', current_date())
)
where viole
