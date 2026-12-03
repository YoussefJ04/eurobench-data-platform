{#
  Sprint 5 · tâche 5.1 · étiquettes de classification posées sur les colonnes.
  Source unique : la classification du sprint 3 déjà écrite dans les fichiers yml (config: meta: confidentialite, criticite).
  Après la construction de chaque modèle (post-hook global dans dbt_project.yml), chaque colonne classée reçoit
  deux étiquettes : confidentialite et criticite.
  - Snowflake : objets TAG (édition Enterprise) dans EBA.SECURITE_DBT, créés par securite_creer_fonctions.
  - Databricks : étiquettes de colonne Unity Catalog (SET TAGS).
#}
{% macro etiqueter_colonnes() %}{{ return(adapter.dispatch('etiqueter_colonnes', 'eurobench')()) }}{% endmacro %}

{% macro colonnes_classees() %}
  {% set r = [] %}
  {% for nom, col in model.columns.items() %}
    {% set meta = col.meta or {} %}
    {% if meta.get('confidentialite') %}
      {% do r.append((nom, meta.get('confidentialite'), meta.get('criticite'))) %}
    {% endif %}
  {% endfor %}
  {{ return(r) }}
{% endmacro %}

{% macro snowflake__etiqueter_colonnes() %}
{% if execute %}
  {% for nom, conf, crit in colonnes_classees() %}
    {% set q = "ALTER TABLE " ~ this ~ " MODIFY COLUMN " ~ nom ~ " SET TAG "
               ~ sec() ~ ".confidentialite = '" ~ conf | replace("'", "''") ~ "'" %}
    {% if crit %}{% set q = q ~ ", " ~ sec() ~ ".criticite = '" ~ crit | replace("'", "''") ~ "'" %}{% endif %}
    {% do run_query(q) %}
  {% endfor %}
{% endif %}
select 1
{% endmacro %}

{% macro databricks__etiqueter_colonnes() %}
{% if execute %}
  {% for nom, conf, crit in colonnes_classees() %}
    {% set tags = "'confidentialite' = '" ~ conf | replace("'", "\\'") ~ "'" %}
    {% if crit %}{% set tags = tags ~ ", 'criticite' = '" ~ crit | replace("'", "\\'") ~ "'" %}{% endif %}
    {% do run_query("ALTER TABLE " ~ this ~ " ALTER COLUMN `" ~ nom ~ "` SET TAGS (" ~ tags ~ ")") %}
  {% endfor %}
{% endif %}
select 1
{% endmacro %}

{# Pour le test : étiquettes confidentialite réellement posées sur une table (colonne, valeur), en minuscules. #}
{% macro etiquettes_posees(rel) %}{{ return(adapter.dispatch('etiquettes_posees', 'eurobench')(rel)) }}{% endmacro %}
{% macro snowflake__etiquettes_posees(rel) %}
select lower(column_name) as colonne, tag_value as valeur
from table({{ target.database }}.information_schema.tag_references_all_columns('{{ rel }}', 'table'))
where lower(tag_name) = 'confidentialite'
{% endmacro %}
{% macro databricks__etiquettes_posees(rel) %}
select lower(column_name) as colonne, tag_value as valeur
from system.information_schema.column_tags
where catalog_name = '{{ rel.database }}' and schema_name = '{{ rel.schema }}' and table_name = '{{ rel.identifier }}'
  and tag_name = 'confidentialite'
{% endmacro %}
