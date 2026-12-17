#!/usr/bin/env python3
"""Write an OpenEvidence answer file for pastes whose tentative answers all held.

WHY. Most ICD-10-CM pastes come back "every tentative answer holds". Typing
each row by hand is where transcription errors come in (2026-12-14: a
7th-character expansion wrote T80.29XXA). This reads the codes a paste file
asked (write_oe_code_questions.pasted_codes) and the tentative answer and
reason the review sheet holds for each, and writes them as OpenEvidence's
decision. Apply the result with apply_oe_answers.py, which refuses a held
row and never overwrites an earlier OpenEvidence decision.

Use it only when OpenEvidence said every tentative answer in those files
holds. A row it answered differently, or a reason it corrected, goes in
--override as observation|code=decision|reason (decision yes or no).

Prints, per file, how many rows are yes and no, so the counts can be checked
against the counts OpenEvidence gave before applying.

When OpenEvidence lists the codes it answered yes, give them all in
--expect-yes (codes, any observation): the run stops unless the yes codes it
writes are exactly that set, so a code OpenEvidence skipped or answered
differently cannot pass unnoticed.

Usage: oe_held_answers.py <CROSSWALK-REVIEW.tsv> <date> <out.tsv> <paste file>...
       [--override K=V ...] [--expect-yes CODE ...]
A paste file Grey has deleted can be given as git:<path>, read from HEAD.
"""
import csv
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from write_oe_code_questions import pasted_codes, self_contained  # noqa: E402


def read_paste(arg):
    if arg.startswith('git:'):
        return subprocess.run(['git', 'show', f'HEAD:{arg[4:]}'], capture_output=True, text=True,
                              check=True).stdout
    return Path(arg).read_text(encoding='utf-8')


def main(argv):
    expect = None
    if '--expect-yes' in argv:
        i = argv.index('--expect-yes')
        argv, expect = argv[:i], set(argv[i + 1:])
    if '--override' in argv:
        i = argv.index('--override')
        args, overrides = argv[:i], argv[i + 1:]
    else:
        args, overrides = argv, []
    sheet, date, out_path, *pastes = args
    rows = {(r['observation'], r['icd10cm']): r
            for r in csv.DictReader(open(sheet, encoding='utf-8'), delimiter='\t')}
    titles = {r['observation']: r['observation title'] for r in rows.values()}
    fixed = {}
    for o in overrides:
        key, _, value = o.partition('=')
        decision, _, reason = value.partition('|')
        if decision not in ('yes', 'no') or not reason:
            raise SystemExit(f'override {o}: want observation|code=yes|reason or no|reason')
        fixed[tuple(key.split('|'))] = (decision, reason)
    seen = set()
    yes = set()
    with open(out_path, 'w', encoding='utf-8', newline='') as f:
        # Plain tab-joined lines, like the hand-written answer files: csv
        # quoting would wrap every reason that quotes a condition title.
        def write(fields):
            if any('\t' in x or '\n' in x for x in fields):
                raise SystemExit(f'tab or newline in {fields}')
            f.write('\t'.join(fields) + '\n')
        write(['observation', 'icd10cm', 'decision', 'decided by'])
        for paste in pastes:
            counts = {'yes': 0, 'no': 0}
            for key in sorted(pasted_codes(read_paste(paste))):
                row = rows.get(key)
                if row is None:
                    raise SystemExit(f'{paste}: {key} is not on the sheet')
                if key in fixed:
                    decision, reason = fixed.pop(key)
                else:
                    decision = row['proposed (Claude)'].strip()
                    if decision not in ('yes', 'no'):
                        raise SystemExit(f'{paste}: {key} has no tentative answer')
                    reason = 'tentative answer held; ' + self_contained(row['why proposed'], titles)
                write([key[0], key[1], decision, f'OpenEvidence {date}: {reason}'])
                f.flush()
                counts[decision] += 1
                if decision == 'yes':
                    yes.add(key[1])
                seen.add(key)
            print(f'{paste}: {counts["yes"]} yes, {counts["no"]} no', flush=True)
    if fixed:
        raise SystemExit(f'overrides not in any paste: {sorted(fixed)}')
    if expect is not None and yes != expect:
        raise SystemExit(f'yes codes differ from --expect-yes: written but not expected '
                         f'{sorted(yes - expect)}; expected but not written {sorted(expect - yes)}')
    print(f'{len(seen)} rows -> {out_path}', flush=True)


if __name__ == '__main__':
    main(sys.argv[1:])
