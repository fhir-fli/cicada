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
    ('guidance', (
        'The case expects a schedule that current ACIP recommendations and '
        'CDC\'s data do not have',
        'The outside review found that the patient groups in the HPV and '
        'MenB cases are covered by the routine or shared-decision '
        'recommendation and have no separate risk schedule, that ACIP '
        'lowered the cholera age limit in 2022, and that the pneumococcal '
        'interval now runs from the last pneumococcal dose. CDC\'s current '
        'data agrees, and the engine follows the data.')),
    ('not_in_data', (
        'The case expects a value CDC\'s data or CDSi\'s own rules do not '
        'give',
        'The case expects '
        'an interval the dose does not carry, a past-due date one day off '
        'CDSi\'s rule (the latest date minus one day), a date before the '
        'pregnancy it belongs to, or a dose counted in a risk series when '
        'the only condition sent is a contraindication.')),
    ('season', (
        'The case expects an RSV season the data no longer carries',
        'CDC\'s data holds one RSV season, the current one. These cases '
        'were written for the 2023-24 season.')),
    ('name_dates', (
        'The case\'s name and its dates describe different patients',
        'For 2016-UC-0057 the name says 18 months and the dates give 5 '
        'months; CDC\'s expected date is her first birthday, when the '
        'high-risk rule begins, and the engine keeps a 5-month-old on the '
        'routine schedule. For '
        '2016-UC-0060 the name says 36 months with asplenia; the dates give '
        '2.5 months and the condition sent is a stem cell transplant. '
        'CDC\'s expected earliest date is dose 2 plus 8 weeks. Eight weeks '
        'is the interval of the high-risk series that asplenia opens at 12 '
        'months, and also the recommended (not the earliest) interval of '
        'the routine third dose; the case does not say which it used. For '
        'the patient in the dates no Hib series gives that earliest date: '
        'the transplant series and the routine series both give dose 2 '
        'plus 4 weeks. The engine gives the transplant series no date at '
        'all. No transplant date is recorded; the specification\'s default '
        'for a missing date would count both doses, and the outside review '
        'ruled on 2026-12-29 that a transplant with no date validates no '
        'dose and gets no firm due date. Here the engine follows the review '
        'over the specification, on purpose.')),
    ('removed', (
        'CDC took the observation the case tests out of use',
        'The observation is still defined in the data but no series uses '
        'it. We reported that to CDC as a defect, after the outside review '
        'found that the 2022 recommendation still stood. CDC replied that '
        'the removal was on purpose. So the data is as CDC means it, the '
        'cases are out of date, and our report was wrong.')),
    ('reason', (
        'The case expects an evaluation reason the data cannot produce',
        'Status, dose number and all three dates agree with CDC. Only the '
        'reason given for a dose that does not count differs.')),
    ('series_type', (
        'The case names a series type the selection rules do not select',
        'Each dose in these cases is labelled standard or risk. Found on '
        '2026-12-30, when the test suite began to compare the evaluation '
        'the engine reports for each dose; before that it accepted a match '
        'from any series. In three cases the dose status and the forecast '
        'agree with CDC and only the label differs: CDSi\'s Table 8-14, '
        'read with the equivalent series groups in CDC\'s data, selects '
        'the series of the other type. In 2016-UC-0133 CDC expects a fifth '
        'polio dose to be valid in the standard series, which is complete '
        'at four doses; only the adult risk series counts it. Written for CDC '
        'as finding 18; not yet sent, and not reviewed by the outside '
        'evidence review.')),
    ('dose_number', (
        'The case counts doses that the forecast series does not',
        'Status and dates agree with CDC; only the number of the next dose '
        'differs. CDSi numbers it by the doses that count in the series '
        'being forecast (FORECASTDN-1). In all six cases CDC\'s row also '
        'numbers in doses that count only in another series of the same '
        'patient, for example four childhood polio doses before the '
        'adult booster series of a poliovirus laboratory worker. Until '
        '2026-12-31 the engine matched by a step that no rule states; it was '
        'removed. Written for CDC as finding 21; not yet sent, and not '
        'reviewed by the outside evidence review.')),
    ('data_defect', (
        'CDC\'s data has a defect; the engine follows the data and its '
        'answer is clinically wrong',
        'The outside review found the engine\'s date wrong in both. For '
        '2016-UC-0198 CDC\'s expected answer is the right one. For '
        '2016-UC-0153 it put the right date earlier than CDC\'s as well. '
        'The engine is left following the published data on purpose, so '
        'that it stays an implementation of what CDC publishes; both '
        'defects are reported to CDC.')),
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
            if n in replies:
                say(f'CDC\'s reply to finding {n}, verbatim: "{replies[n]}"')
            else:
                # Findings 10 and later have not been sent or answered.
                say(f'Finding {n} has no reply from CDC yet.')
        unreported = [c for c, (o, nums) in outcomes.items()
                      if o == key and not nums]
        if unreported:
            say('')
            say(f'Not yet reported to CDC: {", ".join(unreported)}.')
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
