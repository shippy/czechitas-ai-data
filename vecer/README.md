# Večerní workshop „AI a data“ (2 hodiny)

Program večera 11. 12. 2026:

- **Společné cvičení:** Semilhotka, tj. starší úkol 3 kurzu ([Colab](https://colab.research.google.com/github/shippy/czechitas-ai-data/blob/89a7c3a45ac365774ed53248ee29400d2b8fbf2f/notebooks/assignment-03.ipynb), [řešení](https://github.com/shippy/czechitas-ai-data/blob/results/notebooks/assignment-03-solution.ipynb)).
- **Demo 1:** `02-synteticka-data-a-kontext.ipynb`, část B (kontext rozhoduje).
- **Demo 2:** sémantická vrstva v dbt MetricFlow, viz [`metricflow/DEMO.md`](metricflow/DEMO.md).

Notebook `01-obohaceni-dat.ipynb` a Snowflake worksheet jsou materiály navíc; na workshopu se neprocházejí.

| Co | Délka | Otevřít |
|---|---|---|
| [`01-obohaceni-dat.ipynb`](01-obohaceni-dat.ipynb): Obohať a ochraň | ~35 min | [Colab](https://colab.research.google.com/github/shippy/czechitas-ai-data/blob/main/vecer/01-obohaceni-dat.ipynb) |
| [`02-synteticka-data-a-kontext.ipynb`](02-synteticka-data-a-kontext.ipynb): Syntetické dvojče + kontext | ~35 min | [Colab](https://colab.research.google.com/github/shippy/czechitas-ai-data/blob/main/vecer/02-synteticka-data-a-kontext.ipynb) |
| [`01-snowflake.sql`](01-snowflake.sql): první cvičení ve Snowsight (**neotestováno**) | volitelné | nahrát jako SQL worksheet |
| [`kontext.md`](kontext.md): kostra firemních definic k doplnění | | |
| [`reseni/kontext.md`](reseni/kontext.md): vzorové řešení (nejdřív to zkuste samy) | | |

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
uv run --with jupyter --with duckdb --with scikit-learn --with faker jupyter lab
```

Lokálně se data čtou z `../notebooks/` a druhý notebook bere definice ze souboru `kontext.md`.

## Pro lektora

Zkouška bez klíče: `MOCK_LLM=1` před spuštěním Jupyteru. Odpovědi jsou pak **vymyšlené** a slouží
jen k ověření, že notebooky doběhnou. Standardně je režim vypnutý.
