"""Ověří, že každá metrika z `mf` se rovná ručně psanému SQL nad původním CSV.

SQL níže schválně nepoužívá dbt model ani sémantickou vrstvu, jen soubor
notebooks/datacorp_clean.csv a definice (referenční datum 31. 12. 2026).

Spuštění:  uv run python check_metrics.py
"""

import csv
import os
import shutil
import subprocess
import sys
import sysconfig
import tempfile
from pathlib import Path

import duckdb

HERE = Path(__file__).resolve().parent
DATA = HERE.parent.parent / "notebooks" / "datacorp_clean.csv"

ZAMESTNANEC = "typ_uvazku IN ('Plný', 'Částečný')"

# metrika -> (agregace, podmínka)
GOLD = {
    "pocet_zamestnancu": ("COUNT(*)", ZAMESTNANEC),
    "prumerny_plat": ("AVG(plat)", "typ_uvazku = 'Plný'"),
    "pocet_seniornich": ("COUNT(*)", f"{ZAMESTNANEC} AND datum_nastupu <= DATE '2021-12-31'"),
    "pocet_top_performeru": ("COUNT(*)", "hodnoceni_vykonu = 5"),
    "rocni_mzdove_naklady": ("SUM(plat) * 12", ZAMESTNANEC),
    "pocet_novacku": ("COUNT(*)", f"{ZAMESTNANEC} AND datum_nastupu >= DATE '2025-01-01'"),
}

# None = celá firma
SKUPINY = [None, "oddeleni", "mesto"]

MF = shutil.which("mf", path=sysconfig.get_path("scripts"))


def gold(con, metrika, skupina):
    agregace, podminka = GOLD[metrika]
    klic = skupina or "'celkem'"
    sql = f"SELECT {klic}, {agregace} FROM zam WHERE {podminka} GROUP BY 1"
    return {k: float(v) for k, v in con.execute(sql).fetchall()}


def z_mf(metrika, skupina):
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "out.csv"
        cmd = [MF, "query", "--metrics", metrika, "--csv", str(out)]
        if skupina:
            cmd += ["--group-by", f"zamestnanec__{skupina}"]
        env = {**os.environ, "DBT_PROFILES_DIR": str(HERE)}
        beh = subprocess.run(cmd, cwd=HERE, env=env, capture_output=True, text=True)
        if beh.returncode != 0 or not out.exists():
            sys.exit(f"mf selhalo: {' '.join(cmd)}\n{beh.stdout}\n{beh.stderr}")
        with out.open(encoding="utf-8") as f:
            return {
                (r[f"zamestnanec__{skupina}"] if skupina else "celkem"): float(r[metrika])
                for r in csv.DictReader(f)
            }


def main():
    if MF is None:
        sys.exit("Nenašla jsem `mf`. Spusťte přes: uv run python check_metrics.py")
    con = duckdb.connect()
    con.read_csv(str(DATA), header=True).create_view("zam")

    chyby = 0
    print(f"{'metrika':<22}{'členění':<10}{'skupin':>7}  {'celkem (gold)':>15}  výsledek")
    for metrika in GOLD:
        celkem = gold(con, metrika, None)["celkem"]
        for skupina in SKUPINY:
            ocekavano, skutecnost = gold(con, metrika, skupina), z_mf(metrika, skupina)
            shoda = ocekavano.keys() == skutecnost.keys() and all(
                abs(ocekavano[k] - skutecnost[k]) < 1e-6 for k in ocekavano
            )
            chyby += not shoda
            print(
                f"{metrika:<22}{skupina or '-':<10}{len(ocekavano):>7}  {celkem:>15,.2f}  "
                f"{'OK' if shoda else 'NESEDÍ'}"
            )
            if not shoda:
                print(f"    gold: {ocekavano}\n    mf:   {skutecnost}")

    print(f"\n{'Všechny metriky sedí s ručním SQL.' if not chyby else f'NESEDÍ: {chyby}'}")
    sys.exit(1 if chyby else 0)


if __name__ == "__main__":
    main()
