#!/usr/bin/env python3
"""Write snomed_closure.dart and SNOMED-SUBTYPE-REVIEW.tsv from the raw closure.

WHY. The engine matches a SNOMED chart code that asserts nothing exactly
through this closure (observations_from_resources.dart, pass 3): every listed
concept the code falls under, each asserting its own map rows. Until
2026-11-29 a subtype of a CDC code that observation_map_policy.json calls
broad (broad_codes) asserted like any other. The ICD-10-CM rows reached only
through those codes have been held for review since 2026-10-21, and
OpenEvidence ruled against much of what sits under them; measured 2026-11-29,
3,561 (SNOMED concept, observation) pairs asserted only through a broad code,
among them Hodgkin's disease as 258 Chronic hematologic disorders and fever
after a vaccine as 080 Adverse reaction to vaccine component.

THE RULE, the same as for the ICD-10-CM rows: a (concept, observation) pair
whose every route to the observation runs through a broad code goes on
SNOMED-SUBTYPE-REVIEW.tsv, and the closure keeps that route only when the
sheet's decision is 'yes'. Undecided and 'no' rows assert nothing. The sheet
carries its hand-entered columns over by (observation, concept); a decided
row whose key is gone is reported. write_oe_code_questions.py sends the rows
to OpenEvidence until it has answered them.

The engine reads an ancestor and asserts all of its rows, so a route can only
be dropped whole. A broad code that also asserts an observation it is not
broad for would need the engine changed; that stops the build.

Usage: write_snomed_closure.py <ConceptMap.json> <closure.tsv> <policy.json>
       <schedule.json> <SNOMED-SUBTYPE-REVIEW.tsv> <out.dart>
"""
import csv
import json
import os
import sys
from collections import defaultdict

SNOMED = 'http://snomed.info/sct'
HEADER = ['decision (yes/no)', 'observation', 'observation title', 'snomed', 'snomed name',
          'broad CDC code', 'broad CDC code name', 'why it is here',
          'proposed (Claude)', 'unsure', 'why proposed', 'decided by']
CARRIED = ('decision (yes/no)', 'proposed (Claude)', 'unsure', 'why proposed', 'decided by')
# write_oe_code_questions.py sends every row with this reason to OpenEvidence.
BROAD = 'a subtype of a CDC code broader than this observation'


def asserting(concept_map_path):
    """SNOMED code -> {observation: display of the code} for asserting rows."""
    cm = json.load(open(concept_map_path, encoding='utf-8'))
    out = defaultdict(dict)
    for g in cm['group']:
        if g['source'] != SNOMED:
            continue
        for e in g['element']:
            for t in e['target']:
                # 'inexact' (possible, verify) too: a subtype carries it as such.
                if t['equivalence'] in ('equivalent', 'wider', 'inexact'):
                    out[e['code']][t['code']] = e.get('display', '')
    return out


def main(concept_map_path, closure_tsv, policy_path, schedule_path, sheet_path, out_dart):
    asserts = asserting(concept_map_path)
    policy = json.load(open(policy_path, encoding='utf-8'))
    broad = {o: {c for c in v if not c.startswith('_')}
             for o, v in policy['broad_codes'].items() if not o.startswith('_') and isinstance(v, dict)}
    schedule = json.load(open(schedule_path, encoding='utf-8'))
    titles = {o['observationCode']: o['observationTitle'] for o in schedule['observations']['observation']}
    for o, codes in broad.items():
        for c in codes:
            if c not in asserts:
                raise SystemExit(f'broad_codes {o} {c}: asserts nothing in the map')
            mixed = set(asserts[c]) - {x for x in asserts[c] if c in broad.get(x, ())}
            if mixed:
                raise SystemExit(f'broad code {c} also asserts {sorted(mixed)}, for which it is not broad; '
                                 'the closure can only drop a route whole')

    closure, names, sources = defaultdict(set), {}, set()
    for r in csv.DictReader(open(closure_tsv, encoding='utf-8'), delimiter='\t'):
        closure[r['descendant']].add(r['ancestor'])
        names[r['descendant']] = r['display']
        sources.add(r['source'])

    # OpenEvidence 2026-12-26: subtypes of an allergy substance root that are
    # not that substance (cheese dishes under Eggs, combination antacids under
    # aluminium hydroxide) lose that route.
    for root, rule in policy.get('closure_exclude', {}).items():
        if root.startswith('_'):
            continue
        under = {d for d, a in closure.items() if root in a}
        if not under:
            raise SystemExit(f'closure_exclude {root}: nothing is under it')
        drop = {c for c, _ in rule.get('codes', ())}
        if drop - under:
            raise SystemExit(f'closure_exclude {root}: not under it {sorted(drop - under)}')
        text = rule.get('display_contains')
        if text:
            matched = {d for d in under if text in names[d]}
            if not matched:
                raise SystemExit(f'closure_exclude {root}: no subtype display contains {text!r}')
            drop |= matched
        for d in drop:
            closure[d].discard(root)
        print(f'closure_exclude {root}: {len(drop)} subtypes dropped', flush=True)
    closure = defaultdict(set, {d: a for d, a in closure.items() if a})

    rows = {}
    for d, ancestors in closure.items():
        routes = defaultdict(set)
        for a in ancestors:
            for o in asserts.get(a, ()):
                routes[o].add(a)
        for o, via in routes.items():
            if all(a in broad.get(o, ()) for a in via):
                rows[(o, d)] = sorted(via)

    previous = {}
    if os.path.exists(sheet_path):
        for r in csv.DictReader(open(sheet_path, encoding='utf-8'), delimiter='\t'):
            previous[(r['observation'], r['snomed'])] = r
    with open(sheet_path, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, delimiter='\t')
        w.writerow(HEADER)
        for (o, d) in sorted(rows):
            kept = previous.get((o, d), {})
            via = rows[(o, d)]
            w.writerow([kept.get('decision (yes/no)', ''), o, titles.get(o, ''), d, names[d],
                        ' '.join(via), '; '.join(asserts[a][o] for a in via), BROAD] +
                       [kept.get(k, '') for k in CARRIED[1:]])
            f.flush()
    gone = sorted(k for k in previous if k not in rows)
    decided_gone = [k for k in gone if previous[k]['decision (yes/no)'].strip()]
    yes = {k for k in rows if previous.get(k, {}).get('decision (yes/no)', '').strip() == 'yes'}
    print(f'{len(rows)} rows -> {sheet_path} ({len(yes)} yes); {len(gone)} earlier rows gone '
          f'({len(decided_gone)} decided: {decided_gone})', flush=True)

    # Drop the broad route for every row not decided yes.
    kept = defaultdict(set)
    dropped = 0
    for d, ancestors in closure.items():
        for a in ancestors:
            held = [o for o in asserts.get(a, ()) if (o, d) in rows and (o, d) not in yes]
            if held:
                dropped += 1
            else:
                kept[d].add(a)
    kept = {d: v for d, v in kept.items() if v}

    codes = len(asserts)
    with_children = len({a for v in kept.values() for a in v})
    shared = sum(1 for v in kept.values() if len(v) > 1)
    lines = [
        '// GENERATED by cicada_generator/tool/write_snomed_closure.py — do not edit.',
        '//',
        '// Descendant SNOMED concept -> every listed concept it falls under.',
        '//',
        "// The engine matches a patient's coding against the observation map by",
        '// exact string equality. SNOMED is a hierarchy and clinicians record',
        '// specific concepts, so without this a patient coded with any descendant',
        '// of a listed concept matches nothing, the CDSi observation is silently',
        '// absent, and the forecast reads as though they had no risk condition.',
        '//',
        f'// {len(kept)} concepts under {with_children} of the {codes} asserting SNOMED',
        '// codes in the map. Sources: ' + '; '.join(sorted(sources)) + '.',
        f'// {dropped} routes through a broad CDC code are left out until',
        '// SNOMED-SUBTYPE-REVIEW.tsv decides them yes.',
        '// Rebuilt by cicada_generator/tool/rebuild_observation_map.sh.',
        '//',
        f'// {shared} of these fall under more than one listed concept, and those',
        '// concepts can belong to different CDSi observations, so the value is a',
        '// list: taking only the first would drop real matches.',
        'const Map<String, List<String>> snomedClosure = <String, List<String>>{',
    ]
    for c in sorted(kept):
        ancestors = ', '.join(f"'{a}'" for a in sorted(kept[c]))
        lines.append(f"  '{c}': <String>[{ancestors}],")
    lines.append('};')
    with open(out_dart, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines) + '\n')
    print(f'{len(kept)} concepts under {with_children} of {codes} codes; {dropped} broad routes held '
          f'-> {out_dart}', flush=True)


if __name__ == '__main__':
    main(*sys.argv[1:7])
