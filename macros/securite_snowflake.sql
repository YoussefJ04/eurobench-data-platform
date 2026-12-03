{#
  Sécurité sur Snowflake (sprint 5, tâches 5.1 à 5.4) · même matrice des droits que sur Databricks (sprint 3).
  - Les groupes Databricks deviennent des rôles Snowflake du même nom.
  - Les fonctions « logiques » sont les mêmes (rôle en paramètre) : les tests d'accès sont identiques sur les deux plateformes.
  - Filtre de ligne Databricks  -> règle d'accès aux lignes (row access policy) rf_note.
    Masque de colonne Databricks -> masque (masking policy) m_*.
  - Le rôle courant est lu avec IS_ROLE_IN_SESSION, qui tient compte de la hiérarchie des rôles.
  - Schéma : EBA.SECURITE_DBT, à part du schéma SECURITE d'Amine.
#}

{# Rôle de la personne connectée, du plus large au plus restreint (même ordre que sur Databricks). #}
{% macro sf_role_courant() -%}
CASE
  WHEN IS_ROLE_IN_SESSION('PLATEFORME')       THEN 'plateforme'
  WHEN IS_ROLE_IN_SESSION('ANALYSTES')        THEN 'recherche'
  WHEN IS_ROLE_IN_SESSION('DATA_STEWARD')     THEN 'data_steward'
  WHEN IS_ROLE_IN_SESSION('RELATION_CLIENTS') THEN 'relation_clients'
  WHEN IS_ROLE_IN_SESSION('COMMERCIAL')       THEN 'commercial'
  WHEN IS_ROLE_IN_SESSION('ABONNES_PREMIUM')  THEN 'premium'
  WHEN IS_ROLE_IN_SESSION('DATA_ENGINEER')    THEN 'data_engineer'
  ELSE 'autre' END
{%- endmacro %}

{% macro snowflake__securite_creer_fonctions() %}
{% if execute %}
  {% set s = sec() %}
  {% set roles = ['plateforme', 'analystes', 'comite', 'data_steward', 'data_engineer', 'relation_clients', 'commercial', 'abonnes_premium'] %}
  {% for r in roles %}
    {% do run_query("CREATE ROLE IF NOT EXISTS " ~ r ~ " COMMENT = 'EuroBench · même rôle que le groupe Databricks'") %}
    {# Les rôles sont donnés à la personne qui construit, pour pouvoir vérifier à la main (USE ROLE ...). #}
    {% do run_query("GRANT ROLE " ~ r ~ " TO USER " ~ target.user) %}
  {% endfor %}
  {# Les administrateurs du compte (Youssef, Amine) sont l'équipe plateforme, comme le groupe plateforme sur Databricks. #}
  {% do run_query("GRANT ROLE plateforme TO ROLE ACCOUNTADMIN") %}

  {% set requetes = [
    "CREATE SCHEMA IF NOT EXISTS " ~ s ~ " COMMENT = 'Fonctions et règles de sécurité EuroBench (dbt)'",

    "CREATE OR REPLACE FUNCTION " ~ s ~ ".f_note_visible(role STRING, publication_date DATE, date_jour DATE) RETURNS BOOLEAN
     COMMENT = 'Note interne : Secret avant publication (équipe de recherche seulement), Confidentiel ensuite'
     AS $$ role IN ('plateforme', 'recherche')
           OR (role IN ('premium', 'data_steward', 'data_engineer') AND publication_date <= date_jour) $$",

    "CREATE OR REPLACE FUNCTION " ~ s ~ ".f_note_masquee(role STRING, v STRING) RETURNS STRING
     COMMENT = 'Note et perspective masquées pour le data engineer'
     AS $$ CASE WHEN role = 'data_engineer' THEN '***' ELSE v END $$",

    "CREATE OR REPLACE FUNCTION " ~ s ~ ".f_avis_masque(role STRING, v STRING) RETURNS STRING
     COMMENT = 'Commentaire et analyste masqués pour l abonné Premium et le data engineer'
     AS $$ CASE WHEN role IN ('premium', 'data_engineer') THEN '***' ELSE v END $$",

    "CREATE OR REPLACE FUNCTION " ~ s ~ ".f_contact(role STRING, v STRING) RETURNS STRING
     COMMENT = 'Coordonnées des analystes : visibles du seul data steward'
     AS $$ CASE WHEN role IN ('plateforme', 'data_steward') THEN v ELSE '***' END $$",

    "CREATE OR REPLACE FUNCTION " ~ s ~ ".f_date_sensible(role STRING, v DATE) RETURNS DATE
     COMMENT = 'Date d embauche : visible du seul data steward'
     AS $$ CASE WHEN role IN ('plateforme', 'data_steward') THEN v END $$",

    "CREATE OR REPLACE FUNCTION " ~ s ~ ".f_client(role STRING, v STRING) RETURNS STRING
     COMMENT = 'Destinataire d un envoi masqué pour le data engineer'
     AS $$ CASE WHEN role = 'data_engineer' THEN '***' ELSE v END $$"
  ] %}
  {% for q in requetes %}{% do run_query(q) %}{% endfor %}

  {# Tâche 5.1 : étiquettes de classification (valeurs du sprint 3), posées par etiqueter_colonnes(). #}
  {% do run_query("CREATE TAG IF NOT EXISTS " ~ s ~ ".confidentialite COMMENT = 'Classification sprint 3 : Public, Confidentiel, Sensible, Secret'") %}
  {% do run_query("CREATE TAG IF NOT EXISTS " ~ s ~ ".criticite COMMENT = 'Criticité sprint 3 : Critique, Non critique'") %}

  {# Règles : créées une fois, puis corps mis à jour (une règle posée sur une table ne peut pas être remplacée). #}
  {% set regles = [
    ['ROW ACCESS POLICY', 'rf_note', '(publication_date DATE) RETURNS BOOLEAN', 'TRUE',
      s ~ ".f_note_visible(" ~ sf_role_courant() ~ ", publication_date, current_date())"],
    ['MASKING POLICY', 'm_note', '(v STRING) RETURNS STRING', 'v', s ~ ".f_note_masquee(" ~ sf_role_courant() ~ ", v)"],
    ['MASKING POLICY', 'm_avis', '(v STRING) RETURNS STRING', 'v', s ~ ".f_avis_masque(" ~ sf_role_courant() ~ ", v)"],
    ['MASKING POLICY', 'm_contact', '(v STRING) RETURNS STRING', 'v', s ~ ".f_contact(" ~ sf_role_courant() ~ ", v)"],
    ['MASKING POLICY', 'm_date_sensible', '(v DATE) RETURNS DATE', 'v', s ~ ".f_date_sensible(" ~ sf_role_courant() ~ ", v)"],
    ['MASKING POLICY', 'm_client', '(v STRING) RETURNS STRING', 'v', s ~ ".f_client(" ~ sf_role_courant() ~ ", v)"]
  ] %}
  {% for genre, nom, signature, corps_initial, corps in regles %}
    {% do run_query("CREATE " ~ genre ~ " IF NOT EXISTS " ~ s ~ "." ~ nom ~ " AS " ~ signature ~ " -> " ~ corps_initial) %}
    {% do run_query("ALTER " ~ genre ~ " " ~ s ~ "." ~ nom ~ " SET BODY -> " ~ corps) %}
  {% endfor %}
{% endif %}
select 1
{% endmacro %}

{# dbt recrée la table (CREATE OR REPLACE) : elle repart sans règle, rien à retirer. #}
{% macro snowflake__securite_retirer() %}select 1{% endmacro %}

{# Après construction : poser la règle d'accès aux lignes et les masques. masques = {colonne: règle}. #}
{% macro snowflake__securite_appliquer(filtre=none, colonnes_filtre=[], masques={}) %}
{% if execute %}
  {% if filtre %}
    {% do run_query("ALTER TABLE " ~ this ~ " ADD ROW ACCESS POLICY " ~ sec() ~ "." ~ filtre ~ " ON (" ~ colonnes_filtre | join(', ') ~ ")") %}
  {% endif %}
  {% for colonne, regle in masques.items() %}
    {% do run_query("ALTER TABLE " ~ this ~ " MODIFY COLUMN " ~ colonne ~ " SET MASKING POLICY " ~ sec() ~ "." ~ regle) %}
  {% endfor %}
{% endif %}
select 1
{% endmacro %}

{# Fin d'exécution : chaque rôle peut entrer dans la base, utiliser l'entrepôt et entrer dans les schémas construits. #}
{% macro snowflake__securite_accorder_usages() %}
{% if execute %}
  {% set existants = run_query("SELECT schema_name FROM " ~ target.database ~ ".information_schema.schemata").columns[0].values() %}
  {% set schemas = [] %}
  {% for n in graph.nodes.values() if n.resource_type in ['model', 'snapshot'] %}
    {% if n.schema | upper not in schemas and n.schema | upper in existants %}{% do schemas.append(n.schema | upper) %}{% endif %}
  {% endfor %}
  {% for r in ['analystes', 'comite', 'data_steward', 'data_engineer', 'relation_clients', 'commercial', 'abonnes_premium'] %}
    {% do run_query("GRANT USAGE ON DATABASE " ~ target.database ~ " TO ROLE " ~ r) %}
    {% do run_query("GRANT USAGE ON WAREHOUSE " ~ target.warehouse ~ " TO ROLE " ~ r) %}
    {% for s in schemas %}
      {% do run_query("GRANT USAGE ON SCHEMA " ~ target.database ~ "." ~ s ~ " TO ROLE " ~ r) %}
    {% endfor %}
  {% endfor %}
{% endif %}
select 1
{% endmacro %}
