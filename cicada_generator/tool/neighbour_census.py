#!/usr/bin/env python3
"""Write crosswalk/neighbour_pairs.tsv: the last widening of the chart-code review.

WHY. Every earlier round found more ICD-10-CM codes that mean a CDSi condition
next to codes already counted. On 2026-12-17 Grey asked for one final, fixed
scope. OpenEvidence's answers to that date measured where the yeses are
(neighbour_yield.py on the sheet at commit cf260063):

  sibling of a counted code (same code one character shorter)   95% yes (3,906 of 4,093)
  same 3-character category only                                 30% yes (141 of 476)
  neither                                                         3% yes (205 of 7,232)

So the scope is every billable code that is a sibling of, or shares a
3-character category with, a code counted for the same observation, and
nothing wider. Grey approved it on 2026-12-17 ("do it, and we'll see").

The pairs are written once and committed, not recomputed by each rebuild: a
later yes must not silently grow the scope. Rerun this only on a decision to
widen, and tell Grey the count first. Codes added in a new ICD-10-CM release
are a separate yearly step.

A counted code is a sheet row decided yes, or not yet decided and proposed yes.

Usage: neighbour_census.py <CROSSWALK-REVIEW.tsv> <META dir> <out neighbour_pairs.tsv>
"""
import csv
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import umls_snomed  # noqa: E402

COLUMNS = ['observation', 'observation title', 'icd10cm', 'icd10cm name', 'kind', 'counted codes beside it']


def parent(code):
    """The code one character shorter; a 3-character category has no parent.

    Until 2026-12-17 a 3-character code's parent was its first two characters,
    so 18 pairs in neighbour_pairs.tsv (B54 beside B59, ...) are labelled
    siblings across categories. They are asked like any sibling.
    """
    if len(code) <= 3:
        return None
    return code[:-1].rstrip('.')


def main(sheet, meta, out):
    rows = list(csv.DictReader(open(sheet, encoding='utf-8', newline=''), delimiter='\t'))
    names = umls_snomed.icd10cm_codes(meta)
    heads = {c[:k] for c in names for k in range(3, len(c))}
    # UMLS also lists chapter and block ranges ('C81-C96'); they are not codes.
    billable = sorted(c for c in names if c not in heads and '-' not in c)
    on = {(r['observation'], r['icd10cm']) for r in rows}
    titles = {r['observation']: r['observation title'] for r in rows}
    counted = defaultdict(set)
    for r in rows:
        d = r['decision (yes/no)'].strip()
        if d == 'yes' or (not d and r['proposed (Claude)'].strip() == 'yes'):
            counted[r['observation']].add(r['icd10cm'])
    by_parent, by_cat = defaultdict(lambda: defaultdict(set)), defaultdict(lambda: defaultdict(set))
    for obs, codes in counted.items():
        for c in codes:
            by_parent[obs][parent(c)].add(c)
            by_cat[obs][c[:3]].add(c)
    n = defaultdict(int)
    with open(out, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, delimiter='\t', lineterminator='\n')
        w.writerow(COLUMNS)
        for obs in sorted(counted):
            for c in billable:
                if (obs, c) in on:
                    continue
                if parent(c) in by_parent[obs]:
                    kind, beside = 'sibling', by_parent[obs][parent(c)]
                elif c[:3] in by_cat[obs]:
                    kind, beside = 'same category', by_cat[obs][c[:3]]
                else:
                    continue
                w.writerow([obs, titles[obs], c, names[c], kind, ' '.join(sorted(beside)[:5])])
                n[kind] += 1
            f.flush()
    print(f'{dict(n)} -> {out}', flush=True)


if __name__ == '__main__':
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    main(*sys.argv[1:])
