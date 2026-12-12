# Večerní workshop „AI a data“ (2 hodiny)

Materiály z večera 11. 12. 2026:

- **Společné cvičení:** Semilhotka, tj. starší úkol 3 kurzu ([Colab](https://colab.research.google.com/github/shippy/czechitas-ai-data/blob/89a7c3a45ac365774ed53248ee29400d2b8fbf2f/notebooks/assignment-03.ipynb), [řešení](https://github.com/shippy/czechitas-ai-data/blob/results/notebooks/assignment-03-solution.ipynb)).
- **Demo: kontext rozhoduje.** Model píše SQL na osm firemních otázek, nejdřív naslepo, potom s definicemi v `kontext.md`.
- **Ukázka: sémantická vrstva.** Tytéž definice jako kód v dbt MetricFlow, viz [`metricflow/DEMO.md`](metricflow/DEMO.md).

| Co | Otevřít |
|---|---|
| [`02-synteticka-data-a-kontext.ipynb`](02-synteticka-data-a-kontext.ipynb): kontext rozhoduje (~25 min) | [Colab](https://colab.research.google.com/github/shippy/czechitas-ai-data/blob/main/vecer/02-synteticka-data-a-kontext.ipynb) |
| [`kontext.md`](kontext.md): kostra firemních definic k doplnění | |
| [`reseni/kontext.md`](reseni/kontext.md): vzorové řešení (nejdřív to zkuste samy) | |
| [`metricflow/`](metricflow/): definice jako metriky v dbt MetricFlow nad DuckDB | lokálně, viz `DEMO.md` |

Placené předplatné ChatGPT ani Claude nepotřebujete. Stačí Google účet a OpenAI API klíč od lektora.
Používá se model `gpt-6-luna` (konstanta `MODEL` nahoře v notebooku); jeden průchod notebookem stojí řádově centy nebo méně.

## Klíč v Google Colab

1. Otevřete notebook přes odkaz výše.
2. V levé liště klikněte na ikonu klíče (**Secrets**) → **+ Add new secret**.
3. Name: `OPENAI_API_KEY`, Value: klíč od lektora.
4. U secretu zapněte **Notebook access** (pro každý notebook zvlášť).
5. Spouštějte buňky postupně shora.

Klíč nepište přímo do buněk a nikam ho neposílejte.

Úpravy se v notebooku otevřeném z GitHubu neuloží samy: chcete-li si je nechat, zvolte **File → Save a copy in Drive**.

## Lokálně

Klíč dejte do souboru `.env` v kořeni repozitáře (`OPENAI_API_KEY="..."`) a spusťte:

```bash
cd vecer
uv run --with jupyter --with duckdb jupyter lab
```

Lokálně se data čtou z `../notebooks/` a notebook bere definice ze souboru `kontext.md`.

## Pro lektora

Zkouška bez klíče: `MOCK_LLM=1` před spuštěním Jupyteru. Odpovědi jsou pak **vymyšlené** a slouží
jen k ověření, že notebook doběhne. Standardně je režim vypnutý.
