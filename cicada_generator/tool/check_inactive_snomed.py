#!/usr/bin/env python3
"""Check every SNOMED coded value in the CDC schedule supporting data for
inactivity, and name the observations left with no active SNOMED concept.

    python3 cicada_generator/tool/check_inactive_snomed.py

Reads cicada_generator/lib/generated_files/schedule_supporting_data.json (the
Excel parse), asks tx.fhir.org `CodeSystem/$lookup` with the `inactive` and
`effectiveTime` properties for each code (International by default; the US
edition 731000124108 when International does not have the concept), and writes
cicada_generator/results/inactive_snomed.tsv one row per code as it goes. The
instrument is checked first: a known-active concept must read inactive=false.
Behind CDC-REPORT.md finding 9.

For every inactive code it then asks CSIRO's Ontoserver for SNOMED's historical
associations (the implicit ConceptMaps http://snomed.info/sct?fhir_cm=<refset>
for REPLACED BY, SAME AS, POSSIBLY EQUIVALENT TO and ALTERNATIVE; tx.fhir.org
exposes none of them through $lookup) and writes
cicada_generator/results/snomed_history.tsv, read by snomed_history.py. That
instrument is checked too: 255409004 Pregnant woman must be REPLACED BY
77386006 (it is in UMLS 2025AB and on Ontoserver, 2026-11-29).
"""
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
DATA = ROOT / "cicada_generator" / "lib" / "generated_files" / "schedule_supporting_data.json"
OUT = ROOT / "cicada_generator" / "results" / "inactive_snomed.tsv"
TX = "https://tx.fhir.org/r4"
ONTO = "https://r4.ontoserver.csiro.au/fhir"
HISTORY = ROOT / "cicada_generator" / "results" / "snomed_history.tsv"
POLICY = ROOT / "cicada_generator" / "lib" / "crosswalk" / "observation_map_policy.json"
TARGETS = ROOT / "cicada_generator" / "results" / "snomed_policy_targets.tsv"
REFSETS = {"900000000000526001": "replaced_by", "900000000000527005": "same_as",
           "900000000000523009": "possibly_equivalent_to", "900000000000530003": "alternative"}
US = "http://snomed.info/sct/731000124108"


def lookup(code, version=None):
    url = f"{TX}/CodeSystem/$lookup?system=http://snomed.info/sct&code={code}&property=inactive&property=effectiveTime"
    if version:
        url += "&version=" + version
    raw = subprocess.run(["curl", "-s", url, "-H", "Accept: application/fhir+json"],
                         capture_output=True, text=True).stdout
    try:
        j = json.loads(raw)
    except json.JSONDecodeError:
        return None
    if j.get("resourceType") != "Parameters":
        return None
    display = next((p.get("valueString") for p in j["parameter"] if p["name"] == "display"), "?")
    ver = next((p.get("valueString") for p in j["parameter"] if p["name"] == "version"), "?")
    props = {}
    for p in j["parameter"]:
        if p["name"] == "property":
            parts = {q["name"]: q for q in p["part"]}
            props[parts["code"]["valueCode"]] = parts.get("value", {}).get(
                "valueBoolean", parts.get("value", {}).get("valueString"))
    return {"inactive": props.get("inactive"), "effectiveTime": props.get("effectiveTime"),
            "display": display, "version": ver.split("/")[-1]}


def history(code, refset):
    """[(target code, display, source)] for one historical association refset, or None on failure."""
    url = (f"{ONTO}/ConceptMap/$translate?url=http://snomed.info/sct?fhir_cm={refset}"
           f"&system=http://snomed.info/sct&code={code}")
    raw = subprocess.run(["curl", "-s", url, "-H", "Accept: application/fhir+json"],
                         capture_output=True, text=True).stdout
    try:
        j = json.loads(raw)
    except json.JSONDecodeError:
        return None
    if j.get("resourceType") != "Parameters":
        return None
    out = []
    for p in j["parameter"]:
        if p["name"] == "match":
            parts = {q["name"]: q for q in p["part"]}
            coding = parts.get("concept", {}).get("valueCoding", {})
            out.append((coding.get("code"), coding.get("display", ""), parts.get("source", {}).get("valueUri", "")))
    return out


control = lookup("73211009")
if not control or control["inactive"] is not False:
    sys.exit(f"instrument check failed: 73211009 should be active, got {control}")

sched = json.load(open(DATA))
observations = sched["observations"]["observation"]
OUT.parent.mkdir(parents=True, exist_ok=True)
inactive_total = 0
no_active = []
with open(OUT, "w") as out:
    out.write("observation\ttitle\tcode\tcdc_text\tedition\tversion\tinactive\teffectiveTime\tpreferred_term\n")
    out.flush()
    for o in observations:
        codes = [cv for cv in ((o.get("codedValues") or {}).get("codedValue") or [])
                 if cv.get("codeSystem") == "SNOMED"]
        active = 0
        for cv in codes:
            r = lookup(cv["code"])
            edition = "International"
            if r is None:
                r = lookup(cv["code"], US)
                edition = "US"
            if r is None:
                r = {"inactive": None, "effectiveTime": None, "display": "NOT FOUND", "version": ""}
                edition = "none"
            if r["inactive"] is False:
                active += 1
            if r["inactive"] is True:
                inactive_total += 1
            out.write("\t".join(str(x) for x in [
                o["observationCode"], o["observationTitle"], cv["code"], cv.get("text", ""),
                edition, r["version"], r["inactive"], r["effectiveTime"], r["display"]]) + "\n")
            out.flush()
            print(o["observationCode"], cv["code"], edition, r["version"], "inactive=" + str(r["inactive"]), r["display"][:50], flush=True)
        if codes and active == 0:
            no_active.append(f"{o['observationCode']} {o['observationTitle']}")
print(f"\n{sum(1 for o in observations for cv in ((o.get('codedValues') or {}).get('codedValue') or []) if cv.get('codeSystem')=='SNOMED')} SNOMED coded values checked, {inactive_total} inactive.", flush=True)
print(f"{len(no_active)} observations with no active SNOMED concept:", flush=True)
for n in no_active:
    print("  ", n, flush=True)
print(OUT, flush=True)

known = history("255409004", "900000000000526001")
if not known or "77386006" not in [t for t, _, _ in known]:
    sys.exit(f"instrument check failed: 255409004 should be REPLACED BY 77386006, got {known}")
with open(OUT, encoding="utf-8") as f:
    inactive = sorted({line.split("\t")[2] for line in f if line.split("\t")[6:7] == ["True"]})
with open(HISTORY, "w") as out:
    out.write("code\tassociation\ttarget\ttarget_display\tsource\n")
    out.flush()
    for code in inactive:
        for refset, rela in REFSETS.items():
            found = history(code, refset)
            if found is None:
                sys.exit(f"Ontoserver did not answer for {code} {rela}; nothing is written past this point")
            for target, display, source in found:
                out.write(f"{code}\t{rela}\t{target}\t{display}\t{source}\n")
                out.flush()
                print(code, rela, target, display, flush=True)
print(HISTORY, flush=True)

# The codes observation_map_policy.json retired_snomed puts in a retired
# code's place must themselves be current: look each one up the same way.
policy = json.load(open(POLICY, encoding="utf-8")).get("retired_snomed", {})
targets = sorted({u for k, v in policy.items() if not k.startswith("_") for u in v["use"]})
with open(TARGETS, "w") as out:
    out.write("code\tedition\tversion\tinactive\tpreferred_term\n")
    out.flush()
    for code in targets:
        r, edition = lookup(code), "International"
        if r is None:
            r, edition = lookup(code, US), "US"
        if r is None:
            r, edition = {"inactive": None, "version": "", "display": "NOT FOUND"}, "none"
        out.write(f"{code}\t{edition}\t{r['version']}\t{r['inactive']}\t{r['display']}\n")
        out.flush()
        print("target", code, edition, "inactive=" + str(r["inactive"]), r["display"], flush=True)
print(TARGETS, flush=True)
