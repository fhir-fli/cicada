#!/usr/bin/env python3
"""Write crosswalk/icd10cm_<release>.tsv: billable ICD-10-CM codes a CMS release
adds to, or retires from, the release UMLS holds.

WHY. Code names and the billable list come from UMLS (MRCONSO SAB ICD10CM).
Grey's 2025AB holds FY2026, so the 190 billable codes FY2027 added (I42.00,
I42.01, I49.81 Brugada syndrome, ...) reached nothing. FY2027 also retired 30
codes, 15 of them turned into headings (I42.0, I42.8, I49.8, D69.1 were counted
yes; they keep counting, for older charts). This is the yearly step the 2026-12-17 final scope names: the new
codes go through the same neighbour rule (release_census.py), and the sheet
writer takes their names from this file.

Input: CMS's "Code Descriptions in Tabular Order" file icd10cm_codes_<year>.txt
(fixed width: code in columns 1-7 without the dot, name from column 9). FY2027:
icd10cm_codes_2027.txt dated 2026-06-01, in CMS's 2027 code descriptions zip.

Usage: icd10cm_release.py <icd10cm_codes_YYYY.txt> <META dir> <release label> <out.tsv>
Columns: icd10cm, name, change (added | retired), release.
"""
import csv
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import umls_snomed  # noqa: E402
from derive_icd10_observation_rows import billable_codes  # noqa: E402


def dotted(code):
    return code if len(code) <= 3 else f'{code[:3]}.{code[3:]}'


def cms_codes(path):
    codes = {}
    with open(path, encoding='latin-1') as f:
        for line in f:
            code = line[:7].strip()
            if code:
                codes[dotted(code)] = line[8:].strip()
    return codes


def main(cms_path, meta, release, out):
    cms = cms_codes(cms_path)
    umls = umls_snomed.icd10cm_codes(meta)
    billable = billable_codes(umls)
    added = sorted(set(cms) - billable)
    retired = sorted(billable - set(cms))
    with open(out, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, delimiter='\t', lineterminator='\n')
        w.writerow(['icd10cm', 'name', 'change', 'release'])
        for c in added:
            w.writerow([c, cms[c], 'added', release])
        for c in retired:
            w.writerow([c, umls[c], 'retired', release])
    print(f'{len(cms)} billable in {release}; {len(billable)} in UMLS; '
          f'{len(added)} added, {len(retired)} retired -> {out}', flush=True)


if __name__ == '__main__':
    if len(sys.argv) != 5:
        raise SystemExit(__doc__)
    main(*sys.argv[1:])
