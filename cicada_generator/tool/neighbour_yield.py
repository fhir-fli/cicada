#!/usr/bin/env python3
"""How often OpenEvidence said yes, by how a code sits beside counted codes.

The scope of the final widening (neighbour_census.py) rests on these rates.
For every row OpenEvidence decided, the code is classed against the other
codes decided yes for the same observation:
  sibling        same code one character shorter (3-character codes have none)
  same category  shares only the first 3 characters
  neither
and the share decided yes is printed per class.

Usage: neighbour_yield.py <CROSSWALK-REVIEW.tsv>
"""
import csv
import sys
from collections import defaultdict

from neighbour_census import parent


def main(sheet):
    rows = list(csv.DictReader(open(sheet, encoding='utf-8', newline=''), delimiter='\t'))
    yes = defaultdict(set)
    for r in rows:
        if r['decision (yes/no)'].strip() == 'yes':
            yes[r['observation']].add(r['icd10cm'])
    n, y = defaultdict(int), defaultdict(int)
    for r in rows:
        if not r['decided by'].startswith('OpenEvidence'):
            continue
        c, others = r['icd10cm'], yes[r['observation']] - {r['icd10cm']}
        p = parent(c)
        if p and any(parent(o) == p for o in others):
            kind = 'sibling'
        elif any(o[:3] == c[:3] for o in others):
            kind = 'same category'
        else:
            kind = 'neither'
        n[kind] += 1
        y[kind] += r['decision (yes/no)'].strip() == 'yes'
    for kind in ('sibling', 'same category', 'neither'):
        print(f'{kind}: {y[kind]} of {n[kind]} yes ({100 * y[kind] / max(n[kind], 1):.0f}%)', flush=True)


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    main(sys.argv[1])
