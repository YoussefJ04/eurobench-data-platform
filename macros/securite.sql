{#
  Sécurité du sprint 3 appliquée sur Databricks (Unity Catalog) · tâches 7.1 à 7.4
  - Les règles d'accès sont écrites UNE fois, dans des fonctions « logiques » qui prennent le rôle en paramètre :
    elles sont testables pour chaque rôle sans changer d'utilisateur (tests d'accès).
  - Les filtres de ligne (rf_*) et les masques (m_*) appellent ces fonctions avec le rôle de la personne connectée.
  - Fonctions communes à tous les environnements : schéma eurobench.securite.
  Groupes Databricks attendus : plateforme, analystes, comite, data_steward, data_engineer,
  relation_clients, commercial, abonnes_premium.
#}

{% macro databricks__securite_creer_fonctions() %}
{% if execute %}
  {% set f = 'eurobench.securite.' %}
  {% set requetes = [
    "CREATE SCHEMA IF NOT EXISTS eurobench.securite COMMENT 'Fonctions de sécurité EuroBench (filtres de ligne et masques)'",

    "CREATE OR REPLACE FUNCTION " ~ f ~ "f_role_courant() RETURNS STRING
     COMMENT 'Rôle de la personne connectée, du plus large au plus restreint'
     RETURN CASE
       WHEN is_account_group_member('plateforme')       THEN 'plateforme'
       WHEN is_account_group_member('analystes')        THEN 'recherche'
       WHEN is_account_group_member('data_steward')     THEN 'data_steward'
       WHEN is_account_group_member('relation_clients') THEN 'relation_clients'
       WHEN is_account_group_member('commercial')       THEN 'commercial'
       WHEN is_account_group_member('abonnes_premium')  THEN 'premium'
       WHEN is_account_group_member('data_engineer')    THEN 'data_engineer'
       ELSE 'autre' END",

    "CREATE OR REPLACE FUNCTION " ~ f ~ "f_note_visible(role STRING, publication_date DATE, date_jour DATE) RETURNS BOOLEAN
     COMMENT 'Note interne : Secret avant publication (équipe de recherche seulement), Confidentiel ensuite'
     RETURN role IN ('plateforme', 'recherche')
         OR (role IN ('premium', 'data_steward', 'data_engineer') AND publication_date <= date_jour)",

    "CREATE OR REPLACE FUNCTION " ~ f ~ "f_note_masquee(role STRING, v STRING) RETURNS STRING
     COMMENT 'Note et perspective masquées pour le data engineer'
     RETURN CASE WHEN role = 'data_engineer' THEN '***' ELSE v END",

    "CREATE OR REPLACE FUNCTION " ~ f ~ "f_avis_masque(role STRING, v STRING) RETURNS STRING
     COMMENT 'Commentaire et analyste masqués pour l abonné Premium et le data engineer'
     RETURN CASE WHEN role IN ('premium', 'data_engineer') THEN '***' ELSE v END",

    "CREATE OR REPLACE FUNCTION " ~ f ~ "f_contact(role STRING, v STRING) RETURNS STRING
     COMMENT 'Coordonnées des analystes : visibles du seul data steward'
     RETURN CASE WHEN role IN ('plateforme', 'data_steward') THEN v ELSE '***' END",

    "CREATE OR REPLACE FUNCTION " ~ f ~ "f_date_sensible(role STRING, v DATE) RETURNS DATE
     COMMENT 'Date d embauche : visible du seul data steward'
     RETURN CASE WHEN role IN ('plateforme', 'data_steward') THEN v END",

    "CREATE OR REPLACE FUNCTION " ~ f ~ "f_client(role STRING, v STRING) RETURNS STRING
     COMMENT 'Destinataire d un envoi masqué pour le data engineer'
     RETURN CASE WHEN role = 'data_engineer' THEN '***' ELSE v END",

    "CREATE OR REPLACE FUNCTION " ~ f ~ "rf_note(publication_date DATE) RETURNS BOOLEAN
     RETURN " ~ f ~ "f_note_visible(" ~ f ~ "f_role_courant(), publication_date, current_date())",
    "CREATE OR REPLACE FUNCTION " ~ f ~ "m_note(v STRING) RETURNS STRING RETURN " ~ f ~ "f_note_masquee(" ~ f ~ "f_role_courant(), v)",
    "CREATE OR REPLACE FUNCTION " ~ f ~ "m_avis(v STRING) RETURNS STRING RETURN " ~ f ~ "f_avis_masque(" ~ f ~ "f_role_courant(), v)",
    "CREATE OR REPLACE FUNCTION " ~ f ~ "m_contact(v STRING) RETURNS STRING RETURN " ~ f ~ "f_contact(" ~ f ~ "f_role_courant(), v)",
    "CREATE OR REPLACE FUNCTION " ~ f ~ "m_date_sensible(v DATE) RETURNS DATE RETURN " ~ f ~ "f_date_sensible(" ~ f ~ "f_role_courant(), v)",
    "CREATE OR REPLACE FUNCTION " ~ f ~ "m_client(v STRING) RETURNS STRING RETURN " ~ f ~ "f_client(" ~ f ~ "f_role_courant(), v)"
  ] %}
  {% for q in requetes %}{% do run_query(q) %}{% endfor %}
{% endif %}
select 1
{% endmacro %}


{# Avant de reconstruire une table : retirer son filtre de ligne et ses masques (CREATE OR REPLACE sinon refusé). #}
{% macro databricks__securite_retirer() %}
{% if execute %}
  {% set rel = adapter.get_relation(this.database, this.schema, this.identifier) %}
  {% if rel %}
    {% for ligne in fetch_column_masks(rel) %}
      {% do run_query("ALTER TABLE " ~ rel ~ " ALTER COLUMN `" ~ ligne[0] ~ "` DROP MASK") %}
    {% endfor %}
    {% if fetch_row_filters(rel) | length > 0 %}
      {% do run_query("ALTER TABLE " ~ rel ~ " DROP ROW FILTER") %}
    {% endif %}
  {% endif %}
{% endif %}
select 1
{% endmacro %}


{# Après construction : poser le filtre de ligne et les masques. masques = {colonne: fonction}. #}
{% macro databricks__securite_appliquer(filtre=none, colonnes_filtre=[], masques={}) %}
{% if execute %}
  {% if filtre %}
    {% do run_query("ALTER TABLE " ~ this ~ " SET ROW FILTER eurobench.securite." ~ filtre ~ " ON (" ~ colonnes_filtre | join(', ') ~ ")") %}
  {% endif %}
  {% for colonne, fonction in masques.items() %}
    {% do run_query("ALTER TABLE " ~ this ~ " ALTER COLUMN `" ~ colonne ~ "` SET MASK eurobench.securite." ~ fonction) %}
  {% endfor %}
{% endif %}
select 1
{% endmacro %}


{# Fin d'exécution : chaque groupe peut entrer dans le catalogue et dans les schémas de l'environnement. #}
{% macro databricks__securite_accorder_usages() %}
{% if execute %}
  {% set groupes = ['analystes', 'comite', 'data_steward', 'data_engineer', 'relation_clients', 'commercial', 'abonnes_premium'] %}
  {% set existants = run_query("SELECT schema_name FROM eurobench.information_schema.schemata").columns[0].values() %}
  {% set schemas = [] %}
  {% for n in graph.nodes.values() if n.resource_type in ['model', 'snapshot'] %}
    {% if n.schema not in schemas and n.schema in existants %}{% do schemas.append(n.schema) %}{% endif %}
  {% endfor %}
  {% for g in groupes %}
    {% do run_query("GRANT USE CATALOG ON CATALOG eurobench TO `" ~ g ~ "`") %}
    {% for s in schemas %}
      {% do run_query("GRANT USE SCHEMA ON SCHEMA eurobench." ~ s ~ " TO `" ~ g ~ "`") %}
    {% endfor %}
  {% endfor %}
{% endif %}
select 1
{% endmacro %}
