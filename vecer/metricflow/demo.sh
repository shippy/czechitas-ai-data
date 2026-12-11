#!/usr/bin/env bash
# Od nuly: prostředí -> data -> kontrola sémantické vrstvy -> ukázkové dotazy.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
export DBT_PROFILES_DIR="$PWD"

run() { printf '\n\033[1m$ %s\033[0m\n' "$*"; uv run --frozen "$@"; }

run dbt build
run mf validate-configs
run mf list metrics
run mf query --metrics prumerny_plat --group-by zamestnanec__oddeleni --order -prumerny_plat --decimals 0
run mf query --metrics prumerny_plat --group-by zamestnanec__oddeleni --order -prumerny_plat --explain
run mf query --metrics pocet_zamestnancu,pocet_seniornich,pocet_top_performeru,pocet_novacku
run mf query --metrics rocni_mzdove_naklady --group-by zamestnanec__oddeleni --order -rocni_mzdove_naklady
run python check_metrics.py
