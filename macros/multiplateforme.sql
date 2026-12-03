{#
  Sprint 5 · un seul projet dbt pour Databricks et Snowflake.
  Chaque différence de plateforme passe par une macro « dispatch » : dbt choisit databricks__x ou snowflake__x
  selon le type de la cible (--target dev / prod / snowflake). Les modèles, tests et snapshots ne changent pas.
#}

{# Égalité qui considère deux vides comme égaux : <=> sur Databricks, EQUAL_NULL sur Snowflake. #}
{% macro egal_null(a, b) %}{{ return(adapter.dispatch('egal_null', 'eurobench')(a, b)) }}{% endmacro %}
{% macro databricks__egal_null(a, b) %}({{ a }} <=> {{ b }}){% endmacro %}
{% macro snowflake__egal_null(a, b) %}equal_null({{ a }}, {{ b }}){% endmacro %}

{# Sécurité : points d'entrée communs, appelés par dbt_project.yml et par les modèles. #}
{% macro securite_creer_fonctions() %}{{ return(adapter.dispatch('securite_creer_fonctions', 'eurobench')()) }}{% endmacro %}
{% macro securite_retirer() %}{{ return(adapter.dispatch('securite_retirer', 'eurobench')()) }}{% endmacro %}
{% macro securite_appliquer(filtre=none, colonnes_filtre=[], masques={}) %}{{ return(adapter.dispatch('securite_appliquer', 'eurobench')(filtre, colonnes_filtre, masques)) }}{% endmacro %}
{% macro securite_accorder_usages() %}{{ return(adapter.dispatch('securite_accorder_usages', 'eurobench')()) }}{% endmacro %}

{# Schéma des fonctions et règles de sécurité : eurobench.securite (Databricks) ou EBA.SECURITE_DBT (Snowflake,
   à part du schéma SECURITE d'Amine pour ne rien écraser). #}
{% macro sec() %}{{ return(adapter.dispatch('sec', 'eurobench')()) }}{% endmacro %}
{% macro databricks__sec() %}eurobench.securite{% endmacro %}
{% macro snowflake__sec() %}{{ target.database }}.securite_dbt{% endmacro %}

{# Veille d'une date. #}
{% macro veille(d) %}{{ return(adapter.dispatch('veille', 'eurobench')(d)) }}{% endmacro %}
{% macro databricks__veille(d) %}date_sub({{ d }}, 1){% endmacro %}
{% macro snowflake__veille(d) %}dateadd(day, -1, {{ d }}){% endmacro %}
