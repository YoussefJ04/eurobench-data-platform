"""Sprint 5 · tâche 1.4 · convertit l'onglet « List of Institutions » des classeurs TR_Metadata_<année>.xlsx en CSV,
avec la même règle que le chargement Snowflake (en-tête en ligne 2, espaces remplacés par _, dates en AAAA-MM-JJ).

Usage : python scripts/bronze/institutions_xlsx_vers_csv.py <dossier des fichiers EBA> <dossier de sortie>
Produit institutions_2024.csv et institutions_2025.csv, à déposer dans /Volumes/eurobench/bronze/brut/eba/.
"""
import csv
import os
import re
import sys

import openpyxl


def texte(v):
    if v is None:
        return ""
    if hasattr(v, "strftime"):
        return v.strftime("%Y-%m-%d")
    if isinstance(v, float) and v.is_integer():
        return str(int(v))
    return str(v).strip()


def convertir(classeur, destination):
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
    print(destination, len(lignes) - 1, "lignes")


if __name__ == "__main__":
    eba, sortie = sys.argv[1], sys.argv[2]
    os.makedirs(sortie, exist_ok=True)
    for an in ("2024", "2025"):
        convertir(os.path.join(eba, f"TR_Metadata_{an}.xlsx"), os.path.join(sortie, f"institutions_{an}.csv"))
