"""Sprint 5 · tâche 4.2 · compare les empreintes Databricks et Snowflake.

Usage : python scripts/reconciliation/comparer.py empreintes_databricks.txt empreintes_snowflake.txt
Chaque fichier est la sortie de « dbt run-operation empreintes ». Code de sortie 1 si une table diffère :
la chaîne d'intégration devient rouge et la fusion est bloquée.
"""
import sys


def lire(chemin):
    tables = {}
    with open(chemin, encoding="utf-8") as f:
        for ligne in f:
            ligne = ligne.strip()
            if "EMPREINTE;" not in ligne:
                continue
            _, table, nb, empreinte, colonnes = ligne[ligne.index("EMPREINTE;"):].split(";", 4)
            tables[table] = (nb, empreinte, colonnes)
    return tables


def main(fichier_a, fichier_b):
    a, b = lire(fichier_a), lire(fichier_b)
    ecarts = 0
    print(f"{'table':<28}{'lignes Databricks':>18}{'lignes Snowflake':>18}  résultat")
    for table in sorted(set(a) | set(b)):
        va, vb = a.get(table), b.get(table)
        if va is None or vb is None:
            resultat = "absente d'une plateforme"
        elif va[2] != vb[2]:
            resultat = "colonnes différentes"
        elif va[0] != vb[0]:
            resultat = "nombre de lignes différent"
        elif va[1] != vb[1]:
            resultat = "contenu différent"
        else:
            resultat = "identique"
        ecarts += resultat != "identique"
        print(f"{table:<28}{(va or ('-',))[0]:>18}{(vb or ('-',))[0]:>18}  {resultat}")
    print(f"\n{ecarts} écart(s) sur {len(set(a) | set(b))} tables.")
    return 1 if ecarts else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]))
