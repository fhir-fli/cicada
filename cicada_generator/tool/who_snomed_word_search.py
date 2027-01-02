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
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_who_observation_codes as codes  # noqa: E402
import umls_snomed  # noqa: E402

UMLS = '/home/grey/dev/graiai/2025AB/META'

CLINICAL = ('404684003', '243796009', '272379006')  # finding, situation, event
PROCEDURE = ('71388002',)
# Immunosuppressive drugs, for "Administration of tocilizumab" and the like.
DRUGS = (
    'abatacept abrocitinib adalimumab alemtuzumab anakinra anifrolumab '
    'antithymocyte avacopan azathioprine baricitinib basiliximab belatacept '
    'belimumab canakinumab certolizumab cladribine cyclophosphamide '
    'cyclosporin ciclosporin daclizumab eculizumab etanercept everolimus '
    'fingolimod golimumab guselkumab infliximab ixekizumab leflunomide '
    'lenalidomide mercaptopurine mycophenolate natalizumab ocrelizumab '
    'ofatumumab pomalidomide risankizumab rituximab ruxolitinib sarilumab '
    'secukinumab siltuximab sirolimus tacrolimus teriflunomide thalidomide '
    'tioguanine tocilizumab tofacitinib upadacitinib ustekinumab vedolizumab '
    'voclosporin').split()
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
        'bone marrow depression', 'bone marrow failure', 'Shwachman',
        'thymoma', 'thymus', 'thymic', 'Pneumocystis', 'aplastic anemia',
        'effector cell', 'interleukin', 'immunomodulator', 'hydroxyurea',
        'in relapse', 'stage III', 'stage IV', 'stage 4', *DRUGS],
    PROCEDURE: [
        'immunosuppress', 'chemotherapy', 'antineoplastic', 'steroid therapy',
        'corticosteroid therapy', 'radiotherapy', 'radiation therapy',
        'brachytherapy', 'transplantation', 'transplant', 'allograft',
        'cytotoxic', 'biologic', 'chimeric antigen', 'conditioning regimen',
        'methotrexate', 'kinase inhibitor', 'stem cell', 'effector cell',
        'interleukin', 'immunomodulator', 'hydroxyurea', *DRUGS],
}
# Read whole, whatever the name: 416608005 Drug therapy ("Infliximab therapy").
TREES = ('416608005',)
# Observations that already rule out live vaccines.
SEVERE = set('004 013 145 146 147 148 149 150 151 152 153 154 156 157 158 159 '
             '168 190 216 246'.split())


def from_nlm_map():
    """SNOMED concepts NLM maps to an ICD-10-CM code that rules out a live
    vaccine: a second route to what the words miss (UMLS, umls_snomed.py)."""
    mapped = codes.asserted()
    severe = {c for (obs, system), cs in mapped.items()
              if obs in SEVERE and system == codes.ICD for c in cs}
    for by_system in codes.build(
            codes.load(), codes.read_rows(), mapped).values():
        severe |= set(by_system[codes.ICD])
    aui_code, names = umls_snomed.snomed_atoms(UMLS)
    out = {}
    for icd, sources in umls_snomed.nlm_icd10cm_sources(UMLS).items():
        if icd in severe:
            out.update({c: codes.TAG.sub('', names[c])
                        for c in sources if c in names})
    print('NLM map', len(out), flush=True)
    return out


def main():
    jobs = [(w, r) for roots, words in WORDS.items()
            for w in words for r in roots]
    found = {}
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        for (word, root), hits in zip(
                jobs, pool.map(lambda j: codes.expand(j[1], j[0]), jobs)):
            print(word, root, len(hits), flush=True)
            found.update(hits)
    for root in TREES:
        tree = codes.expand(root)
        print(root, len(tree), flush=True)
        found.update(tree)
    found = {**from_nlm_map(), **found}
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
