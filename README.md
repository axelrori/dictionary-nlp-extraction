# An Improved Bilingual Dictionary Extraction Pipeline for Indonesian Local Languages Using Bold Text Detection and Robust Handling of Entries with Missing Part-of-Speech Tags

Many of Indonesia's local languages have almost no machine-readable data, but they do have printed bilingual dictionaries (local language → Indonesian). This pipeline reads those dictionaries, already OCR'd into an entry corpus, and turns them into three NLP resources:

- **Bilingual lexicon**: source word → Indonesian translation
- **Morphology dictionary**: word → derived forms
- **Parallel corpus**: example sentence ↔ Indonesian translation

It also adds **part-of-speech (POS) tags** to the extracted entries, comparing five tagging methods.

This repository is my part of a final-year thesis project. The notebooks' explanations are written in Indonesian; code, outputs and this README are in English.

![Pipeline overview](docs/pipeline.png)

## Background: where this project fits

### Earlier work: the legacy pipeline

This project improves on an earlier dictionary extraction pipeline published as Akbar et al. (2023). Their code is public at [hakbar6/TAEkstraksiKamus](https://github.com/hakbar6/TAEkstraksiKamus). In this repo it is called the **legacy pipeline**.

| Author | Their part of the legacy pipeline |
|---|---|
| Harakan | PDF → JSON conversion, building the entry corpus from font and position cues, anomaly categories, main-entry detection, lemma/example splitting |
| Julian | HTML → CSV conversion, header and footer removal, spell-checking the parallel corpus with JamSpell |
| Fausta | Polysemy splitting, abbreviation replacement, NLP resource extraction and cleaning, conversion to bilingual lexicon, morphology dictionary and parallel corpus |

The legacy pipeline relies on the **POS tags printed in each entry** to find where the headword ends and the translation begins. Dictionaries without POS tags yielded almost nothing: 468 bilingual-lexicon rows across 7 dictionaries.

### What this project changes

1. **Bold text detection.** The new entry corpus records whether each word is bold. Headwords are printed in bold, so the new **non-POS stream** finds headwords and translations from bold runs instead of POS tags.
2. **Robust handling of missing POS tags.** Step 4 classifies every dictionary as POS or non-POS, and each group goes through its own extraction stream (steps 5–9), so dictionaries without POS tags are no longer lost. Steps 12a–e then tag the extracted entries with POS automatically.
3. **Reworked extraction steps.** New anomaly filtering, column-aware main-entry detection, and stream-specific resource extraction (steps 5, 6 and 8). Other steps adapt the legacy logic to the new token format:
   - Step 1 is based on Julian's header/footer removal. Dictionaries missing from the boundary table now get default bounds instead of being skipped.
   - Steps 3, 9 and 10 are based on Fausta's notebooks.
4. **Evaluation against the legacy pipeline.** Notebooks E1–E4c compare both pipelines on the same dictionaries and on hand-annotated gold entries.

### Upstream: OCR by another team member

This repository **starts from the entry corpus** (step 0). The OCR stage that produces it was built by another member of my team, <!-- TODO: name --> and is not part of this repo. That stage reads each dictionary PDF and records, for every word, its text, bold flag, font size and position on the page. Steps 1–12e and the evaluation are this project. The parts adapted from the legacy pipeline are noted above.

### Do you need the earlier projects' code to run this?

**No.** None of the notebooks import or call code from the legacy pipeline or the OCR stage.

| To run… | You need |
|---|---|
| The pipeline (steps 1–12e) | Only the entry corpus in `data/EkstraksiNew/0. Entry Corpus/`, plus the support tables already in the repo |
| Evaluation E2, E3 | The pipeline's outputs, plus the gold entries in `data/GoldEntries/` |
| Comparison notebooks E1, E4a–c | Also the legacy pipeline's **outputs** in `data/Ekstraksi/` (from [hakbar6/TAEkstraksiKamus](https://github.com/hakbar6/TAEkstraksiKamus)). Its code is not needed. E4c re-implements the legacy main-entry algorithm itself. |

All evaluation notebooks are saved with their outputs, so the results can be read on GitHub without re-running anything.

## Results at a glance

**Over 3× more usable resource rows, from 82 dictionaries instead of 32.**

| Resource | Legacy pipeline | This pipeline | Of which from the non-POS stream |
|---|---:|---:|---:|
| Bilingual lexicon | 91,273 | **304,213** | 55,333 |
| Morphology | 34,823 | **116,943** | 15,267 |
| Parallel corpus | 71,714 | **228,639** | 52,811 |

**Higher recall on gold entries, with similar quality.** The table averages five POS dictionaries, with 100 gold entries each.

| Resource | Recall, legacy | Recall, this pipeline | Quality, legacy | Quality, this pipeline |
|---|---:|---:|---:|---:|
| Bilingual lexicon | 60.0% | **77.0%** | 96.9% | 95.8% |
| Morphology | 17.8% | **27.8%** | 95.9% | 96.6% |
| Parallel corpus | 35.4% | **61.0%** | 51.1% | 56.1% |

Quality is measured as follows: lexicon = the entry has a translation; morphology = tag accuracy; parallel corpus = correct sentence/translation split.

**POS tagging: with very little labelled data, cross-dictionary lookup works best.** The table pools 343 gold entries, with `vt`/`vi` merged into `v`. For each learned method, the better of its two label sources is shown.

| Method | Accuracy (covered) | Macro-F1 |
|---|---:|---:|
| Cross-dictionary headword lookup | **85.7%** | **54.7** |
| Rule-based (Indonesian affix rules) | 73.8% | 40.5 |
| CRF | 45.8% | 24.0 |
| Transformation-based (Brill) | 41.1% | 17.7 |
| IndoBERT fine-tuned | 39.1% | 8.4 |

| | |
|---|---|
| ![Resource volume, legacy vs new](results/figures/fig_5_3.png) | ![Recall per gold dictionary](results/figures/fig_5_8.png) |

All tables are in [`results/csv/`](results/csv) and all figures in [`results/figures/`](results/figures).

## Repository structure

```
.
├── README.md
├── requirements.txt          Python dependencies
├── run_all.sh                runs the notebooks in order (see "Running the pipeline")
├── docs/
│   ├── pipeline.png          the pipeline figure above
│   └── make_pipeline_figure.py   script that draws it
├── notebooks/
│   ├── pipeline/             steps 1–12e, run in order
│   └── evaluation/           E1–E4c, saved with outputs
├── data/
│   ├── EkstraksiNew/         pipeline workspace: one folder per step (see table below)
│   ├── Ekstraksi/            legacy pipeline outputs + support tables
│   └── GoldEntries/          hand-annotated gold entries (not published)
└── results/
    ├── csv/                  every evaluation table
    └── figures/              every evaluation figure, incl. confusion/ matrices
```

### `notebooks/pipeline/`: what each step does and where it writes

Each notebook reads the previous step's folder in `data/EkstraksiNew/` and writes its own. From step 5 on, every step writes a `(POS)` and a `(non-POS)` version. Folder numbers run one ahead of notebook numbers from step 10 on, because notebook 10 writes two resources.

| Notebook | What it does | Output folder in `data/EkstraksiNew/` |
|---|---|---|
| (input) | Entry corpus from the OCR stage | `0. Entry Corpus` |
| 1. Header & Footer | Removes page headers, footers and page numbers by y-position | `1. Preprocessing - Header & Footer` |
| 2. Polysemy Generalization | Splits entries with numbered senses into one row per sense | `2. Preprocessing - Polysemy Generalization` |
| 3. Abbreviation Replacement | Expands dictionary abbreviations (`yg` → `yang`) | `3. Preprocessing - Replace Abbreviations` |
| 4. POS vs non-POS Classification | Routes each dictionary by the share of entries carrying POS tags (threshold 30%) | `4. POS - non-POS Classification/{POS,non-POS}` |
| 5. Remove Anomaly Entries | Flags malformed entries; the non-POS stream checks for a bold headword | `5. (…) Preprocessing - Remove Anomaly Entries` |
| 6. Main Entry Categorization | Main entry vs sub-entry, from x-position clustering per page column | `6. (…) Main Entry Categorization` |
| 7. Lemma Definition Splitting | Separates the definition from example sentences | `7. (…) Lemma Definition Splitting` |
| 8. NLP Resource Information Extraction | Splits each definition into source word, POS, translation and meaning, using POS-tag cues or bold-text cues | `8. (…) NLP Resource Information Extraction` |
| 9. NLP Resource Information Cleaning | Normalizes text, resolves symbols, detects derived words | `9. (…) NLP Resource Information Cleaning` |
| 10. Bilingual Lexicon & Morphology | Builds the bilingual lexicon and the morphology dictionary | `10. (…) Bilingual Lexicon`, `11. (…) Morphology` |
| 11. Parallel Corpus | Pairs each example sentence with its translation | `12. (…) Parallel Corpus` |
| 12a. Rule-Based POS Tagging | Indonesian affix rules + closed-class word lists | `13a. (…) - kata_{asal,tujuan} …` |
| 12b. Transformation-Based (Brill) | Learns contextual rewrite rules | `13b. (…)` |
| 12c. Cross-Dictionary Lookup | Looks each token up among headwords of POS dictionaries | `13c. (…)` |
| 12d. CRF | Conditional random field with affix and context features | `13d. (…)` |
| 12e. BERT | Fine-tuned IndoBERT (`indobenchmark/indobert-lite-base-p2`) | `13e. (…)` |

Two terms that appear in folder names:
- `kata_asal` is the source-language word.
- `kata_tujuan` is its Indonesian translation.

The taggers learn either from the POS printed in the dictionary (`kata_asal`) or from POS that Stanza infers on the Indonesian translation (`kata_tujuan`).

### `notebooks/evaluation/`

| Notebook | Question it answers |
|---|---|
| E1. Coverage Contribution | How much more usable resource does this pipeline produce than the legacy one, over the whole corpus? |
| E2a. POS Tagging – Core Metrics | Accuracy and F1 of the five taggers on the gold dictionaries |
| E2b. POS Tagging – Verb-Normalized Summaries | The same metrics with `vt`/`vi` merged, pooled over dictionaries |
| E2c. POS Tagging – Error Analysis | Confusion matrices and per-entry comparison |
| E3a. Non-POS Stream – Resource Recall | Recall and quality of the non-POS stream on gold entries |
| E3b. Non-POS Stream – Provenance | At which step do missing gold entries get lost (non-POS)? |
| E4a. POS Stream vs Legacy – Resource Recall | Recall and quality of this pipeline vs the legacy pipeline |
| E4b. POS Stream vs Legacy – Provenance & Integrity | Where entries are lost in each pipeline, plus a check that the legacy baseline is unmodified |
| E4c. POS Stream vs Legacy – Main-Entry Algorithm Diff | How often the old and new main-entry algorithms disagree |

### `data/`

- **`EkstraksiNew/`**: the pipeline workspace, which is empty apart from:
  - `0. Entry Corpus/`: the pipeline input, one CSV per dictionary
  - `1. Preprocessing - Header & Footer/BatasHeaderFooter.csv`: hand-set header and footer boundaries for each dictionary

  Stage outputs are regenerated on every run and are not committed.
- **`Ekstraksi/X. Data Pendukung/`**: support tables:
  - `Singkatan Kamus.csv`: abbreviation list, used by step 3
  - `Penggantian Simbol.csv`: symbol replacements, used by step 9
- **`Ekstraksi/0.–11. …`**: empty folders where the legacy pipeline's outputs go. They are only needed to re-run E1 and E4.
- **`GoldEntries/{id}_extraction.csv`**: 100 hand-annotated entries for each of 10 dictionaries. They are ignored by `.gitignore` until publication is approved.

## Running the pipeline

1. Put the entry corpus in `data/EkstraksiNew/0. Entry Corpus/`, one file per dictionary, named `{id}. {dictionary name}.csv`. The columns are:
   - `entry_font_size_pos`: a list of tokens `[word, bold_flag, font_size, [x0, y0, x1, y1]]`
   - `page`
   - `is_padanan_lema`
2. Install dependencies with `pip install -r requirements.txt`. The results were produced with Python 3.12.
3. Run the notebooks:

```bash
./run_all.sh            # pipeline 1–12d
./run_all.sh --bert     # + IndoBERT tagger (slow, GPU recommended)
./run_all.sh --eval     # + evaluation notebooks
```

You can also open the notebooks one at a time in Jupyter. Each one finds the repository root by itself, and every output folder already exists.

## Author

Axel Rori

LinkedIn: https://www.linkedin.com/in/axelrori/

Email: axelrori204@gmail.com