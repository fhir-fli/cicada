#!/usr/bin/env bash
# Counts how many FITS test cases repeat CDC's, against two versions of CDC's
# healthy cases: v4.46 and the version on this branch (named from its workbook).
# That FITS held v4.46 on 2026-11-02, the day of the archived run, is shown by
# the count itself: every v4.46 case pairs, and fewer of the later version do.
# (The <version> in a FITS report is the case's own "changed in version", not
# the suite's.)
# Results are written to the work directory and copied into the repository
# only when both checks pass.
# Run from the repository root. Needs the branch origin/fits-2026-11-02.
# usage: cicada_generator/tool/run_fits_cdc_overlap.sh <work dir>
set -euo pipefail
work="$1"
mkdir -p "$work"
cases=cicada_generator/lib/test_cases
results=cicada_generator/results
tool=cicada_generator/tool/fits_cdc_overlap.py
books=("$cases"/cdsi-healthy-childhood-and-adult-test-cases-v*.xlsx)
test "${#books[@]}" -eq 1
now="${books[0]##*-}"; now="${now%.xlsx}"   # v4.47
git show origin/fits-2026-11-02:fits-capture/2026-11-02-full-run-1126.tar.xz > "$work/run.tar.xz"
# b6582fb7 holds the cases built from CDC's v4.46 workbook.
git show b6582fb7:$cases/test_cases.ndjson > "$work/healthy_v4.46.ndjson"
git show b6582fb7:$cases/condition_test_cases.ndjson > "$work/condition_at_v4.46.ndjson"
python3 -I "$tool" "$work/run.tar.xz" \
  "$work/healthy_v4.46.ndjson" "$work/condition_at_v4.46.ndjson" \
  "$work/fits_cdc_overlap_v4.46.tsv" "$work/fits_cdc_overlap_v4.46.txt"
python3 -I "$tool" "$work/run.tar.xz" \
  "$cases/test_cases.ndjson" "$cases/condition_test_cases.ndjson" \
  "$work/fits_cdc_overlap_$now.tsv" "$work/fits_cdc_overlap_$now.txt"
# The pairing must be all of CDC's v4.46 healthy cases, or the method is broken.
grep -q '= 1064 of 1064 CDC healthy cases' "$work/fits_cdc_overlap_v4.46.txt"
# Control: with CDC's cases in reverse order the pairing must fall apart.
# (the file has no final newline, so add one before reversing)
{ cat "$work/healthy_v4.46.ndjson"; echo; } | tac > "$work/healthy_reversed.ndjson"
python3 -I "$tool" "$work/run.tar.xz" \
  "$work/healthy_reversed.ndjson" "$work/condition_at_v4.46.ndjson" \
  "$work/reversed.tsv" "$work/reversed.txt" > /dev/null
paired=$(sed -n 's/^Paired .*: \([0-9]*\) of 1126 FITS.*/\1/p' "$work/reversed.txt")
echo "control, CDC order reversed: $paired paired"
test "$paired" -lt 200
cp "$work"/fits_cdc_overlap_v4.46.{tsv,txt} "$work"/fits_cdc_overlap_"$now".{tsv,txt} "$results/"
