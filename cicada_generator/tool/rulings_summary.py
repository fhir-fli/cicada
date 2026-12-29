#!/usr/bin/env python3
"""Writes RULINGS-SUMMARY.md: the CDC test cases the engine disagrees with,
grouped by outcome, one row each, for a reader who has not seen the project.

Every row is built from files that already hold the facts: the ruling and the
exact difference from cicada/test/rulings.dart, CDC's own name for the case
from CDSI-DISPUTED-CASES.md, and CDC's reply from
cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md. Only the
outcome group and the finding number come from
cicada_generator/lib/crosswalk/rulings_outcomes.tsv.

usage, from the repository root:
  python3 -I cicada_generator/tool/rulings_summary.py            # write
  python3 -I cicada_generator/tool/rulings_summary.py --check    # exit 1 if stale
"""
import collections
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
RULINGS = ROOT / 'cicada/test/rulings.dart'
DISPUTED = ROOT / 'CDSI-DISPUTED-CASES.md'
OUTCOMES = ROOT / 'cicada_generator/lib/crosswalk/rulings_outcomes.tsv'
REPLY = ROOT / 'cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md'
OUT = ROOT / 'RULINGS-SUMMARY.md'

# In the order printed. Each: heading, what it means.
GROUPS = collections.OrderedDict([
    ('older', (
        'The case is older than the supporting data',
        'The case expects a series, interval, season or reason that CDC\'s '
        'current supporting data no longer holds. The engine follows the '
        'data. Reported to CDC as one finding.')),
    ('older_unreported', (
        'Same kind, not yet reported to CDC',
        'Ruled the same way as two cases in the group before it, but left out '
        'of the report sent to CDC.')),
    ('removed', (
        'CDC removed the observation the case tests',
        'We first reported the missing observation as a data defect. CDC '
        'replied that it was removed on purpose and the cases will change. '
        'Our report was wrong; the engine, following the data, was not.')),
    ('reason', (
        'The case expects an evaluation reason the data cannot produce',
        'Status, dose number and all three dates agree with CDC. Only the '
        'reason given for a dose that does not count differs.')),
    ('self', (
        'The case contradicts itself',
        'Decided inside the project. Not put to an outside review and not '
        'reported to CDC.')),
    ('data_defect', (
        'CDC\'s data has a defect; the case\'s answer is the clinically right '
        'one',
        'The engine follows the published data and so gives an answer that '
        'is clinically wrong for this patient. It is left that way on '
        'purpose, so that it stays an implementation of what CDC publishes; '
        'both defects are reported to CDC.')),
])


def dart_strings(text):
    """The string literals in a piece of Dart, joined (adjacent literals)."""
    out = []
    for m in re.finditer(r"'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\"", text):
        s = m.group(1) if m.group(1) is not None else m.group(2)
        out.append(s.replace("\\'", "'").replace('\\"', '"'))
    return out


def read_rulings():
    text = RULINGS.read_text(encoding='utf-8')
    body = text[text.index('const rulings = <String, Ruling>{'):]
    rulings = collections.OrderedDict()
    blocks = re.split(r"\n  '([0-9A-Z-]+)': Ruling\(\n", body)
    for case, block in zip(blocks[1::2], blocks[2::2]):
        citation, rest = block.split('mismatches:', 1)
        citation = citation.split('citation:', 1)[1]
        # Comment lines inside the list are not mismatch lines.
        rest = '\n'.join(l for l in rest.split('\n')
                         if not l.strip().startswith('//'))
        rulings[case] = (''.join(dart_strings(citation)), dart_strings(rest))
    return rulings


def read_names():
    names, case = {}, None
    for line in DISPUTED.read_text(encoding='utf-8').split('\n'):
        if line.startswith('### '):
            case = line[4:].strip()
        elif line.startswith('Test_Case_Name') and case:
            names[case] = ' '.join(line[len('Test_Case_Name'):].split())
    return names


def read_replies():
    """Finding number -> CDC's words, verbatim, from the reply file."""
    text = ' '.join(REPLY.read_text(encoding='utf-8').split())
    replies = {}
    for m in re.finditer(r' (\d)\. [^"]*? CDSi: "([^"]*)"', text):
        replies[m.group(1)] = m.group(2)
    return replies


def read_outcomes():
    rows = collections.OrderedDict()
    lines = OUTCOMES.read_text(encoding='utf-8').rstrip('\n').split('\n')
    assert lines[0] == 'case\toutcome\tcdc_finding', lines[0]
    for line in lines[1:]:
        case, outcome, finding = line.split('\t')
        assert case not in rows, case
        assert outcome in GROUPS, (case, outcome)
        rows[case] = (outcome, [f.strip() for f in finding.split(',')
                                if f.strip()])
    return rows


def cell(text):
    return text.replace('|', '\\|')


def build():
    rulings, names = read_rulings(), read_names()
    outcomes, replies = read_outcomes(), read_replies()
    if set(rulings) != set(outcomes):
        raise SystemExit(
            'rulings.dart and rulings_outcomes.tsv name different cases: '
            f'{sorted(set(rulings) ^ set(outcomes))}')
    missing = sorted(set(rulings) - set(names))
    if missing:
        raise SystemExit(f'no CDC case name for {missing}')
    count = collections.Counter(o for o, _ in outcomes.values())
    healthy = sum(1 for c in rulings if '-UC-' not in c)
    out = []
    say = out.append
    say('# The CDC test cases the engine disagrees with')
    say('')
    say('Written by cicada_generator/tool/rulings_summary.py. Do not edit; '
        'change its sources and run it again.')
    say('')
    say('cicada is an immunization forecasting engine that implements CDC\'s '
        'Clinical Decision Support for Immunization (CDSi) logic and '
        'supporting data. CDC publishes test cases with expected answers: '
        'healthy childhood and adult cases, and underlying-conditions cases. '
        f'The engine differs from CDC\'s expected answer in {len(rulings)} '
        f'cases ({healthy} healthy, {len(rulings) - healthy} '
        'underlying-conditions). Each was looked at one by one and the '
        'engine was left differing on purpose. The test suite checks that '
        'each still differs in exactly the way written here.')
    say('')
    say('"OpenEvidence" below is an outside evidence-review service the '
        'questions were put to, with ACIP and MMWR citations. "MMWR 69(9)" '
        'means volume 69, number 9. Section and finding numbers point to '
        'CDSI-OE-ADJUDICATED.md and CDC-REPORT.md in this repository.')
    say('')
    say('| Outcome | Cases |')
    say('| --- | --- |')
    for key, (heading, _) in GROUPS.items():
        say(f'| {heading} | {count[key]} |')
    say(f'| Total | {len(rulings)} |')
    for key, (heading, meaning) in GROUPS.items():
        say('')
        say(f'## {heading} ({count[key]})')
        say('')
        say(meaning)
        findings = []
        for case, (outcome, nums) in outcomes.items():
            if outcome == key:
                findings += [n for n in nums if n not in findings]
        for n in findings:
            say('')
            say(f'CDC\'s reply to finding {n}, verbatim: "{replies[n]}"')
        say('')
        say('| Case | CDC\'s name for the case | Where the engine differs '
            '(expected = CDC) | Ruling and where it is written |')
        say('| --- | --- | --- | --- |')
        for case, (outcome, nums) in outcomes.items():
            if outcome != key:
                continue
            citation, mismatches = rulings[case]
            say(f'| {case} | {cell(names[case])} | '
                f'{cell("; ".join(mismatches))} | {cell(citation)} |')
    return '\n'.join(out) + '\n'


def main():
    text = build()
    if '--check' in sys.argv[1:]:
        if not OUT.exists() or OUT.read_text(encoding='utf-8') != text:
            print('RULINGS-SUMMARY.md is stale: run '
                  'cicada_generator/tool/rulings_summary.py', flush=True)
            raise SystemExit(1)
        return
    OUT.write_text(text, encoding='utf-8')
    print(f'wrote {OUT}', flush=True)


if __name__ == '__main__':
    main()
