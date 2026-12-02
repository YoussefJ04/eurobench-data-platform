{#
  Nom des schémas selon l'environnement :
  - cible prod : silver, gold, snapshots (noms définitifs) ;
  - autre cible (dev, ci) : <schéma de la cible>_silver, par exemple dev_silver.
  Ainsi le développement et la chaîne d'intégration n'écrasent jamais la production.
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- elif target.name == 'prod' -%}
        {{ custom_schema_name | trim }}
    {%- else -%}
        {{ target.schema }}_{{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
