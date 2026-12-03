Propositions pour la cible Snowflake (Amine). Rien n'est poussé sur le dépôt : à relire, puis à proposer par branche s5-<tâche>-<nom> et demande de fusion.
Points à valider avec Youssef : nom de la cible, schéma de sortie (macro generate_schema_name), dialecte (try_cast, last_day, to_date) à tester sur les deux plateformes, rôle autre que ACCOUNTADMIN pour la CI.

## Ajout du 03/12/2026 : DP5, DP7, DP8 et macros multiplateforme
- SQL exécuté et testé sur Snowflake : bronze/10_silver_gold_dp5_dp7_dp8_snowflake.sql (même noms de tables et de colonnes que les modèles de Youssef).
- macros/multiplateforme.sql : date_iso, decimal_texte, texte. Les modèles de Youssef (silver_analyste, silver_note_interne, silver_client, silver_valeur_diffusee, gold_valeurs_a_date) pourront tourner sur Snowflake en remplaçant to_date(...), cast(... as decimal) et cast(... as string) par ces macros.
- Non exécuté avec dbt : pas d'accès au dépôt ni d'exécution dbt à ce jour. Les modèles dbt restent à tester sur les deux cibles.
