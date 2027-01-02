#!/usr/bin/env python3
"""Write cicada/lib/generated_files/who/who_observation_codes.dart.

The chart codes of the WHO-only observations defined in
lib/crosswalk/who_observation_codes.json. With --fetch the SNOMED subtypes are
read again from tx.fhir.org into lib/crosswalk/who_snomed_subtypes.tsv (a read
short of the server's own total stops the build); without it that file is used.

Usage: build_who_observation_codes.py [--fetch]

Concepts outside every root, found by word and decided one by one, come from
lib/crosswalk/who_snomed_word_search.tsv (who_snomed_word_search.py).

The codes that result are also written, with names, to
lib/crosswalk/who_observation_codes.tsv, so they can be read.
"""
import csv
import json
import os
import re
import sys
import urllib.parse
import urllib.request

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
CROSS = os.path.join(ROOT, 'cicada_generator', 'lib', 'crosswalk')
DEFS = os.path.join(CROSS, 'who_observation_codes.json')
SUBTYPES = os.path.join(CROSS, 'who_snomed_subtypes.tsv')
MAP = os.path.join(CROSS, 'ConceptMap-cdsi-observations.json')
LISTED = os.path.join(CROSS, 'who_observation_codes.tsv')
WORDS = os.path.join(CROSS, 'who_snomed_word_search.tsv')
CLOSURE = os.path.join(CROSS, 'snomed_closure.tsv')
OUT = os.path.join(
    ROOT, 'cicada', 'lib', 'generated_files', 'who',
    'who_observation_codes.dart')
ICD = 'http://hl7.org/fhir/sid/icd-10-cm'
SCT = 'http://snomed.info/sct'
CDC = 'urn:oid:2.16.840.1.114222.4.5.274'
SYSTEMS = (ICD, SCT, CDC)
# The US Edition, which holds every international concept and its own (chart
# codes such as 122951000119108 Lymphoid leukemia in relapse).
EDITION = f'{SCT}/731000124108'
PAGE = 1000


TAG = re.compile(r' \((disorder|finding|situation|event|procedure|'
                 r'regime/therapy|morphologic abnormality)\)$')


def expand(root, word=None):
    """Every concept under root, root included, in the US Edition, or those
    that hold word. A concept of the International Edition keeps its name
    there, which the patterns are written for; the US Edition's own names add
    a tag such as "(disorder)"."""
    names = expand_edition(EDITION, root, word)
    names.update(expand_edition(SCT, root, word))
    return {c: TAG.sub('', n) for c, n in names.items()}


def expand_edition(edition, root, word):
    out = {}
    total = None
    while total is None or len(out) < total:
        url = 'https://tx.fhir.org/r4/ValueSet/$expand?' + urllib.parse.urlencode({
            'url': f'{edition}?fhir_vs=isa/{root}',
            **({'filter': word} if word else {}),
            'count': PAGE, 'offset': len(out)})
        request = urllib.request.Request(
            url, headers={'Accept': 'application/fhir+json'})
        with urllib.request.urlopen(request, timeout=90) as reply:
            e = json.load(reply)['expansion']
        total = e.get('total', len(e.get('contains', [])))
        page = {c['code']: c['display'] for c in e.get('contains', [])}
        if not set(page) - set(out):
            break
        out.update(page)
    if len(out) != total:
        sys.exit(f'{root} {word or ""}: {len(out)} of {total} read')
    return out


def fetch(defs):
    with open(SUBTYPES, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, delimiter='\t', lineterminator='\n')
        w.writerow(['root', 'code', 'display'])
        alone = {c for d in defs.values() for c in d.get('snomed_codes', [])}
        for root in sorted(alone | {
                r for d in defs.values() for r in d['snomed_roots']}):
            found = expand(root)
            if root not in found:
                sys.exit(f'{root}: not in the server\'s release')
            print(root, len(found), flush=True)
            for code, display in sorted(found.items()):
                w.writerow([root, code, display])
            f.flush()


def asserted():
    """(observation, system) -> {code: display} from the reviewed map."""
    out = {}
    with open(MAP, encoding='utf-8') as f:
        groups = json.load(f)['group']
    for g in groups:
        for e in g['element']:
            for t in e['target']:
                if t['equivalence'] in ('equivalent', 'wider'):
                    out.setdefault((t['code'], g['source']), {})[e['code']] = (
                        e.get('display', ''))
    return out


def read_defs():
    with open(DEFS, encoding='utf-8') as f:
        return json.load(f)


def load():
    """The definitions, with MILD and DROP in their patterns filled in."""
    raw = read_defs()
    mild = f"(?!.*({raw['_mild_not']})).*({raw['_mild']})"
    defs = {k: v for k, v in raw.items() if not k.startswith('_')}
    for d in defs.values():
        for key in ('keep_display', 'exclude_display'):
            if key in d:
                d[key] = d[key].replace('MILD', f'^{mild}').replace(
                    'DROP', f"({raw['_drop']})")
    return defs


def read_rows():
    """(root, code, display) for every subtype known."""
    with open(SUBTYPES, encoding='utf-8', newline='') as f:
        rows = [(r['root'], r['code'], r['display'])
                for r in csv.DictReader(f, delimiter='\t')]
    # CDC mode's closure keeps retired concepts no server lists any more
    # (420403001 Pneumocystosis with AIDS).
    with open(CLOSURE, encoding='utf-8', newline='') as f:
        rows += [(r['ancestor'], r['descendant'], r['display'])
                 for r in csv.DictReader(f, delimiter='\t')]
    return rows


def read_words():
    """code -> (display, decision) from the word search."""
    with open(WORDS, encoding='utf-8', newline='') as f:
        return {r['code']: (r['display'], r['decision'])
                for r in csv.DictReader(f, delimiter='\t')}


def add_words(out, words):
    """Put each decided concept under its observation."""
    for code, (display, decision) in words.items():
        if decision == '-':
            continue
        for obs in decision.split(','):
            if obs not in out:
                sys.exit(f'{code} {display}: decision "{decision}" is no '
                         'listed observation')
            out[obs][SCT][code] = display


def build(defs, rows, mapped):
    """observation -> {system: {code: display}}."""
    never = re.compile('(?!)')
    out = {}
    for obs, d in defs.items():
        icd = {c: '' for c in d.get('icd10cm', [])}
        for source in d.get('from_observations', []):
            icd.update(mapped.get((source, ICD), {}))
        for prefix in d.get('icd10cm_prefixes_of_198', []):
            found = {c: n for c, n in mapped[('198', ICD)].items()
                     if c.startswith(prefix)}
            if not found:
                sys.exit(f'{obs}: no code of 198 starts {prefix}')
            icd.update(found)
        root_drop = {r: re.compile(p, re.I)
                     for r, p in d.get('root_exclude', {}).items()}
        sct = {c: n for r, c, n in rows if r in d['snomed_roots']
               and not root_drop.get(r, never).search(n)}
        for c in d.get('snomed_codes', []):
            names = [n for r, k, n in rows if k == c]
            if not names:
                sys.exit(f'{obs}: {c} has no name; run with --fetch')
            sct[c] = names[0]
        skip = tuple(d.get('exclude_icd10cm_prefixes', []))
        drop = re.compile(d.get('exclude_display', '(?!)'), re.I)
        keep = re.compile(d.get('keep_display', ''), re.I)
        out[obs] = {
            ICD: {c: n for c, n in icd.items()
                  if not (skip and c.startswith(skip)) and not drop.search(n)},
            SCT: {c: n for c, n in sct.items()
                  if keep.search(n) and not drop.search(n)
                  or c in d.get('snomed_codes', [])},
            CDC: {c: '' for c in d.get('cdcphinvs', [])},
        }
    for obs, d in defs.items():
        # A code named here one by one stays, whatever else carries it.
        named = {*d.get('icd10cm', []), *d.get('snomed_codes', [])}
        for other in d.get('minus_observations', []):
            for system in SYSTEMS:
                for c in out.get(other, {}).get(system, {}) | mapped.get(
                        (other, system), {}):
                    if c not in named:
                        out[obs][system].pop(c, None)
    return out


def lasting(codes, rows, mapped):
    """{system: {code: display}}: HIV and the primary immunodeficiencies.

    An end date on one closes the record, not the disease
    (who_observation_codes.json, _lasting).
    """
    raw = read_defs()
    rule = raw['_lasting']
    not_ = re.compile(
        rule['exclude_display'].replace('DROP', raw['_drop']), re.I)
    out = {ICD: {}, SCT: {}, CDC: {}}
    for system in (ICD, SCT):
        for obs in rule['observations']:
            out[system].update(mapped.get((obs, system), {}))
            out[system].update(codes.get(obs, {}).get(system, {}))
    roots = {*rule['snomed_roots'], *out[SCT]}
    out[SCT].update({c: n for r, c, n in rows if r in roots})
    out[ICD].update({c: n for c, n in codes['1074'][ICD].items()
                     if c.startswith(tuple(rule['icd10cm_prefixes_of_1074']))})
    out[ICD].update({c: '' for c in rule['icd10cm']})
    for by in out.values():
        for c in [c for c, n in by.items()
                  if not_.search(n) or c in rule['exclude_codes']]:
            del by[c]
    known = {c: n for o in codes for c, n in codes[o][SCT].items()}
    for (_, system), by in mapped.items():
        if system == SCT:
            known.update(by)
    known.update({c: n for _, c, n in rows})
    for c in rule['snomed_also']:
        if c not in known:
            sys.exit(f'_lasting snomed_also {c} reaches no observation')
        out[SCT][c] = known[c]
    return out


def main():
    defs = load()
    if '--fetch' in sys.argv:
        fetch(defs)
    rows, mapped = read_rows(), asserted()
    codes = build(defs, rows, mapped)
    add_words(codes, read_words())
    last = lasting(codes, rows, mapped)
    with open(LISTED, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, delimiter='\t', lineterminator='\n')
        w.writerow(['observation', 'title', 'system', 'code', 'display'])
        for obs in sorted(codes):
            for system in SYSTEMS:
                for c, n in sorted(codes[obs][system].items()):
                    w.writerow([obs, defs[obs]['title'], system, c, n])
        for system in SYSTEMS:
            for c, n in sorted(last[system].items()):
                w.writerow(['lasting', 'An end date does not end it',
                            system, c, n])
    lines = [
        '// GENERATED by cicada_generator/tool/build_who_observation_codes.py',
        '// from crosswalk/who_observation_codes.json -- do not edit.',
        '//',
        '// System -> code -> observations WHO mode adds to the reviewed map.',
        'const Map<String, Map<String, List<String>>> whoObservationCodes = {',
    ]
    for system in SYSTEMS:
        by = {}
        for obs in sorted(codes):
            for c in codes[obs][system]:
                by.setdefault(c, []).append(obs)
        lines.append(f"  '{system}': {{")
        for c in sorted(by):
            lines.append(f"    '{c}': [{', '.join(repr(o) for o in by[c])}],")
        lines.append('  },')
    lines += [
        '};',
        '',
        '// HIV and the primary immunodeficiencies: an end date on the record',
        '// does not end them.',
        'const Map<String, Set<String>> whoLastingCodes = {',
    ]
    for system in SYSTEMS:
        if last[system]:
            lines.append(f"  '{system}': {{")
            lines += [f"    '{c}'," for c in sorted(last[system])]
            lines.append('  },')
    lines.append('};')
    with open(OUT, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines) + '\n')
    for obs in sorted(codes):
        print(obs, {s[-12:]: len(c) for s, c in codes[obs].items()},
              flush=True)
    print('lasting', {s[-12:]: len(c) for s, c in last.items()}, flush=True)


if __name__ == '__main__':
    main()
