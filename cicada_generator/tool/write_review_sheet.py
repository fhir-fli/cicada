#!/usr/bin/env python3
"""Write CROSSWALK-REVIEW.tsv: the ICD-10-CM rows only a clinician can grade.

WHY. derive_icd10_observation_rows.py grades an (observation, ICD-10-CM code)
pair 'wider' when every SNOMED concept NLM maps to the code is evidence of the
observation. The rest need a person. Three kinds go on the sheet:
  * NLM partial rows: at least half of the SNOMED concepts NLM maps to the code
    are the observation;
  * NLM minority rows: some, but under half. Until 2026-10-18 these were
    dropped unreviewed, which lost codes whose meaning is the observation
    (I20.9 angina pectoris under 016 chronic heart disease, 6 of 14; Z90.81
    acquired absence of spleen under 160, 1 of 6);
  * rows the hand-typed 2026-02-06 crosswalk held that the derivation neither
    grades 'wider' nor puts on the sheet;
  * 'wider' rows reached only through a CDC code broader than the observation,
    or listed one by one, in observation_map_policy.json (broad_codes,
    review_rows; added 2026-10-21);
  * billable codes NLM's map never reaches that sit under the parent of a code
    that counts (derive_icd10_observation_rows.unmapped_neighbours; added
    2026-12-14), with a tentative yes marked unsure, to go to OpenEvidence;
  * rows NLM's map never reaches, added by a ruling in
    observation_map_policy.json (added_icd10cm), written already decided
    'yes' with the ruling as 'decided by';
  * every other 'wider' row: every SNOMED concept NLM maps to the code is the
    observation (added 2026-12-16). Until then these counted with no review at
    all, and OpenEvidence, answering other questions, named codes among them
    that are wrong: H54.8 legal blindness under 186 HIV, gestational diabetes
    under 014, latent tuberculosis Z22.7 under 031. They are written with a
    tentative yes and keep counting until a decision says no (Grey,
    2026-12-16: send all of them to OpenEvidence);
  * codes NLM's map never reaches that a published code list for the
    condition holds (crosswalk/vsac_picks.json, read by vsac_picks.py; added
    2026-12-17 after G71.01 Duchenne was found missing from 285). Claude's
    proposal comes from the picks file; counted only on a reviewed yes;
  * the final widening (Grey, 2026-12-17): every billable code that is a
    sibling of, or shares a 3-character category with, a counted code
    (crosswalk/neighbour_pairs.tsv, written once by neighbour_census.py), with
    Claude's read of each (crosswalk/neighbour_reads.tsv, neighbour_reads.py).
    Same-category codes Claude reads as a clear no are written decided no and
    not asked; the rest go to OpenEvidence. Counted only on a yes.
Observations in observation_map_policy.json's not_from_a_code list get no NLM
rows; their hand-typed rows stay on the sheet, marked.

Until 2026-10-18 the sheet was written by a one-off script, so it could not be
rebuilt when the derivation changed. This writer carries every hand-entered
column over by (observation, ICD-10-CM code): Grey's decision, and Claude's
proposal with its reason. A row whose key no longer exists is reported, not
silently dropped. build_observation_concept_map.py reads only the decision
column.

Usage: write_review_sheet.py <schedule.json> <META dir> <policy.json> <CROSSWALK-REVIEW.tsv>
                             [<VSAC package dir>]
With the VSAC package, vsac_picks.json beside policy.json adds its rows.
neighbour_pairs.tsv and neighbour_reads.tsv beside policy.json are always read.
"""
import csv
import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import derive_icd10_observation_rows as derive_icd  # noqa: E402
import vsac_picks  # noqa: E402
import neighbour_reads  # noqa: E402
import umls_snomed  # noqa: E402

# The hand-typed crosswalk was deleted in 97e46867; its last version is read
# from git so the sheet stays reproducible.
OLD_CROSSWALK = '97e46867^:cicada_generator/lib/crosswalk/observation_crosswalk.json'

HEADER = ['decision (yes/no)', 'observation', 'observation title', 'icd10cm', 'icd10cm name',
          'SNOMED concepts NLM maps here', 'of which are this observation',
          'examples of the others', 'why it is here',
          'proposed (Claude)', 'unsure', 'why proposed', 'decided by']
CARRIED = ('decision (yes/no)', 'proposed (Claude)', 'unsure', 'why proposed', 'decided by')
PARTIAL = 'NLM map: most, not all, of the SNOMED concepts mapped to this code are this observation'
MINORITY = 'NLM map: under half of the SNOMED concepts mapped to this code are this observation'
HAND = 'hand-typed 2026-02-06 file; NLM map does not confirm it'
ADDED = 'added by a ruling (observation_map_policy.json added_icd10cm); NLM map does not reach it'
# write_oe_code_questions.py sends every row with this reason to OpenEvidence.
BROAD = 'NLM map: every SNOMED concept mapped here is this observation, but '
# Every SNOMED concept NLM maps here is the observation and no broad code is
# involved: counted unless the decision is no.
WHOLE = 'NLM map: every SNOMED concept mapped here is this observation; never reviewed until 2026-12-16'
WHOLE_PROPOSED = ('every SNOMED CT concept the National Library of Medicine maps to this code is this '
                  'condition; never reviewed by a person')
UNMAPPED = 'NLM map reaches no SNOMED concept here; it sits beside codes that count, under '


def main(schedule_path, meta, policy_path, sheet_path, vsac_dir=None):
    policy = json.load(open(policy_path, encoding='utf-8'))
    not_from = {k for k in policy['not_from_a_code'] if not k.startswith('_')}
    # The same roots the map builder uses: CDC's codes plus what replaces the
    # retired ones (snomed_history.py), so the sheet and the map cannot disagree.
    with_new, _, policy = derive_icd.with_successors(derive_icd.cdc_snomed(schedule_path), meta, policy)
    observations = derive_icd.asserting_roots(with_new, policy)
    titles = {k: ' '.join((v[0] or '').split()) for k, v in observations.items()}

    previous = {}
    if Path(sheet_path).exists():
        for row in csv.DictReader(open(sheet_path, encoding='utf-8'), delimiter='\t'):
            previous[(row['observation'], row['icd10cm'])] = {k: row.get(k, '') or '' for k in CARRIED}

    broad, review_rows = derive_icd.policy_review(policy)
    rows, wider, unmapped = {}, set(), {}
    for d in derive_icd.derive(observations, meta, broad, review_rows):
        key = (d['observation'], d['icd10cm'])
        if d['grade'] == 'wider' and d['review'] and d['observation'] not in not_from:
            rows[key] = [d['observation'], titles.get(d['observation'], ''), d['icd10cm'], d['display'],
                         str(d['nlm_sources']), str(d['sources_in_observation']), d['example_outside'],
                         BROAD + d['review']]
        elif d['grade'] == 'wider':
            wider.add(key)
            if d['observation'] not in not_from:
                rows[key] = [d['observation'], titles.get(d['observation'], ''), d['icd10cm'], d['display'],
                             str(d['nlm_sources']), str(d['sources_in_observation']), d['example_outside'],
                             WHOLE]
        elif d['grade'] == 'unmapped':
            if d['observation'] not in not_from:
                unmapped[key] = (d['display'], d['review'])
        elif d['observation'] not in not_from:
            why = PARTIAL if d['sources_in_observation'] * 2 >= d['nlm_sources'] else MINORITY
            rows[key] = [d['observation'], titles.get(d['observation'], ''), d['icd10cm'], d['display'],
                         str(d['nlm_sources']), str(d['sources_in_observation']), d['example_outside'], why]

    # A candidate the hand-typed file or a ruling already holds stays that row.
    for key, (display, beside) in unmapped.items():
        rows[key] = [key[0], titles.get(key[0], ''), key[1], display, '0', '0', '', UNMAPPED + beside]

    cm_codes = umls_snomed.icd10cm_codes(meta)
    # Billable codes a CMS release added after the UMLS release (icd10cm_release.py).
    crosswalk = Path(policy_path).resolve().parent
    # Kept apart from cm_codes: added to it, the codes a release turned into
    # headings (I49.8) would be dropped from the published lists (review
    # 2026-12-18); only the neighbour pairs use these names.
    release_codes = dict(cm_codes)
    for path in sorted(crosswalk.glob('icd10cm_fy*.tsv')):
        for r in csv.DictReader(open(path, encoding='utf-8', newline=''), delimiter='\t'):
            if r['change'] == 'added':
                release_codes.setdefault(r['icd10cm'], r['name'])
    old = json.loads(subprocess.run(['git', 'show', OLD_CROSSWALK], capture_output=True, text=True,
                                    check=True, cwd=Path(sheet_path).resolve().parent).stdout)
    for obs, systems in old.items():
        if obs.startswith('_'):
            continue
        for e in systems.get('ICD10CM', []):
            key = (obs, e['code'])
            if key in wider or (key in rows and key not in unmapped):
                continue
            unmapped.pop(key, None)
            why = HAND + (' (observation is never taken from a code)' if obs in not_from else '')
            if e['code'] not in cm_codes:
                why += ' (not an ICD-10-CM code in this release)'
            rows[key] = [obs, titles.get(obs, ''), e['code'], e['text'], '', '', '', why]

    # Rows NLM's map never reaches, added by a ruling in the policy file. The
    # ruling is the decision, so these rows are written decided.
    added = {}
    for k, source in policy.get('added_icd10cm', {}).items():
        if k.startswith('_'):
            continue
        obs, icd = k.split('|')
        key = (obs, icd)
        if icd not in cm_codes:
            raise SystemExit(f'added_icd10cm {k}: not an ICD-10-CM code in this release')
        if key in wider or (key in rows and key not in unmapped):
            raise SystemExit(f'added_icd10cm {k}: already derived; decide it on the sheet instead')
        unmapped.pop(key, None)
        rows[key] = [obs, titles.get(obs, ''), icd, cm_codes[icd], '', '', '', ADDED]
        added[key] = source

    # Codes a published list for the condition holds that nothing above put on
    # the sheet (vsac_picks.py). Claude's proposal: the picks file's, else yes.
    from_lists, proposals = {}, []
    if vsac_dir:
        picks_path = Path(policy_path).resolve().parent / 'vsac_picks.json'
        listed = vsac_picks.picked(picks_path, vsac_dir, cm_codes)
        proposals = vsac_picks.proposals(picks_path)
        for (obs, icd), why in listed.items():
            key = (obs, icd)
            if key in rows or key in wider or obs in not_from:
                continue
            rows[key] = [obs, titles.get(obs, ''), icd, cm_codes[icd], '0', '0', '', why]
            from_lists[key] = why
        # A rule that matches no listed row is dead or mistyped (2026-12-17:
        # a review found two); stop rather than keep a rule nobody checks.
        dead = [r for r in proposals
                if not any(vsac_picks.propose([r], k, cm_codes[k[1]], w)['why proposed'] == r['why']
                           for k, w in listed.items() if k[0] == r['observation'])]
        if dead:
            raise SystemExit(f'vsac_picks.json proposal rules that match no listed code: {dead}')

    # The final widening: the frozen neighbour pairs and Claude's read of each.
    neighbours = {}
    pairs_paths = [crosswalk / 'neighbour_pairs.tsv'] + sorted(crosswalk.glob('neighbour_pairs_fy*.tsv'))
    for key, (kind, beside, name, cols) in neighbour_reads.read(
            pairs_paths, crosswalk / 'neighbour_reads.tsv').items():
        if key in rows or key in wider or key[0] in not_from:
            continue
        if key[1] not in release_codes:
            raise SystemExit(f'neighbour pairs {key}: not an ICD-10-CM code in this release')
        rows[key] = [key[0], titles.get(key[0], ''), key[1], release_codes[key[1]], '0', '0', '',
                     f'{neighbour_reads.WHY}{kind} of {beside})']
        neighbours[key] = cols

    with open(sheet_path, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, delimiter='\t')
        w.writerow(HEADER)
        for key in sorted(rows):
            kept = previous.get(key, {})
            if key in added:
                kept = {'decision (yes/no)': 'yes', 'decided by': added[key]}
            elif rows[key][-1] == WHOLE and not kept.get('proposed (Claude)'):
                # Claude's tentative answer for OpenEvidence; the row counts
                # until a decision says no.
                kept = {**kept, 'proposed (Claude)': 'yes', 'why proposed': WHOLE_PROPOSED}
            elif key in from_lists and not kept.get('proposed (Claude)'):
                kept = {**kept, **vsac_picks.propose(proposals, key, cm_codes[key[1]], from_lists[key])}
            elif key in neighbours:
                # The reads file is the source of Claude's read, so a corrected
                # read reaches the sheet on the next rebuild (review
                # 2026-12-17). Only an answer OpenEvidence gave to the row
                # itself is kept over it.
                own = kept.get('decided by', '')
                if not (own.startswith('OpenEvidence') and not own.endswith(neighbour_reads.APPLIED)):
                    kept = dict(neighbours[key])
            elif key in unmapped and not kept.get('proposed (Claude)'):
                # Claude's tentative answer for OpenEvidence; not a decision.
                kept = {**kept, 'proposed (Claude)': 'yes', 'unsure': 'unsure',
                        'why proposed': 'not in the SNOMED CT map, so never reviewed; '
                                        'codes beside it under ' + unmapped[key][1] + ' count'}
            w.writerow([kept.get('decision (yes/no)', '')] + rows[key] +
                       [kept.get(k, '') for k in CARRIED[1:]])
            f.flush()
    gone = sorted(k for k in previous if k not in rows)
    decided_gone = [k for k in gone if previous[k]['decision (yes/no)'].strip()]
    print(f'{len(rows)} rows -> {sheet_path}; {len(gone)} earlier rows no longer on the sheet '
          f'({len(decided_gone)} of them decided: {decided_gone})', flush=True)
    new = sorted(k for k in rows if k not in previous)
    print(f'{len(new)} rows new to the sheet', flush=True)


if __name__ == '__main__':
    if len(sys.argv) not in (5, 6):
        raise SystemExit(__doc__)
    main(*sys.argv[1:6])
