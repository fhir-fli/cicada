#!/usr/bin/env python3
"""List the live SNOMED concepts the allergy sets reach only through retired links.

WHY. build_allergy_rules.py builds the 2026-12-13 reaction sets over every
UMLS isa row, retired ones included (review 2026-12-25: a retired link made
Myocarditis a Vasculitis). This census takes each policy list that the
builder widens with `subtypes()` and writes every live concept that the
every-link walk reaches and the live-link walk does not, with the retired
link that brings it in, so each can be reviewed.

The live walk is the builder's own: live rows, plus retired rows out of a
retired concept (an old record's code keeps its place).

Usage: allergy_retired_link_census.py <UMLS META> <policy.json> <out.tsv>
Writes one row per (list, concept), live or retired (a retired concept under
a dropped live one is dropped with it), flushed as it goes, then a count per
list on stdout.
"""
import json
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import umls_snomed  # noqa: E402

# Policy lists the builder widens with subtypes(): the reaction tiers and
# their exception lists (build_allergy_rules.REACTION_SETS and main()).
LISTS = ('severe_alone', 'skin', 'other_system', 'other_system_except',
         'override', 'non_allergic', 'severe_delayed', 'egg_non_allergic',
         'latex_not_counted', 'alum_not_counted', 'severe_delayed_except',
         'severe_delayed_except_keep', 'immune_complex', 'immune_complex_exclude',
         'arthus', 'nailfold_vasculitis', 'nailfold_escalators')


def main(meta, policy_path, out_path):
    rules = json.load(open(policy_path, encoding='utf-8'))['allergy_rules']
    missing = [k for k in LISTS if k not in rules]
    if missing:
        raise SystemExit(f'policy allergy_rules has no {missing}')
    aui, names = umls_snomed.snomed_atoms(meta)
    # Retired concepts have no fully specified name; any atom names them.
    any_name = {}
    with open(f'{meta}/MRCONSO.RRF', encoding='utf-8') as f:
        for line in f:
            c = line.split('|')
            if c[11] == 'SNOMEDCT_US' and c[13] not in names:
                any_name.setdefault(c[13], c[14])
    every = umls_snomed.load_graph(meta, aui, relas=('isa',))
    live = umls_snomed.load_graph(meta, aui, relas=('isa',), active_only=True)
    for child, parents in every['isa'].items():
        if child not in names:
            live['isa'][child] |= parents
    retired_parents = defaultdict(set)
    for child, parents in every['isa'].items():
        if child in names:
            retired_parents[child] = parents - live['isa'].get(child, set())
    inv_every = umls_snomed.inverted(every)['isa']
    inv_live = umls_snomed.inverted(live)['isa']

    counts = {}
    with open(out_path, 'w', encoding='utf-8') as out:
        out.write('list\troots\tcode\tstatus\tname\tretired link to\tretired link parent name\n')
        out.flush()
        for key in LISTS:
            roots = [code for code, _ in rules[key]]
            reached = umls_snomed._descendants(roots, inv_every)
            kept = umls_snomed._descendants(roots, inv_live)
            dropped = sorted(reached - kept, key=lambda c: (c not in names, c))
            counts[key] = (len(reached), sum(c in names for c in dropped),
                           sum(c not in names for c in dropped))
            for code in dropped:
                links = sorted(p for p in retired_parents.get(code, ())
                               if p in reached)
                status = 'live' if code in names else 'retired'
                name = names.get(code) or any_name.get(code, '')
                out.write(f'{key}\t{";".join(roots)}\t{code}\t{status}\t{name}\t'
                          f'{";".join(links)}\t'
                          f'{";".join(names.get(p, "(retired)") for p in links)}\n')
                out.flush()
            print(f'{key}: {counts[key][0]} reached; only through retired links: '
                  f'{counts[key][1]} live concepts, {counts[key][2]} retired ones', flush=True)


if __name__ == '__main__':
    main(*sys.argv[1:4])
