# EuroBench · projet dbt (sprints 4 et 5)

Binôme Youssef Jmal (responsable Databricks, sprint 4) et Amine Saad-Eddine (responsable Snowflake, sprint 5).
Dépôt privé : les données internes du kit sont fictives et ne doivent jamais être publiées.

## Structure
- `models/sources/` : déclaration des tables Bronze (internes : Youssef ; EBA : Amine)
- `models/silver/`, `models/gold/` : modèles par couche (DP1 à DP3 : Amine ; DP5 à DP8 : Youssef)
- `snapshots/` : historique technique (SCD2)
- `tests/` : tests de qualité et d'accès
- `macros/` : fonctions réutilisables, dont le nom des schémas par environnement
- `scripts/bronze/` : scripts SQL de chargement Bronze (tâche 1.2), exécutés dans Databricks

## Environnements
Catalogue Databricks `eurobench` ; Bronze dans `eurobench.bronze` (au lieu de `eba_bronze` prévu au plan), fichiers dans le volume `eurobench.bronze.brut`. Cible `dev` : schémas `dev_silver`, `dev_gold`, `dev_snapshots`.
Cible `prod` : schémas `silver`, `gold`, `snapshots`, construits à partir de l'étiquette `sprint-4`.

## Installation
```
python -m venv .venv
.venv\Scripts\activate        (Windows)   |   source .venv/bin/activate   (macOS, Linux)
pip install "dbt-core~=1.12.0" dbt-databricks
```
Copier `profiles.example.yml` dans `~/.dbt/profiles.yml`, le compléter, définir `DATABRICKS_TOKEN`, puis `dbt debug`.

## Règles de travail
Une branche par tâche, nommée `s4-<n° de tâche>-<nom>` (ex. `s4-0.4-projet-dbt`), une demande de fusion relue par l'autre membre, fusion seulement si la chaîne est verte.
