{#
  Sprint 5 · tâches 6.3 et 7.1-7.2 · requêtes R4 et R5, écrites une fois pour les deux plateformes.
  - Les analyses (analyses/r4_*.sql, analyses/r5_*.sql) appellent ces macros : SQL lisible pour l'utilisateur.
  - dbt run-operation resultats_r4_r5 --target <cible> les exécute avec des paramètres fixes et imprime,
    pour chacune, nombre de lignes et empreinte (même format que la réconciliation) : on compare ensuite
    Databricks et Snowflake avec scripts/reconciliation/comparer.py.
#}

{# R4 · Q8 : valeur communiquée à une date et valeur actuelle. #}
{% macro r4_valeur_connue_a_date(gold, lei, indicateur, date_demandee) %}
select etablissement_id, indicateur, approche, date_arrete,
       date_envoi    as connue_depuis,
       valeur_connue as valeur_a_la_date_demandee,
       valeur_actuelle
from {{ gold }}
where etablissement_id = '{{ lei }}'
  and indicateur = '{{ indicateur }}'
  and date_envoi <= date '{{ date_demandee }}'
qualify row_number() over (partition by indicateur, approche, date_arrete order by date_envoi desc) = 1
{% endmacro %}

{# R4 · Q9 : valeurs corrigées depuis, et clients qui ont reçu la valeur erronée. #}
{% macro r4_valeurs_corrigees(gold, silver) %}
with corrections as (
    select etablissement_id, indicateur, approche, date_arrete, date_envoi as date_correction,
           valeur_connue as valeur_corrigee, motif
    from {{ gold }}
    where motif is not null
)
select c.etablissement_id, c.indicateur, c.approche, c.date_arrete, c.date_correction, c.motif,
       s.date_envoi as date_envoi_erronee, s.valeur_envoyee as valeur_erronee, c.valeur_corrigee, s.client_id
from corrections c
join {{ silver }} s
  on  s.etablissement_id = c.etablissement_id
  and s.indicateur = c.indicateur
  and coalesce(s.approche, '') = coalesce(c.approche, '')
  and s.date_reference = c.date_arrete
  and s.date_envoi < c.date_correction
  and not {{ egal_null('s.valeur_envoyee', 'c.valeur_corrigee') }}
{% endmacro %}

{# R5 · note interne de chaque banque à une date : note décidée en vigueur, et dernière note publiée
   (celle que les abonnés Premium connaissaient ce jour-là). Base : DP5 (silver_note_interne). #}
{% macro r5_note_a_date(notes, date_demandee) %}
with en_vigueur as (
    select etablissement_id, note_id, note_interne, perspective, date_revue
    from {{ notes }}
    where valide_du <= date '{{ date_demandee }}'
      and (valide_au is null or valide_au > date '{{ date_demandee }}')
),
publiee as (
    select etablissement_id, note_interne as note_publiee, publication_date
    from {{ notes }}
    where publication_date <= date '{{ date_demandee }}'
    qualify row_number() over (partition by etablissement_id order by publication_date desc, date_revue desc) = 1
)
select v.etablissement_id,
       v.note_interne     as note_en_vigueur,
       v.perspective,
       v.date_revue       as decidee_le,
       p.note_publiee,
       p.publication_date as publiee_le,
       case when p.note_publiee is null then 'jamais publiée'
            when p.note_publiee = v.note_interne then 'identique'
            else 'nouvelle note pas encore publiée' end as ecart_publication
from en_vigueur v
left join publiee p on p.etablissement_id = v.etablissement_id
{% endmacro %}

{# Relation d'un modèle du projet, sans ref() (utilisable dans run-operation). #}
{% macro relation_modele(nom) %}
  {% for n in graph.nodes.values() if n.resource_type == 'model' and n.name == nom %}
    {{ return(api.Relation.create(database=n.database, schema=n.schema, identifier=n.alias)) }}
  {% endfor %}
{% endmacro %}

{# Empreinte d'une requête : même méthode que macros/reconciliation.sql. #}
{% macro imprimer_empreinte(nom, requete, colonnes) %}
  {% set colonnes = colonnes | sort %}
  {% set ligne %}concat_ws('|'{% for c in colonnes %}, coalesce(cast({{ c }} as string), '~'){% endfor %}){% endset %}
  {% set q %}
    select count(*), coalesce(sum({{ hex8_en_entier('md5(' ~ ligne ~ ')') }}), 0) from ({{ requete }}) r
  {% endset %}
  {% set r = run_query(q).rows[0] %}
  {{ print('EMPREINTE;' ~ nom ~ ';' ~ (r[0] | int) ~ ';' ~ (r[1] | int) ~ ';' ~ colonnes | join(',')) }}
{% endmacro %}

{% macro resultats_r4_r5() %}
{% if execute %}
  {% set gold = relation_modele('gold_valeurs_a_date') %}
  {% set silver = relation_modele('silver_valeur_diffusee') %}
  {% set notes = relation_modele('silver_note_interne') %}
  {# Cas Mélèze de la consigne, puis une date sans correction. #}
  {% do imprimer_empreinte('R4_Q8_meleze_2026-03-02',
        r4_valeur_connue_a_date(gold, '222100K6QL2V4MLHWQ08', 'default_ratio', '2026-03-02'),
        ['etablissement_id', 'indicateur', 'approche', 'date_arrete', 'connue_depuis', 'valeur_a_la_date_demandee', 'valeur_actuelle']) %}
  {% do imprimer_empreinte('R4_Q8_meleze_2026-06-30',
        r4_valeur_connue_a_date(gold, '222100K6QL2V4MLHWQ08', 'default_ratio', '2026-06-30'),
        ['etablissement_id', 'indicateur', 'approche', 'date_arrete', 'connue_depuis', 'valeur_a_la_date_demandee', 'valeur_actuelle']) %}
  {% do imprimer_empreinte('R4_Q9_valeurs_corrigees',
        r4_valeurs_corrigees(gold, silver),
        ['etablissement_id', 'indicateur', 'approche', 'date_arrete', 'date_correction', 'motif',
         'date_envoi_erronee', 'valeur_erronee', 'valeur_corrigee', 'client_id']) %}
  {% for d in ['2025-06-30', '2025-12-01', '2026-03-31'] %}
    {% do imprimer_empreinte('R5_note_a_date_' ~ d, r5_note_a_date(notes, d),
          ['etablissement_id', 'note_en_vigueur', 'perspective', 'decidee_le', 'note_publiee', 'publiee_le', 'ecart_publication']) %}
  {% endfor %}
{% endif %}
{% endmacro %}
