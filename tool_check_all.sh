#!/usr/bin/env bash
# Analyze and test EVERY package in the repo, not just the one you have open.
#
# Why: 64bd94f5 changed a type on ForecastResult. cicada and cicada_generator
# were checked; cicada_flutter was not, and did not compile for four commits.
# `dart analyze` in one package cannot see that.
#
# Run from anywhere. Exits non-zero if any package fails.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fail=0

# Discovered, not hardcoded: a package added later must not be skipped in
# silence. That is the same failure as checking only the packages you have open.
pkgs=$(find "$ROOT" -maxdepth 2 -name pubspec.yaml \
         -not -path "*/build/*" -not -path "*/.dart_tool/*" | sort)
[ -n "$pkgs" ] || { echo "no packages found under $ROOT"; exit 1; }
printf 'checking %s packages\n\n' "$(printf '%s\n' "$pkgs" | wc -l)"

# Every decision-bearing engine function names the CDSi rule it implements.
printf '=== engine spec citations\n'
if ( cd "$ROOT/cicada" && python3 tool_check_spec_citations.py ); then :; else fail=1; fi
printf '\n'

# The Python tools that write files the map and the engine read.
printf '=== generator tool tests\n'
if ( cd "$ROOT" && python3 -m unittest discover -s cicada_generator/tool/tests ); then :; else fail=1; fi
printf '\n'

# One package: its report goes to stdout, its verdict is the exit code.
check_pkg() {
  local f="$1" fail=0
  dir="$(dirname "$f")"
  pkg="$(basename "$dir")"
  if grep -q "^  flutter:" "$dir/pubspec.yaml"; then bin=flutter; else bin=dart; fi

  printf '=== %s (%s)\n' "$pkg" "$bin"
  ( cd "$dir" && $bin pub get >/dev/null 2>&1 )

  # The same format gate as CI (.github/workflows/ci.yml), on the same
  # directories. Found 2026-12-27: a regenerated allergy_rules.dart passed
  # here and failed CI on formatting alone.
  for sub in lib test example bin tool web; do
    if [ -d "$dir/$sub" ]; then
      if ! ( cd "$dir" && dart format --output=none --set-exit-if-changed "$sub" >/dev/null 2>&1 ); then
        printf '    format: %s needs dart format\n' "$sub"; fail=1
      fi
    fi
  done

  # The same analyzer verdict as CI, an info included: `flutter analyze` fails
  # on one by itself, `dart analyze` needs --fatal-infos. Until 2026-12-31 only errors were counted here, so a long line passed
  # here and failed CI on every push of pull request 119.
  alog=$(mktemp)
  strict=''; [ "$bin" = dart ] && strict='--fatal-infos'
  if ( cd "$dir" && $bin analyze $strict > "$alog" 2>&1 ); then
    printf '    analyze: clean\n'
  else
    printf '    analyze: FAILED\n'; grep -E "error|warning|info" "$alog" | head -n 20; fail=1
  fi
  rm -f "$alog"

  if [ -d "$dir/test" ]; then
    log=$(mktemp)
    ( cd "$dir" && $bin test > "$log" 2>&1 )
    tally=$(grep -aoE '\+[0-9]+( -[0-9]+)?:' "$log" | tail -1 | tr -d ':')
    # No tally means the run never reached the tests (a pub resolution error,
    # a compile error in a test). Found 2026-10-06: a malformed local
    # pubspec_overrides.yaml made `dart test` exit 65 before any test ran, and
    # this script still printed "all packages analyze clean".
    if [ -z "$tally" ]; then tally='NO TALLY PARSED - check the run'; fail=1; tail -n 5 "$log"; fi
    printf '    tests: %s\n' "$tally"
    grep -aq "Some tests failed" "$log" && fail=1
    rm -f "$log"
  fi
  return $fail
}

# The packages are checked side by side, three at a time (each `dart test`
# already uses half the cores), and reported in order. Each test run reads the
# repo and writes only its own temporary files. Before 2026-12-31 they ran one
# after another.
reports=$(mktemp -d)
running=0
for f in $pkgs; do
  r="$reports/$(basename "$(dirname "$f")")"
  ( check_pkg "$f" > "$r.out" 2>&1; echo $? > "$r.rc" ) &
  running=$((running + 1))
  if [ "$running" -ge 3 ]; then wait -n; running=$((running - 1)); fi
done
wait
for f in $pkgs; do
  r="$reports/$(basename "$(dirname "$f")")"
  cat "$r.out"
  # No verdict file means the check itself died: that is a failure.
  [ "$(cat "$r.rc" 2>/dev/null || echo missing)" = 0 ] || { printf '    FAILED: %s\n' "$(basename "$r")"; fail=1; }
done
rm -rf "$reports"

printf '\n'
[ "$fail" -eq 0 ] && echo "all packages analyze clean" || echo "SOME PACKAGE FAILED ITS CHECK"
exit $fail
