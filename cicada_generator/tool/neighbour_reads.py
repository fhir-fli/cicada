"""Claude's read of each neighbour pair (crosswalk/neighbour_pairs.tsv).

neighbour_census.py fixed the last widening of the review on 2026-12-17: every
billable ICD-10-CM code that is a sibling of, or shares a 3-character category
with, a code counted for the same observation. Claude read every pair, and
crosswalk/neighbour_reads.tsv holds the reads as rules:

  observation  the CDSi observation
  codes        space-separated code prefixes; empty means any code
  names        a regular expression on the code's name (case-insensitive); empty means any
  read         yes, no or unsure
  decided by   an earlier OpenEvidence ruling that settles the pair; empty otherwise
  why          the reason, shown to OpenEvidence as Claude's

Within an observation the first rule that matches wins. Every pair must match
a rule and every rule must match a pair, or the build stops.

What becomes of a pair (Grey, 2026-12-17, "do it, and we'll see"):
  * a rule with 'decided by': written decided, from that ruling;
  * every sibling: asked of OpenEvidence (95% of siblings asked before were yes);
  * same category, read yes or unsure: asked;
  * same category, read no: written decided no by Claude alone (CLAUDE_NO) and
    not asked. Same-category pairs were 30% yes overall; these are the ones
    whose name says they are not the condition.
A neighbour row counts only on a yes.
"""
import csv
import re

CLAUDE_NO = 'Claude alone, clear no, not asked (final review scope, Grey 2026-12-17)'
# Every 'decided by' in the reads file ends so: an earlier OpenEvidence ruling
# Claude applied to a code OpenEvidence did not see. A row's own OpenEvidence
# answer never ends so, which is how the sheet writer tells them apart.
APPLIED = ', applied by Claude to this code'
# The sheet's "why it is here" for these rows; the census kind follows it.
WHY = 'not in the SNOMED CT map or a code list; final-scope neighbour ('


def _rules(reads_path):
    rules = []
    for r in csv.DictReader(open(reads_path, encoding='utf-8', newline=''), delimiter='\t'):
        if r['read'] not in ('yes', 'no', 'unsure'):
            raise SystemExit(f'neighbour_reads.tsv: read must be yes, no or unsure: {r}')
        codes, names = r['codes'].split(), r['names'].strip()
        if not codes and not names:
            raise SystemExit(f'neighbour_reads.tsv: a rule needs codes or names: {r}')
        if r['decided by'].strip() and not r['decided by'].strip().endswith(APPLIED):
            raise SystemExit(f'neighbour_reads.tsv: decided by must end {APPLIED!r}: {r}')
        rules.append({**r, 'codes': tuple(codes), 'names': names, 'decided by': r['decided by'].strip()})
    return rules


def _match(rules, obs, code, name):
    for r in rules:
        if r['observation'] != obs:
            continue
        if r['codes'] and not code.startswith(r['codes']):
            continue
        if r['names'] and not re.search(r['names'], name, re.I):
            continue
        return r
    return None


def read(pairs_paths, reads_path):
    """{(observation, code): (kind, beside, name, columns)}.

    pairs_paths: neighbour_pairs.tsv (2026-12-17) and one
    neighbour_pairs_<release>.tsv per later ICD-10-CM release (release_census.py).

    columns holds the sheet's carried columns for a new row: decision,
    proposed (Claude), unsure, why proposed, decided by.
    """
    rules = _rules(reads_path)
    used, out, missing = set(), {}, []
    pairs = [p for path in pairs_paths
             for p in csv.DictReader(open(path, encoding='utf-8', newline=''), delimiter='\t')]
    for p in pairs:
        key = (p['observation'], p['icd10cm'])
        if key in out:
            raise SystemExit(f'neighbour_pairs.tsv: {key} twice')
        r = _match(rules, key[0], key[1], p['icd10cm name'])
        if r is None:
            missing.append(key)
            continue
        used.add(id(r))
        if r['decided by']:
            cols = {'decision (yes/no)': r['read'], 'proposed (Claude)': r['read'],
                    'why proposed': r['why'], 'decided by': r['decided by']}
        elif p['kind'] == 'same category' and r['read'] == 'no':
            cols = {'decision (yes/no)': 'no', 'proposed (Claude)': 'no',
                    'why proposed': r['why'], 'decided by': CLAUDE_NO}
        elif r['read'] == 'unsure':
            cols = {'proposed (Claude)': 'no', 'unsure': 'unsure', 'why proposed': r['why']}
        else:
            cols = {'proposed (Claude)': r['read'], 'why proposed': r['why']}
        out[key] = (p['kind'], p['counted codes beside it'], p['icd10cm name'], cols)
    if missing:
        raise SystemExit(f'{len(missing)} neighbour pairs match no read: {missing[:20]}')
    dead = [(r['observation'], r['codes'], r['names']) for r in rules if id(r) not in used]
    if dead:
        raise SystemExit(f'neighbour_reads.tsv rules that match no pair: {dead}')
    return out
