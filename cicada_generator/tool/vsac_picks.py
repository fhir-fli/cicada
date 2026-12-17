#!/usr/bin/env python3
"""Read crosswalk/vsac_picks.json: ICD-10-CM codes that published VSAC lists add.

WHY. NLM's SNOMED CT to ICD-10-CM map misses codes that mean a CDSi condition
(G71.01 Duchenne never reached 285). vsac_picks.json names, per observation,
the published Value Set Authority Center lists whose title is the condition
(chosen with vsac_candidates.py), and the part of each list that can mean it.
write_review_sheet.py puts every code they add on the review sheet for
OpenEvidence; a list is evidence, never a decision.

Run alone it prints what each observation's lists add.

Usage: vsac_picks.py <vsac_picks.json> <vsac package dir> <META dir>
"""
import json
import re
import sys
from pathlib import Path

ICD = 'http://hl7.org/fhir/sid/icd-10-cm'
WHY = 'in a published code list (NLM Value Set Authority Center): '


def list_codes(package_dir, oid):
    """(title, publisher, ICD-10-CM codes) of one value set; stops if it is missing or empty."""
    path = Path(package_dir) / f'ValueSet-{oid}.json'
    if not path.exists():
        raise SystemExit(f'vsac_picks: {oid} is not in {package_dir}')
    with open(path, encoding='utf-8') as f:
        v = json.load(f)
    codes = {e['code'] for e in v.get('expansion', {}).get('contains', []) if e.get('system') == ICD}
    for inc in v.get('compose', {}).get('include', []):
        if inc.get('system') == ICD:
            codes |= {c['code'] for c in inc.get('concept', [])}
    if not codes:
        raise SystemExit(f'vsac_picks: {oid} holds no ICD-10-CM code')
    return v.get('title') or v.get('name') or oid, v.get('publisher') or '', codes


def picked(picks_path, package_dir, icd_names):
    """{(observation, code): reason} for every code a picked list adds, within its filters.

    icd_names is {code: name} for the ICD-10-CM release in use; a list code not
    in it (retired, or new after that release) is left out and counted.
    """
    with open(picks_path, encoding='utf-8') as f:
        picks = json.load(f)
    package = Path(package_dir)
    if not (package / 'package.json').exists():
        raise SystemExit(f'vsac_picks: no package at {package_dir}')
    with open(package / 'package.json', encoding='utf-8') as f:
        meta = json.load(f)
    if f"{meta['name']}#{meta['version']}" != picks['package']:
        raise SystemExit(f"vsac_picks: picks are for {picks['package']}, package is "
                         f"{meta['name']}#{meta['version']}")
    # Billable codes only, as for every other row the sheet derives: a code
    # with a longer code under it is a heading.
    heads = {c[:k] for c in icd_names for k in range(3, len(c))}
    out, outside = {}, 0
    for obs, pick in picks['observations'].items():
        include = tuple(pick.get('include_codes', ()))
        exclude = tuple(pick.get('exclude_codes', ()))
        include_names = re.compile(pick['include_names'], re.I) if 'include_names' in pick else None
        exclude_names = re.compile(pick['exclude_names'], re.I) if 'exclude_names' in pick else None
        for oid in pick['lists']:
            title, publisher, codes = list_codes(package_dir, oid)
            for code in sorted(codes):
                if code not in icd_names:
                    outside += 1
                    continue
                if code in heads:
                    continue
                name = icd_names[code]
                if include and not code.startswith(include):
                    continue
                if exclude and code.startswith(exclude):
                    continue
                if include_names and not include_names.search(name):
                    continue
                if exclude_names and exclude_names.search(name):
                    continue
                where = f'"{title}" ({publisher})'
                key = (obs, code)
                out[key] = f'{out[key]}; {where}' if key in out else WHY + where
    print(f'vsac_picks: {len(out)} (observation, code) pairs from {picks["package"]}; '
          f'{outside} list codes not in this ICD-10-CM release', flush=True)
    return out


def proposals(picks_path):
    """Claude's first-pass answers that differ from the default yes, in file order."""
    with open(picks_path, encoding='utf-8') as f:
        rules = json.load(f).get('proposals', [])
    for r in rules:
        if not r.get('why') or r.get('proposed') not in ('yes', 'no'):
            raise SystemExit(f'vsac_picks proposal needs proposed yes/no and why: {r}')
    return rules


def propose(rules, key, name, why_listed):
    """The sheet's proposal columns for one listed code: the first matching rule, else yes.

    A rule matches on observation and on a code prefix (codes) and a name
    pattern (names), each when given; with neither it matches nothing. A rule with decided_by
    names an earlier OpenEvidence ruling and also sets the decision.
    """
    obs, code = key
    for r in rules:
        if r['observation'] != obs:
            continue
        if 'codes' not in r and 'names' not in r:
            continue
        by_code = 'codes' not in r or code.startswith(tuple(r['codes']))
        by_name = 'names' not in r or re.search(r['names'], name, re.I)
        if by_code and by_name:
            out = {'proposed (Claude)': r['proposed'], 'unsure': 'unsure' if r.get('unsure') else '',
                   'why proposed': r['why']}
            if r.get('decided_by'):
                # An OpenEvidence ruling that already covers the code: written
                # decided, so it is not asked again.
                out.update({'decision (yes/no)': r['proposed'], 'decided by': r['decided_by']})
            return out
    return {'proposed (Claude)': 'yes', 'unsure': '',
            'why proposed': 'a published code list for this condition holds the code: '
            + why_listed.removeprefix(WHY)}


if __name__ == '__main__':
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import umls_snomed  # noqa: E402
    for (o, c), why in sorted(picked(sys.argv[1], sys.argv[2], umls_snomed.icd10cm_codes(sys.argv[3])).items()):
        print(o, c, why, flush=True)
