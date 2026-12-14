"""RxNorm ingredients and what names them, from a UMLS release.

US Core binds AllergyIntolerance.code to RxNorm term types IN, PIN, MIN and BN
(VSAC 2.16.840.1.113762.1.4.1267.38, read 2026-12-13). A policy names the
ingredient (IN); an allergy record may carry its precise ingredient (PIN, a
salt), a multiple-ingredient concept (MIN) or a brand name (BN), so each IN is
expanded to those through MRREL.

MRREL rows read "second <rela> first" in UMLS's sense; measured 2026-12-13 on
neomycin (7299): the PIN 7300 neomycin sulfate, the MIN 106963 hydrocortisone /
neomycin and the BN 37462 synalar N each sit in column 5 with the IN in
column 1, under form_of, has_part and tradename_of. `check_direction` asserts
those pairs on every run.
"""
from collections import defaultdict

# RELA -> the term type of the concept that names the ingredient.
NAMING_RELAS = {'form_of': 'PIN', 'has_part': 'MIN', 'tradename_of': 'BN'}


def rxnorm_atoms(meta):
    """AUI -> (RXCUI, TTY), and RXCUI -> {TTY: name} for IN, PIN, MIN and BN."""
    aui, names = {}, defaultdict(dict)
    with open(f'{meta}/MRCONSO.RRF', encoding='utf-8') as f:
        for line in f:
            c = line.split('|')
            if c[11] != 'RXNORM' or c[12] not in ('IN', 'PIN', 'MIN', 'BN'):
                continue
            aui[c[7]] = (c[13], c[12])
            names[c[13]].setdefault(c[12], c[14])
    return aui, names


def naming_concepts(meta):
    """IN RXCUI -> {(RXCUI, TTY)} of the PIN, MIN and BN concepts that name it."""
    aui, names = rxnorm_atoms(meta)
    out = defaultdict(set)
    with open(f'{meta}/MRREL.RRF', encoding='utf-8') as f:
        for line in f:
            c = line.split('|')
            if c[10] != 'RXNORM' or c[7] not in NAMING_RELAS:
                continue
            first, second = aui.get(c[1]), aui.get(c[5])
            if not first or not second or first[1] != 'IN':
                continue
            if second[1] == NAMING_RELAS[c[7]]:
                out[first[0]].add(second)
    check_direction(out)
    return out, names


def check_direction(out):
    """Fail loudly if the neomycin pairs measured on 2026-12-13 are missing."""
    for pair in (('7300', 'PIN'), ('106963', 'MIN'), ('37462', 'BN')):
        if pair not in out.get('7299', set()):
            raise SystemExit(f'RxNorm {pair} does not name neomycin 7299: direction or load is wrong')
