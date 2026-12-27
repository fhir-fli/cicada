#!/usr/bin/env python3
"""Write allergy_rules.dart: the code sets the engine uses to decide an allergy record.

WHY. OpenEvidence ruled on 2026-12-13 (two answers, recorded in
cicada/CLAUDE.md) that a record naming only a substance does not meet CDC's
"Severe allergic reaction to" and "after previous dose of" observations: it
needs anaphylaxis or an equivalent reaction, a severe reaction or high
criticality, and a delayed or non-allergic reaction overrides. Without one of
those the record is "possible, verify", which the engine forecasts as not met
and reports. The other allergy observations (egg, latex, yeast, PEG,
polysorbate 80, 2-phenoxyethanol, alum) count on the substance alone, except
an intolerance whose every reaction is non-allergic. CDC's value sets carry
the substances' own codes with no severity, so the rule lives in the engine
and these sets, not in the map.

Every list in the policy's allergy_rules section is SNOMED CT roots; each
root and its subtypes go into the set. The three lists that make a reaction
allergic (LIVE_ONLY) walk live links only (UMLS isa rows SNOMED CT has not
retired), add the concepts the policy's retired_link_back names, take only
the root and the listed codes for a root in root_only, and drop the
allergic_exclude concepts with their subtypes; the other lists walk every
link. The aminoglycoside lists are exact codes for the class and,
for the named non-vaccine aminoglycosides, the substance with its subtypes,
the products with it as an active ingredient, and the RxNorm ingredient with
its PIN, MIN and BN concepts.

Usage: build_allergy_rules.py <UMLS META> <policy.json> <schedule.json> <out.dart>
"""
import json
import sys
import textwrap
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import umls_rxnorm  # noqa: E402
import umls_snomed  # noqa: E402

SNOMED = 'http://snomed.info/sct'
RXNORM = 'http://www.nlm.nih.gov/research/umls/rxnorm'

# policy key -> Dart name, for the reaction sets.
# The lists that make a reaction count as allergic widen along live SNOMED links only; every
# other list keeps its retired-link members (see subtypes()).
LIVE_ONLY = ('severe_alone', 'skin', 'other_system')

REACTION_SETS = {
    'severe_alone': 'severeAloneReactions',
    'skin': 'skinReactions',
    'other_system': 'otherSystemReactions',
    'override': 'overrideReactions',
    'non_allergic': 'nonAllergicReactions',
    'severe_delayed': 'severeDelayedReactions',
    'egg_non_allergic': 'eggNonAllergicReactions',
    'latex_not_counted': 'latexNotCountedReactions',
    'alum_not_counted': 'alumNotCountedReactions',
}


def dart_set(name, doc, codes):
    # Wrapped to the 80-column lint; a code (system|code) is one string and
    # stays on its line.
    lines = textwrap.wrap(doc, 76, break_on_hyphens=False)
    docs = ''.join(f'/// {line}\n' for line in lines)
    body = ''.join(f"  '{c}',\n" for c in sorted(codes))
    return f'{docs}const Set<String> {name} = <String>{{\n{body}}};\n\n'


def main(meta, policy_path, schedule_path, out_path):
    policy = json.load(open(policy_path, encoding='utf-8'))
    rules = policy['allergy_rules']
    aui, names = umls_snomed.snomed_atoms(meta)
    relas = ('isa', 'has_active_ingredient', 'due_to')
    graph = umls_snomed.load_graph(meta, aui, relas=relas)
    # Live SNOMED links only, plus retired links out of a retired concept (an
    # old record's code keeps its place). Until 2026-12-26 the 2026-12-13
    # sets walked every UMLS isa row, retired ones too, and so took in 2,859
    # live concepts SNOMED no longer files under their roots: acute
    # myocardial infarction under Shock, abscesses and sunburn under
    # Urticaria (census: results/allergy_retired_links.tsv). The few real
    # members among them come back by name from the policy's
    # retired_link_back; those put-backs were asked of OpenEvidence with the
    # root_only rule (2026-12-26).
    live = umls_snomed.load_graph(meta, aui, relas=relas, active_only=True)
    for rela in relas:
        for child, parents in graph[rela].items():
            if child not in names:
                live[rela][child] |= parents
    live_inv = umls_snomed.inverted(live)
    inv = umls_snomed.inverted(graph)

    back = rules['retired_link_back']
    for key, entries in back.items():
        if key.startswith('_'):
            continue
        if key not in rules:
            raise SystemExit(f'allergy_rules retired_link_back: no list {key}')
        for code, _ in entries:
            if code not in names:
                raise SystemExit(f'allergy_rules retired_link_back {key}: SNOMED {code} not live')

    ruled_out = umls_snomed._descendants(
        [code for code, _ in rules['immune_complex_exclude']], live_inv['isa'])

    # Only the lists that make a reaction count as allergic walk live links
    # now. Every other list keeps its retired-link members, as OpenEvidence
    # ruled them, and is not asked again: a concept dropped from one of them (drug
    # erythema nodosum from severe delayed, a BCG granuloma from the
    # not-immediate list) falls into no group, and a severe record with an
    # unrecognised reaction is met, so dropping it would withhold a vaccine
    # on a reaction that is not an immediate allergy. A 2026-12-26 review
    # found about 25 such concepts after two rounds of put-backs by name.

    # Broad roots (Shock, Hypotension, Itching, Abdominal pain, ...) count only
    # themselves and the exact codes the policy's root_only names, and
    # allergic_exclude takes non-allergic conditions (hereditary angioedema,
    # urticarial vasculitis) with their subtypes out of the other roots:
    # Claude's 2026-12-26 audit found septic shock, orthostatic hypotension,
    # menopausal flushing and dysmenorrhea counting as allergic reactions.
    root_only = rules['root_only']
    live_roots = {code for key in LIVE_ONLY for code, _ in rules[key]}
    for root, keeps in root_only.items():
        if root not in live_roots:
            raise SystemExit(f'allergy_rules root_only {root}: not a root of {LIVE_ONLY}')
        # Retired codes (On examination ..., ... NOS) sit under their root
        # through the links out of a retired concept that live keeps.
        under_root = umls_snomed._descendants([root], live_inv['isa'])
        for code, _ in keeps:
            if code not in under_root:
                raise SystemExit(f'allergy_rules root_only {root}: {code} is not a subtype')
    # Urticarial reaction to blood product sits under Immune complex urticaria,
    # but OpenEvidence took it out of the immune-complex reactions
    # (immune_complex_exclude), so excluding that parent keeps it.
    allergic_exclude = umls_snomed._descendants(
        [code for code, _ in rules['allergic_exclude']], live_inv['isa']) - ruled_out
    put_back = [code for key in LIVE_ONLY for code, _ in back.get(key, ())]
    walked = set().union(*(umls_snomed._descendants([c], live_inv['isa'])
                           for c in [*live_roots - set(root_only), *put_back]))
    stale = {code for code, _ in rules['allergic_exclude'] if code not in walked}
    if stale:
        raise SystemExit(f'allergy_rules allergic_exclude: under no subtype-keeping root {sorted(stale)}')

    def subtypes(rows, key):
        roots = [code for code, _ in rows]
        for code in roots:
            if code not in names:
                raise SystemExit(f'allergy_rules {key}: SNOMED {code} not in UMLS')
        if key not in LIVE_ONLY:
            return umls_snomed._descendants(roots, inv['isa'])
        found = set()
        for code in roots:
            if code in root_only:
                found |= {code} | {k for k, _ in root_only[code]}
            else:
                found |= umls_snomed._descendants([code], live_inv['isa'])
        found -= allergic_exclude
        named = {code for code, _ in back.get(key, ())}
        # A concept put back brings its retired subtypes (an old record's
        # code); every live subtype must be put back by name itself.
        under = (umls_snomed._descendants(list(named), live_inv['isa'])
                 if named else set()) - allergic_exclude
        # Immune-complex exclusions (blood-product urticaria) need no name:
        # they are taken out of the not-met vasculitis and immune-complex
        # sets, the only lists whose put-backs reach them.
        stray = {c for c in under - named - found - ruled_out if c in names}
        if stray:
            raise SystemExit(f'allergy_rules retired_link_back {key}: live subtypes not named: {sorted(stray)}')
        return found | under

    out = ['// GENERATED by cicada_generator/tool/build_allergy_rules.py from\n'
           '// observation_map_policy.json allergy_rules and UMLS. Do not hand-edit.\n'
           '// Rulings: OpenEvidence 2026-12-13, recorded in cicada/CLAUDE.md.\n\n']
    sizes = {}
    # Vasculitis (OpenEvidence 2026-12-25, policy _vasculitis_comment): the
    # immune-complex and primary vasculitic subtypes leave the verify tier and
    # are not met, except the keep list, which stays verify.
    def with_due_to(codes):
        # Organ involvement is a due-to child, not a subtype (policy
        # _except_due_to_comment): Glomerulonephritis due to Henoch-Schönlein
        # purpura follows IgA vasculitis.
        due = {c for c, causes in live['due_to'].items() if causes & codes}
        return codes | umls_snomed._descendants(list(due), live_inv['isa']) if due else codes

    def widened(rows, key):
        # Subtypes, plus the due-to children of the live-link subtypes.
        live_subs = umls_snomed._descendants([code for code, _ in rows], live_inv['isa'])
        return subtypes(rows, key) | with_due_to(live_subs)

    def retired(key):
        return {code for code, _ in rules[key]}

    keep = widened(rules['severe_delayed_except_keep'], 'severe_delayed_except_keep')
    excluded = subtypes(rules['immune_complex_exclude'], 'immune_complex_exclude')
    vasculitis_not_met = ((widened(rules['severe_delayed_except'], 'severe_delayed_except')
                           - keep - excluded) | retired('severe_delayed_except_retired'))
    for key, dart in REACTION_SETS.items():
        codes = subtypes(rules[key], key)
        if key == 'other_system':
            codes -= subtypes(rules['other_system_except'], 'other_system_except')
        if key in rules['protective_exclude']:
            if key in LIVE_ONLY:
                raise SystemExit(f'allergy_rules protective_exclude: {key} uses allergic_exclude')
            drop = umls_snomed._descendants(
                [c for c, _ in rules['protective_exclude'][key]], inv['isa'])
            unused = [c for c, _ in rules['protective_exclude'][key] if c not in codes]
            if unused:
                raise SystemExit(f'allergy_rules protective_exclude {key}: not in the list {unused}')
            kept_subs = {c for c, _ in rules['protective_exclude'].get('_keep', {}).get(key, ())}
            if kept_subs - drop:
                raise SystemExit(f'allergy_rules protective_exclude _keep {key}: not excluded {sorted(kept_subs - drop)}')
            codes = (codes - drop) | (kept_subs & codes)
        if key in LIVE_ONLY:
            lost = {k for c, _ in rules[key] if c in root_only
                    for k, _ in root_only[c] if k not in codes}
            if lost:
                raise SystemExit(f'allergy_rules root_only: {key} keeps {sorted(lost)} '
                                 'but a later rule removes them')
        if key == 'severe_delayed':
            # A due-to child of a verify concept is verify (keep included).
            codes = (widened(rules[key], key) | keep) - vasculitis_not_met
        if key == 'override':
            codes |= vasculitis_not_met
        sizes[key] = len(codes)
        roots = ', '.join(f'{c} {d}' for c, d in rules[key])
        if key in LIVE_ONLY:
            broad = ', '.join(c for c, _ in rules[key] if c in root_only)
            doc = (f'SNOMED CT reactions, with subtypes: {roots}. Roots {broad} count only '
                   'themselves and the codes in policy root_only; allergic_exclude is left out.')
        else:
            doc = f'SNOMED CT reactions, with subtypes: {roots}.'
        out.append(dart_set(dart, doc, codes))

    immune_complex = ((widened(rules['immune_complex'], 'immune_complex') - keep - excluded)
                      | retired('severe_delayed_except_retired'))
    arthus = subtypes(rules['arthus'], 'arthus')
    sizes['immune_complex'] = len(immune_complex)
    sizes['arthus'] = len(arthus)
    out.append(dart_set('immuneComplexReactions',
                        'SNOMED CT immune-complex reactions (policy immune_complex, with subtypes, '
                        'less severe_delayed_except_keep): on a record of a previous vaccine dose '
                        'or of a toxoid, not met but noted (OpenEvidence 2026-12-25).',
                        immune_complex))
    out.append(dart_set('arthusReactions',
                        'SNOMED CT Arthus reactions, with subtypes: on a tetanus or diphtheria '
                        'toxoid record, ACIP\'s precaution (OpenEvidence 2026-12-25).', arthus))
    nailfold = subtypes(rules['nailfold_vasculitis'], 'nailfold_vasculitis')
    escalators = subtypes(rules['nailfold_escalators'], 'nailfold_escalators')
    if not nailfold <= vasculitis_not_met:
        raise SystemExit('allergy_rules: a nailfold concept is not in the not-met vasculitis')
    sizes['nailfold escalators'] = len(escalators)
    out.append(dart_set('nailfoldVasculitisReactions',
                        'SNOMED CT nailfold rheumatoid vasculitis, with subtypes: not met unless '
                        'the record also has a nailfoldEscalatorReactions manifestation '
                        '(OpenEvidence 2026-12-25).', nailfold))
    out.append(dart_set('nailfoldEscalatorReactions',
                        'SNOMED CT gangrene, skin ulcer and neuropathy, with subtypes: beside a '
                        'nailfold vasculitis, verify (OpenEvidence 2026-12-25).', escalators))

    schedule = json.load(open(schedule_path, encoding='utf-8'))
    observations = schedule['observations']
    observations = observations.get('observation') if isinstance(observations, dict) else observations
    severe = {o['observationCode'] for o in observations
              if o['observationTitle'].lower().startswith('severe allergic reaction')}
    severe |= set(rules['extra_severe_observations'])
    non_severe = set(rules['non_severe_observations'])
    titles = {o['observationCode']: o['observationTitle'] for o in observations}
    for code in non_severe | severe:
        if code not in titles:
            raise SystemExit(f'allergy_rules: observation {code} not in the schedule data')
    if non_severe & severe:
        raise SystemExit(f'allergy_rules: {non_severe & severe} are both severe and not')
    sizes['severe observations'] = len(severe)
    out.append(dart_set('severeAllergyObservations',
                        "CDSi observations that need a severe allergic reaction: every title "
                        "starting 'Severe allergic reaction', plus 080.", severe))
    dose_linked = {o['observationCode'] for o in observations
                   if 'previous dose' in o['observationTitle'].lower()}
    dose_linked |= set(rules['toxoid_observations'])
    for key in ('toxoid_observations', 'rabies_observations'):
        for code in rules[key]:
            if code not in titles:
                raise SystemExit(f'allergy_rules {key}: observation {code} not in the schedule data')
    if not set(rules['rabies_observations']) <= dose_linked:
        raise SystemExit('allergy_rules: a rabies observation is not a previous-dose one')
    sizes['dose-linked observations'] = len(dose_linked)
    out.append(dart_set('doseLinkedAllergyObservations',
                        "CDSi allergy observations tied to a vaccine dose: every title naming "
                        "'previous dose', plus tetanus and diphtheria toxoid (117, 118).",
                        dose_linked))
    out.append(dart_set('toxoidAllergyObservations',
                        'Observations of a tetanus or diphtheria toxoid dose or component, where '
                        'an Arthus reaction is ACIP\'s precaution.', set(rules['toxoid_observations'])))
    for code in rules['arthus_covered_observations']:
        if code not in dose_linked:
            raise SystemExit(f'allergy_rules arthus_covered_observations: {code} is not dose-linked')
    out.append(dart_set('arthusCoveredObservations',
                        'Observations whose vaccines ACIP\'s Arthus precaution names (DT, Td, '
                        'DTaP, Tdap: diphtheria, tetanus, pertussis).',
                        set(rules['arthus_covered_observations'])))
    out.append(dart_set('arthusCarrierCvx',
                        'CVX codes of conjugate vaccines with a tetanus- or diphtheria-toxoid '
                        'carrier: an Arthus reaction after one is verify (OpenEvidence 2026-12-25).',
                        set(rules['arthus_carrier_cvx'])))
    covid_antigen = {m['cvx'] for m in schedule['cvxToAntigenMap']['cvxMap']
                     if any(a['antigen'] == 'COVID-19' for a in m.get('association', []))}
    other_covid = set(rules['covid_other_type_cvx'])
    if not other_covid <= covid_antigen:
        raise SystemExit(f'allergy_rules covid_other_type_cvx: not COVID-19 CVX {sorted(other_covid - covid_antigen)}')
    out.append(dart_set('covidOtherTypeCvx',
                        'CVX codes of COVID-19 vaccines of a known type that is neither mRNA nor '
                        'Novavax: a severe reaction to one blocks nothing and is noted for '
                        'allergist review (OpenEvidence 2026-12-26).', other_covid))
    out.append(dart_set('rabiesAllergyObservations',
                        'Observations of a previous rabies vaccine dose.', set(rules['rabies_observations'])))
    out.append(dart_set('nonSevereAllergyObservations',
                        'CDSi allergy observations met by the substance alone.', non_severe))

    naming, rx_names = umls_rxnorm.naming_concepts(meta)
    all_snomed = set(aui.values())

    def exact_codes(entry, key, with_subtypes):
        keys = set()
        for code, _ in entry.get('snomed', []):
            # An exact class code may be retired (770387008 is obsolete in the
            # 2025AB release) and still sit on old records; it must exist.
            if code not in (names if with_subtypes else all_snomed):
                raise SystemExit(f'allergy_rules {key}: SNOMED {code} not in UMLS')
            # Every link here, retired ones too: SNOMED moved the salts
            # (Tobramycin sulfate, Kanamycin sulfate) off is-a, and a salt is
            # the drug for an allergy record (measured 2026-12-26).
            found = umls_snomed._descendants([code], inv['isa']) if with_subtypes else {code}
            if with_subtypes:
                for substance in list(found):
                    found |= inv['has_active_ingredient'].get(substance, set())
            keys |= {f'{SNOMED}|{c}' for c in found}
        for code, _ in entry.get('rxnorm', []):
            if 'IN' not in rx_names.get(code, {}):
                raise SystemExit(f'allergy_rules {key}: RxNorm {code} is not an IN in UMLS')
            keys |= {f'{RXNORM}|{code}'} | {f'{RXNORM}|{c}' for c, _ in naming.get(code, ())}
        return keys

    for key, dart, with_subtypes, doc in (
        ('aminoglycoside_class', 'aminoglycosideClassCodes', False,
         'Aminoglycoside class codes (system|code, exact): met for 106, 107 and 108 only '
         'with a severe reaction; otherwise nothing.'),
        ('other_aminoglycosides', 'otherAminoglycosideCodes', True,
         'Non-vaccine aminoglycosides (system|code): a severe reaction flags 106 and 107 '
         'for verification; otherwise nothing.'),
    ):
        entry = rules[key]
        codes = exact_codes(entry, key, with_subtypes)
        sizes[key] = len(codes)
        out.append(dart_set(dart, doc, codes))
        out.append(dart_set(f'{dart[:-5]}Observations',
                            f'The observations {dart} reaches.', set(entry['observations'])))

    # CDC's reaction codes on a vaccine allergy record (OpenEvidence
    # 2026-12-22): exact system|code keys, never walked.
    cvx_antigens = {}
    for m in schedule['cvxToAntigenMap']['cvxMap']:
        cvx_antigens[m['cvx']] = {a['antigen'] for a in m.get('association', [])}
    antigens = set().union(*cvx_antigens.values())
    exact = set()
    for system, code, _ in rules['exact_non_allergic']:
        if system == SNOMED and code not in names:
            raise SystemExit(f'allergy_rules exact_non_allergic: SNOMED {code} not live in UMLS')
        exact.add(f'{system}|{code}')
    sizes['exact non-allergic reactions'] = len(exact)
    out.append(dart_set('exactNonAllergicReactions',
                        'Reaction codes (system|code, exact, no subtypes) that are non-allergic: '
                        "CDC's reaction codes for crying, collapse, convulsions, fever, GBS, rash "
                        'and intussusception after a dose, and SNOMED CT 81308009 Disorder of '
                        'brain (OpenEvidence 2026-12-22, B2-B9).', exact))
    rows = []
    for r in rules['reaction_observations']:
        key = f"{r['system']}|{r['code']}"
        if key not in exact:
            raise SystemExit(f'allergy_rules reaction_observations: {key} not in exact_non_allergic')
        if r['observation'] not in titles:
            raise SystemExit(f"allergy_rules reaction_observations: observation {r['observation']} not in the schedule data")
        if not set(r['antigens']) <= antigens:
            raise SystemExit(f"allergy_rules reaction_observations: unknown antigens {sorted(set(r['antigens']) - antigens)}")
        ants = ', '.join(f"'{a}'" for a in sorted(r['antigens']))
        rows.append(f"  '{key}': (\n    observation: '{r['observation']}',\n    verify: "
                    f"{'true' if r['verify'] else 'false'},\n    antigens: <String>{{{ants}}},\n  ),\n")
    out.append('/// What a reaction code on a vaccine allergy record asserts, beside the\n'
               '/// allergy observations (OpenEvidence 2026-12-22, B8, B9): the observation,\n'
               '/// whether as "possible, verify", and the antigens the record\'s vaccine must\n'
               '/// carry (none: any record).\n'
               'const Map<String, ({String observation, bool verify, Set<String> antigens})>\n'
               'reactionObservations = {\n' + ''.join(rows) + '};\n\n')
    g = rules['gbs_after_dose']
    gkey = f"{g['system']}|{g['code']}"
    if gkey not in exact or not set(g['antigens']) <= antigens:
        raise SystemExit('allergy_rules gbs_after_dose: code not in exact_non_allergic or unknown antigen')
    out.append(dart_set('gbsAfterDoseReactions',
                        'Guillain-Barre syndrome within 6 weeks of a dose (system|code): a note '
                        'when the vaccine carries a gbsAfterDoseAntigens antigen (OpenEvidence '
                        '2026-12-22, B6).', {gkey}))
    cross = {k for k in policy.get('cross_vaccine', {}) if not k.startswith('_')}
    out.append(dart_set('crossVaccineObservations',
                        "Observations a vaccine record reaches through another vaccine's antigen "
                        "(policy cross_vaccine; OpenEvidence 2026-12-22, R2: 117 after a "
                        "diphtheria-containing dose). A vaccine record's notes stay with its own "
                        'vaccine.', cross))
    out.append(dart_set('gbsAfterDoseAntigens',
                        'The antigens whose dose GBS within 6 weeks makes a precaution for the next.',
                        set(g['antigens'])))

    Path(out_path).write_text(''.join(out).rstrip('\n') + '\n', encoding='utf-8')
    for k, v in sizes.items():
        print(f'  {k}: {v}', flush=True)
    print(f'-> {out_path}', flush=True)


if __name__ == '__main__':
    main(*sys.argv[1:5])
