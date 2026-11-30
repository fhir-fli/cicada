#!/usr/bin/env python3
"""Build cicada/lib/generated_files/snomed_closure.dart: every SNOMED concept under a code the map asserts.

WHY. The engine matches a chart code to the map by exact string equality,
then, for SNOMED only, through this closure (observations_from_resources.dart,
pass 3): clinicians record specific concepts, and without it a patient coded
with a descendant of a listed concept matches nothing. Measured 2026-09-03:
7,975 concepts under 132 listed codes.

Until 2026-11-29 the closure came from tool/fetch_snomed_closure.py, whose TSV
was turned into Dart by hand and never again: 4.66-508 shipped on 2026-11-21
with the 2026-09-03 closure (SNOMED International 2025-02-01), and a retired
CDC code has no descendants on any server, so what sits under its
replacement was never reached. This script reads the codes from the
ConceptMap the builder just wrote, so the replacement codes are in it, and is
run by rebuild_observation_map.sh after the builder.

WHICH CODES. Every SNOMED source code in the ConceptMap with at least one
asserting target ('equivalent' or 'wider'): a descendant of a code that
asserts nothing would assert nothing either (the engine calls `asserted` on
the ancestor).

SOURCE. tx.fhir.org ValueSet/$expand with filter concept is-a, paged, newest
International release. A retired code has no descendants there, though older
charts still carry what sat under it (End-stage renal disease 46177005 had 15
in the 2026-09-03 closure, 0 on 2026-11-29), so for every code
results/inactive_snomed.tsv calls inactive the subtypes come from UMLS (is-a
only, SNOMED CT US 2025-09-01), the last release this project holds that has
them. A read that stops short of the server's own total
stops the build: a smaller closure must never pass for a complete one. The
instrument is checked first: 65147003 Twin pregnancy must be under 77386006
Pregnancy.

Usage: build_snomed_closure.py <ConceptMap.json> <out.tsv> <out.dart> <UMLS META dir>
"""
import json
import sys
import time
import urllib.error
import urllib.request
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import snomed_history  # noqa: E402
import umls_snomed  # noqa: E402

TX = 'https://tx.fhir.org/r4/ValueSet/$expand'
SNOMED = 'http://snomed.info/sct'
PAGE = 1000


def expand(code, offset):
    """One page, retried: tx.fhir.org drops a TLS handshake now and then (2026-11-29, after code 148 of 225)."""
    for attempt in range(4):
        try:
            return _expand(code, offset)
        except (urllib.error.URLError, TimeoutError) as ex:
            print(f'  {code} offset {offset}: {ex}; retry {attempt + 1}', flush=True)
            time.sleep(10 * (attempt + 1))
    return _expand(code, offset)


def _expand(code, offset):
    body = {'resourceType': 'Parameters', 'parameter': [
        {'name': 'valueSet', 'resource': {'resourceType': 'ValueSet', 'compose': {'include': [
            {'system': SNOMED, 'filter': [{'property': 'concept', 'op': 'is-a', 'value': code}]}]}}},
        {'name': 'offset', 'valueInteger': offset},
        {'name': 'count', 'valueInteger': PAGE}]}
    req = urllib.request.Request(TX, data=json.dumps(body).encode(),
                                 headers={'Content-Type': 'application/fhir+json',
                                          'Accept': 'application/fhir+json'})
    with urllib.request.urlopen(req, timeout=300) as r:
        return json.load(r)


def descendants(code):
    """(strict descendants as [(code, display)], SNOMED version) for one code."""
    got, offset, total, version = [], 0, None, ''
    while True:
        e = expand(code, offset).get('expansion', {})
        if total is None:
            total = e.get('total')
            # tx.fhir.org names the release in 'used-codesystem' (system|version).
            version = next((p.get('valueUri') for p in e.get('parameter', [])
                            if p.get('name') == 'used-codesystem'), '').partition('|')[2]
        rows = e.get('contains', [])
        got += [(c['code'], c.get('display', '')) for c in rows]
        offset += len(rows)
        if not rows or (total is not None and offset >= total):
            break
    if total is None or len(got) < total:
        raise SystemExit(f'{code}: read {len(got)} of {total}; the closure would be short')
    # is-a includes the concept itself; only strict descendants are wanted.
    return [(c, d) for c, d in got if c != code], version


def asserting_snomed(concept_map_path):
    cm = json.load(open(concept_map_path, encoding='utf-8'))
    return sorted({e['code'] for g in cm['group'] if g['source'] == SNOMED for e in g['element']
                   if any(t['equivalence'] in ('equivalent', 'wider') for t in e['target'])})


def retired_subtypes(meta, codes):
    """code -> [(descendant, name)] from UMLS is-a, for retired codes."""
    aui_code, names = umls_snomed.snomed_atoms(meta)
    inv = umls_snomed.inverted(umls_snomed.load_graph(meta, aui_code, relas=('isa',)))
    out = {}
    for code in codes:
        seen, stack = {code}, [code]
        while stack:
            for child in inv['isa'].get(stack.pop(), ()):
                if child not in seen:
                    seen.add(child)
                    stack.append(child)
        out[code] = [(c, names.get(c, '')) for c in sorted(seen - {code})]
    return out


def main(concept_map_path, out_tsv, out_dart, meta):
    known, version = descendants('77386006')
    if '65147003' not in {c for c, _ in known}:
        raise SystemExit('instrument check failed: 65147003 Twin pregnancy not under 77386006 Pregnancy')
    codes = asserting_snomed(concept_map_path)
    status = snomed_history.current_status()
    retired = retired_subtypes(meta, [c for c in codes if status.get(c) is True])
    closure = defaultdict(set)
    with open(out_tsv, 'w', encoding='utf-8') as out:
        out.write('descendant\tancestor\tdisplay\n')
        out.flush()
        for i, code in enumerate(codes, 1):
            found = retired[code] if code in retired else descendants(code)[0]
            for c, display in found:
                closure[c].add(code)
                out.write(f'{c}\t{code}\t{display}\n')
            out.flush()
            print(f'{i}/{len(codes)} {code} -> {len(found)}{" (retired: UMLS)" if code in retired else ""}',
                  flush=True)
    with_children = len({a for v in closure.values() for a in v})
    shared = sum(1 for v in closure.values() if len(v) > 1)
    lines = [
        '// GENERATED by cicada_generator/tool/build_snomed_closure.py — do not edit.',
        '//',
        '// Descendant SNOMED concept -> every listed concept it falls under.',
        '//',
        "// The engine matches a patient's coding against the observation map by",
        '// exact string equality. SNOMED is a hierarchy and clinicians record',
        '// specific concepts, so without this a patient coded with any descendant',
        '// of a listed concept matches nothing, the CDSi observation is silently',
        '// absent, and the forecast reads as though they had no risk condition.',
        '//',
        f'// {len(closure)} concepts under {with_children} of the {len(codes)} asserting SNOMED',
        f'// codes in the map, from tx.fhir.org ({version}); under the',
        f'// {len(retired)} retired ones, from UMLS 2025AB (SNOMED CT US 2025-09-01).',
        '// Rebuilt by cicada_generator/tool/rebuild_observation_map.sh.',
        '//',
        f'// {shared} of these fall under more than one listed concept, and those',
        '// concepts can belong to different CDSi observations, so the value is a',
        '// list: taking only the first would drop real matches.',
        'const Map<String, List<String>> snomedClosure = <String, List<String>>{',
    ]
    for c in sorted(closure):
        ancestors = ', '.join(f"'{a}'" for a in sorted(closure[c]))
        lines.append(f"  '{c}': <String>[{ancestors}],")
    lines.append('};')
    with open(out_dart, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines) + '\n')
    print(f'{len(closure)} concepts under {with_children} of {len(codes)} codes ({version}) -> {out_dart}',
          flush=True)


if __name__ == '__main__':
    main(*sys.argv[1:5])
