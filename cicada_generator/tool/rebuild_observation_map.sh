#!/usr/bin/env bash
# Rebuild the chart-code -> CDSi observation map and everything generated from it,
# in the order cicada/CLAUDE.md gives: review sheet -> builder -> SNOMED closure and its review
# sheet -> OpenEvidence questions -> main.dart ->
# IG terminology. Run after any change to observation_map_policy.json or CROSSWALK-REVIEW.tsv,
# and after new CDC supporting data.
#
# Before it, after new CDC data or a new SNOMED release, and whenever
# retired_snomed changes: cicada_generator/tool/check_inactive_snomed.py (network,
# ~6 min). The builder stops if its results do not cover every CDC SNOMED code.
#
# Usage: cicada_generator/tool/rebuild_observation_map.sh [UMLS META dir] [VSAC package dir]
# The decisions TSV and logs go to scratch/observation_map/ (gitignored scratch).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
META="${1:-/home/grey/dev/graiai/2025AB/META}"
# Published code lists (crosswalk/vsac_picks.json names the package version).
VSAC="${2:-$HOME/.fhir/packages/us.nlm.vsac#0.24.0/package}"
OUT="$ROOT/scratch/observation_map"
mkdir -p "$OUT"
cd "$ROOT"

python3 -I cicada_generator/tool/write_review_sheet.py \
  cicada_generator/lib/generated_files/schedule_supporting_data.json "$META" \
  cicada_generator/lib/crosswalk/observation_map_policy.json CROSSWALK-REVIEW.tsv "$VSAC"

python3 -I cicada_generator/tool/build_observation_concept_map.py \
  cicada_generator/lib/generated_files/schedule_supporting_data.json "$META" \
  cicada_generator/lib/crosswalk/observation_map_policy.json CROSSWALK-REVIEW.tsv \
  cicada_generator/lib/crosswalk/ConceptMap-cdsi-observations.json "$OUT/map_decisions.tsv"

# The code sets the engine uses to decide an allergy record (OpenEvidence
# 2026-12-13): reaction tiers, severe-tier observations, aminoglycosides.
python3 -I cicada_generator/tool/build_allergy_rules.py "$META" \
  cicada_generator/lib/crosswalk/observation_map_policy.json \
  cicada_generator/lib/generated_files/schedule_supporting_data.json \
  cicada/lib/generated_files/allergy_rules.dart
dart format cicada/lib/generated_files/allergy_rules.dart

# Chart codes that meet no CDSi observation but carry a note for the
# clinician (OpenEvidence 2026-12-22: acute illness, Arthus, thrombocytopenia,
# rabies exposure).
python3 -I cicada_generator/tool/build_record_note_codes.py "$META" \
  cicada_generator/lib/crosswalk/observation_map_policy.json \
  cicada/lib/generated_files/record_note_codes.dart
dart format cicada/lib/generated_files/record_note_codes.dart

# How long each pregnancy code counts and which codes end a pregnancy
# (OpenEvidence 2026-12-19), from the sheet's decided-yes Pregnant rows.
python3 -I cicada_generator/tool/build_pregnancy_rules.py CROSSWALK-REVIEW.tsv "$META" \
  cicada_generator/lib/crosswalk/ConceptMap-cdsi-observations.json \
  cicada/lib/generated_files/pregnancy_rules.dart

# Network: tx.fhir.org, one paged expansion per asserting SNOMED code.
python3 -I cicada_generator/tool/build_snomed_closure.py \
  cicada_generator/lib/crosswalk/ConceptMap-cdsi-observations.json "$OUT/snomed_closure.tsv" "$META"

# The closure, less every route through a broad CDC code not decided yes on
# SNOMED-SUBTYPE-REVIEW.tsv, which is rebuilt here.
python3 -I cicada_generator/tool/write_snomed_closure.py \
  cicada_generator/lib/crosswalk/ConceptMap-cdsi-observations.json "$OUT/snomed_closure.tsv" \
  cicada_generator/lib/crosswalk/observation_map_policy.json \
  cicada_generator/lib/generated_files/schedule_supporting_data.json \
  SNOMED-SUBTYPE-REVIEW.tsv cicada/lib/generated_files/snomed_closure.dart
# WHO mode's own observations take codes from the ConceptMap and the closure.
python3 -I cicada_generator/tool/build_who_observation_codes.py

# Every row of both sheets that OpenEvidence has not answered goes to it: one paste file each in OE-PASTE/,
# at most 4,000 characters, indexed by CHART-CODE-OE-QUESTIONS.md; all rebuilt here.
python3 -I cicada_generator/tool/write_oe_code_questions.py CROSSWALK-REVIEW.tsv \
  CHART-CODE-OE-QUESTIONS.md cicada_generator/lib/crosswalk/oe_policy_questions.md \
  SNOMED-SUBTYPE-REVIEW.tsv

dart run cicada_generator/lib/main.dart > "$OUT/main_dart.log" 2>&1 \
  || { echo "main.dart failed, see $OUT/main_dart.log" >&2; exit 1; }
echo "main.dart done -> $OUT/main_dart.log"

python3 -I cicada_generator/tool/generate_ig_terminology.py \
  cicada_generator/lib/crosswalk/ConceptMap-cdsi-observations.json cicada_ig

# Verify the Dart map was written from this ConceptMap. main.dart folds the
# dependsOn alternatives of one (code, observation, equivalence) into a single
# target with resultAnyOf, so count the ConceptMap the same way.
python3 -I - <<'EOF'
import json, re, sys
cm = json.load(open('cicada_generator/lib/crosswalk/ConceptMap-cdsi-observations.json'))
n_json = len({(g['source'], e['code'], t['code'], t['equivalence'])
              for g in cm['group'] for e in g['element'] for t in e['target']})
dart = open('cicada/lib/generated_files/observation_concept_map.dart').read()
n_dart = len(re.findall(r'ObservationMapTarget\(', dart))
print(f'ConceptMap targets (alternatives folded) {n_json}; Dart targets {n_dart}', flush=True)
sys.exit(0 if n_json == n_dart else 1)
EOF
