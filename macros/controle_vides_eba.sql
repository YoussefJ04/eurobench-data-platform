{#
  Sprint 5 · tâche 1.4 · champs vides et dates du Bronze EBA, identiques sur les deux plateformes ?
  dbt run-operation controle_vides_eba --target <cible> > vides_<plateforme>.txt
  puis python scripts/reconciliation/comparer.py vides_databricks.txt vides_snowflake.txt
  Chaque mesure est imprimée comme une « table » (nom table.mesure, valeur dans la colonne lignes).
#}
{% macro controle_vides_eba() %}
{% if execute %}
  {% set b = target.database ~ '.bronze.' %}
  {% set mesures = [] %}
  {% for t in ['tr_cre_2024', 'tr_cre_2025'] %}
    {% do mesures.append((t ~ '.lignes', 'count(*)', t)) %}
    {% do mesures.append((t ~ '.montant_vide', 'count_if(amount is null)', t)) %}
    {% do mesures.append((t ~ '.montant_texte_vide', "count_if(trim(amount) = '')", t)) %}
    {% do mesures.append((t ~ '.montant_zero', 'count_if(try_cast(amount as double) = 0)', t)) %}
    {% do mesures.append((t ~ '.montant_negatif', 'count_if(try_cast(amount as double) < 0)', t)) %}
    {% do mesures.append((t ~ '.montant_non_numerique', 'count_if(amount is not null and try_cast(amount as double) is null)', t)) %}
    {% do mesures.append((t ~ '.periodes_distinctes', 'count(distinct period)', t)) %}
    {% do mesures.append((t ~ '.periode_min', 'min(period)', t)) %}
    {% do mesures.append((t ~ '.periode_max', 'max(period)', t)) %}
  {% endfor %}
  {% for t in ['institutions_2024', 'institutions_2025'] %}
    {% do mesures.append((t ~ '.lignes', 'count(*)', t)) %}
    {% do mesures.append((t ~ '.lei_vide', 'count_if(lei_code is null)', t)) %}
    {% do mesures.append((t ~ '.lei_pas_20_caracteres', 'count_if(length(trim(lei_code)) <> 20)', t)) %}
    {% do mesures.append((t ~ '.cloture_valeurs_distinctes', 'count(distinct fin_year_end)', t)) %}
    {% do mesures.append((t ~ '.cloture_min', 'min(fin_year_end)', t)) %}
    {% do mesures.append((t ~ '.cloture_max', 'max(fin_year_end)', t)) %}
  {% endfor %}
  {% for nom, expr, t in mesures %}
    {% set v = run_query('select cast(' ~ expr ~ ' as string) from ' ~ b ~ t).rows[0][0] %}
    {{ print('EMPREINTE;' ~ nom ~ ';' ~ v ~ ';0;-') }}
  {% endfor %}
{% endif %}
{% endmacro %}
