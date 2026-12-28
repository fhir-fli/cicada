#!/usr/bin/env bash
# Proof 2 of V2-PLAN.md: AIRA's own HL7 version 2 forecast reader
# (IISConnector, github.com/immregistries/VaccineForecastConnector) sends
# every CDC case to cicada's SOAP service as a VXU then a QBP Z44, and what it
# reads must equal the FHIR forecast for the same history.
#
#   tool/run_aira_proof.sh <work dir> [port]
#
# Needs Java 17 and Maven (MVN, default mvn). The work dir holds the
# connector's clone, the cases, the reader's output (one JSON line per case)
# and the logs; review/aira_proof_differences.tsv and
# review/aira_proof_summary.txt are written in the repo.
set -euo pipefail

work=$(realpath -m "$1")
port=${2:-8091}
mvn=${MVN:-mvn}
here=$(cd "$(dirname "$0")/.." && pwd)
connector_commit=ff8008bace76612429f2d07db0389959cb0c98c1
mkdir -p "$work"
command -v "$mvn" > /dev/null || { echo "Maven not found: set MVN"; exit 1; }

# AIRA's connector at the commit read for this proof.
if [ ! -d "$work/VaccineForecastConnector/.git" ]; then
  git clone -q https://github.com/immregistries/VaccineForecastConnector.git \
    "$work/VaccineForecastConnector"
fi
git -C "$work/VaccineForecastConnector" fetch -q origin "$connector_commit"
git -C "$work/VaccineForecastConnector" checkout -q "$connector_commit"
(cd "$work/VaccineForecastConnector" &&
  "$mvn" -q -B install -DskipTests -Dmaven.javadoc.skip=true) \
  > "$work/connector-build.log" 2>&1

(cd "$here/tool/aira_proof" && "$mvn" -q -B package) > "$work/harness-build.log" 2>&1
cp=$(cd "$here/tool/aira_proof" &&
  "$mvn" -q -B dependency:build-classpath -Dmdep.outputFile=/dev/stdout)

(cd "$here" && dart run tool/aira_cases.dart "$work/cases.ndjson") \
  > "$work/cases.log" 2>&1
cat "$work/cases.log"

# The service, stopped on exit by the pid recorded here.
(cd "$here" && PORT="$port" exec dart run bin/server.dart) > "$work/server.log" 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true' EXIT
for _ in $(seq 90); do
  grep -q listening "$work/server.log" && break
  kill -0 "$server" 2>/dev/null || { cat "$work/server.log"; exit 1; }
  sleep 2
done
grep -q listening "$work/server.log" || { echo "service did not start"; exit 1; }

java -cp "$here/tool/aira_proof/target/aira-proof-1.0.0.jar:$cp" \
  dev.fhirfli.cicada.AiraProof "$work/cases.ndjson" \
  "http://localhost:$port/" "$work/reader.ndjson" > "$work/reader.log" 2>&1
tail -1 "$work/reader.log"

(cd "$here" && dart run tool/aira_compare.dart "$work/reader.ndjson" \
  review/aira_proof_differences.tsv) > "$here/review/aira_proof_summary.txt"
cat "$here/review/aira_proof_summary.txt"
