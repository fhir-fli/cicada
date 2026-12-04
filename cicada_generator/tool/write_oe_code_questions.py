#!/usr/bin/env python3
"""Write the unsure rows of CROSSWALK-REVIEW.tsv as OpenEvidence questions.

Rows reached only through a broad CDC code go to OpenEvidence whether or not
Claude was sure, until OpenEvidence has answered them (Grey, 2026-10-21: "You
should review them AND open evidence should review them").
A row whose 'decided by' starts with HELD is waiting on a hand-written policy
question in the extra-questions file and is not asked again code by code.

Grey pastes each question into OpenEvidence as it stands, so nothing in a
question may point into this repository. Each question is its own file in
OE-PASTE/ at the repository root, so Grey opens one file, selects all and
pastes it (2026-12-04: "OpenEvidence can't take that large chunk of text all
at once ... I don't want to [work out how big a chunk it can manage]").
No file is longer than MAX_CHARS. OpenEvidence publishes no input limit
(searched 2026-12-04); the largest question it answered from this tool was
5,415 characters (the file as of 1bde908f^), so MAX_CHARS stays under it.
Questions are per CDSi observation; within one, codes sharing a tentative
answer and reason are listed under that answer once, and the 7th-character
variants of one ICD-10-CM code (A, D, S ...) that share a proposal are folded
into one line. CHART-CODE-OE-QUESTIONS.md is the index: its first line gives
the open count. Rebuild after every change to the sheet (OE-PASTE/ is derived
and rewritten whole); delete a file once its answers are copied into the
decision column.

The SNOMED CT subtype sheet (SNOMED-SUBTYPE-REVIEW.tsv, written by
write_snomed_closure.py; added 2026-11-29) is asked the same way: every row
is a subtype reached only through a broad CDC code, so every row goes until
OpenEvidence has answered it. Its sections follow the ICD-10-CM ones.

Usage: write_oe_code_questions.py <CROSSWALK-REVIEW.tsv> <index.md> <extra-questions.md>
       [SNOMED-SUBTYPE-REVIEW.tsv]
The paste files are written to OE-PASTE/ beside <index.md>. The
extra-questions file holds hand-written sections (policy questions, each
starting "## "); each becomes one paste file as it stands.
"""
import csv
import re
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from write_review_sheet import BROAD  # noqa: E402
from write_snomed_closure import BROAD as SNOMED_BROAD  # noqa: E402

MAX_CHARS = 4000
PASTE_DIR = 'OE-PASTE'
HELD = 'held for policy question'


def fold(rows):
    """[(code, name, proposal, label, reason)] with 7th-character variants folded."""
    groups = defaultdict(list)
    order = []
    for r in rows:
        code = r['icd10cm']
        # Only a letter in the 8th place is a 7th-character extension (E11.3599 is not).
        stem = code[:-1] if len(code) == 8 and code[-1].isalpha() else code
        label = 'doubt' if r['unsure'].strip() == 'unsure' else 'reason'
        key = (stem, r['proposed (Claude)'], label, r['why proposed'])
        if key not in groups:
            order.append(key)
        groups[key].append(r)
    out = []
    for key in order:
        rs = groups[key]
        if len(rs) == 1:
            out.append((rs[0]['icd10cm'], rs[0]['icd10cm name'], key[1], key[2], key[3]))
        else:
            sevenths = '/'.join(r['icd10cm'][-1] for r in rs)
            name = rs[0]['icd10cm name'].rsplit(',', 1)[0]
            out.append((f'{key[0]}{sevenths}', name, key[1], key[2], key[3]))
    return out


def self_contained(reason, titles):
    """Name CDSi observations by title: OpenEvidence cannot resolve a bare '206'."""
    reason = re.sub(r'CDC has (\d{3}) for that',
                    lambda m: f'CDSi has a separate condition "{titles.get(m.group(1), m.group(1))}"', reason)
    reason = re.sub(r"CDC's code for (\d{3})",
                    lambda m: f'CDC\'s SNOMED code for "{titles.get(m.group(1), m.group(1))}"', reason)
    reason = re.sub(r'(?:is (?:also )?its own observation|has its own observation) \((\d{3})\)',
                    lambda m: f'has its own CDSi condition "{titles.get(m.group(1), m.group(1))}"', reason)
    reason = re.sub(r'\((\d{3})\)', lambda m: f'("{titles.get(m.group(1), m.group(1))}")', reason)
    reason = reason.replace('is its own observation', 'has its own CDSi condition')
    reason = reason.replace('is also its own observation', 'also has its own CDSi condition')
    reason = reason.replace('under 039', 'under this condition')
    # A count ("213 of the 230") is not an observation number.
    if re.search(r'(?<!of the )(?<!\.)\b\d{3}\b(?! of)', reason):
        raise SystemExit(f'reason still names an observation number: {reason}')
    return reason


def asked(every, broad):
    return [r for r in every
            if not r['decided by'].startswith(HELD)
            and ((r['unsure'].strip() == 'unsure' and not r['decision (yes/no)'].strip())
                 or (r['why it is here'].startswith(broad)
                     and not r['decided by'].startswith('OpenEvidence')))]


def preamble(title, obs, system):
    return (f'CDC\'s immunization decision-support logic (CDSi) has a patient condition '
            f'"{title}" (CDSi observation {obs}) that changes vaccine recommendations. '
            f'A clinic system has only the {system} code on the problem list. For each code '
            'below, does a patient carrying that code meet this condition for the purpose of '
            'the ACIP recommendations that use it? Answer yes or no for every code, with the '
            'reason and a source. The codes are grouped under a tentative answer and its '
            'reason (or the doubt).\n')


def group_header(proposal, label, reason):
    return f'\nTentative {proposal}; {label}: {reason}\n'


def packed(title, obs, system, lines):
    """Split one observation's lines into pastes of at most MAX_CHARS.

    Lines sharing (proposal, label, reason) are listed under one header; a
    group cut by a paste boundary repeats its header in the next paste.
    """
    groups = defaultdict(list)
    for code, name, proposal, label, reason in lines:
        groups[(proposal, label, reason)].append(f'- {code} {name}\n')
    # Room for the heading line, whose part counter is not known yet.
    head_room = len(f'{title} ({system}, part 999 of 999)\n\n') + len(preamble(title, obs, system))
    chunks, body, size, open_key = [], [], head_room, None
    for key, items in groups.items():
        for item in items:
            header = group_header(*key) if open_key != key else ''
            if body and size + len(header or group_header(*key)) + len(item) > MAX_CHARS:
                chunks.append(''.join(body))
                body, size, open_key = [], head_room, None
                header = group_header(*key)
            if head_room + len(group_header(*key)) + len(item) > MAX_CHARS:
                raise SystemExit(f'one code does not fit in {MAX_CHARS} characters: {item}')
            body += [header, item]
            size += len(header) + len(item)
            open_key = key
    if body:
        chunks.append(''.join(body))
    out = []
    for n, chunk in enumerate(chunks, 1):
        part = f', part {n} of {len(chunks)}' if len(chunks) > 1 else ''
        heading = f'{title} ({system}{part})'
        text = f'{heading}\n\n{preamble(title, obs, system)}{chunk}'
        assert len(text) <= MAX_CHARS, (heading, len(text))
        out.append((heading, text))
    return out


def sectioned(rows, lines_of, system, titles):
    by_obs = defaultdict(list)
    for r in rows:
        by_obs[r['observation']].append(r)
    out = []
    for obs in sorted(by_obs):
        out += packed(titles[obs], obs, system, lines_of(by_obs[obs]))
    return out


def slug(text):
    return re.sub(r'[^a-z0-9]+', '-', text.lower()).strip('-')


def snomed_lines(rows):
    return [(r['snomed'], r['snomed name'], r['proposed (Claude)'],
             'doubt' if r['unsure'].strip() == 'unsure' else 'reason', r['why proposed']) for r in rows]


def main(sheet, out_path, extra_path, snomed_sheet=None):
    every = list(csv.DictReader(open(sheet, encoding='utf-8'), delimiter='\t'))
    snomed_every = (list(csv.DictReader(open(snomed_sheet, encoding='utf-8'), delimiter='\t'))
                    if snomed_sheet else [])
    all_titles = {r['observation']: r['observation title'] for r in every + snomed_every}
    rows = asked(every, BROAD)
    snomed_rows = asked(snomed_every, SNOMED_BROAD)
    for r in rows + snomed_rows:
        r['why proposed'] = self_contained(r['why proposed'], all_titles)
    pastes = (sectioned(rows, fold, 'ICD-10-CM', all_titles)
              + sectioned(snomed_rows, snomed_lines, 'SNOMED CT', all_titles))
    n_code_pastes = len(pastes)
    extra = open(extra_path, encoding='utf-8').read().strip()
    for section in re.split(r'^(?=## )', extra, flags=re.M):
        if section.strip():
            heading, _, rest = section.partition('\n')
            text = f'{heading.removeprefix("## ").strip()}\n{rest}'.rstrip() + '\n'
            if len(text) > MAX_CHARS:
                raise SystemExit(f'policy question over {MAX_CHARS} characters: {heading}')
            pastes.append((heading.removeprefix('## ').strip(), text))
    paste_dir = Path(out_path).resolve().parent / PASTE_DIR
    paste_dir.mkdir(exist_ok=True)
    for old in paste_dir.glob('*.txt'):
        old.unlink()
    width = max(3, len(str(len(pastes))))
    names = []
    for i, (heading, text) in enumerate(pastes, 1):
        name = f'{i:0{width}d}-{slug(heading)}.txt'
        (paste_dir / name).write_text(text, encoding='utf-8')
        names.append((name, heading, len(text)))
        print(f'{name} {len(text)}', flush=True)
    n_icd = sum(1 for h, _ in pastes[:n_code_pastes] if '(ICD-10-CM' in h)
    with open(out_path, 'w', encoding='utf-8') as f:
        f.write(f'# {len(pastes)} QUESTIONS OPEN ({len(rows)} ICD-10-CM codes in {n_icd} pastes, '
                f'{len(snomed_rows)} SNOMED CT codes in {n_code_pastes - n_icd} pastes, plus '
                f'{len(pastes) - n_code_pastes} policy questions)\n\n')
        f.write(f'Each question is one file in {PASTE_DIR}/, at most {MAX_CHARS} characters: open '
                'it, select all, paste it into OpenEvidence. Delete the file once its answers are '
                'applied. This list is rebuilt by write_oe_code_questions.py.\n\n')
        for name, heading, size in names:
            f.write(f'- [{name}]({PASTE_DIR}/{name}) {heading}, {size} characters\n')
    print(f'{len(pastes)} pastes, {len(rows)} ICD-10-CM and {len(snomed_rows)} SNOMED CT codes, '
          f'{len(pastes) - n_code_pastes} extra -> {paste_dir}', flush=True)


if __name__ == '__main__':
    main(*sys.argv[1:5])
