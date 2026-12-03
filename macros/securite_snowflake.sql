{#
  Sécurité sur Snowflake (sprint 5, tâches 5.1 à 5.4) · même matrice des droits que sur Databricks (sprint 3).
  Les groupes Databricks deviennent des rôles Snowflake, du même nom.
  Étape 1 (ici) : rôles et droits d'entrée, pour que les « grants » des modèles s'appliquent tels quels.
  Étape 2 : règles d'accès aux lignes (row access policies) et masques (masking policies).
#}

{% macro snowflake__securite_creer_fonctions() %}
{% if execute %}
  {% for r in ['plateforme', 'analystes', 'comite', 'data_steward', 'data_engineer', 'relation_clients', 'commercial', 'abonnes_premium'] %}
    {% do run_query("CREATE ROLE IF NOT EXISTS " ~ r ~ " COMMENT = 'EuroBench · même rôle que le groupe Databricks'") %}
  {% endfor %}
{% endif %}
select 1
{% endmacro %}

{% macro snowflake__securite_retirer() %}select 1{% endmacro %}

{% macro snowflake__securite_appliquer(filtre=none, colonnes_filtre=[], masques={}) %}select 1{% endmacro %}

{# Fin d'exécution : chaque rôle peut entrer dans la base et dans les schémas construits par dbt. #}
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
