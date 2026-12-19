#!/usr/bin/env python3
"""Write crosswalk/neighbour_pairs_<release>.tsv: the final-scope neighbour rule
applied to the billable codes a new ICD-10-CM release adds.

The rule is neighbour_census.py's (Grey, 2026-12-17): a code is a candidate for
an observation when it is a sibling of (same code one character shorter), or
shares a 3-character category with, a code counted for that observation. Only
the codes in the release file (icd10cm_release.py, change 'added') are tested,
so the scope grows by the release and nothing else. Written once per release
and committed; the pairs go through neighbour_reads.tsv like the 2026-12-17 ones.

Usage: release_census.py <CROSSWALK-REVIEW.tsv> <icd10cm_<release>.tsv> <out pairs.tsv>
"""
import csv
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from neighbour_census import COLUMNS, parent  # noqa: E402


def main(sheet, release_path, out):
    rows = list(csv.DictReader(open(sheet, encoding='utf-8', newline=''), delimiter='\t'))
    added = {r['icd10cm']: r['name'] for r in csv.DictReader(
        open(release_path, encoding='utf-8', newline=''), delimiter='\t') if r['change'] == 'added'}
    on = {(r['observation'], r['icd10cm']) for r in rows}
    titles = {r['observation']: r['observation title'] for r in rows}
    counted = defaultdict(set)
    for r in rows:
        d = r['decision (yes/no)'].strip()
        if d == 'yes' or (not d and r['proposed (Claude)'].strip() == 'yes'):
            counted[r['observation']].add(r['icd10cm'])
    n = defaultdict(int)
    with open(out, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, delimiter='\t', lineterminator='\n')
        w.writerow(COLUMNS)
        for obs in sorted(counted):
            by_parent, by_cat = defaultdict(set), defaultdict(set)
            for c in counted[obs]:
                by_parent[parent(c)].add(c)
                by_cat[c[:3]].add(c)
            for c in sorted(added):
                if (obs, c) in on:
                    continue
                if parent(c) and parent(c) in by_parent:
                    kind, beside = 'sibling', by_parent[parent(c)]
                elif c[:3] in by_cat:
                    kind, beside = 'same category', by_cat[c[:3]]
                else:
                    continue
                w.writerow([obs, titles[obs], c, added[c], kind, ' '.join(sorted(beside)[:5])])
                n[kind] += 1
            f.flush()
    print(f'{dict(n)} -> {out}', flush=True)


if __name__ == '__main__':
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    main(*sys.argv[1:])
