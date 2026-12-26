#!/usr/bin/env python3
"""Write Claude's proposal for every concept the allergy lists lost to live SNOMED links, and
the OpenEvidence questions that check them.

WHY. Until 2026-12-26 build_allergy_rules.py widened each reaction list along every UMLS isa
row, retired ones too, and so took in thousands of concepts SNOMED CT no longer files under the
list's roots (acute myocardial infarction under Shock, abscesses and sunburn under Urticaria).
It now walks live links only and puts back, by exact code, the concepts the policy's
retired_link_back names. Grey (2026-12-26): every mapping proposal goes to OpenEvidence too.

Input is the census (allergy_retired_link_census.py): one row per (list, concept) the old walk
reached and the live walk does not. A live concept is proposed 'in' when the policy puts it
back, else 'out'. A retired concept follows the live concept it sits under and is not asked.

The questions fold the 'out' concepts of one list into families (abscesses, glaucoma, ...)
with their count and every name, so OpenEvidence sees each one. Each paste stays under
MAX_CHARS (write_oe_code_questions.py: the largest question OpenEvidence answered was 5,415
characters) and carries the open count on its first line. Questions never point into the repo.

Usage: allergy_retired_link_proposals.py <census.tsv> <policy.json> <out.tsv> <paste prefix>
Writes <out.tsv> (flushed per row) and <paste prefix>-NN.txt, and prints counts.
"""
import csv
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

MAX_CHARS = 5000

# What each list means, in the words of the rulings that built it (OpenEvidence 2026-12-13
# and 2026-12-25), and what a record naming one of its concepts does.
DEFINITIONS = {
    'severe_alone': 'Reactions severe on their own: anaphylaxis, laryngeal or airway edema, '
                    'stridor, bronchospasm, wheezing, hypotension, shock, respiratory or cardiac '
                    'arrest. One of them meets a "severe allergic reaction" contraindication.',
    'skin': 'Allergic skin reactions: urticaria, wheal, angioedema, flushing, itching. Alone, the '
            'record counts as allergic but not '
            'severe; with dyspnea, syncope, collapse, vomiting or abdominal pain, as severe.',
    'other_system': 'Other-system reactions that make an allergic skin reaction severe: dyspnea, '
                    'syncope, collapse, vomiting, abdominal pain.',
    'override': 'Reactions that, when they are the only ones on the record, show it is not an '
                'immediate allergy: delayed-type (contact dermatitis, eczema, maculopapular or '
                'fixed drug eruption), injection-site disorders, immune-complex reactions (Arthus, '
                'serum sickness), and drug toxicity (ototoxicity, toxic nephropathy, neuromuscular '
                'blockade).',
    'non_allergic': 'Non-allergic manifestations: nausea, vomiting, diarrhea, abdominal pain, '
                    'bloating, indigestion, headache, myalgia, joint pain, fatigue, fever, chills, '
                    'malaise, dizziness, injection-site pain, irritant contact dermatitis, vasovagal '
                    'syncope, anxiety, hyperventilation, paresthesia. A record whose every reaction '
                    'is one of these is not an allergy.',
    'severe_delayed': 'Severe delayed reactions a clinician must verify: Stevens-Johnson syndrome, '
                      'toxic epidermal necrolysis, DRESS, AGEP, and vasculitis.',
    'latex_not_counted': 'For latex: a record whose only reactions are contact dermatitis (delayed, '
                         'type IV) does not count as latex allergy.',
    'alum_not_counted': 'For aluminum adjuvant: a record whose only reactions are injection-site '
                        'reactions (nodules) does not count.',
    'severe_delayed_except': 'Vasculitis that is not met (taken out of the verify group): '
                             'immune-complex vasculitis (IgA, hypersensitivity, cryoglobulinemic, '
                             'urticarial, leukocytoclastic, serum sickness), Kawasaki disease, '
                             'giant cell and Takayasu arteritis.',
    'severe_delayed_except_keep': 'Vasculitis that stays "verify" even under an immune-complex '
                                  'concept: ANCA vasculitis, Goodpasture syndrome, systemic '
                                  'rheumatoid vasculitis.',
    'immune_complex': 'Immune-complex reactions: on a record of a previous vaccine dose, not met '
                      'but noted for the clinician.',
    'nailfold_escalators': 'Beside a rheumatoid nailfold vasculitis, any of these makes the record '
                           '"verify" instead of not met: digital gangrene, skin ulcer, neuropathy, '
                           'peripheral nerve disease.',
}
TITLES = {
    'severe_alone': 'severe on their own', 'skin': 'allergic skin reactions',
    'other_system': 'other-system reactions', 'override': 'not an immediate allergy',
    'non_allergic': 'non-allergic manifestations', 'severe_delayed': 'severe delayed, verify',
    'latex_not_counted': 'latex, not counted', 'alum_not_counted': 'aluminum, not counted',
    'severe_delayed_except': 'vasculitis not met',
    'severe_delayed_except_keep': 'vasculitis kept as verify',
    'immune_complex': 'immune-complex reactions', 'nailfold_escalators': 'nailfold escalators',
}

# Families for folding 'out' concepts, first match wins. Labels only group the list; every
# name is still printed.
FAMILIES = [
    ('Stevens-Johnson syndrome, toxic epidermal necrolysis and AGEP',
     r'stevens|epidermal necrolysis|lyell|exanthematous pustulosis'),
    ('erythema and erythroderma', r'erythem|erythro'),
    ('pressure injuries', r'pressure injury'),
    ('abscesses and empyema', r'abscess|empyema|phlegmon'),
    ('boils and carbuncles', r'furunc|carbuncle|\bboils?\b'),
    ('measles and rubella', r'measles|rubella|rubeola|panencephalitis|van bogaert'),
    ('glaucoma and ocular hypertension', r'glaucoma|ocular hypertension|plateau iris|aqueous humor'),
    ('eye, retina and visual pathway', r'retin|choroid|optic|macul|visual|saccad|ophthalmoplegia|'
                                       r'\biris\b|cornea|\beyes?\b|blindness|amaurosis|drusen|'
                                       r'nerve fiber|nystagmus|ocular|cilioretinal|eales|coats|'
                                       r'purtscher|cogan|riddoch|square-wave|oscillation|flutter|'
                                       r'dysmetria|opticociliary|recruitment|strabismus|tobacco '
                                       r'amblyopia'),
    ('myocardial infarction and ischemia', r'infarct|ischemi|coronary'),
    ('myocarditis and endocarditis', r'myocardit|endocardit|pericardit|valvulitis|carditis'),
    ('heart failure and cardiac', r'heart|\bcardi|cor pulmonale|ventric|circulatory failure|'
                                  r'myopericard|myoendocard'),
    ('ear, hearing and balance', r'labyrinth|cochle|vestib|m[eé]ni[eè]re|vertigo|hearing|otoscler|'
                                 r'semicircular|otalgia|\bears?\b|otolith|perilymph|endolymph|'
                                 r'deaf|auditory|pinna|mondini|lermoyez|pendred|\bmal de\b|giddiness'),
    ('phobias and other psychiatric', r'phobi|fear|obsess|compulsive|personality|body dysmorph|'
                                      r'stockholm|olfactory reference|ritual|pre-examination'),
    ('skin infections and infestations',
     r'impetig|pyoderma|ecthyma|erysipel|folliculitis|paronychia|onychia|sycosis|staphylococc|'
     r'streptococc|botryomycosis|erythrasma|kerion|tinea|intertrigo|infect|bacterial|pseudomonas|'
     r'gonococc|chancr|donovanosis|granuloma inguinale|yaws|frambes|pinta|tubercul|lupus vulgaris|'
     r'scrofuloderma|leprae|lepromatous|chromoblastomycos|sporotrich|mycobacterium|amebic|onchoc|'
     r'sowda|cercarial|trichobilharzia|leptospiral|syphil|herpes|zoster|molluscum|myiasis|plague|'
     r'pythiosis|basidiobolomycosis|dermatophil|infestation|majocchi|candid|fungal|viral|moraxella|'
     r'fusobacterium|arcanobacterium|bacillary|calmette|chagoma|trypanosomal|noma|cancrum|'
     r'omphalitis|fasciitis|sepsis|pneumonia|mononucleosis|botulism|clostridium|trichomycosis|'
     r'malayan|filaria|borrelia|lyme|balantid|mucormyco|coccidioid|histoplasm|pitted keratolysis'),
    ('contact, atopic and other eczema and dermatitis',
     r'eczem|dermatitis|atopic|contact|lichen|xerod|xerosis|asteatosis|dry skin|parapsoriasis|'
     r'psoria|seborrh|cradle cap|parakeratosis|prurigo|prurit|itch|cheilitis|patch test|angry back|'
     r'sensitization|chapping|irritation|neurodermatitis|diaper|napkin|mastocytosis|mucinosis|'
     r'myxedematosus|scleromyxedema|harara'),
    ('burns and light reactions', r'burn|sunburn|solar|light eruption|photo|actinic|erythema'),
    ('ulcers and erosions', r'ulcer|erosion|aphth'),
    ('nerve, spinal and brain disorders', r'neuropath|nerve|palsy|prion|creutzfeldt|insomnia|kuru|'
                                          r'encephal|myel|restless|paresis|compartment syndrome|'
                                          r'thoracic outlet|aganglion|hirschsprung|charcot|'
                                          r'neuralg|radicul|ganglionopathy|spongiform|'
                                          r'gerstmann|gliosis|entrapment|costoclavicular|'
                                          r'pancoast|sympathetic|autonomic|anhidrosis|'
                                          r'hyperhidrosis|sudomotor|epilep|neuroma|plexus|'
                                          r'pupillary|bradycardia|spinal'),
    ('pain and tenderness', r'pain|tender|algia|ache|discomfort|sore|cramp|dysuria|tenesmus|'
                            r'sensation|lumbago|bursitis|sciatica|erection|ejaculation|coccyx|'
                            r'pudendal|bertolotti|sacrocox|lumbar|pelvic congestion'),
    ('gut and liver', r'colitis|enteritis|dysentery|gastr|hepat|liver|pancrea|intestin'),
    ('vascular and arterial', r'arter|aort|graft|embol|aneurysm|moyamoya|varicose|vein|venous|'
                              r'phlegmasia'),
]


# Families whose rule is a word in the name: asked as that rule with examples, not name by
# name (every name is still in the proposals file).
BY_WORD = {
    'pressure injuries': '"pressure injury"',
    'abscesses and empyema': '"abscess", "empyema" or "phlegmon"',
    'boils and carbuncles': '"furuncle", "furunculosis", "carbuncle" or "boil"',
    'measles and rubella': '"measles", "rubella", "rubeola", "panencephalitis" or "Van Bogaert"',
    'glaucoma and ocular hypertension': '"glaucoma", "ocular hypertension", "plateau iris" or '
                                        '"aqueous humor"',
    'myocardial infarction and ischemia': '"infarct", "ischemia", "ischemic" or "coronary"',
}


# Families asked as a kind with examples, unless the section includes a list where some of
# them could belong (contact dermatitis is a member of "not an immediate allergy" and the
# latex list; irritant dermatitis of the non-allergic list). Every name is in the file.
BY_KIND = {
    'eye, retina and visual pathway': (
        'a disorder of the eye, retina, optic nerve, visual pathway or eye movement',
        set(),
        r'\beyes?\b|retin|choroid|optic|macula\b|macular\b|visual|saccad|ophthalmoplegia|\biris\b|'
        r'cornea|blindness|amaurosis|drusen|nerve fiber|nystagmus|ocular|cilioretinal|eales|'
        r'coats|purtscher|square-wave|oscillation|microflutter|dysmetria|opticociliary|'
        r'strabismus|amblyopia|riddoch|pulsion',
        r'fear|yaws|atopy|burning|immunodeficiency|syndrome with'),
    'skin infections and infestations': (
        'an infection or infestation (bacterial, viral, fungal, mycobacterial, parasitic) or its '
        'complication',
        set(),
        r'infect|bacteri|viral|virus|fung|candid|tinea|kerion|impetig|pyoderma|ecthyma|erysipel|'
        r'folliculitis|paronychia|onychia|cellulitis|sycosis|staphylococc|streptococc|gonococc|'
        r'pseudomonas|chancr|donovanosis|granuloma inguinale|yaws|frambes|pinta|tubercul|'
        r'lupus vulgaris|scrofuloderma|lepr|chromoblastomycos|sporotrich|mycobacter|amebic|onchoc|'
        r'sowda|cercarial|trichobilharzia|leptospir|syphil|herpe|zoster|molluscum|myiasis|plague|'
        r'pythiosis|basidiobolomycosis|dermatophil|infestation|majocchi|moraxella|fusobacterium|'
        r'arcanobacterium|bacillary|calmette|chagoma|trypanosom|\bnoma\b|cancrum|omphalitis|necrotizing fasciitis|'
        r'sepsis|pneumonia|mononucleosis|botulism|clostridium|trichomycosis|filaria|borrelia|lyme|'
        r'balantid|mucormyco|coccidioid|histoplasm|botryomycosis|erythrasma|pitted keratolysis',
        r'pyoderma gangrenosum|allergic|atopic|ampicillin|of pregnancy|eosinophilic|without infection|anomaly'),
    'contact, atopic and other eczema and dermatitis': (
        'an eczema, dermatitis, lichen, prurigo, dry-skin or mastocytosis disorder',
        {'override', 'latex_not_counted', 'non_allergic', 'alum_not_counted'},
        r'eczem|dermatitis|lichen|xerod|xerosis|asteatosis|dry skin|parapsoriasis|psoria|seborrh|'
        r'cradle cap|parakeratosis|prurigo|prurit|mastocytosis|mucinosis|myxedematosus|'
        r'scleromyxedema|cheilitis|irritation|diaper|napkin',
        r'syndrome|immunodeficiency|hyperimmunoglobulin|anaphylaxis'),
}


def family(name):
    low = name.lower()
    for label, pattern in FAMILIES:
        if re.search(pattern, low):
            return label
    return 'other'


def fold(names):
    """Print names that differ only by side or pressure-injury stage once."""
    groups = defaultdict(list)
    for name in sorted(set(names)):
        key = re.sub(r' stage (I|II|III|IV)$', ' (stage)', name)
        key = re.sub(r'\b(left|right|bilateral)\b ', '', key)
        groups[key].append(name)
    out = []
    for key, members in groups.items():
        out.append(members[0] if len(members) == 1
                   else f'{key} [{len(members)} by side or stage]')
    return out


def strip(name):
    return re.sub(r' \((disorder|finding|situation|event|observable entity)\)$', '', name)


def main(census_path, policy_path, out_path, prefix):
    rules = json.load(open(policy_path, encoding='utf-8'))['allergy_rules']
    back = {k: {c for c, _ in v} for k, v in rules['retired_link_back'].items()
            if not k.startswith('_')}
    rows = list(csv.DictReader(open(census_path, encoding='utf-8'), delimiter='\t'))
    per_list = defaultdict(lambda: {'in': [], 'out': defaultdict(list), 'retired': 0})
    with open(out_path, 'w', encoding='utf-8') as out:
        out.write('list\tcode\tstatus\tname\tproposal\tfamily\n')
        for r in rows:
            key, code, name = r['list'], r['code'], strip(r['name'])
            if r['status'] == 'retired':
                proposal, fam = 'follows the live concept above it', ''
                per_list[key]['retired'] += 1
            elif code in back.get(key, ()):
                proposal, fam = 'in', ''
                per_list[key]['in'].append((code, name))
            else:
                proposal, fam = 'out', family(name)
                per_list[key]['out'][fam].append((code, name))
            out.write(f'{key}\t{code}\t{r["status"]}\t{name}\t{proposal}\t{fam}\n')
            out.flush()
    for key, codes in back.items():
        live = {code for code, _ in per_list[key]['in']}
        if codes - live:
            raise SystemExit(f'retired_link_back {key}: not in the census {sorted(codes - live)}')

    # A concept proposed OUT of several lists is asked once, under all of their definitions
    # (1,268 concepts sit in both "allergic skin reactions" and "not an immediate allergy").
    order = list(DEFINITIONS)
    out_lists = defaultdict(set)
    out_name = {}
    for key, data in per_list.items():
        for members in data['out'].values():
            for code, name in members:
                out_lists[code].add(key)
                out_name[code] = name
    sections = defaultdict(lambda: defaultdict(list))
    for code, keys in out_lists.items():
        lists = tuple(sorted(keys, key=order.index))
        sections[lists][family(out_name[code])].append(out_name[code])

    def head(lists):
        return ''.join(f'Group "{TITLES[k]}". {DEFINITIONS[k]}\n' for k in lists)

    blocks = []
    for key in order:
        data = per_list.get(key)
        if not data:
            continue
        if data['in']:
            pressure = sorted(name for _, name in data['in'] if 'pressure injury' in name.lower())
            items = fold(name for _, name in data['in'] if 'pressure injury' not in name.lower())
            if len(pressure) > 5:
                items.append(f'every concept whose name contains "pressure injury" ({len(pressure)}, '
                             'for example: ' + '; '.join(fold(pressure)[:5]) + ')')
            else:
                items += fold(pressure)
            blocks.append(((key,), head((key,)), f'Proposed IN "{TITLES[key]}" ({len(data["in"])}):',
                           items))
        n_out = sum(len(v) for v in data['out'].values())
        print(f'{key}: {len(data["in"])} in, {n_out} out, {data["retired"]} retired '
              f'concepts follow', flush=True)
    for lists in sorted(sections, key=lambda ls: [order.index(k) for k in ls]):
        where = ' and '.join(f'"{TITLES[k]}"' for k in lists)
        for fam, names in sorted(sections[lists].items(), key=lambda kv: (kv[0] == 'other', kv[0])):
            if fam in BY_WORD:
                words, examples = BY_WORD[fam], fold(names)[:6]
                items = [f'every concept whose name contains {words}, other than any proposed IN '
                         '(for example: '
                         + '; '.join(examples) + ')']
            elif fam in BY_KIND and not set(lists) & BY_KIND[fam][1]:
                kind, _, strict, unless = BY_KIND[fam]
                sure = [n for n in names if re.search(strict, n.lower())
                        and not re.search(unless, n.lower())]
                rest = [n for n in names if n not in sure]
                if sure:
                    blocks.append((lists, head(lists),
                                   f'Proposed OUT of {where}, {fam} ({len(sure)}):',
                                   [f'every one is {kind} (for example: '
                                    + '; '.join(fold(sure)[:8]) + ')']))
                if rest:
                    blocks.append((lists, head(lists),
                                   f'Proposed OUT of {where}, {fam}, one by one ({len(rest)}):', fold(rest)))
                continue
            else:
                items = fold(names)
            blocks.append((lists, head(lists), f'Proposed OUT of {where}, {fam} ({len(names)}):',
                           items))

    intro = ('SNOMED CT once filed each concept below under a group of reactions that decides how '
             'an allergy record is read before a vaccine. SNOMED has since retired the link that '
             'put it there, so it is no longer a subtype of the group. For each, should it be in '
             'the group? I propose IN or OUT. Please confirm, or name each one you would move and '
             'why. A concept in no group is read as an unrecognised reaction.\n\n')
    # A group's definition opens its first block in each paste.
    pastes, body, shown = [], '', None

    def start(key, head, label):
        return (head if shown != key else '') + label + ' '

    for key, head, label, items in blocks:
        chunk = ''
        for item in items:
            piece = item if not chunk else '; ' + item
            lead = start(key, head, label)
            if len(intro) + len(body) + len(lead) + len(chunk) + len(piece) + 40 > MAX_CHARS:
                if chunk:
                    body += lead + chunk + '.\n\n'
                pastes.append(body)
                body, chunk, shown = '', item, None
            else:
                chunk += piece
        if chunk:
            body += start(key, head, label) + chunk + '.\n\n'
            shown = key
    if body:
        pastes.append(body)
    total = len(pastes)
    for old in Path(prefix).parent.glob(Path(prefix).name + '-*.txt'):
        old.unlink()
    for i, text in enumerate(pastes, 1):
        page = f'Open: {total - i + 1} of {total} (this is {i} of {total}).\n\n' + intro + text
        if len(page) > MAX_CHARS + 200:
            raise SystemExit(f'paste {i} is {len(page)} characters')
        Path(f'{prefix}-{i:02d}.txt').write_text(page.rstrip('\n') + '\n', encoding='utf-8')
    print(f'{total} pastes -> {prefix}-NN.txt', flush=True)


if __name__ == '__main__':
    main(*sys.argv[1:5])
