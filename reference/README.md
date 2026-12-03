# Référence Databricks (sprint 5, tâche 0.1)

Résultats du sprint 4 sur Databricks, figés avant le portage Snowflake. Tout écart sur Snowflake est un défaut du portage,
sauf preuve contraire documentée.

| Fichier | Contenu | Produit par |
|---|---|---|
| `tables_databricks.txt` | nombre de lignes et empreinte MD5 du contenu de chaque table Silver, Gold et snapshot (DP5 à DP8) | `dbt run-operation empreintes --target dev` |
| `r4_r5_databricks.txt` | nombre de lignes et empreinte de chaque requête R4 (Q8 cas Mélèze, Q9) et R5 (note à trois dates) | `dbt run-operation resultats_r4_r5 --target dev` |

Comparer une autre plateforme à cette référence :
```
dbt run-operation empreintes --target snowflake > empreintes_snowflake.txt
python scripts/reconciliation/comparer.py reference/tables_databricks.txt empreintes_snowflake.txt
```
Nombres de lignes de référence : silver_analyste 24, silver_client 40, silver_note_interne 952,
silver_valeur_diffusee 97 076, gold_valeurs_a_date 5 460, snapshots notes 952 et surveillance 19 (livraison 1).
R1 et R2 (DP1 à DP3) : référence à ajouter par Amine.
