#!/usr/bin/env python3
"""Rank published VSAC value sets against each CDSi observation's ICD-10-CM codes.

WHY. NLM's SNOMED CT to ICD-10-CM map misses ICD-10-CM codes that mean a CDSi
condition (2026-12-17: G71.01 Duchenne muscular dystrophy never reached 285
Neuromuscular disorders; Z68.30-Z68.39 never reached 204 Obesity). Reviewing
every code beside a counted one would be 2,299 to 9,615 pairs. The Value Set
Authority Center (VSAC) already publishes curated ICD-10-CM lists, many by
CMS, CDC and measure stewards. Both figures, and the check that seven known gap
codes (G71.01, Z68.30, D57.01, D57.42, K75.81, E13.22, I25.111) each sit in a
matching list, came from inline runs on 2026-12-17 that were not kept. This tool finds, for each observation, the value sets that agree best
with what is already reviewed, so a person can pick the right list per
condition (Grey, 2026-12-17: "yes" to the VSAC-first plan). Picking is a
judgment and is recorded in observation_map_policy.json, not made here.

For each observation it scores every value set holding ICD-10-CM codes:
  hit      = value-set codes the map already counts for the observation;
  refused  = value-set codes the review sheet decided no for the observation;
  recall   = hit / codes counted;
  agree    = hit / (hit + refused), the share of reviewed codes it gets right;
  new      = value-set codes neither counted nor on the sheet.
Rows are written for every value set with hit >= 1, best recall first,
flushed as they go.

Input is the us.nlm.vsac FHIR package (expansions dated 2025-05 in 0.24.0,
so ICD-10-CM codes new in FY2026 or FY2027 are absent from it).

Usage: vsac_candidates.py <vsac package dir> <ConceptMap.json> <CROSSWALK-REVIEW.tsv> <out.tsv>
"""
import csv
import glob
import json
import sys
from collections import defaultdict

ICD = 'http://hl7.org/fhir/sid/icd-10-cm'


def value_sets(package_dir):
    """Every value set with ICD-10-CM codes: id -> (title, publisher, purpose, codes)."""
    out = {}
    for path in sorted(glob.glob(f'{package_dir}/ValueSet-*.json')):
        with open(path, encoding='utf-8') as f:
            v = json.load(f)
        codes = set()
        for inc in v.get('compose', {}).get('include', []):
            if inc.get('system') == ICD:
                codes |= {c['code'] for c in inc.get('concept', [])}
        for e in v.get('expansion', {}).get('contains', []):
            if e.get('system') == ICD:
                codes.add(e['code'])
        if codes:
            out[v['id']] = (v.get('title') or v.get('name') or '', v.get('publisher') or '',
                            (v.get('purpose') or '').replace('\t', ' ').replace('\n', ' '), codes)
    return out


def counted(concept_map):
    """observation -> ICD-10-CM codes the map asserts (equivalent or wider)."""
    with open(concept_map, encoding='utf-8') as f:
        cm = json.load(f)
    out = defaultdict(set)
    for g in cm['group']:
        if g.get('source') != ICD:
            continue
        for e in g['element']:
            for t in e.get('target', []):
                if t.get('equivalence') in ('equivalent', 'wider'):
                    out[t['code']].add(e['code'])
    return out


def main(package_dir, concept_map, sheet, out_path):
    sets = value_sets(package_dir)
    yes = counted(concept_map)
    with open(sheet, encoding='utf-8', newline='') as f:
        rows = list(csv.DictReader(f, delimiter='\t'))
    no = defaultdict(set)
    asked = defaultdict(set)
    titles = {}
    for r in rows:
        asked[r['observation']].add(r['icd10cm'])
        titles[r['observation']] = r['observation title']
        if r['decision (yes/no)'].strip() == 'no':
            no[r['observation']].add(r['icd10cm'])
    print(f'{len(sets)} value sets with ICD-10-CM codes; {len(yes)} observations counted',
          flush=True)
    with open(out_path, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, delimiter='\t', lineterminator='\n')
        w.writerow(['observation', 'observation title', 'counted', 'value set', 'title',
                    'publisher', 'size', 'hit', 'refused', 'recall', 'agree', 'new',
                    'new examples', 'purpose'])
        for obs in sorted(yes):
            mine = yes[obs]
            scored = []
            for vid, (title, pub, purpose, codes) in sets.items():
                hit = len(codes & mine)
                if not hit:
                    continue
                refused = len(codes & no[obs])
                new = sorted(codes - mine - asked[obs])
                scored.append((hit / len(mine), hit / (hit + refused), vid, title, pub, len(codes),
                               hit, refused, new, purpose))
            scored.sort(key=lambda s: (-s[0], -s[1], s[5]))
            for recall, agree, vid, title, pub, size, hit, refused, new, purpose in scored:
                w.writerow([obs, titles.get(obs, ''), len(mine), vid, title, pub, size, hit,
                            refused, f'{recall:.2f}', f'{agree:.2f}', len(new),
                            ' '.join(new[:12]), purpose[:300]])
            f.flush()


if __name__ == '__main__':
    if len(sys.argv) != 5:
        raise SystemExit(__doc__)
    main(*sys.argv[1:5])
