#!/usr/bin/env bash
# Run the pipeline notebooks in order, executing each in place.
#
# Usage:
#   ./run_all.sh                 # pipeline steps 1-12d
#   ./run_all.sh --bert          # also 12e (IndoBERT fine-tuning, slow; GPU recommended)
#   ./run_all.sh --eval          # also the evaluation notebooks E1-E4c
#   ./run_all.sh --bert --eval   # everything
#
# Needs the entry corpus in data/EkstraksiNew/0. Entry Corpus/ (see README, "Data").

set -euo pipefail
cd "$(dirname "$0")"

WITH_BERT=0
WITH_EVAL=0
for arg in "$@"; do
    case "$arg" in
        --bert) WITH_BERT=1 ;;
        --eval) WITH_EVAL=1 ;;
        *) echo "Unknown option: $arg" >&2; exit 1 ;;
    esac
done

if ! compgen -G "data/EkstraksiNew/0. Entry Corpus/*.csv" > /dev/null; then
    echo "No input found in data/EkstraksiNew/0. Entry Corpus/. See README, section Data." >&2
    exit 1
fi

P=notebooks/pipeline
E=notebooks/evaluation
NOTEBOOKS=(
    "$P/1. Preprocessing Header & Footer.ipynb"
    "$P/2. Polysemy Generalization.ipynb"
    "$P/3. Abbreviation Replacement.ipynb"
    "$P/4. POS vs non-POS Classification.ipynb"
    "$P/5. Remove Anomaly Entries.ipynb"
    "$P/6. Main Entry Categorization.ipynb"
    "$P/7. Lemma Definition Splitting.ipynb"
    "$P/8. NLP Resource Information Extraction.ipynb"
    "$P/9. NLP Resource Information Cleaning.ipynb"
    "$P/10. Bilingual Lexicon & Morphology Conversion.ipynb"
    "$P/11. Parallel Corpus Conversion.ipynb"
    "$P/12a. Rule-Based POS Tagging.ipynb"
    "$P/12b. Transformation-Based POS Tagging (Brill Tagger).ipynb"
    "$P/12c. Cross-Dictionary Headword Lookup POS Tagging.ipynb"
    "$P/12d. CRF POS Tagging.ipynb"
)
if [[ $WITH_BERT == 1 ]]; then
    NOTEBOOKS+=("$P/12e. BERT-based POS Tagging.ipynb")
fi
if [[ $WITH_EVAL == 1 ]]; then
    NOTEBOOKS+=(
        "$E/E1. Coverage Contribution.ipynb"
        "$E/E2a. POS Tagging - Core Metrics.ipynb"
        "$E/E2b. POS Tagging - Verb-Normalized Summaries.ipynb"
        "$E/E2c. POS Tagging - Error Analysis.ipynb"
        "$E/E3a. Non-POS Stream - Resource Recall.ipynb"
        "$E/E3b. Non-POS Stream - Provenance.ipynb"
        "$E/E4a. POS Stream vs Legacy - Resource Recall.ipynb"
        "$E/E4b. POS Stream vs Legacy - Extraction Provenance & Integrity.ipynb"
        "$E/E4c. POS Stream vs Legacy - Main-Entry Algorithm Diff.ipynb"
    )
fi

TOTAL=${#NOTEBOOKS[@]}
START_TS=$(date +%s)
for i in "${!NOTEBOOKS[@]}"; do
    nb="${NOTEBOOKS[$i]}"
    echo ""
    echo "[$((i + 1))/$TOTAL] $nb"
    step_start=$(date +%s)
    jupyter nbconvert --to notebook --execute --inplace \
        --ExecutePreprocessor.timeout=-1 "$nb"
    echo "    done in $(( $(date +%s) - step_start ))s"
done
echo ""
echo "All $TOTAL notebooks completed in $(( $(date +%s) - START_TS ))s."
