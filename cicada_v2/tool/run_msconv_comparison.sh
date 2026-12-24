#!/usr/bin/env bash
# Converts Microsoft FHIR-Converter's four VXU samples with cicada_v2, compares
# each Bundle both ways against Microsoft's expected Bundle, and gives every
# difference a reason from review/msconv_difference_rules.tsv.
#
#   tool/run_msconv_comparison.sh <work dir>
#
# Our Bundles, their issue lists and the per-message diffs go to <work dir>;
# the classified list is review/msconv_differences.tsv. Fails if a conversion
# fails, a difference has no rule, or a rule matches nothing.
set -euo pipefail
cd "$(dirname "$0")/.."
work=${1:?usage: tool/run_msconv_comparison.sh <work dir>}
mkdir -p "$work"
fixtures=test/fixtures/microsoft_fhir_converter
args=()
for m in VXU IZ_1_1.1_Admin_Child_Max_Message VXU-V04-01 VXU-V04-02; do
  dart run tool/convert.dart "$fixtures/$m.hl7" "$work/$m.json"
  printf '%s: ' "$m"
  python3 -I tool/compare_bundles.py "$work/$m.json" \
    "$fixtures/$m-expected.json" "$work/$m.diff.tsv"
  args+=("$fixtures/$m.hl7" "$work/$m.diff.tsv")
done
python3 -I tool/classify_msconv.py review/msconv_difference_rules.tsv \
  review/msconv_differences.tsv "${args[@]}"
