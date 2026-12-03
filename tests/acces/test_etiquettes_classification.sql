-- Tâche 5.1 · chaque colonne classée au sprint 3 (meta confidentialite des fichiers yml) porte l'étiquette
-- correspondante sur la plateforme, avec la bonne valeur. Databricks et Snowflake. Sévérité : bloquante.
{{ config(severity = 'error') }}
-- depends_on: {{ ref('silver_analyste') }} {{ ref('silver_note_interne') }} {{ ref('silver_client') }}
-- depends_on: {{ ref('silver_valeur_diffusee') }} {{ ref('gold_valeurs_a_date') }}
{% set attendus = [] %}
{% for n in graph.nodes.values() if n.resource_type == 'model' and n.package_name == 'eurobench' and n.config.enabled %}
  {% for nom, col in n.columns.items() if (col.meta or {}).get('confidentialite') %}
    {% do attendus.append((n.name, nom | lower, col.meta['confidentialite'])) %}
  {% endfor %}
{% endfor %}
with attendus as (
    select * from (values
    {% for m, c, v in attendus %}('{{ m }}', '{{ c }}', '{{ v | replace("'", "''") }}'){% if not loop.last %},{% endif %}
    {% endfor %}) as t(modele, colonne, valeur)
),
poses as (
    {% set modeles = attendus | map(attribute=0) | unique | list %}
    {% for m in modeles %}
    select '{{ m }}' as modele, colonne, valeur from ({{ etiquettes_posees(ref(m)) }}) e
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
)
select a.modele, a.colonne, a.valeur as attendu, p.valeur as posee
from attendus a
left join poses p on p.modele = a.modele and p.colonne = a.colonne
where p.valeur is null or p.valeur <> a.valeur
