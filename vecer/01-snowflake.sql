/* ============================================================================
   Obohať a ochraň: stejné cvičení v Snowsight se Snowflake Cortex

   ⚠️  NEOTESTOVÁNO. Tenhle worksheet nikdo nespustil na skutečném účtu.
       Syntaxe vychází z dokumentace a může se lišit.
   ⚠️  Funkce Cortex AI nejsou ve všech regionech a na všech účtech (a bývají
       omezené na trial účtech). Když funkce nebo model není dostupný, zeptejte
       se správce na parametr CORTEX_ENABLED_CROSS_REGION. Pozor: cross-region
       znamená, že data mohou být zpracována mimo váš region.
   💰  Každé volání AI_* stojí kredity. Proto LIMIT a výsledky ukládáme do tabulek.

   Nahrání dat (Snowsight): Data » Add Data » Load data into a Table.
     1. notebooks/datacorp_reviews.csv                -> tabulka REVIEWS
     2. notebooks/datacorp_ground_truth_reviews.csv   -> tabulka REVIEWS_GT
   Vyberte databázi a schéma, hlavičku v prvním řádku, uvozovky " jako
   "Field optionally enclosed by", kódování UTF-8. Očekáváme sloupce
   EMPLOYEE_ID, ROK, REVIEW_TEXT a EMPLOYEE_ID, ROK, TRUE_SENTIMENT,
   IS_SARCASTIC, IS_WRONG_PERSON. Obě tabulky mají mít 161 řádků.
   ============================================================================ */

-- USE DATABASE <vaše_db>; USE SCHEMA <vaše_schema>; USE WAREHOUSE <váš_wh>;

SELECT COUNT(*) FROM reviews;      -- 161
SELECT COUNT(*) FROM reviews_gt;   -- 161

-- Vzorek 60 řádků (jiný než v notebooku; HASH dává stabilní "náhodné" pořadí)
CREATE OR REPLACE TABLE reviews_vzorek AS
SELECT * FROM reviews
ORDER BY HASH(employee_id, rok)
LIMIT 60;


/* ── 1. AI_CLASSIFY: české vs. anglické popisy štítků ──────────────────────
   Dokumentace Snowflake doporučuje pro AI_CLASSIFY angličtinu. Texty jsou
   české, takže porovnáme české a anglické popisy. Názvy štítků necháváme
   v obou variantách stejné (česky), ať se dají porovnat s ground truth.     */

CREATE OR REPLACE TABLE klasifikace AS
SELECT
  employee_id,
  rok,
  review_text,
  AI_CLASSIFY(
    review_text,
    [
      {'label': 'pozitivní', 'description': 'Chvála bez konkrétní výtky.'},
      {'label': 'smíšené',   'description': 'Chvála a zároveň aspoň jedna konkrétní výtka.'},
      {'label': 'negativní', 'description': 'Převažují problémy; patří sem i ironická chvála.'},
      {'label': 'nejasné',   'description': 'Z textu nelze sentiment poznat.'}
    ],
    {'task_description': 'Urči sentiment českého hodnocení zaměstnance.'}
  ):labels[0]::STRING AS sentiment_cs,
  AI_CLASSIFY(
    review_text,
    [
      {'label': 'pozitivní', 'description': 'Praise with no concrete criticism.'},
      {'label': 'smíšené',   'description': 'Praise together with at least one concrete criticism.'},
      {'label': 'negativní', 'description': 'Mostly problems; includes sarcastic or ironic praise.'},
      {'label': 'nejasné',   'description': 'Sentiment cannot be determined from the text.'}
    ],
    {'task_description': 'Classify the sentiment of a Czech employee performance review.'}
  ):labels[0]::STRING AS sentiment_en
FROM reviews_vzorek;


/* ── 2. Porovnání s ground truth ─────────────────────────────────────────── */

-- Accuracy obou variant a kolikrát se liší mezi sebou
SELECT
  COUNT(*)                                                      AS n,
  ROUND(AVG(IFF(EQUAL_NULL(k.sentiment_cs, g.true_sentiment), 1, 0)), 2) AS accuracy_cs,
  ROUND(AVG(IFF(EQUAL_NULL(k.sentiment_en, g.true_sentiment), 1, 0)), 2) AS accuracy_en,
  COUNT_IF(NOT EQUAL_NULL(k.sentiment_cs, k.sentiment_en))      AS cs_a_en_se_lisi
FROM klasifikace k
JOIN reviews_gt g USING (employee_id, rok);

-- Confusion matrix
SELECT g.true_sentiment, k.sentiment_cs, k.sentiment_en, COUNT(*) AS n
FROM klasifikace k
JOIN reviews_gt g USING (employee_id, rok)
GROUP BY ALL
ORDER BY 1, 2, 3;

-- Cohenova kappa pro české popisy: (po - pe) / (1 - pe)
WITH d AS (
  SELECT g.true_sentiment AS pravda, k.sentiment_cs AS model
  FROM klasifikace k JOIN reviews_gt g USING (employee_id, rok)
),
po AS (SELECT AVG(IFF(EQUAL_NULL(pravda, model), 1, 0)) AS po, COUNT(*) AS n FROM d),
p AS (SELECT pravda AS stitek, COUNT(*) AS np FROM d GROUP BY 1),
m AS (SELECT model AS stitek, COUNT(*) AS nm FROM d GROUP BY 1),
pe AS (SELECT SUM(p.np * m.nm) AS soucet FROM p JOIN m USING (stitek))
SELECT ROUND((po.po - pe.soucet / (po.n * po.n)) / NULLIF(1 - pe.soucet / (po.n * po.n), 0), 2) AS kappa_cs
FROM po, pe;

-- Neshody k přečtení (zvlášť si všimněte sarkasmu)
SELECT k.review_text, g.true_sentiment, k.sentiment_cs, k.sentiment_en, g.is_sarcastic
FROM klasifikace k
JOIN reviews_gt g USING (employee_id, rok)
WHERE NOT EQUAL_NULL(k.sentiment_cs, g.true_sentiment)
   OR NOT EQUAL_NULL(k.sentiment_en, g.true_sentiment);


/* ── 3. AI_EXTRACT: o kom text mluví a co vytýká ─────────────────────────── */

SELECT
  employee_id,
  review_text,
  AI_EXTRACT(
    text => review_text,
    responseFormat => {
      'jmeno_osoby': 'What is the name of the person being reviewed?',
      'vytka':       'What is the main criticism, if any? Answer in Czech.',
      'doporuceni':  'What action is recommended, if any? Answer in Czech.'
    }
  ):response AS extrakce
FROM reviews_vzorek
LIMIT 10;


/* ── 4. AI_REDACT: osobní údaje ─────────────────────────────────────────────
   Údaje níže jsou VYMYŠLENÉ. AI_REDACT je laděný na angličtinu (a hlavně na
   americké formáty údajů), takže u češtiny výsledek ZKONTROLUJTE ručně.     */

WITH texty(text) AS (
  SELECT * FROM VALUES
    ('Ozvěte se mi na jana.smyslena@example.com nebo +420 601 000 001.'),
    ('Můj vedoucí Petr Vymyšlený o tom věděl od ledna.'),
    ('Fakturuji teď na IČO 12345678, telefon 601000002.'),
    ('Probírala jsem to s Evou Neexistující z HR (eva.n@example.org).')
)
SELECT
  text,
  AI_REDACT(text) AS po_ai_redact,
  -- deterministická alternativa: e-mail a české telefonní číslo regexem
  REGEXP_REPLACE(
    REGEXP_REPLACE(text, '[[:alnum:]_.+-]+@[[:alnum:]-]+(\\.[[:alnum:]-]+)+', '[EMAIL]'),
    '(\\+420 ?)?[0-9]{3} ?[0-9]{3} ?[0-9]{3}', '[TELEFON]'
  ) AS po_regexu
FROM texty;


/* ── 5. AI_COMPLETE s levným modelem: ledabylý vs. přesný prompt ───────────
   Když 'openai-gpt-6-luna' není ve vašem regionu, zkuste 'llama3.1-8b'.     */

CREATE OR REPLACE TABLE prompt_experiment AS
SELECT
  employee_id,
  rok,
  AI_COMPLETE(
    'openai-gpt-6-luna',
    'Je to spíš dobré, nebo špatné? Když něco skřípe, ber to jako špatné. '
    || 'Odpověz jedním slovem: pozitivní nebo negativní. Text: ' || review_text
  ) AS ledabyly,
  AI_COMPLETE(
    'openai-gpt-6-luna',
    'Klasifikuj hodnocení zaměstnance. pozitivní = chvála bez konkrétní výtky; '
    || 'smíšené = chvála a zároveň konkrétní výtka; negativní = převažují problémy nebo ironie; '
    || 'nejasné = nelze poznat. Odpověz jen jedním z těchto čtyř slov. Text: ' || review_text
  ) AS codebook
FROM reviews_vzorek;

-- Model může přidat tečku, uvozovky nebo velké písmeno, proto normalizujeme.
SELECT
  varianta,
  LOWER(REGEXP_REPLACE(odpoved, '[[:space:]."'']', '')) AS stitek,
  COUNT(*) AS n,
  COUNT_IF(LOWER(REGEXP_REPLACE(odpoved, '[[:space:]."'']', '')) = g.true_sentiment) AS spravne
FROM prompt_experiment
UNPIVOT (odpoved FOR varianta IN (ledabyly, codebook))
JOIN reviews_gt g USING (employee_id, rok)
GROUP BY ALL
ORDER BY 1, 2;

/* K diskusi: co z toho opustilo Snowflake? (A co by opustilo v notebooku?)
   Data zůstávají pod vašimi přístupovými právy, ale ověřte region
   zpracování, zejména při zapnutém cross-region. */
