# EuroBench · projet dbt multiplateforme, Databricks et Snowflake (sprints 4 et 5)

Binôme Youssef Jmal (responsable Databricks, sprint 4) et Amine Saad-Eddine (responsable Snowflake, sprint 5).
Les données internes du kit sont fictives ; le dépôt ne contient aucune donnée, seulement le code.
Un seul projet dbt construit la même plateforme sur Databricks et sur Snowflake (cibles `dev` et `snowflake`).

## Structure
- `models/sources/` : déclaration des tables Bronze (internes : Youssef ; EBA : Amine)
- `models/silver/`, `models/gold/` : modèles par couche (DP1 à DP3 : Amine ; DP5 à DP8 : Youssef)
- `snapshots/` : historique technique (SCD2)
- `tests/` : tests de qualité et d'accès
- `macros/` : nom des schémas par environnement, différences entre plateformes (`multiplateforme.sql`), sécurité (`securite.sql` Databricks, `securite_snowflake.sql`), réconciliation, requêtes R4/R5
- `models/gold/gold_valeurs_a_date_snowpark.py` : portage Snowpark (Python) de R4, Snowflake seulement
- `scripts/reconciliation/` : comparaison des deux plateformes
- `analyses/` : requêtes R4 et R5 prêtes à l'emploi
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
Une branche par tâche, nommée `s<sprint>-<n° de tâche>-<nom>` (ex. `s4-0.4-projet-dbt`), une demande de fusion relue par l'autre membre, fusion seulement si la chaîne est verte.

## Guide Snowflake (sprint 5, tâche 0.3)

### 1. Ce qu'il faut
- Un utilisateur dans le compte Snowflake du projet (`ODRGREZ-HZ86214`), créé par son administrateur. Base `EBA`, entrepôt `COMPUTE_WH`.
- Les tables Bronze chargées dans `EBA.BRONZE` (mêmes colonnes, en texte, que sur Databricks).

### 2. Installer
```
pip install "dbt-core~=1.12.0" dbt-databricks dbt-snowflake
```

### 3. Se connecter par clé (pas de mot de passe, pas de SSO sur un compte d'essai)
Créer une paire de clés ; la clé privée reste sur le poste, jamais dans le dépôt :
```
python -c "from cryptography.hazmat.primitives.asymmetric import rsa; from cryptography.hazmat.primitives import serialization as s; import os; k=rsa.generate_private_key(public_exponent=65537,key_size=2048); p=os.path.expanduser('~/.dbt/snowflake_key.p8'); open(p,'wb').write(k.private_bytes(s.Encoding.PEM,s.PrivateFormat.PKCS8,s.NoEncryption())); print(''.join(k.public_key().public_bytes(s.Encoding.PEM,s.PublicFormat.SubjectPublicKeyInfo).decode().splitlines()[1:-1]))"
```
Déclarer la clé publique affichée dans Snowflake : `ALTER USER <utilisateur> SET RSA_PUBLIC_KEY = '<clé publique>';`
Ajouter la cible `snowflake` de `profiles.example.yml` dans `~/.dbt/profiles.yml` (utilisateur et chemin de la clé), puis :
```
dbt debug --target snowflake
```

### 4. Construire, tester, comparer
```
dbt build --target snowflake                       # modèles, snapshots, tests de qualité et d'accès
dbt run-operation empreintes --target snowflake    # empreinte de chaque table
dbt run-operation resultats_r4_r5 --target snowflake
python scripts/reconciliation/comparer.py <fichier Databricks> <fichier Snowflake>
```
Les tables vont dans `EBA.DEV_SILVER`, `EBA.DEV_GOLD`, `EBA.DEV_SNAPSHOTS` (schémas `CI_*` pour la chaîne d'intégration).
La sécurité est dans `EBA.SECURITE_DBT` : rôles du même nom que les groupes Databricks, règle d'accès aux lignes `rf_note`, masques `m_*`.
Pour vérifier un rôle à la main : `USE SECONDARY ROLES NONE; USE ROLE DATA_ENGINEER;` puis lire la table (revenir avec `USE ROLE ACCOUNTADMIN; USE SECONDARY ROLES ALL;`).

### 5. Chaîne d'intégration
Secrets du dépôt : `DATABRICKS_HOST`, `DATABRICKS_HTTP_PATH`, `DATABRICKS_TOKEN`, `SNOWFLAKE_ACCOUNT`, `SNOWFLAKE_USER`, `SNOWFLAKE_PRIVATE_KEY` (contenu complet du fichier `.p8`).
À chaque demande de fusion : construction sur Databricks, construction sur Snowflake, puis réconciliation ; un écart bloque la fusion.

### 6. Différences entre plateformes
Toutes passent par des macros (`macros/multiplateforme.sql`) : `<=>` / `EQUAL_NULL`, `date_sub` / `dateadd`, `conv` / `to_number`, catalogue / base, filtre de ligne et masque / row access policy et masking policy, groupes / rôles. Les modèles, snapshots et tests sont identiques.

### 7. Contre-épreuve (tâche 8.4) : reconstruire Snowflake à partir du seul dépôt
Dans un compte Snowflake vide, avec les seuls fichiers du kit :
```
pip install openpyxl
python scripts/snowflake/contre_epreuve_bronze.py --compte <ORG-COMPTE> --utilisateur <UTILISATEUR> --cle <clé .p8> --internes <dossier CSV internes> --eba <dossier fichiers EBA>
dbt build --target contre_epreuve
dbt run-operation empreintes --target contre_epreuve > empreintes_contre_epreuve.txt
dbt run-operation empreintes --target snowflake > empreintes_snowflake.txt
python scripts/reconciliation/comparer.py empreintes_snowflake.txt empreintes_contre_epreuve.txt
```
Le script charge les 12 tables Bronze lues par dbt et contrôle leurs comptages ; la comparaison doit donner 0 écart.
