"""Sprint 4 (tâche 5.3) et sprint 5 (tâche 3.3) · version PySpark de gold_valeurs_a_date (R4, IND-07).

Même calcul que models/gold/gold_valeurs_a_date.sql, écrit avec l'API DataFrame de Spark.
dbt l'exécute sur le calcul serverless de Databricks. C'est le pendant Databricks du modèle Snowpark
(gold_valeurs_a_date_snowpark.py) : les deux servent à comparer les moteurs.
Le test tests/test_pyspark_egal_sql.sql vérifie que la version PySpark et la version SQL sont identiques.
Construit sur Databricks seulement (voir gold_python.yml).
"""
from pyspark.sql import Window
from pyspark.sql import functions as F


def model(dbt, session):
    dbt.config(materialized="table", submission_method="serverless_cluster")

    diffusees = dbt.ref("silver_valeur_diffusee")

    # Une ligne par banque × indicateur × approche × date d'arrêté × date d'envoi
    envois = (
        diffusees.groupBy("etablissement_id", "indicateur", "approche", "date_reference", "date_envoi")
        .agg(F.max("valeur_envoyee").alias("valeur_connue"), F.max("motif_revision").alias("motif"))
        .withColumnRenamed("date_reference", "date_arrete")
    )

    # Valeur actuelle = valeur du dernier envoi pour la même banque, indicateur, approche et date d'arrêté
    serie = (
        Window.partitionBy("etablissement_id", "indicateur", "approche", "date_arrete")
        .orderBy("date_envoi")
        .rowsBetween(Window.unboundedPreceding, Window.unboundedFollowing)
    )

    identifiant = F.sha2(
        F.concat_ws(
            "|",
            F.col("etablissement_id"),
            F.col("indicateur"),
            F.coalesce(F.col("approche"), F.lit("")),
            F.col("date_arrete").cast("string"),
            F.col("date_envoi").cast("string"),
        ),
        256,
    )

    return envois.select(
        identifiant.alias("valeur_a_date_id"),
        "etablissement_id",
        "indicateur",
        "approche",
        "date_arrete",
        "date_envoi",
        "valeur_connue",
        F.last("valeur_connue").over(serie).alias("valeur_actuelle"),
        "motif",
    )
