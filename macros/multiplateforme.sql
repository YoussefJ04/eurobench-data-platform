{# Macros multiplateforme (Databricks / Snowflake) pour que les mêmes modèles tournent sur les deux cibles.
   Proposition d'Amine : à relire et à adopter par Youssef. #}

{% macro date_iso(colonne) %}{{ return(adapter.dispatch('date_iso', 'eurobench')(colonne)) }}{% endmacro %}
{% macro databricks__date_iso(colonne) %}to_date(nullif(trim({{ colonne }}), ''), 'yyyy-MM-dd'){% endmacro %}
{% macro snowflake__date_iso(colonne) %}try_to_date(nullif(trim({{ colonne }}), ''), 'YYYY-MM-DD'){% endmacro %}
{% macro default__date_iso(colonne) %}cast(nullif(trim({{ colonne }}), '') as date){% endmacro %}

{% macro decimal_texte(colonne, precision=38, echelle=12) %}{{ return(adapter.dispatch('decimal_texte', 'eurobench')(colonne, precision, echelle)) }}{% endmacro %}
{% macro databricks__decimal_texte(colonne, precision, echelle) %}cast(nullif(trim({{ colonne }}), '') as decimal({{ precision }}, {{ echelle }})){% endmacro %}
{% macro snowflake__decimal_texte(colonne, precision, echelle) %}try_to_decimal(nullif(trim({{ colonne }}), ''), {{ precision }}, {{ echelle }}){% endmacro %}

{% macro texte(expression) %}{{ return(adapter.dispatch('texte', 'eurobench')(expression)) }}{% endmacro %}
{% macro databricks__texte(expression) %}cast({{ expression }} as string){% endmacro %}
{% macro snowflake__texte(expression) %}cast({{ expression }} as varchar){% endmacro %}

{# Utilisation, par exemple dans silver_valeur_diffusee :
     {{ date_iso('sent_date') }} as date_envoi,  {{ decimal_texte('value_sent') }} as valeur_envoyee
   Dans gold_valeurs_a_date : remplacer cast(x as string) par {{ texte('x') }} (sha2 existe sur les deux plateformes). #}
