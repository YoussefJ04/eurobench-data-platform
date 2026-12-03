"""Sprint 5 · tâche 8.4 · contre-épreuve : charge la couche Bronze dans un compte Snowflake vide,
à partir des seuls fichiers du kit et de ce dépôt.

Fait, dans l'ordre : base EBA, schéma BRONZE, zone de dépôt (stage) BRUT, format CSV ;
conversion des onglets « List of Institutions » des classeurs TR_Metadata_<année>.xlsx en CSV ;
dépôt des fichiers ; une table par fichier, tout en texte, colonnes en majuscules (comme le compte du projet),
plus fichier_source et charge_le ; contrôle des comptages attendus.
Ne charge que les 12 tables Bronze lues par le projet dbt (sources bronze et bronze_eba).

Usage (venv du projet, pip install openpyxl) :
  python scripts/snowflake/contre_epreuve_bronze.py --compte <ORG-COMPTE> --utilisateur <UTILISATEUR>
         --cle "C:/Users/<vous>/.dbt/snowflake_key.p8" --internes <dossier des CSV internes> --eba <dossier des fichiers EBA>
"""
import argparse
import csv
import os
import re
import tempfile

import openpyxl
import snowflake.connector
from cryptography.hazmat.primitives import serialization

INTERNES = {  # table : nombre de lignes attendu
    "analysts": 24, "analyst_opinions": 952, "analyst_opinions_livraison2": 951,
    "watchlist": 19, "watchlist_livraison2": 18, "watchlist_motifs": 6,
    "client_subscriptions": 40, "published_values_log": 97076,
}
EBA_CSV = {"tr_cre_2024": 606922, "tr_cre_2025": 648951}
EBA_XLSX = {"institutions_2024": 124, "institutions_2025": 120}  # onglet List of Institutions, en-tête ligne 2


def texte(v):
    if v is None:
        return ""
    if hasattr(v, "strftime"):
        return v.strftime("%Y-%m-%d")
    if isinstance(v, float) and v.is_integer():
        return str(int(v))
    return str(v).strip()


def xlsx_vers_csv(classeur, destination):
    """Même règle que la conversion d'Amine (01b) : en-tête en ligne 2, espaces remplacés par _."""
    ws = openpyxl.load_workbook(classeur, read_only=True, data_only=True)["List of Institutions"]
    lignes = [[texte(c) for c in r] for r in ws.iter_rows(values_only=True)][1:]
    lignes = [r for r in lignes if any(c != "" for c in r)]
    largeur = max(len(r) for r in lignes)
    entete = [re.sub(r"\s+", "_", c or f"col_{i + 1}") for i, c in enumerate(lignes[0] + [""] * (largeur - len(lignes[0])))]
    with open(destination, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(entete)
        for r in lignes[1:]:
            w.writerow(r + [""] * (largeur - len(r)))


def main():
    a = argparse.ArgumentParser()
    for p in ("--compte", "--utilisateur", "--cle", "--internes", "--eba"):
        a.add_argument(p, required=True)
    a.add_argument("--entrepot", default="COMPUTE_WH")
    a.add_argument("--role", default="ACCOUNTADMIN")
    args = a.parse_args()

    with open(args.cle, "rb") as f:
        cle = serialization.load_pem_private_key(f.read(), password=None)
    cn = snowflake.connector.connect(
        account=args.compte, user=args.utilisateur, role=args.role, warehouse=args.entrepot,
        private_key=cle.private_bytes(serialization.Encoding.DER, serialization.PrivateFormat.PKCS8,
                                      serialization.NoEncryption()))
    cur = cn.cursor()
    run = lambda q: cur.execute(q).fetchall()

    for q in ("CREATE DATABASE IF NOT EXISTS EBA", "CREATE SCHEMA IF NOT EXISTS EBA.BRONZE",
              "CREATE STAGE IF NOT EXISTS EBA.BRONZE.BRUT",
              "CREATE OR REPLACE FILE FORMAT EBA.BRONZE.CSV_EBA TYPE = CSV PARSE_HEADER = TRUE "
              "FIELD_OPTIONALLY_ENCLOSED_BY = '\"' ENCODING = 'UTF8' EMPTY_FIELD_AS_NULL = TRUE NULL_IF = ('') "
              "ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE"):
        run(q)

    # Fichiers à déposer : (table, chemin local, dossier du stage, attendu)
    fichiers = [(t, os.path.join(args.internes, t + ".csv"), "internes", n) for t, n in INTERNES.items()]
    fichiers += [(t, os.path.join(args.eba, t + ".csv"), "eba", n) for t, n in EBA_CSV.items()]
    tmp = tempfile.mkdtemp()
    for t, n in EBA_XLSX.items():
        an = t[-4:]
        chemin = os.path.join(tmp, t + ".csv")
        xlsx_vers_csv(os.path.join(args.eba, f"TR_Metadata_{an}.xlsx"), chemin)
        fichiers.append((t, chemin, "eba_xlsx", n))

    ecarts = 0
    for table, chemin, dossier, attendu in fichiers:
        run(f"PUT 'file://{os.path.abspath(chemin).replace(os.sep, '/')}' @EBA.BRONZE.BRUT/{dossier}/ "
            "AUTO_COMPRESS = FALSE OVERWRITE = TRUE")
        lieu = f"@EBA.BRONZE.BRUT/{dossier}/{table}.csv"
        cible = f"EBA.BRONZE.{table.upper()}"
        run(f"CREATE OR REPLACE TABLE {cible} USING TEMPLATE (SELECT ARRAY_AGG(OBJECT_CONSTRUCT("
            f"'COLUMN_NAME', UPPER(COLUMN_NAME), 'TYPE', 'VARCHAR', 'NULLABLE', TRUE)) "
            f"FROM TABLE(INFER_SCHEMA(LOCATION => '{lieu}', FILE_FORMAT => 'EBA.BRONZE.CSV_EBA')))")
        run(f"ALTER TABLE {cible} ADD COLUMN FICHIER_SOURCE VARCHAR, CHARGE_LE TIMESTAMP_NTZ")
        run(f"COPY INTO {cible} FROM {lieu} FILE_FORMAT = (FORMAT_NAME = 'EBA.BRONZE.CSV_EBA') "
            "MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE "
            "INCLUDE_METADATA = (FICHIER_SOURCE = METADATA$FILENAME, CHARGE_LE = METADATA$START_SCAN_TIME)")
        obtenu = run(f"SELECT COUNT(*) FROM {cible}")[0][0]
        ecarts += obtenu != attendu
        print(f"{table:<30}{attendu:>10}{obtenu:>10}  {'OK' if obtenu == attendu else 'ECART'}")
    print(f"\n{ecarts} écart(s) sur {len(fichiers)} tables.")
    cn.close()
    raise SystemExit(1 if ecarts else 0)


if __name__ == "__main__":
    main()
