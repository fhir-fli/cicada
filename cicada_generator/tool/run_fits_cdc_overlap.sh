#!/usr/bin/env bash
# Counts how many FITS test cases repeat CDC's, against both versions of CDC's
# healthy cases: v4.46 (what FITS held on 2026-11-02, the day of the archived
# run; FITS's own reports name it) and the version on this branch.
# Run from the repository root. Needs the branch origin/fits-2026-11-02.
# usage: cicada_generator/tool/run_fits_cdc_overlap.sh <work dir>
set -euo pipefail
work="$1"
mkdir -p "$work"
cases=cicada_generator/lib/test_cases
results=cicada_generator/results
git show origin/fits-2026-11-02:fits-capture/2026-11-02-full-run-1126.tar.xz > "$work/run.tar.xz"
# b6582fb7 is the commit the 2026-11-02 run was served from; it holds CDC v4.46.
git show b6582fb7:$cases/test_cases.ndjson > "$work/healthy_v4.46.ndjson"
git show b6582fb7:$cases/condition_test_cases.ndjson > "$work/condition_at_v4.46.ndjson"
python3 -I cicada_generator/tool/fits_cdc_overlap.py "$work/run.tar.xz" \
  "$work/healthy_v4.46.ndjson" "$work/condition_at_v4.46.ndjson" \
  "$results/fits_cdc_overlap_v4.46.tsv" "$results/fits_cdc_overlap_v4.46.txt"
python3 -I cicada_generator/tool/fits_cdc_overlap.py "$work/run.tar.xz" \
  "$cases/test_cases.ndjson" "$cases/condition_test_cases.ndjson" \
  "$results/fits_cdc_overlap_current.tsv" "$results/fits_cdc_overlap_current.txt"
# The pairing must be all of CDC's v4.46 healthy cases, or the method is broken.
grep -q '= 1064 of 1064 CDC healthy cases' "$results/fits_cdc_overlap_v4.46.txt"
# Control: with CDC's cases in reverse order the pairing must fall apart.
# (the file has no final newline, so add one before reversing)
{ cat "$work/healthy_v4.46.ndjson"; echo; } | tac > "$work/healthy_reversed.ndjson"
python3 -I cicada_generator/tool/fits_cdc_overlap.py "$work/run.tar.xz" \
  "$work/healthy_reversed.ndjson" "$work/condition_at_v4.46.ndjson" \
  "$work/reversed.tsv" "$work/reversed.txt" > /dev/null
paired=$(sed -n 's/^Paired .*: \([0-9]*\) of 1126 FITS.*/\1/p' "$work/reversed.txt")
echo "control, CDC order reversed: $paired paired"
test "$paired" -lt 200
