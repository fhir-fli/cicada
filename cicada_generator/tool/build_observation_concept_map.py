#!/usr/bin/env python3
"""Build the one ConceptMap the engine and the IG use to turn chart codes into CDSi observations.

WHY. Until 2026-10-18 the engine matched chart codes against CDC's coded values
plus a hand-typed crosswalk, took the first observation that matched, and
asserted it. 21 of the crosswalk's 136 observations held another observation's
codes (asplenia under 018, hepatitis A immunity), and the first-match rule sent
HIV (B20) to 026 instead of 186. CDC's test cases send observation codes
directly, so none of this was exercised.

WHAT. One FHIR R4 ConceptMap, source code -> CDSi observation code, with every
row graded (R4 equivalence, read target to source; 'equivalent' and 'wider'
assert the observation, 'inexact' is a possible match the engine lists for the
clinician to verify and forecasts as not met, 'narrower' and 'relatedto' do
not assert). Rows come from:
  * CDC's Coded Observations data (SNOMED, CVX, PHIN VS), graded 'equivalent'
    unless crosswalk/observation_map_policy.json says otherwise;
  * every product CDC's own cvx-to-antigen map gives the antigen of a 'Severe
    allergic reaction after previous dose of X' observation that CDC's coded
    values leave out (policy previous_dose_cvx; Imovax and RabAvert under 113);
  * the current concept replacing each CDC SNOMED code SNOMED has retired
    (snomed_history.py), graded as the code it replaces; the build stops on a
    retired code nobody has decided. SNOMED subtypes are not rows here: the
    engine follows the hierarchy from cicada/lib/generated_files/
    snomed_closure.dart (build_snomed_closure.py, run after this script);
  * NLM's SNOMED CT to ICD-10-CM map, derived per observation
    (derive_icd10_observation_rows.py), with Grey's yes/no from
    CROSSWALK-REVIEW.tsv for the rows the derivation cannot grade;
  * the policy file's LOINC (positive result required, as dependsOn), RxNorm,
    CPT and SNOMED rows;
  * the policy file's CDC Race and Ethnicity (CDCREC) rows, each with every
    code under it in UMLS's CDCREC hierarchy: US Core race (us-core-race)
    sends an OMB category, detailed codes, or both, and no US Core constraint
    requires the category when a detailed code is sent.
Observations in the policy's not_from_a_code list are never asserted from a
code: their rows are kept as 'relatedto', except a (system, code, observation)
the policy's not_from_a_code_except names because the code itself states what
the observation needs (OpenEvidence 2026-12-17: Z79.82 says long-term current
aspirin use, which is 034; the generic aspirin order and CDC finding code do
not). A 'wider' row reached only through a
CDC code the policy lists as broad (broad_codes), or listed in review_rows, is
asserted only when CROSSWALK-REVIEW.tsv says yes.

Writes the ConceptMap JSON and a TSV of every decision, both flushed.

Usage: build_observation_concept_map.py <schedule.json> <META dir> <policy.json>
           <CROSSWALK-REVIEW.tsv> <out ConceptMap.json> <out decisions.tsv>
"""
import csv
import json
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import derive_icd10_observation_rows as derive_icd  # noqa: E402
import umls_rxnorm  # noqa: E402
from write_review_sheet import UNMAPPED  # noqa: E402
from vsac_picks import WHY as LISTED  # noqa: E402
from neighbour_reads import WHY as NEIGHBOUR  # noqa: E402

CDSI_CS = 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes'
CDSI_VS = 'http://fhirfli.dev/fhir/ig/cicada/ValueSet/cdsi-observation-codes-vs'
SYSTEMS = {
    'SNOMED': 'http://snomed.info/sct',
    'CVX': 'http://hl7.org/fhir/sid/cvx',
    'CDCPHINVS': 'urn:oid:2.16.840.1.114222.4.5.274',
    'ICD10CM': 'http://hl7.org/fhir/sid/icd-10-cm',
    'LOINC': 'http://loinc.org',
    'RXNORM': 'http://www.nlm.nih.gov/research/umls/rxnorm',
    'CPT': 'http://www.ama-assn.org/go/cpt',
    'CDCREC': 'urn:oid:2.16.840.1.113883.6.238',
}
# R4 ConceptMap equivalence codes (ConceptMap.group.element.target.equivalence).
# 'inexact' rows are possible matches ("possible, verify"): the engine
# forecasts them as not met and lists the record for the clinician.
GRADES = {'relatedto', 'equivalent', 'equal', 'wider', 'subsumes', 'narrower',
          'specializes', 'inexact', 'unmatched', 'disjoint'}
INTERPRETATION = 'http://hl7.org/fhir/StructureDefinition/Observation#Observation.interpretation'
VALUE = 'http://hl7.org/fhir/StructureDefinition/Observation#Observation.value[x]'

# CVX's own displays (tool/fetch_cvx_displays.py, from tx.fhir.org). CDC's
# short product names ('OPV', 'PCV7') are not CVX displays; the IG publisher
# reported all 56 CVX rows as invalid displays on 2026-10-18.
CVX_DISPLAYS = Path(__file__).resolve().parent / 'cvx_displays.tsv'


def cdsi_version():
    """The CDSi release the generator reads: its one Version_*-508 folder."""
    lib = Path(__file__).resolve().parents[1] / 'lib'
    found = [d.name[len('Version_'):] for d in lib.iterdir()
             if d.is_dir() and d.name.startswith('Version_')]
    if len(found) != 1:
        sys.exit(f'expected one Version_* folder in {lib}, found {found}')
    return found[0]


def cvx_displays():
    out = {}
    with open(CVX_DISPLAYS, encoding='utf-8') as f:
        for line in f:
            if line.startswith('#') or line.startswith('code\t'):
                continue
            code, _, display = line.rstrip('\n').partition('\t')
            out[code] = display
    return out


def cdc_observations(schedule_path):
    """observation code -> (title, [(system, code, text)]) for CDC's own systems only."""
    data = json.load(open(schedule_path, encoding='utf-8'))
    out = {}
    for obs in data['observations']['observation']:
        coded = [(cv['codeSystem'], cv['code'], cv.get('text') or '')
                 for cv in (obs.get('codedValues') or {}).get('codedValue', [])
                 if cv.get('codeSystem') in ('SNOMED', 'CVX', 'CDCPHINVS') and cv.get('code')]
        out[obs['observationCode']] = (' '.join((obs.get('observationTitle') or '').split()), coded)
    return out


def previous_dose_cvx(schedule_path, policy, grades, observations, cvx_names):
    """[(observation, 'CVX', code, reason)] for the products CDC's Coded Observations
    leave out of each 'after previous dose of' observation (policy previous_dose_cvx).

    Stops if an observation with CDC CVX rows and 'previous dose' in its title is in
    neither table; if a table names an observation that is not a previous-dose one, or
    an antigen-table observation without CDC CVX rows; if a CDC-listed CVX that asserts
    lacks the observation's antigen; or if a display text or excluded code matches
    nothing."""
    data = json.load(open(schedule_path, encoding='utf-8'))
    antigens = {m['cvx']: {a['antigen'] for a in m.get('association', [])}
                for m in data['cvxToAntigenMap']['cvxMap']}
    section = policy['previous_dose_cvx']
    by_antigen, products = section['antigen'], section['products']
    both = set(by_antigen) & set(products)
    if both:
        raise SystemExit(f'previous_dose_cvx: {sorted(both)} in both antigen and products')
    previous = {obs for obs, (title, _) in observations.items() if 'previous dose' in title.lower()}
    with_cvx = {obs for obs in previous if any(s == 'CVX' for s, _, _ in observations[obs][1])}
    named = set(by_antigen) | set(products)
    problems = sorted(with_cvx - named), sorted(named - previous), sorted(set(by_antigen) - with_cvx)
    if any(problems):
        raise SystemExit(f'previous_dose_cvx: unlisted {problems[0]}, not previous-dose '
                         f'observations {problems[1]}, antigen entries without CDC CVX {problems[2]}')

    def with_antigen(antigen, text=None):
        found = {c for c, a in antigens.items() if antigen in a and (text is None or text in cvx_names[c])}
        if not found:
            raise SystemExit(f'previous_dose_cvx: no {antigen} CVX' + (f' whose display holds "{text}"' if text else ''))
        return found

    out = []
    for obs in sorted(named):
        listed = {c for s, c, _ in observations[obs][1] if s == 'CVX'}
        rule = by_antigen.get(obs) or products[obs]
        if isinstance(rule, str):
            rule = {'antigen': rule}
        antigen = rule['antigen']
        for c in sorted(listed):
            grade = grades.get(f'CVX|{c}|{obs}') or grades.get(f'CVX|{c}|*')
            if (not grade or grade[0] in ('equivalent', 'wider')) and antigen not in antigens.get(c, set()):
                raise SystemExit(f'previous_dose_cvx {obs}: CDC lists CVX {c}, which the '
                                 f'cvx-to-antigen map does not give {antigen}')
        if 'none' in rule:
            continue
        if 'cvx' in rule:
            why = rule['why']
            wanted = set(rule['cvx'])
            lacking = sorted(c for c in wanted if antigen not in antigens.get(c, set()))
            if lacking:
                raise SystemExit(f'previous_dose_cvx {obs}: CVX {lacking} do not carry {antigen}')
        elif 'display_contains' in rule:
            text = rule['display_contains']
            why = f'a {antigen} product whose CVX display holds "{text}"'
            wanted = with_antigen(antigen, text)
        else:
            why = f'carries {antigen}, the antigen of the observation'
            wanted = with_antigen(antigen)
            for text in rule.get('exclude_display', []):
                wanted -= with_antigen(antigen, text)
            for c in rule.get('exclude_cvx', {}):
                if c not in wanted:
                    raise SystemExit(f'previous_dose_cvx {obs}: exclude_cvx {c} is not a {antigen} CVX')
                wanted.discard(c)
        for c in sorted(wanted - listed, key=lambda x: (len(x), x)):
            out.append((obs, 'CVX', c, why))
    return out


def review_decisions(path):
    """(observation, icd10cm) -> (answer, ICD-10-CM name, who decided), for decided rows."""
    out = {}
    with open(path, encoding='utf-8') as f:
        for row in csv.DictReader(f, delimiter='\t'):
            answer = (row.get('decision (yes/no)') or '').strip().lower()
            if answer in ('yes', 'no'):
                who = (row.get('decided by') or '').strip() or 'Grey'
                out[(row['observation'], row['icd10cm'])] = (answer, row['icd10cm name'], who)
    return out


def cdcrec_descendants(meta, roots):
    """root code -> ({descendant code: display}, root display), from UMLS MRCONSO and MRHIER (SAB CDCREC)."""
    aui_code, names = {}, {}
    with open(Path(meta) / 'MRCONSO.RRF', encoding='utf-8') as f:
        for line in f:
            if '|CDCREC|' not in line:
                continue
            c = line.split('|')
            if c[11] != 'CDCREC':
                continue
            aui_code[c[7]] = c[13]
            if c[12] == 'PT':
                names[c[13]] = c[14]
    root_auis = {r: {a for a, code in aui_code.items() if code == r} for r in roots}
    for r, auis in root_auis.items():
        if not auis:
            raise SystemExit(f'CDCREC {r}: not in UMLS {meta}')
    out = {r: {} for r in roots}
    with open(Path(meta) / 'MRHIER.RRF', encoding='utf-8') as f:
        for line in f:
            if '|CDCREC|' not in line:
                continue
            c = line.split('|')
            path = set(c[6].split('.'))
            code = aui_code.get(c[1])
            for r, auis in root_auis.items():
                if code and code != r and auis & path:
                    out[r][code] = names.get(code, '')
    return {r: (out[r], names.get(r, '')) for r in roots}


def main(schedule_path, meta, policy_path, review_path, out_map, out_tsv):
    policy = json.load(open(policy_path, encoding='utf-8'))
    not_from = {k: v for k, v in policy['not_from_a_code'].items() if not k.startswith('_')}
    not_from_except = {k: v for k, v in policy.get('not_from_a_code_except', {}).items()
                       if not k.startswith('_')}
    for key in not_from_except:
        if key.split('|')[2] not in not_from:
            raise SystemExit(f'not_from_a_code_except {key}: observation is not in not_from_a_code')
    observations = cdc_observations(schedule_path)
    snomed, replacements, policy = derive_icd.with_successors(
        {k: (v[0], {c for s, c, _ in v[1] if s == 'SNOMED'}) for k, v in observations.items()},
        meta, policy)
    grades = {k: v for k, v in policy['code_grades'].items() if not k.startswith('_')}
    titles = {k: v[0] for k, v in observations.items()}
    decisions = review_decisions(review_path)
    cvx_names = cvx_displays()
    cdsi = cdsi_version()

    # (system key, code) -> {'display': str, 'targets': [target dicts]}
    elements = defaultdict(lambda: {'display': '', 'targets': []})
    log = open(out_tsv, 'w', encoding='utf-8', newline='')
    w = csv.writer(log, delimiter='\t')
    w.writerow(['system', 'code', 'display', 'observation', 'equivalence', 'source', 'reason'])

    def add(system, code, display, obs, equivalence, source, reason, depends_on=None):
        if obs in not_from and equivalence in ('equivalent', 'wider'):
            excepted = not_from_except.get(f'{system}|{code}|{obs}')
            if excepted:
                reason = f'{reason} {excepted}'.strip()
            else:
                equivalence, reason = 'relatedto', f'not from a code: {not_from[obs]}'
        if system == 'CVX':
            display = cvx_names[code]
        el = elements[(system, code)]
        el['display'] = el['display'] or display
        target = {'code': obs, 'display': titles.get(obs, ''), 'equivalence': equivalence,
                  'comment': f'{source}. {reason}'.strip()}
        if depends_on:
            target['dependsOn'] = [depends_on]
        el['targets'].append(target)
        w.writerow([system, code, display, obs, equivalence, source,
                    reason + (f' [dependsOn {depends_on["value"]}]' if depends_on else '')])
        log.flush()

    # 1. CDC's own rows.
    for obs, (_, coded) in sorted(observations.items()):
        for system, code, text in coded:
            grade = grades.get(f'{system}|{code}|{obs}') or grades.get(f'{system}|{code}|*')
            equivalence, reason = (grade if grade else ('equivalent', ''))
            add(system, code, text, obs, equivalence, f'CDC Coded Observations {cdsi}', reason)

    counts = defaultdict(int)

    # 1a. Every product CDC's cvx-to-antigen map gives a previous-dose
    # observation's antigen (policy previous_dose_cvx).
    added_cvx = previous_dose_cvx(schedule_path, policy, grades, observations, cvx_names)
    for obs, system, code, why in added_cvx:
        add(system, code, cvx_names[code], obs, 'equivalent', f'CDC cvx-to-antigen map {cdsi}', why)

    # 1b'. Observations a reaction to another vaccine's antigen asserts
    # (policy cross_vaccine): every CVX carrying the antigen.
    cvx_antigens = {m['cvx']: {a['antigen'] for a in m.get('association', [])}
                    for m in json.load(open(schedule_path, encoding='utf-8'))['cvxToAntigenMap']['cvxMap']}
    for obs, rule in sorted(policy.get('cross_vaccine', {}).items()):
        if obs.startswith('_'):
            continue
        if obs not in observations:
            raise SystemExit(f'cross_vaccine: observation {obs} not in the schedule data')
        carriers = sorted((c for c, a in cvx_antigens.items() if rule['antigen'] in a),
                          key=lambda x: (len(x), x))
        if not carriers:
            raise SystemExit(f"cross_vaccine {obs}: no CVX carries {rule['antigen']}")
        for c in carriers:
            add('CVX', c, cvx_names[c], obs, 'equivalent', f'CDC cvx-to-antigen map {cdsi}', rule['why'])
        counts[f'CVX for cross_vaccine {obs}'] = len(carriers)

    # 1b. What replaces each retired CDC SNOMED code.
    snomed_names = derive_icd.snomed_history.displays()
    if any(new not in snomed_names for _, new in replacements):
        # US-extension replacements (801201000124105) are only in UMLS.
        snomed_names = {**derive_icd.umls_snomed.snomed_atoms(meta)[1], **snomed_names}
    counts['CVX from the cvx-to-antigen map'] = len(added_cvx)
    for (obs, new), (old, how) in sorted(replacements.items()):
        grade = grades.get(f'SNOMED|{new}|{obs}')
        equivalence, reason = (grade if grade else ('equivalent', ''))
        add('SNOMED', new, snomed_names.get(new, ''), obs, equivalence,
            f'Replaces CDC code {old}, retired in SNOMED CT ({how})', reason)
        counts['SNOMED replacing a retired CDC code'] += 1

    snomed_only = derive_icd.asserting_roots(snomed, policy)
    broad, review_rows = derive_icd.policy_review(policy)

    # 2. ICD-10-CM, derived from NLM's map.
    # Sheet rows that are there only as candidates outside NLM's map; a code the
    # hand-typed file or an added_icd10cm ruling holds keeps that provenance.
    sheet_why = {(r['observation'], r['icd10cm']): r['why it is here'] for r in csv.DictReader(
        open(review_path, encoding='utf-8'), delimiter='\t')}
    unmapped_rows = {k for k, why in sheet_why.items() if why.startswith(UNMAPPED)}
    for row in derive_icd.derive(snomed_only, meta, broad, review_rows):
        obs, icd = row['observation'], row['icd10cm']
        if obs in not_from:
            counts['skipped: observation not from a code'] += 1
            continue
        evidence = f"NLM SNOMED CT to ICD-10-CM map (UMLS 2025AB): {row['sources_in_observation']} of {row['nlm_sources']} SNOMED concepts mapped here are this observation"
        if row['grade'] == 'unmapped':
            # NLM's map never reaches the code; it sits beside codes that count
            # (derive_icd10_observation_rows.unmapped_neighbours). Asserted only
            # on a reviewed yes. A code the policy's added_icd10cm or the
            # hand-typed file holds is left in `decisions` for the loop below.
            # UNMAPPED is the sheet's 'why it is here' for these rows.
            if (obs, icd) in decisions and (obs, icd) in unmapped_rows:
                answer, _, who = decisions.pop((obs, icd))
                if answer == 'yes':
                    add('ICD10CM', icd, row['display'], obs, 'wider',
                        f"ICD-10-CM hierarchy: under {row['review'].split(':')[0]}, beside codes "
                        'the NLM map grades as this observation', f'reviewed: yes ({who})')
                    counts['outside NLM map, reviewed yes'] += 1
                else:
                    counts['outside NLM map, reviewed no'] += 1
            else:
                counts['outside NLM map, undecided'] += 1
            continue
        if row['grade'] == 'wider' and row['review']:
            # Reached only through a broad CDC code (policy broad_codes) or
            # listed in review_rows: asserted only on a reviewed yes.
            answer, _, who = decisions.pop((obs, icd), ('', '', ''))
            if answer == 'yes':
                add('ICD10CM', icd, row['display'], obs, 'wider', evidence, f'reviewed: yes ({who})')
                counts['broad, reviewed yes'] += 1
            elif answer == 'no':
                counts['broad, reviewed no'] += 1
            else:
                add('ICD10CM', icd, row['display'], obs, 'narrower', evidence, 'awaiting review')
                counts['broad, awaiting review'] += 1
        elif row['grade'] == 'wider':
            # On the sheet since 2026-12-16 (write_review_sheet.WHOLE): counted
            # until a decision says no.
            answer, _, who = decisions.pop((obs, icd), ('', '', ''))
            if answer == 'no':
                counts['wider, reviewed no'] += 1
            elif answer == 'yes':
                add('ICD10CM', icd, row['display'], obs, 'wider', evidence, f'every one is; reviewed: yes ({who})')
                counts['wider, reviewed yes'] += 1
            else:
                add('ICD10CM', icd, row['display'], obs, 'wider', evidence, 'every one is')
                counts['wider'] += 1
        elif row['sources_in_observation'] * 2 >= row['nlm_sources']:
            answer, _, who = decisions.pop((obs, icd), ('', '', ''))
            if answer == 'yes':
                add('ICD10CM', icd, row['display'], obs, 'wider', evidence, f'reviewed: yes ({who})')
                counts['reviewed yes'] += 1
            elif answer == 'no':
                counts['reviewed no'] += 1
            else:
                add('ICD10CM', icd, row['display'], obs, 'narrower', evidence, 'awaiting review')
                counts['awaiting review'] += 1
        else:
            answer, _, who = decisions.pop((obs, icd), ('', '', ''))
            if answer == 'yes':
                add('ICD10CM', icd, row['display'], obs, 'wider', evidence, f'reviewed: yes ({who})')
                counts['reviewed yes'] += 1
            else:
                counts['dropped: under half the sources'] += 1

    # Reviewed rows the derivation never produced: the hand-typed 2026-02-06
    # file's rows that NLM's map does not confirm, the policy's added_icd10cm
    # rulings, codes a published VSAC list adds (vsac_picks.py) and the final-scope
    # neighbours (neighbour_reads.py). Only a
    # yes adds anything.
    added = {k for k in policy.get('added_icd10cm', {}) if not k.startswith('_')}
    for (obs, icd), (answer, display, who) in sorted(decisions.items()):
        if answer == 'yes':
            if f'{obs}|{icd}' in added:
                source = 'Cicada policy ruling'
            elif sheet_why.get((obs, icd), '').startswith(LISTED):
                source = 'Published code list, ' + sheet_why[(obs, icd)].removeprefix(LISTED)
            elif sheet_why.get((obs, icd), '').startswith(NEIGHBOUR):
                # The 2026-12-17 final scope: a sibling of, or a code in the
                # same category as, a counted code. Labelled hand-typed until
                # 2026-12-19 (1,590 rows).
                source = ('Code beside a counted code ('
                          + sheet_why[(obs, icd)].removeprefix(NEIGHBOUR))
            else:
                source = 'Hand-typed 2026-02-06 file'
            add('ICD10CM', icd, display, obs, 'wider', source, f'reviewed: yes ({who})')
            counts['reviewed yes (not derived)'] += 1
        else:
            counts['reviewed no'] += 1

    # 3. LOINC: positive result required.
    for obs, rows in policy['loinc'].items():
        if obs.startswith('_'):
            continue
        for code, display in rows:
            for result_system, result_code, result_display in policy['positive_results']:
                prop = INTERPRETATION if 'ObservationInterpretation' in result_system else VALUE
                add('LOINC', code, display, obs, 'equivalent', 'Cicada policy',
                    f'only with a positive result ({result_display})',
                    {'property': prop, 'system': result_system, 'value': result_code,
                     'display': result_display})

    # 4. RxNorm, CPT, and SNOMED codes a ruling adds to an observation CDC
    # gives no code that reaches them (policy 'snomed').
    # 'cdcphinvs': CDC local codes of CDC's IIS value sets that its Coded
    # Observations data leaves out (OpenEvidence 2026-12-22). A fourth
    # column, when present, is the reason.
    for key in ('rxnorm', 'cpt', 'snomed', 'cdcphinvs'):
        for obs, rows in policy.get(key, {}).items():
            if obs.startswith('_'):
                continue
            for row in rows:
                code, display = row[0], row[1]
                equivalence = row[2] if len(row) > 2 else 'equivalent'
                if equivalence not in GRADES:
                    raise SystemExit(f'policy {key} {obs} {code}: unknown equivalence {equivalence}')
                add(key.upper(), code, display, obs, equivalence, 'Cicada policy',
                    row[3] if len(row) > 3 else '')

    # 5. CDC Race and Ethnicity: each policy row, then every code under it,
    # graded 'wider' (the category is wider than the tribe or village).
    race = {obs: rows for obs, rows in policy.get('cdcrec', {}).items() if not obs.startswith('_')}
    under = cdcrec_descendants(meta, {row[0] for rows in race.values() for row in rows})
    for obs, rows in sorted(race.items()):
        for code, display, equivalence in rows:
            add('CDCREC', code, display, obs, equivalence, 'Cicada policy', '')
            for child, name in sorted(under[code][0].items()):
                add('CDCREC', child, name, obs, 'wider', 'Cicada policy',
                    f'under {code} in the CDCREC hierarchy (UMLS)')
                counts['CDCREC under a policy row'] += 1

    # 6. Allergy substances (OpenEvidence 2026-12-13): SNOMED CT substance and
    # product roots, and RxNorm ingredients with the PIN, MIN and BN concepts
    # that name them. Each is 'wider': it makes an allergy record a candidate;
    # the engine decides severity (cicada/lib/utils/allergy_assertion.dart).
    allergy = {obs: v for obs, v in policy.get('allergy_substances', {}).items()
               if not obs.startswith('_')}
    if allergy:
        snomed_fn = derive_icd.umls_snomed.snomed_atoms(meta)[1]
        naming, rx_names = umls_rxnorm.naming_concepts(meta)
        # A brand name naming more than one ingredient is a combination.
        brand_ingredients = defaultdict(set)
        for ingredient, named in naming.items():
            for rxcui, tty in named:
                if tty == 'BN':
                    brand_ingredients[rxcui].add(ingredient)
        for obs, systems in sorted(allergy.items()):
            seen = {(s, c) for (s, c), el in elements.items()
                    for t in el['targets'] if t['code'] == obs}
            for code, display in systems.get('snomed', []):
                if code not in snomed_fn:
                    raise SystemExit(f'allergy_substances {obs}: SNOMED {code} not in UMLS')
                if ('SNOMED', code) not in seen:
                    seen.add(('SNOMED', code))
                    add('SNOMED', code, display, obs, 'wider', 'Cicada policy',
                        'allergy record naming the substance; severity decided by the engine')
                    counts['SNOMED allergy substance'] += 1
            stray = set(systems.get('single_ingredient', ())) - {c for c, _ in systems.get('rxnorm', [])}
            if stray:
                raise SystemExit(f'allergy_substances {obs}: single_ingredient {sorted(stray)} not in rxnorm')
            for code, display in systems.get('rxnorm', []):
                if 'IN' not in rx_names.get(code, {}):
                    raise SystemExit(f'allergy_substances {obs}: RxNorm {code} is not an IN in UMLS')
                for rxcui, tty in [(code, 'IN'), *sorted(naming.get(code, ()))]:
                    if ('RXNORM', rxcui) in seen:
                        continue
                    # OpenEvidence 2026-12-26: an aluminium hydroxide
                    # combination product (antacids) is out; the record cannot
                    # say which ingredient caused the reaction.
                    if code in systems.get('single_ingredient', ()) and (
                            tty == 'MIN' or len(brand_ingredients.get(rxcui, ())) > 1):
                        counts['RxNorm combination left out'] += 1
                        continue
                    seen.add(('RXNORM', rxcui))
                    add('RXNORM', rxcui, rx_names[rxcui][tty], obs, 'wider', 'Cicada policy',
                        'allergy record naming the substance; severity decided by the engine'
                        + ('' if tty == 'IN' else f' ({tty} naming RxNorm {code})'))
                    counts[f'RxNorm {tty} allergy substance'] += 1
    log.close()

    # A target may repeat (code, observation, equivalence) only as an
    # alternative result condition (dependsOn). Anything else is a real
    # duplicate, and the IG's ignoreWarnings entry for the LOINC alternatives
    # must not be able to hide one.
    for (system, code), el in elements.items():
        seen = set()
        for target in el['targets']:
            key = (target['code'], target['equivalence'])
            if key in seen and 'dependsOn' not in target:
                raise SystemExit(f'duplicate target {system} {code} -> {key}')
            seen.add(key)

    groups = defaultdict(list)
    for (system, code), el in sorted(elements.items()):
        groups[system].append({'code': code, 'display': el['display'], 'target': el['targets']})
    concept_map = {
        'resourceType': 'ConceptMap',
        'id': 'cdsi-observations',
        'url': 'http://fhirfli.dev/fhir/ig/cicada/ConceptMap/cdsi-observations',
        'name': 'CdsiObservations',
        'title': 'Chart codes to CDSi observations',
        'status': 'draft',
        'experimental': False,
        'publisher': 'FHIR-FLI',
        'description': ('Every code system Cicada reads, mapped to CDSi observation codes. '
                        "'equivalent' and 'wider' rows assert the observation; 'inexact' rows are "
                        "possible matches, forecast as not met and listed for the clinician to "
                        "verify; 'narrower' and 'relatedto' rows link it for clinical judgement "
                        "and are not asserted. "
                        'Built by cicada_generator/tool/build_observation_concept_map.py.'),
        'targetCanonical': CDSI_VS,
        'group': [{'source': SYSTEMS[s], 'target': CDSI_CS, 'element': els}
                  for s, els in groups.items()],
    }
    with open(out_map, 'w', encoding='utf-8') as f:
        json.dump(concept_map, f, indent=1, ensure_ascii=False)
        f.write('\n')
    total = sum(len(e['target']) for els in groups.values() for e in els)
    print(f'{total} targets on {sum(len(v) for v in groups.values())} source codes -> {out_map}', flush=True)
    for k, v in sorted(counts.items()):
        print(f'  {"" if k.startswith(("SNOMED", "CDCREC", "RxNorm", "CVX")) else "ICD-10-CM "}{k}: {v}', flush=True)


if __name__ == '__main__':
    main(*sys.argv[1:7])
