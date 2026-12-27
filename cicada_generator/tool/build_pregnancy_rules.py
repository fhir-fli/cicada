#!/usr/bin/env python3
"""Write the table the engine uses to end a pregnancy (CDSi observation 007).

WHY. Until 2026-12-19 a pregnancy Condition with no abatement, or still marked
active, counted for ever: Tdap and RSV vaccine stayed recommended and MMR,
varicella, live influenza and HPV vaccine stayed blocked years after delivery.
OpenEvidence 2026-12-19 (cicada CLAUDE.md, "policy answer"): a pregnancy code
counts no longer than 42 weeks of gestation, from the code's date plus the
weeks left to 42, W being the lowest gestational age the code allows:
  - Z3A.08-Z3A.42: W is the week stated; Z3A.00 and Z3A.01: 0; Z3A.49 (over 42
    weeks): a short grace, GRACE_WEEKS here (a design choice OpenEvidence left
    open).
  - a trimester in the title: first 0, second 14, third 28.
  - O00 "without intrauterine pregnancy", O01, O02, O03: a short window,
    SHORT_WEEKS (about 6 weeks, OpenEvidence's suggested design choice).
  - everything else (O00 "with intrauterine pregnancy", O07, the continuing
    pregnancy codes): 42 weeks.
A later delivery, postpartum or pregnancy-loss code ends it on its date
(END_PREFIXES); none of those is itself a pregnancy code except the short ones.

The end codes are not only ICD-10-CM (Grey 2026-12-19, "yes": a delivery
recorded in SNOMED CT or as a procedure ended nothing). The same rule, read in
every code system a chart uses for a birth or a loss:
  - SNOMED CT: every subtype (UMLS isa, the release's US Edition) of
    SNOMED_END_ROOTS, less any concept that itself asserts Pregnant (vanishing
    twin syndrome sits under miscarriage and the pregnancy continues);
  - CPT: CPT_END, the delivery, postpartum-care and abortion codes (antepartum
    care, external version, multifetal reduction and cerclage removal left out:
    the pregnancy continues), each checked against the release's CPT names;
  - ICD-10-PCS: PCS_END_PREFIXES, abortion (10A0), extraction of products of
    conception (10D0) and of retained products (10D1), delivery (10E0); ectopic
    extraction (10D2) is left out, it does not end an intrauterine pregnancy.

Reads the review sheet's decided-yes 007 rows (the codes that assert Pregnant)
and their names, UMLS for SNOMED CT subtypes and CPT names, and the ConceptMap
for the SNOMED CT codes that assert Pregnant.
Usage: build_pregnancy_rules.py <CROSSWALK-REVIEW.tsv> <UMLS META> <ConceptMap.json> <out.dart>
"""
import csv
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import umls_snomed  # noqa: E402

OBS = '007'
FULL_WEEKS = 42
SHORT_WEEKS = 6
GRACE_WEEKS = 2
SHORT_PREFIXES = ('O01', 'O02', 'O03')
# Delivery and postpartum (OpenEvidence named O80, O82, Z37.-, Z39.-) and
# pregnancy loss (O01-O03 end an intrauterine pregnancy; O04 and O08 are
# complications following an ended pregnancy, "an end marker, not pregnant").
END_PREFIXES = ('O01', 'O02', 'O03', 'O04', 'O08', 'O80', 'O82', 'Z37', 'Z39')
TRIMESTER_WEEKS = {'first': 0, 'second': 14, 'third': 28}
SNOMED_END_ROOTS = {
    '236973005': 'Delivery procedure (procedure)',
    '11466000': 'Cesarean section (procedure)',
    '289256000': 'Mother delivered (finding)',
    '86569001': 'Postpartum state (finding)',
    '281050002': 'Livebirth (finding)',
    '237364002': 'Stillbirth (finding)',
    '17369002': 'Miscarriage (disorder)',
    '57797005': 'Induced termination of pregnancy (disorder)',
    '386639001': 'Termination of pregnancy (procedure)',
    '236883005': 'Evacuation of retained product of conception (procedure)',
    '417044008': 'Hydatidiform mole, benign (disorder)',
}
# CPT 2025 (UMLS 2025AB), maternity care and delivery 59000-59899 and
# obstetric anesthesia 01958-01969, read whole: delivery (594xx, 595xx, 596xx),
# postpartum care (59430, 0503F, postpartum curettage 59160), abortion and
# molar evacuation (59100, 598xx), anesthesia for delivery or abortion.
CPT_END = ['01960', '01961', '01962', '01963', '01965', '01966', '01967', '01968', '01969',
           '0503F', '59100', '59160',
           '59400', '59409', '59410', '59414', '59430', '59510', '59514', '59515', '59525',
           '59610', '59612', '59614', '59618', '59620', '59622', '59812', '59820', '59821',
           '59830', '59840', '59841', '59850', '59851', '59852', '59855', '59856', '59857',
           '59870']
PCS_END_PREFIXES = ('10A0', '10D0', '10D1', '10E0')
# Subtrees under the roots where the pregnancy may continue (review
# 2026-12-19): a tubal ectopic miscarriage in a heterotopic pregnancy, a
# recurrent-miscarriage diagnosis made early in the next pregnancy, and one
# live birth from a multiple pregnancy (delayed-interval delivery).
SNOMED_END_EXCLUDE = {
    '609525000': 'Miscarriage of tubal ectopic pregnancy (disorder)',
    '102878001': 'Recurrent miscarriage (disorder)',
    '1351929005': 'Single live birth from multiple pregnancy (finding)',
    # The infant, not the end of this pregnancy (OpenEvidence 2026-12-26).
    '30828007': 'Anoxia, in liveborn infant (disorder)',
    '22137006': 'Hypoxia, in liveborn infant (disorder)',
    '390959009': 'Live birth surviving more than one year (finding)',
}
# Any name saying the pregnancy may go on, or naming another time or person.
CONTINUES = re.compile(r'ectopic|tubal pregnancy|recurrent|habitual|threaten|history|risk|'
                       r'suspected|declined|refused|planned|not done', re.I)
SCT = 'http://snomed.info/sct'


def is_short(code, name):
    """Ectopic without intrauterine pregnancy, molar, spontaneous abortion."""
    return code.startswith(SHORT_PREFIXES) or (
        code.startswith('O00') and bool(re.search(r'without intrauterine pregnancy', name, re.I)))


def weeks_counted(code, name):
    """Weeks from the code's date that a pregnancy code counts."""
    if is_short(code, name):
        return SHORT_WEEKS
    m = re.fullmatch(r'Z3A\.(\d\d)', code)
    if m:
        weeks = int(m.group(1))
        if weeks == 49:
            return GRACE_WEEKS
        if weeks in (0, 1):
            return FULL_WEEKS
        if not 8 <= weeks <= 42:
            raise SystemExit(f'{code} {name}: weeks of gestation out of range')
        return FULL_WEEKS - weeks
    # Titles that state a gestational age (reviewer 2026-12-19: O48.0, O48.1,
    # O47.1, O42.92, O32.4 counted the full 42 weeks).
    if re.search(r'^Prolonged pregnancy$', name, re.I):  # O48.1, beyond 42 weeks
        return GRACE_WEEKS
    if re.search(r'^Post-term pregnancy$', name, re.I):  # O48.0, over 40 weeks
        return FULL_WEEKS - 40
    if re.search(r'at or after 37 completed weeks|\bfull-term\b|\bat term\b', name, re.I):
        return FULL_WEEKS - 37
    t = re.search(r'\b(first|second|third) trimester\b', name, re.I)
    if t:
        return FULL_WEEKS - TRIMESTER_WEEKS[t.group(1).lower()]
    return FULL_WEEKS


def snomed_end_codes(meta, concept_map):
    """Every subtype of SNOMED_END_ROOTS, less the concepts that assert Pregnant."""
    aui, names = umls_snomed.snomed_atoms(meta)
    for code, name in SNOMED_END_ROOTS.items():
        if names.get(code) != name:
            raise SystemExit(f'SNOMED {code}: {names.get(code)!r} in this release, want {name!r}')
    for code, name in SNOMED_END_EXCLUDE.items():
        if names.get(code) != name:
            raise SystemExit(f'SNOMED {code}: {names.get(code)!r} in this release, want {name!r}')
    inv = umls_snomed.inverted(umls_snomed.load_graph(meta, aui, relas=('isa',), active_only=True))
    end = umls_snomed._descendants(list(SNOMED_END_ROOTS), inv['isa'])
    end -= umls_snomed._descendants(list(SNOMED_END_EXCLUDE), inv['isa'])
    for c in sorted(end):
        if c not in SNOMED_END_ROOTS and CONTINUES.search(names.get(c) or ''):
            print(f'SNOMED {c} {names.get(c)}: the pregnancy may continue, not an end code',
                  flush=True)
            end.discard(c)
    for c in sorted(end):
        if c not in names:
            print(f'SNOMED {c}: no name in this release, not an end code', flush=True)
            end.discard(c)
    cm = json.load(open(concept_map, encoding='utf-8'))
    pregnant = {e['code'] for g in cm['group'] if g['source'] == SCT for e in g['element']
                for t in e['target'] if t['code'] == OBS and t['equivalence'] in ('equivalent', 'wider')}
    pregnant = umls_snomed._descendants(list(pregnant), inv['isa'])
    both = end & pregnant
    for c in sorted(both):
        print(f'SNOMED {c} {names.get(c)}: asserts Pregnant, not an end code', flush=True)
    return sorted(end - pregnant)


def check_cpt(meta):
    """Every CPT_END code is in the release, and none is antepartum care."""
    names = {}
    with open(f'{meta}/MRCONSO.RRF', encoding='utf-8') as f:
        for line in f:
            c = line.split('|')
            if c[11] == 'CPT' and c[12] == 'PT' and c[13] in CPT_END:
                names[c[13]] = c[14]
    missing = sorted(set(CPT_END) - set(names))
    if missing:
        raise SystemExit(f'CPT codes not in this release: {missing}')
    for code, name in names.items():
        if re.search(r'antepartum care only|version|reduction|cerclage|ectopic', name, re.I):
            raise SystemExit(f'CPT {code} {name}: the pregnancy continues')


def dart_strings(f, name, doc, codes, kind='Set'):
    f.write(doc)
    f.write(f'const {kind}<String> {name} = {"{" if kind == "Set" else "["}\n')
    for c in codes:
        f.write(f"  '{c}',\n")
    f.write(('};' if kind == 'Set' else '];') + '\n\n')


def main(sheet, meta, concept_map, out_path):
    rows = [r for r in csv.DictReader(open(sheet, encoding='utf-8'), delimiter='\t')
            if r['observation'] == OBS and r['decision (yes/no)'] == 'yes']
    if not rows:
        raise SystemExit('no decided-yes Pregnant rows on the sheet')
    weeks = {}
    short = set()
    for r in rows:
        code, name = r['icd10cm'], r['icd10cm name']
        if code.startswith(END_PREFIXES) and not code.startswith(SHORT_PREFIXES):
            raise SystemExit(f'{code} ends a pregnancy but is decided Pregnant')
        w = weeks_counted(code, name)
        if is_short(code, name):
            short.add(code.replace('.', ''))
        if w != FULL_WEEKS:
            weeks[code.replace('.', '')] = w
    check_cpt(meta)
    snomed = snomed_end_codes(meta, concept_map)
    with open(out_path, 'w', encoding='utf-8') as f:
        f.write('// GENERATED by cicada_generator/tool/build_pregnancy_rules.py from\n'
                '// CROSSWALK-REVIEW.tsv. Do not hand-edit.\n\n'
                '/// How long a pregnancy code counts as Pregnant (CDSi 007), OpenEvidence\n'
                '/// 2026-12-19: weeks from its date to 42 weeks of gestation.\n'
                f'const int pregnancyFullWeeks = {FULL_WEEKS};\n\n'
                '/// ICD-10-CM codes (no dot) that count other than [pregnancyFullWeeks]\n'
                '/// weeks: weeks of gestation stated, a trimester, or a short window\n'
                f'/// ({SHORT_WEEKS} weeks: ectopic without intrauterine pregnancy, molar,\n'
                '/// abnormal products of conception, spontaneous abortion).\n'
                'const Map<String, int> pregnancyWeeksByCode = {\n')
        for code in sorted(weeks):
            f.write(f"  '{code}': {weeks[code]},\n")
        f.write('};\n\n'
                '/// The short codes ([pregnancyWeeksByCode] gives their weeks): never\n'
                '/// grouped with a continuing pregnancy, and never ended by an end code\n'
                '/// (O01-O03 are both).\n'
                'const Set<String> pregnancyShortCodes = {\n')
        for code in sorted(short):
            f.write(f"  '{code}',\n")
        f.write('};\n\n'
                '/// ICD-10-CM code prefixes (no dot) that end a pregnancy on their date:\n'
                '/// delivery, postpartum and pregnancy loss.\n'
                'const List<String> pregnancyEndPrefixes = [\n')
        for p in END_PREFIXES:
            f.write(f"  '{p}',\n")
        f.write('];\n\n')
        dart_strings(f, 'pregnancyEndSnomed',
                     '/// SNOMED CT concepts that end a pregnancy on their date: subtypes of\n'
                     '/// delivery, postpartum state, live birth, stillbirth, miscarriage,\n'
                     '/// termination, evacuation of retained products and molar pregnancy.\n',
                     snomed)
        dart_strings(f, 'pregnancyEndCpt',
                     '/// CPT delivery, postpartum-care and abortion codes.\n', CPT_END)
        dart_strings(f, 'pregnancyEndPcsPrefixes',
                     '/// ICD-10-PCS prefixes: abortion, extraction of products of\n'
                     '/// conception and of retained products, delivery.\n',
                     PCS_END_PREFIXES, kind='List')
    n_short = len(short)
    print(f'{len(rows)} Pregnant codes; {len(weeks)} counted other than {FULL_WEEKS} weeks '
          f'({n_short} short); {len(snomed)} SNOMED CT, {len(CPT_END)} CPT end codes; '
          f'-> {out_path}', flush=True)


if __name__ == '__main__':
    if len(sys.argv) != 5:
        raise SystemExit(__doc__)
    main(*sys.argv[1:])
