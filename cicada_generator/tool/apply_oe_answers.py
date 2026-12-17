#!/usr/bin/env python3
"""Write OpenEvidence answers into SNOMED-SUBTYPE-REVIEW.tsv or CROSSWALK-REVIEW.tsv.

The sheet's code column (snomed or icd10cm) names the answers' code column.

WHY. The review sheet's 'decision (yes/no)' and 'decided by' columns are the
ruling record: write_snomed_closure.py keeps a broad-code route only when the
decision is 'yes', and write_oe_code_questions.py stops asking once 'decided
by' starts with 'OpenEvidence'. Answers come back from OpenEvidence one paste
at a time; each batch is transcribed into a TSV under
cicada_generator/lib/crosswalk/oe_answers/ (columns: observation, snomed,
decision, decided by) and applied here, so the sheet can be rebuilt from the
committed inputs.

Checks, each of which stops before anything is written:
- every answer's (observation, snomed) is a row on the sheet;
- no key is answered twice in the inputs;
- decision is 'yes' or 'no' and 'decided by' starts with 'OpenEvidence ';
- a row already decided by OpenEvidence is left alone only if it carries the
  same decision and 'decided by'; a different earlier decision stops the run,
  unless the answer has a 'supersedes' column naming that earlier decision.
  That column is for OpenEvidence reversing itself when asked about a
  conflict between its own answers (2026-12-17: sibling codes answered both
  ways in different conversations); its 'decided by' must say so.
  A row decided by Claude alone is overwritten (Grey, 2026-12-14: those rows
  go to OpenEvidence too).

After applying, rerun cicada_generator/tool/rebuild_observation_map.sh. That
also rebuilds OE-PASTE/, renumbering the files still open, so run it only
when no paste batch is in progress.

Usage: apply_oe_answers.py <SNOMED-SUBTYPE-REVIEW.tsv | CROSSWALK-REVIEW.tsv> <answers.tsv>...
"""
import csv
import sys

DECISION = 'decision (yes/no)'
DECIDED_BY = 'decided by'


def main(sheet_path, answer_paths):
    with open(sheet_path, encoding='utf-8', newline='') as f:
        reader = csv.DictReader(f, delimiter='\t')
        header = reader.fieldnames
        rows = list(reader)
    code_col = 'snomed' if 'snomed' in header else 'icd10cm'
    by_key = {(r['observation'], r[code_col]): r for r in rows}
    if len(by_key) != len(rows):
        raise SystemExit(f'sheet has duplicate (observation, {code_col}) keys')

    answers = {}
    for path in answer_paths:
        with open(path, encoding='utf-8', newline='') as f:
            for a in csv.DictReader(f, delimiter='\t'):
                key = (a['observation'].strip(), a[code_col].strip())
                decision = a['decision'].strip()
                decided_by = a['decided by'].strip()
                if key in answers:
                    raise SystemExit(f'{path}: {key} answered twice')
                if key not in by_key:
                    raise SystemExit(f'{path}: {key} is not on the sheet')
                if decision not in ('yes', 'no'):
                    raise SystemExit(f'{path}: {key} decision {decision!r}')
                if not decided_by.startswith('OpenEvidence '):
                    raise SystemExit(f'{path}: {key} decided by {decided_by!r}')
                supersedes = (a.get('supersedes') or '').strip()
                if supersedes not in ('', 'yes', 'no'):
                    raise SystemExit(f'{path}: {key} supersedes {supersedes!r}')
                answers[key] = (decision, decided_by, supersedes)

    changed = same = 0
    for key, (decision, decided_by, supersedes) in answers.items():
        r = by_key[key]
        old = (r[DECISION].strip(), r[DECIDED_BY].strip())
        if old == (decision, decided_by):
            same += 1
            continue
        if old[1].startswith('held'):
            raise SystemExit(f'{key} is held for a policy question; answer it there')
        if old[0] and old[1].startswith('OpenEvidence') and supersedes != old[0]:
            raise SystemExit(f'{key} already decided {old}; answer says {decision}'
                             + (f' and supersedes {supersedes!r}' if supersedes else ''))
        r[DECISION], r[DECIDED_BY] = decision, decided_by
        changed += 1

    with open(sheet_path, 'w', encoding='utf-8', newline='') as f:
        w = csv.DictWriter(f, fieldnames=header, delimiter='\t')
        w.writeheader()
        w.writerows(rows)
    yes = sum(1 for d, _, _ in answers.values() if d == 'yes')
    print(f'{len(answers)} answers ({yes} yes, {len(answers) - yes} no): '
          f'{changed} written, {same} already there', flush=True)


if __name__ == '__main__':
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    main(sys.argv[1], sys.argv[2:])
