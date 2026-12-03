"""Sprint 5 · tâche 3.1 · portage Snowpark de gold_valeurs_a_date (R4, IND-07).

Même calcul que models/gold/gold_valeurs_a_date.sql, écrit en Python avec l'API DataFrame de Snowpark :
dbt l'exécute dans Snowflake (procédure stockée Python), aucune donnée ne sort de la plateforme.
Le test tests/test_snowpark_egal_sql.sql vérifie que les deux versions donnent exactement le même résultat.
Construit sur Snowflake seulement (voir gold_snowpark.yml).
"""
import snowflake.snowpark.functions as F
from snowflake.snowpark import Window


def model(dbt, session):
    dbt.config(materialized="table")

    diffusees = dbt.ref("silver_valeur_diffusee")

    # Une ligne par banque × indicateur × approche × date d'arrêté × date d'envoi
    envois = (
        diffusees.group_by("ETABLISSEMENT_ID", "INDICATEUR", "APPROCHE", "DATE_REFERENCE", "DATE_ENVOI")
        .agg(F.max("VALEUR_ENVOYEE").alias("VALEUR_CONNUE"), F.max("MOTIF_REVISION").alias("MOTIF"))
        .with_column_renamed("DATE_REFERENCE", "DATE_ARRETE")
    )

    # Valeur actuelle = valeur du dernier envoi pour la même banque, indicateur, approche et date d'arrêté
    serie = (
        Window.partition_by("ETABLISSEMENT_ID", "INDICATEUR", "APPROCHE", "DATE_ARRETE")
        .order_by("DATE_ENVOI")
        .rows_between(Window.UNBOUNDED_PRECEDING, Window.UNBOUNDED_FOLLOWING)
    )

    identifiant = F.sha2(
        F.concat_ws(
            F.lit("|"),
            F.col("ETABLISSEMENT_ID"),
            F.col("INDICATEUR"),
            F.coalesce(F.col("APPROCHE"), F.lit("")),
            F.col("DATE_ARRETE").cast("string"),
            F.col("DATE_ENVOI").cast("string"),
        ),
        256,
    )

    return envois.select(
        identifiant.alias("VALEUR_A_DATE_ID"),
        "ETABLISSEMENT_ID",
        "INDICATEUR",
        "APPROCHE",
        "DATE_ARRETE",
        "DATE_ENVOI",
        "VALEUR_CONNUE",
        F.last_value("VALEUR_CONNUE").over(serie).alias("VALEUR_ACTUELLE"),
        "MOTIF",
    )
