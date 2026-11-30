"""Retired SNOMED codes in CDC's data, and what replaces each.

WHY. CDC's Coded Observations carry SNOMED codes that SNOMED has since retired
(CDC-REPORT.md finding 9: 21 of 277 values in 4.66-508). A chart records the
current concept, so a retired code matches nothing, and the subtype walk in
umls_snomed.evidence_closure finds little under it: radiation therapy 53438000
has 91 subtypes in UMLS 2025AB, its replacement 1287742003 has 627; 'Pregnant
woman' 255409004 has 0, 'Pregnancy' 77386006 has 332 (measured 2026-11-29).
Until then the map used CDC's codes as published and never checked.

WHERE "RETIRED" COMES FROM. results/inactive_snomed.tsv, written by
check_inactive_snomed.py from tx.fhir.org's current International release
(2026-07-01 on 2026-11-29). UMLS lags: 2025AB still lists 46177005 End-stage
renal disease as active, retired in the 2026 releases. The TSV must cover every
CDC SNOMED code, or the build stops and asks for the check to be re-run.

WHAT REPLACES A RETIRED CODE. SNOMED publishes historical associations for
each inactivation. Two sources are read and joined:
  * results/snomed_history.tsv, written by check_inactive_snomed.py from
    Ontoserver's current release (the International content; 46177005 ->
    REPLACED BY 433146000 Chronic kidney disease stage 5 is there and not in
    UMLS 2025AB);
  * UMLS MRREL (SAB SNOMEDCT_US, the US edition 2025-09-01), the only one of
    the two that holds the US-extension concepts. RELA is read as
"the second atom <rela> the first" (UMLS Reference Manual, MRREL), so the
retired concept is the second atom and the target the first. Measured
2026-11-29: 255409004 Pregnant woman is the second atom of a REPLACED_BY row
whose first atom is 77386006 Pregnancy.
  * REPLACED_BY and SAME_AS name one concept that means the same thing; the
    target is used without a hand decision when it is active.
  * Every other association (POSSIBLY_EQUIVALENT_TO, WAS_A, ...) is a
    candidate only. observation_map_policy.json `retired_snomed` must decide
    the code, with a reason, or the build stops.
  * A code with no usable association needs a `retired_snomed` entry too,
    even if the decision is "nothing replaces it".
"""
import csv
from collections import defaultdict
from pathlib import Path

INACTIVE_TSV = Path(__file__).resolve().parents[1] / 'results' / 'inactive_snomed.tsv'
HISTORY_TSV = Path(__file__).resolve().parents[1] / 'results' / 'snomed_history.tsv'
TARGETS_TSV = Path(__file__).resolve().parents[1] / 'results' / 'snomed_policy_targets.tsv'
DEFINITIVE = ('replaced_by', 'same_as')
HISTORICAL = DEFINITIVE + ('possibly_equivalent_to', 'possibly_replaced_by', 'alternative',
                           'was_a', 'moved_to', 'refers_to', 'partially_equivalent_to')


def current_status(path=INACTIVE_TSV):
    """SNOMED code -> True when inactive in the current release, from check_inactive_snomed.py."""
    out = {}
    with open(path, encoding='utf-8') as f:
        for row in csv.DictReader(f, delimiter='\t'):
            if row['inactive'] not in ('True', 'False'):
                raise SystemExit(f'{path}: {row["code"]} has no status ({row["inactive"]}); re-run '
                                 'check_inactive_snomed.py')
            out[row['code']] = row['inactive'] == 'True'
    return out


def policy_target_status(path=TARGETS_TSV):
    """Code -> inactive flag for every code retired_snomed names, from check_inactive_snomed.py."""
    out = {}
    with open(path, encoding='utf-8') as f:
        for row in csv.DictReader(f, delimiter='\t'):
            if row['inactive'] in ('True', 'False'):
                out[row['code']] = row['inactive'] == 'True'
    return out


def displays():
    """Code -> display for every replacement code, from the two files check_inactive_snomed.py writes.

    tx.fhir.org's International display wins over Ontoserver's, which is the
    Australian edition's ('Leucocyte', 'behaviour').
    """
    out = {}
    with open(HISTORY_TSV, encoding='utf-8') as f:
        for row in csv.DictReader(f, delimiter='\t'):
            out[row['target']] = row['target_display']
    with open(TARGETS_TSV, encoding='utf-8') as f:
        for row in csv.DictReader(f, delimiter='\t'):
            out[row['code']] = row['preferred_term']
    return out


def associations(meta, retired, history_path=HISTORY_TSV):
    """retired code -> [(rela, target code)], from Ontoserver and UMLS MRREL; and active codes.

    A target counts as active when one of its atoms is unsuppressed in UMLS
    (MRCONSO SUPPRESS 'N') or when Ontoserver's current release names it: a
    historical association always points at an active concept. current_status
    still wins for CDC's own codes.
    """
    aui_code, active = {}, set()
    with open(f'{meta}/MRCONSO.RRF', encoding='utf-8') as f:
        for line in f:
            c = line.split('|')
            if c[11] != 'SNOMEDCT_US':
                continue
            aui_code[c[7]] = c[13]
            if c[16] == 'N':
                active.add(c[13])
    found = defaultdict(set)
    with open(f'{meta}/MRREL.RRF', encoding='utf-8') as f:
        for line in f:
            c = line.split('|')
            if c[10] != 'SNOMEDCT_US' or c[7] not in HISTORICAL:
                continue
            second, first = aui_code.get(c[5]), aui_code.get(c[1])
            if second in retired and first and first != second:
                found[second].add((c[7], first))
    with open(history_path, encoding='utf-8') as f:
        for row in csv.DictReader(f, delimiter='\t'):
            if row['code'] in retired:
                found[row['code']].add((row['association'], row['target']))
                active.add(row['target'])
    return {k: sorted(v) for k, v in found.items()}, active


def resolve(observations, meta, policy, status=None):
    """(observation, retired CDC code) -> (replacement codes, how decided), for every retired CDC code.

    `observations` maps observation code -> (title, CDC SNOMED codes). A
    `retired_snomed` key is a code, or 'code|observation' to decide one
    observation apart from the code's others (451291000124104 is CDC's code for
    both live and recombinant zoster reactions; SNOMED replaced it with a
    recombinant-only concept). Stops the build when the status file misses a
    code, when a retired code has no decision, or when a decision names a code
    that is not active.
    """
    status = current_status() if status is None else status
    cdc_codes = {c for _, codes in observations.values() for c in codes}
    missing = sorted(cdc_codes - set(status))
    if missing:
        raise SystemExit(f'{len(missing)} CDC SNOMED codes have no current status, e.g. {missing[:5]}; '
                         're-run cicada_generator/tool/check_inactive_snomed.py')
    retired = {c for c in cdc_codes if status[c]}
    decided = {k: v for k, v in policy.get('retired_snomed', {}).items() if not k.startswith('_')}
    pairs = {(o, c) for o, (_, codes) in observations.items() for c in codes if c in retired}
    stale = sorted(k for k in decided if k not in retired and tuple(reversed(k.split('|'))) not in pairs)
    if stale:
        raise SystemExit(f'retired_snomed decides codes that are not retired CDC codes: {stale}')
    found, active = associations(meta, retired)
    checked = policy_target_status()
    out, undecided = {}, []
    for obs, code in sorted(pairs):
        entry = decided.get(f'{code}|{obs}') or decided.get(code)
        if entry is not None:
            use = entry['use']
            unknown = [u for u in use if u not in checked]
            if unknown:
                raise SystemExit(f'retired_snomed {code} -> {unknown}: not looked up; re-run '
                                 'cicada_generator/tool/check_inactive_snomed.py')
            bad = [u for u in use if checked[u]]
            if bad:
                raise SystemExit(f'retired_snomed {code} -> {bad}: not active')
            out[(obs, code)] = (list(use), f'policy: {entry["reason"]}')
            continue
        definitive = sorted({t for rela, t in found.get(code, []) if rela in DEFINITIVE and t in active
                             and status.get(t) is not True})
        if definitive:
            out[(obs, code)] = (definitive, 'SNOMED CT historical association ' + ', '.join(
                sorted({rela for rela, t in found[code] if t in definitive})))
        else:
            undecided.append((obs, code, [(r, t) for r, t in found.get(code, []) if t in active]))
    if undecided:
        lines = [f'  {o} {c}: candidates {cands or "none"}' for o, c, cands in undecided]
        raise SystemExit('retired CDC SNOMED codes with no decision; add each to '
                         'observation_map_policy.json retired_snomed:\n' + '\n'.join(lines))
    return out
