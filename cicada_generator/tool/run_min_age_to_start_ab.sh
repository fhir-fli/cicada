#!/usr/bin/env bash
# Counts the CDC test cases touched by the engine not reading
# selectSeries.minAgeToStart (fixed in 68c3f0f6, 2026-08-18). Checks out that
# commit and its parent side by side, writes every forecast each makes for
# every CDC case of that day, and compares them. One thing differs between the
# two: the fix. Packages are resolved once and the same lock file used twice.
# Results go to the work directory and are copied into the repository only
# when every check passes.
# Run from the repository root. Takes about three minutes.
# usage: cicada_generator/tool/run_min_age_to_start_ab.sh <work dir>
set -euo pipefail
work="$(mkdir -p "$1" && cd "$1" && pwd)"
fix=68c3f0f6
tool=cicada_generator/tool/min_age_to_start_ab
results=cicada_generator/results
cleanup() {
  git worktree remove --force "$work/before" 2>/dev/null || true
  git worktree remove --force "$work/after" 2>/dev/null || true
}
trap cleanup EXIT
cleanup
git worktree add --detach "$work/before" "$fix^" > /dev/null
git worktree add --detach "$work/after" "$fix" > /dev/null
# The fix touched the engine only: same cases, same supporting data.
test -z "$(git diff --name-only "$fix^" "$fix" -- cicada/test cicada/lib/generated_files cicada/pubspec.yaml)"
for side in before after; do
  mkdir -p "$work/$side/cicada/bin"
  cp "$tool/dump_forecasts.dart.txt" "$work/$side/cicada/bin/dump_forecasts.dart"
done
(cd "$work/before/cicada" && dart pub get > "$work/pub_get_before.log" 2>&1)
cp "$work/before/cicada/pubspec.lock" "$work/after/cicada/pubspec.lock"
(cd "$work/after/cicada" && dart pub get > "$work/pub_get_after.log" 2>&1)
cmp "$work/before/cicada/pubspec.lock" "$work/after/cicada/pubspec.lock"
for side in before after; do
  (cd "$work/$side/cicada" && dart run bin/dump_forecasts.dart "$work/$side.tsv" > "$work/dump_$side.log" 2>&1)
  echo "$side: $(wc -l < "$work/$side.tsv") lines" 
done
# Known case: a 5-day-old (born 2023-11-03) forecast for RSV on 2098-11-03
# before the fix, with no date after it. If this fails the dump is not
# measuring the error.
tab=$'\t'
grep -q "2023-UC-0048${tab}GROUP${tab}RSV${tab}Not Complete${tab}1${tab}2098/11/03" "$work/before.tsv"
grep -q "2023-UC-0048${tab}GROUP${tab}RSV${tab}Not Complete${tab}1${tab}${tab}${tab}${tab}\$" "$work/after.tsv"
# Control: a dump compared with itself must show nothing changed.
python3 -I "$tool/compare_dumps.py" "$work/before.tsv" "$work/before.tsv" \
  "$work/control.tsv" "$work/control.txt" > /dev/null
grep -q '^Cases whose forecast for at least one vaccine group changed: 0 of 1350 ' "$work/control.txt"
test "$(wc -l < "$work/control.tsv")" -eq 1
python3 -I "$tool/compare_dumps.py" "$work/before.tsv" "$work/after.tsv" \
  "$work/min_age_to_start_ab.tsv" "$work/min_age_to_start_ab.txt"
cp "$work/min_age_to_start_ab.tsv" "$work/min_age_to_start_ab.txt" "$results/"
