{#
  Sprint 5 · tâche 4.2 · réconciliation Databricks ↔ Snowflake.
  dbt run-operation empreintes --target <cible>
  Pour chaque modèle et snapshot (versions courantes) : nombre de lignes et empreinte du contenu.
  Empreinte = somme, sur toutes les lignes, des 8 premiers caractères hexadécimaux du MD5 de la ligne
  (colonnes métier triées par nom, converties en texte, vide noté ~). MD5 donne le même résultat sur les
  deux plateformes : deux empreintes égales signifient le même contenu, ligne à ligne, quel que soit l'ordre.
  Sortie : une ligne « EMPREINTE;table;nb_lignes;empreinte;colonnes » par table, lue par scripts/reconciliation/comparer.py.
#}
{% macro hex8_en_entier(h) %}{{ return(adapter.dispatch('hex8_en_entier', 'eurobench')(h)) }}{% endmacro %}
{% macro databricks__hex8_en_entier(h) %}cast(conv(substr({{ h }}, 1, 8), 16, 10) as bigint){% endmacro %}
{% macro snowflake__hex8_en_entier(h) %}to_number(substr({{ h }}, 1, 8), 'XXXXXXXX'){% endmacro %}

{% macro empreintes() %}
{% if execute %}
  {# Une table propre à une plateforme (meta reconciliation: false, ex. le portage Snowpark) n'est pas comparée. #}
  {% for n in graph.nodes.values() if n.resource_type in ['model', 'snapshot'] and n.package_name == 'eurobench'
                                     and n.config.meta.get('reconciliation', true) %}
    {% set rel = adapter.get_relation(database=n.database, schema=n.schema, identifier=n.alias) %}
    {% if rel %}
      {% set colonnes = [] %}
      {% for c in adapter.get_columns_in_relation(rel) %}
        {% if not (c.name | lower).startswith('dbt_') %}{% do colonnes.append(c.name | lower) %}{% endif %}
      {% endfor %}
      {% set colonnes = colonnes | sort %}
      {% set ligne %}concat_ws('|'{% for c in colonnes %}, coalesce(cast({{ c }} as string), '~'){% endfor %}){% endset %}
      {% set q %}
        select count(*) as nb, coalesce(sum({{ hex8_en_entier('md5(' ~ ligne ~ ')') }}), 0) as empreinte
        from {{ rel }}
        {% if n.resource_type == 'snapshot' %}where dbt_valid_to is null{% endif %}
      {% endset %}
      {% set r = run_query(q).rows[0] %}
      {{ print('EMPREINTE;' ~ n.name ~ ';' ~ (r[0] | int) ~ ';' ~ (r[1] | int) ~ ';' ~ colonnes | join(',')) }}
    {% else %}
      {{ print('EMPREINTE;' ~ n.name ~ ';absente;absente;') }}
    {% endif %}
  {% endfor %}
{% endif %}
{% endmacro %}
