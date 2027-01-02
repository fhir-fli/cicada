#!/usr/bin/env python3
"""Rewrite the contraindication table at the end of WHO-DATA-AUDIT.md from
lib/generated_files/who/*.json, so the document says what the data holds."""
import glob
import json
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
DOC = os.path.join(ROOT, 'WHO-DATA-AUDIT.md')
HEAD = '| Antigen | Vaccines | Observations | Source |\n| --- | --- | --- | --- |\n'


def main():
    rows = []
    pattern = os.path.join(
        ROOT, 'cicada_generator', 'lib', 'generated_files', 'who', '*.json')
    for path in sorted(glob.glob(pattern)):
        name = os.path.splitext(os.path.basename(path))[0]
        if name == 'schedule_supporting_data':
            continue
        with open(path, encoding='utf-8') as f:
            held = json.load(f).get('contraindications') or {}
        groups = {}
        for c in (held.get('vaccineGroup') or {}).get('contraindication', []):
            key = ('all', c.get('contraindicationGuidance', ''))
            groups.setdefault(key, []).append(
                f"{c['observationTitle']} ({c['observationCode']})")
        for c in (held.get('vaccine') or {}).get('contraindication', []):
            cvx = ', '.join(v['cvx'] for v in c['contraindicatedVaccine'])
            key = (f'CVX {cvx}', c.get('contraindicationGuidance', ''))
            groups.setdefault(key, []).append(c['observationCode'])
        for (vaccines, source), codes in groups.items():
            sep = '; ' if vaccines == 'all' else ', '
            rows.append(f'| {name} | {vaccines} | {sep.join(codes)} | {source} |')
    with open(DOC, encoding='utf-8') as f:
        text = f.read()
    if text.count(HEAD) != 1:
        raise SystemExit('table header not found once')
    with open(DOC, 'w', encoding='utf-8') as f:
        f.write(text[:text.index(HEAD)] + HEAD + '\n'.join(rows) + '\n')
    print(len(rows), 'rows')


if __name__ == '__main__':
    main()
