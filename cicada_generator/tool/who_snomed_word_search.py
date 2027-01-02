#!/usr/bin/env python3
"""Find SNOMED concepts by word that WHO mode's contraindication lists miss.

SNOMED files many conditions outside the tree their name suggests ("WHO 2007
HIV clinical stage 4" is not under HIV infection; "Myelodysplastic syndrome" is
under neither leukemia nor lymphoma), so who_observation_codes.json's roots
cannot be complete. This searches the words themselves on tx.fhir.org and lists
every active finding, situation, event or procedure that no severe observation
reaches, in lib/crosswalk/who_snomed_word_search.tsv. The decision column is
filled by a person: an observation number, two with a
comma, or "-" for none. The builder
(build_who_observation_codes.py) adds the decided codes and stops on a row with
no decision. A rerun keeps every decision and leaves new concepts undecided.

Usage: who_snomed_word_search.py
"""
import concurrent.futures
import csv
import json
import os
import sys
import urllib.parse
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_who_observation_codes as codes  # noqa: E402

CLINICAL = ('404684003', '243796009', '272379006')  # finding, situation, event
PROCEDURE = ('71388002',)
WORDS = {
    CLINICAL: [
        'human immunodeficiency virus', 'HIV', 'AIDS', 'leukemia', 'lymphoma',
        'myeloma', 'myelodysplastic', 'plasmacytoma', 'histiocytosis',
        'histiocytic sarcoma', 'mastocytosis', 'mast cell', 'Sezary',
        'mycosis fungoides', 'macroglobulinemia', 'heavy chain disease',
        'myeloid', 'myelofibrosis', 'lymphoproliferative', 'lymphomatoid',
        'plasma cell', 'dendritic cell', 'metastasis', 'metastatic',
        'secondary malignant', 'carcinomatosis', 'disseminated malignant',
        'immunodeficiency', 'immune deficiency', 'immunocompromised',
        'immunosuppress', 'agammaglobulinemia', 'hypogammaglobulinemia',
        'immune defect', 'immune dysregulation', 'hemophagocytic', 'DiGeorge',
        'graft versus host', 'graft-versus-host', 'Fanconi', 'transplant',
        'allograft', 'recipient', 'graft rejection', 'organ rejection',
        'chemotherapy', 'antineoplastic', 'cytotoxic', 'systemic steroid',
        'corticosteroid', 'steroid therapy', 'biologic', 'radiotherapy',
        'pancytopenia', 'agranulocytosis', 'myelosuppression',
        'long-term current use', 'long term current use', 'long-term drug',
        'chimeric antigen', 'methotrexate', 'kinase inhibitor',
        'lymphocyte deficiency', 'lymphocytopenia', 'lymphopenia',
        'hematopoietic neoplasm', 'hematologic neoplasm',
        'hematological malignancy', 'antibody deficiency', 'near-normal',
        'immunoglobulin deficiency', 'dyskeratosis congenita',
        'bone marrow depression', 'bone marrow failure', 'Shwachman'],
    PROCEDURE: [
        'immunosuppress', 'chemotherapy', 'antineoplastic', 'steroid therapy',
        'corticosteroid therapy', 'radiotherapy', 'radiation therapy',
        'brachytherapy', 'transplantation', 'transplant', 'allograft',
        'cytotoxic', 'biologic', 'chimeric antigen', 'conditioning regimen',
        'methotrexate', 'kinase inhibitor'],
}
# Read whole, whatever the name: 416608005 Drug therapy ("Infliximab therapy").
TREES = ('416608005',)
# Observations that already rule out live vaccines.
SEVERE = set('004 013 145 146 147 148 149 150 151 152 153 154 156 157 158 159 '
             '168 190 216 246'.split())


def search(word, root):
    out, total = {}, None
    while total is None or len(out) < total:
        url = 'https://tx.fhir.org/r4/ValueSet/$expand?' + urllib.parse.urlencode({
            'url': f'{codes.SCT}?fhir_vs=isa/{root}', 'filter': word,
            'count': codes.PAGE, 'offset': len(out)})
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
        sys.exit(f'{word} under {root}: {len(out)} of {total} read')
    return out


def main():
    jobs = [(w, r) for roots, words in WORDS.items()
            for w in words for r in roots]
    found = {}
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        for (word, root), hits in zip(
                jobs, pool.map(lambda j: search(*j), jobs)):
            print(word, root, len(hits), flush=True)
            found.update(hits)
    for root in TREES:
        tree = codes.expand(root)
        print(root, len(tree), flush=True)
        found.update(tree)
    mapped = codes.asserted()
    reached = {c for (obs, system), cs in mapped.items()
               if obs in SEVERE and system == codes.SCT for c in cs}
    rows = codes.read_rows()
    reached |= {c for r, c, _ in rows if r in reached}
    for by_system in codes.build(codes.load(), rows, mapped).values():
        reached |= set(by_system[codes.SCT])
    old = codes.read_words() if os.path.exists(codes.WORDS) else {}
    with open(codes.WORDS, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, delimiter='\t', lineterminator='\n')
        w.writerow(['code', 'display', 'decision'])
        new = 0
        for c, n in sorted(found.items(), key=lambda x: (x[1].lower(), x[0])):
            if c in old:
                w.writerow([c, n, old[c][1]])
            elif c not in reached:
                w.writerow([c, n, ''])
                new += 1
    print(len(found), 'found;', new, 'to decide', flush=True)


if __name__ == '__main__':
    main()
