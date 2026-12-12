# Demo: sémantická vrstva (asi 8 minut)

**Pointa:** v notebooku `02-synteticka-data-a-kontext.ipynb` jsou definice v `kontext.md` a doufáme, že je model dodrží.
Tady jsou tytéž definice zapsané jako kód. SQL z nich skládá MetricFlow, a to pokaždé stejně.
Agent si už nevymýšlí, co je „zaměstnanec“; jen vybírá metriku.

## Před hodinou (nutně s internetem)

```bash
cd vecer/metricflow
./demo.sh
```

Skript nainstaluje prostředí (`uv`), postaví data, zkontroluje sémantickou vrstvu, spustí dotazy
a porovná všechny metriky s ručním SQL. Musí skončit větou `Všechny metriky sedí s ručním SQL.`

Pak ve stejném terminálu, ve kterém budete ukazovat:

```bash
source .venv/bin/activate
export DBT_PROFILES_DIR="$PWD"
clear
```

Všechny příkazy `mf` spouštějte ze složky `vecer/metricflow`.

## Průběh

| čas | co |
|-----|----|
| 0:00 | `kontext.md` vedle `models/semantic.yml` |
| 1:30 | seznam metrik |
| 2:30 | dotaz na průměrný plat |
| 3:30 | `--explain` |
| 4:30 | porovnání se správnými čísly |
| 5:30 | agent |

### 1. Definice jako kód

Otevřete `models/semantic.yml` a najděte metriku `prumerny_plat`:

```yaml
  - name: prumerny_plat
    label: Průměrný plat (Kč/měsíc)
    description: >-
      Průměrný měsíční hrubý plat v Kč, počítaný POUZE z plných úvazků
      (částečné úvazky ani DPP do průměru nevstupují).
    type: simple
    type_params:
      measure: prumer_platu
    filter: "{{ Dimension('zamestnanec__typ_uvazku') }} = 'Plný'"
```

Popis čte člověk i agent, `filter` vykonává stroj.

### 2. Jaké metriky existují

```bash
mf list metrics
```

```text
✔ 🌱 We've found 6 metrics.
The list below shows metrics in the format of "metric_name: list of available dimensions"
• pocet_novacku: metric_time, zamestnanec__datum_nastupu, zamestnanec__je_novacek, zamestnanec__je_seniorni, zamestnanec__je_top_performer and 6 more
• pocet_seniornich: metric_time, zamestnanec__datum_nastupu, zamestnanec__je_novacek, zamestnanec__je_seniorni, zamestnanec__je_top_performer and 6 more
• pocet_top_performeru: metric_time, zamestnanec__datum_nastupu, zamestnanec__je_novacek, zamestnanec__je_seniorni, zamestnanec__je_top_performer and 6 more
• pocet_zamestnancu: metric_time, zamestnanec__datum_nastupu, zamestnanec__je_novacek, zamestnanec__je_seniorni, zamestnanec__je_top_performer and 6 more
• prumerny_plat: metric_time, zamestnanec__datum_nastupu, zamestnanec__je_novacek, zamestnanec__je_seniorni, zamestnanec__je_top_performer and 6 more
• rocni_mzdove_naklady: metric_time, zamestnanec__datum_nastupu, zamestnanec__je_novacek, zamestnanec__je_seniorni, zamestnanec__je_top_performer and 6 more
```

### 3. Dotaz bez SQL

```bash
mf query --metrics prumerny_plat --group-by zamestnanec__oddeleni --order -prumerny_plat --decimals 0
```

```text
✔ Success 🦄 - query completed after 0.02 seconds
zamestnanec__oddeleni      prumerny_plat
-----------------------  ---------------
Vývoj                              75922
Finance                            68242
Obchod                             64583
Marketing                          54780
HR                                 52218
Podpora                            40442
```

`--order` nevynechávejte, bez něj se pořadí řádků mezi spuštěními mění.

### 4. Co se doopravdy spustilo

```bash
mf query --metrics prumerny_plat --group-by zamestnanec__oddeleni --order -prumerny_plat --explain
```

```text
✔ Success 🦄 - query completed after 0.01 seconds
🔎 SQL (remove --explain to see data or add --show-dataflow-plan to see the generated dataflow plan):

SELECT
  zamestnanec__oddeleni
  , AVG(prumerny_plat) AS prumerny_plat
FROM (
  SELECT
    oddeleni AS zamestnanec__oddeleni
    , typ_uvazku AS zamestnanec__typ_uvazku
    , plat AS prumerny_plat
  FROM "datacorp"."main"."zamestnanci" zamestnanci_src_10000
) subq_2
WHERE zamestnanec__typ_uvazku = 'Plný'
GROUP BY
  zamestnanec__oddeleni
ORDER BY prumerny_plat DESC
```

Ukažte `WHERE ... = 'Plný'`. Nikdo ho v dotazu nepsal, přišel z definice.

### 5. Porovnání se správnými čísly

Správně (ruční SQL podle definice) vs. naivně (průměr ze všech řádků):

```bash
python -c "import duckdb; duckdb.sql(\"SELECT oddeleni, round(avg(plat) FILTER (typ_uvazku='Plný'))::int AS spravne, round(avg(plat))::int AS naivne FROM '../../notebooks/datacorp_clean.csv' GROUP BY 1 ORDER BY 2 DESC\").show()"
```

```text
┌───────────┬─────────┬────────┐
│ oddeleni  │ spravne │ naivne │
│  varchar  │  int32  │ int32  │
├───────────┼─────────┼────────┤
│ Vývoj     │   75922 │  76193 │
│ Finance   │   68242 │  68471 │
│ Obchod    │   64583 │  64409 │
│ Marketing │   54780 │  54746 │
│ HR        │   52218 │  52658 │
│ Podpora   │   40442 │  40296 │
└───────────┴─────────┴────────┘
```

Sloupec `spravne` se shoduje s výstupem z kroku 3. Naivní čísla se liší o méně než 1 %,
takže vypadají naprosto věrohodně. Právě proto si chyby nikdo nevšimne.

Kontrola všech šesti metrik najednou (za celek, po odděleních i po městech):
`python check_metrics.py` (trvá asi 20–30 s).

### 6. Agent, který smí jen přes `mf`

V terminálu s aktivním prostředím (viz „Před hodinou“) spusťte `claude` nebo `codex`
**ve složce `vecer/metricflow`** a vložte:

```text
Jsi datová analytička firmy DataCorp. Na byznysové otázky odpovídej VÝHRADNĚ přes sémantickou
vrstvu, tedy příkazy `mf` spouštěnými v této složce.

Pravidla:
- Nejdřív si přečti popisy metrik a dimenzí v models/semantic.yml a spusť `mf list metrics`.
- Nepiš vlastní SQL, nečti CSV soubory ani databázi datacorp.duckdb a nic nepočítej z řádků.
  Žádné soubory neupravuj.
- Povolené jsou jen `mf list ...` a `mf query ...`. Spouštěj je po jednom.
- Filtruje se takto: --where "{{ Dimension('zamestnanec__mesto') }} = 'Brno'"
- Ke každé odpovědi uveď: číslo, použitý příkaz `mf` a definici metriky jednou větou.
- Pokud na otázku žádná metrika nestačí, řekni to a neodhaduj. Navrhni, jakou metriku doplnit.

Potvrď, že rozumíš, a vypiš dostupné metriky. Pak počkej na otázku.
```

Tři otázky (a správné odpovědi pro vás):

1. **Jaký je průměrný plat ve Vývoji?** → 75 922 Kč
   ```bash
   mf query --metrics prumerny_plat --where "{{ Dimension('zamestnanec__oddeleni') }} = 'Vývoj'" --decimals 0
   ```
2. **Kolik máme seniorních zaměstnanců v Brně?** → 51
   ```bash
   mf query --metrics pocet_seniornich --where "{{ Dimension('zamestnanec__mesto') }} = 'Brno'"
   ```
3. **Jaké jsou roční mzdové náklady oddělení HR?** → 57 342 000 Kč
   ```bash
   mf query --metrics rocni_mzdove_naklady --where "{{ Dimension('zamestnanec__oddeleni') }} = 'HR'"
   ```

Bonus, pokud zbude čas: **Jaký je medián platu v HR?** Taková metrika neexistuje, agent by to
měl přiznat.

Poctivá poznámka pro publikum: zákaz vlastního SQL je tady jen instrukce v promptu. V ostrém
provozu by agent neměl k tabulkám vůbec přístup a dostal by jen rozhraní sémantické vrstvy.

## Když se něco pokazí

**Záloha:** [`zaloha/vystup.txt`](zaloha/vystup.txt) je záznam skutečného běhu `./demo.sh`
(všechny kroky 2–4 a kontrola). Výstupy kroků 3–6 jsou i výše v tomto souboru.
Otevřete si ho před hodinou v druhém okně.

| příznak | řešení |
|---------|--------|
| `mf: command not found` | `source .venv/bin/activate` |
| dlouhý traceback hned po `mf` | nejste ve složce `vecer/metricflow` |
| `Could not set lock on file` | databázi drží jiný proces (DuckDB UI, notebook); zavřete ho |
| chybí tabulka nebo manifest | `dbt build` |
| úprava `semantic.yml` se v `mf query` neprojeví | `mf query` čte zkompilovaný manifest; spusťte `dbt parse` |
| cokoli jiného | `rm -rf target logs datacorp.duckdb && ./demo.sh`, jinak záloha |

## Když se někdo zeptá

- **Počítají se mezi top performery i lidé na DPP?** Ano. Definice říká jen „hodnocení 5“,
  na rozdíl od ostatních nezmiňuje zaměstnance. Celkem je to 106 lidí, z toho 103 zaměstnanců.
  Dobrá ukázka, že i napsaná definice může mít díru.
- **Dá se to napojit na agenta přes MCP?** Oficiální `dbt-mcp` (zkoušeno 2.10.4) lokálně
  umí vypsat názvy metrik, ale `list_metrics` a `query_metrics` vyžadují placenou/cloudovou
  dbt platformu (`DBT_HOST`, token, environment ID). Proto agent volá `mf` v terminálu.
- **Proč „referenční datum“?** Seniorita a nováček jsou zapsané pevnými daty k 31. 12. 2026.
  V reálném projektu by se počítaly relativně k dnešku.
