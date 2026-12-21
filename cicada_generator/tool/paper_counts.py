"""Counts the paper quotes from the two chart-code review sheets.

Usage (from the repo root):
    python3 cicada_generator/tool/paper_counts.py > cicada_generator/results/paper_counts.txt

For each sheet: pairs, distinct codes, distinct observations, yes/no, who
decided (OpenEvidence or Claude alone), and how often the decision differs
from Claude's first-pass proposal (only rows that have a proposal).
"""

import collections
import csv
import sys

SHEETS = [
    ('ICD-10-CM', 'CROSSWALK-REVIEW.tsv', 'icd10cm'),
    ('SNOMED CT subtypes', 'SNOMED-SUBTYPE-REVIEW.tsv', 'snomed'),
]


def who(decided_by: str) -> str:
    if decided_by.startswith('OpenEvidence'):
        return 'OpenEvidence'
    if decided_by.startswith('Claude'):
        return 'Claude alone'
    return 'other: ' + decided_by[:40]


def main() -> int:
    for label, path, code_col in SHEETS:
        with open(path, newline='') as f:
            rows = list(csv.DictReader(f, delimiter='\t'))
        print(f'== {label} ({path})', flush=True)
        print(f'pairs {len(rows)}', flush=True)
        print(f'codes {len({r[code_col] for r in rows})}', flush=True)
        print(f'observations {len({r["observation"] for r in rows})}', flush=True)
        dec = collections.Counter(r['decision (yes/no)'] for r in rows)
        print(f'decision {dict(sorted(dec.items()))}', flush=True)
        by = collections.Counter(
            (who(r['decided by']), r['decision (yes/no)']) for r in rows)
        for k in sorted(by):
            print(f'decided by {k[0]}: {k[1]} {by[k]}', flush=True)
        oe_yes_codes = {r[code_col] for r in rows if r['decision (yes/no)'] == 'yes'}
        print(f'codes with at least one yes {len(oe_yes_codes)}', flush=True)
        changed = collections.Counter()
        proposed = 0
        for r in rows:
            p = r['proposed (Claude)'].strip()
            d = r['decision (yes/no)'].strip()
            if p not in ('yes', 'no') or not who(r['decided by']) == 'OpenEvidence':
                continue
            proposed += 1
            if p != d:
                changed[f'{p}->{d}'] += 1
        print(f'OpenEvidence rows with a yes/no proposal {proposed}', flush=True)
        print(f'OpenEvidence changed the proposal {sum(changed.values())} '
              f'{dict(sorted(changed.items()))}', flush=True)
    return 0


if __name__ == '__main__':
    sys.exit(main())
