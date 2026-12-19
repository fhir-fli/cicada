#!/usr/bin/env python3
"""Write every row of the review sheets that OpenEvidence has not answered as
OpenEvidence questions.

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
Grey may ask for fewer, larger files (2026-12-18: the 71 FY2027 pairs "as one
file"); --max-chars N raises the cap for that run. Files already written are
never rewritten, so a later default run leaves them as they are.
Questions are per CDSi observation; within one, codes sharing a tentative
answer and reason are listed under that answer once, and the 7th-character
variants of one ICD-10-CM code (A, D, S ...) that share a proposal are folded
into one line. Codes that differ only by trimester, fetus, side or lymph-node
location and share a proposal are also listed as one line, with every code
named (fold_families, added 2026-12-17; see QUALIFIERS for what backs each).
CHART-CODE-OE-QUESTIONS.md is the index: its first line gives
the open count. Rebuild after every change to the sheet: files already
written are kept as they are (see below), and only new codes get new files.
Grey deletes a file once he has pasted it.

The SNOMED CT subtype sheet (SNOMED-SUBTYPE-REVIEW.tsv, written by
write_snomed_closure.py; added 2026-11-29) is asked the same way: every row
is a subtype reached only through a broad CDC code, so every row goes until
OpenEvidence has answered it. Its sections follow the ICD-10-CM ones.

Paste files keep their names (2026-12-14). Grey works several OpenEvidence
windows at once and deletes a file as he pastes it, so a rebuild must not
renumber or rewrite a file he may have open. Every code a file from the last
build asks (the file on disk, or its last committed copy if Grey has deleted
it) counts as asked and is not asked again; only codes no file has asked go into
new files, numbered after the highest number used so far. The parts of one
condition never need the same OpenEvidence conversation: every paste repeats
the condition's full wording, and answers are matched back by code.

Usage: write_oe_code_questions.py <CROSSWALK-REVIEW.tsv> <index.md> <extra-questions.md>
       [SNOMED-SUBTYPE-REVIEW.tsv]
The paste files are written to OE-PASTE/ beside <index.md>. The
extra-questions file holds hand-written sections (policy questions, each
starting "## "); each becomes one paste file as it stands.
"""
import csv
import os
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from write_review_sheet import WHOLE  # noqa: E402
import neighbour_reads  # noqa: E402

MAX_CHARS = 4000
PASTE_DIR = 'OE-PASTE'
HELD = 'held for policy question'


# The last ', '-part of an ICD-10-CM title that names only trimester, fetus,
# side or lymph-node location. OpenEvidence's 2026-12-17 sibling-conflict
# answers (oe_answers/policy-2026-12-17-sibling-conflicts-icd.tsv) held one
# answer across site, side and trimester characters. Fetus is Claude's
# addition: in chapter O it says which fetus of a multiple pregnancy, which
# cannot change a condition of the mother. Remission, acuity, product and
# complication characters are never folded (a 2026-12-17 review found that
# folding F10-F19 complications merged cigarettes with chewing tobacco and
# F10.26 with F10.220, which OpenEvidence answered differently).
QUALIFIERS = (
    ('trimester', re.compile(r'(?:first|second|third|unspecified) trimester')),
    ('fetus', re.compile(r'fetus \d|other fetus|not applicable or unspecified')),
    ('lymph-node location', re.compile(
        r'unspecified site|lymph nodes of [a-z ,]+|intrathoracic lymph nodes|intra-abdominal lymph nodes'
        r'|intrapelvic lymph nodes|spleen|extranodal and solid organ sites')),
    ('side', re.compile(r'(?:right|left|bilateral|unspecified)(?P<rest>(?: [a-z]+)*)')),
)
FAMILY = re.compile(r'^- (\S+)- \(\d+ codes')


def qualifier(name):
    """(base title, kind) when the title ends in a qualifier, else None."""
    # A tail may hold commas itself ('lymph nodes of head, face, and neck'),
    # so try every ', ' from the right.
    cut = len(name)
    while (cut := name.rfind(', ', 0, cut)) > 0:
        base, tail = name[:cut], name[cut + 2:]
        for kind, pattern in QUALIFIERS:
            m = pattern.fullmatch(tail)
            if m:
                # 'right female breast' and 'right male breast' are different kinds.
                return base, kind + (m.group('rest') if 'rest' in pattern.groupindex else '')
    return None


def fold_families(rows):
    """Split rows into family lines and the rest.

    A family is two or more codes that differ only in their last characters,
    whose titles differ only in a QUALIFIERS tail, with one proposal and
    reason. Folding repeats a level up (each fetus, then each trimester).
    Returns ([(code, name, proposal, label, reason)], [rows not in a family]).
    """
    items = []
    for r in rows:
        label = 'doubt' if r['unsure'].strip() == 'unsure' else 'reason'
        items.append({'prefix': r['icd10cm'], 'name': r['icd10cm name'], 'rows': [r], 'kinds': [],
                      'key': (r['proposed (Claude)'], label, r['why proposed'])})
    while True:
        groups = defaultdict(list)
        for it in items:
            q = qualifier(it['name'])
            parent = it['prefix'][:-1].rstrip('.')
            if q and len(parent) >= 3:
                groups[(parent, q[0], q[1], it['key'])].append(it)
        merged = False
        for (parent, base, kind, key), members in groups.items():
            if len(members) < 2:
                continue
            merged = True
            kinds = [kind.split(' ')[0] if kind.startswith('side') else kind]
            for m in members:
                kinds += [k for k in m['kinds'] if k not in kinds]
                items.remove(m)
            # Keep what follows the side ('female breast'), so the line still says it.
            name = f'{base},{kind[4:]}' if kind.startswith('side ') else base
            items.append({'prefix': parent, 'name': name, 'kinds': kinds, 'key': key,
                          'rows': [r for m in members for r in m['rows']]})
        if not merged:
            break
    lines, rest = [], []
    for it in sorted(items, key=lambda i: i['rows'][0]['icd10cm']):
        if len(it['rows']) == 1:
            rest += it['rows']
            continue
        codes = sorted(r['icd10cm'] for r in it['rows'])
        each = ' and '.join(it['kinds'])
        # Name the family by what its codes share, not the shorter parent it
        # was merged under. Two families can still share a prefix (H66.1-
        # twice for 017); the codes after ': ' are what identify a family.
        prefix = os.path.commonprefix(codes)
        lines.append((f'{prefix}-', f'({len(codes)} codes, each {each}) {it["name"]}: '
                      + member_list(prefix, codes), *it["key"]))
    return lines, rest


def member_list(prefix, codes):
    """Codes of one family, short: 'O36.5110/11/19' when all share the length, else spaced."""
    if len({len(c) for c in codes}) == 1:
        return codes[0] + ''.join('/' + c[len(prefix):] for c in codes[1:])
    return ' '.join(codes)


def family_codes(prefix, listed):
    """Inverse of member_list()."""
    if '/' not in listed:
        return listed.split()
    first, *more = listed.split('/')
    return [first] + [prefix + m for m in more]


def fold(rows):
    """[(code, name, proposal, label, reason)]: families, then 7th-character variants folded."""
    families, rows = fold_families(rows)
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
    return sorted(families + out, key=lambda line: line[0])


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
    reason = reason.replace(' (hand-typed error)', '')
    # Plain words for OpenEvidence: what the count means, and no CDC value-set ids.
    reason = reason.replace(
        "under half of NLM's concepts here are this observation, and the code means something else",
        'most SNOMED CT concepts that the National Library of Medicine maps to this '
        'ICD-10-CM code are something other than this condition')
    reason = reason.replace('concepts NLM maps here', 'concepts the National Library of Medicine maps here')
    reason = re.sub(r', like VXC\d+', '', reason)
    reason = re.sub(r'^Grey \d{4}-\d{2}-\d{2}: ', '', reason)
    reason = reason.replace("the code's meaning is not this observation",
                            "the code's meaning is not this condition")

    # The other phrasings that name an observation, each matched in its own
    # words: a bare three-digit number may be a count or a CD4 threshold.
    def title(m):
        return ' / '.join(f'"{titles[n]}"' for n in m.group(2).split('/'))
    for pattern in (r'(a CDC code for )(\d{3})\b', r"(CDC's )(\d{3})\b",
                    r'(\bis )(\d{3}(?:/\d{3})?)\b', r'(reaches )(\d{3})\b',
                    r'(^)(\d{3})(?= is never taken from a code)'):
        reason = re.sub(pattern, lambda m: m.group(1) + title(m), reason)
    # A count ("213 of the 230") is not an observation number.
    if re.search(r'(?<!of the )(?<!\.)\b\d{3}\b(?! of)', reason):
        raise SystemExit(f'reason still names an observation number: {reason}')
    return reason


def asked(every):
    """Every row OpenEvidence has not answered, unless held for a policy question.

    Until 2026-12-14 only unsure rows and broad-code rows were asked; the
    ICD-10-CM rows Claude proposed with confidence were decided on that
    proposal alone (5,101 of 7,748). Grey, 2026-12-14: they go to
    OpenEvidence too, so that every chart-code decision has had two reviewers.
    """
    # Grey, 2026-12-17: in the final widening, same-category neighbours
    # Claude reads as a clear no are not asked (neighbour_reads.py).
    return [r for r in every
            if not r['decided by'].startswith(HELD)
            and not r['decided by'].startswith('OpenEvidence')
            and r['decided by'] != neighbour_reads.CLAUDE_NO]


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


SEPARATOR = '\n\n========\n\n'


def combined(pastes):
    """Put consecutive short questions into one paste, up to MAX_CHARS.

    Each question keeps its own heading and preamble, so the answer can be
    matched to its condition. 2026-12-14: the 5,104 single-reviewer ICD-10-CM
    rows made 198 pastes with a median of 1,202 characters; packed, Grey
    pastes far fewer files.
    """
    out, heads, texts, size = [], [], [], 0
    for heading, text in pastes:
        extra = len(text) + (len(SEPARATOR) if texts else 0)
        if texts and size + extra > MAX_CHARS:
            out.append((' + '.join(heads), SEPARATOR.join(texts)))
            heads, texts, size = [], [], 0
            extra = len(text)
        heads.append(heading)
        texts.append(text)
        size += extra
    if texts:
        out.append((' + '.join(heads), SEPARATOR.join(texts)))
    for heading, text in out:
        assert len(text) <= MAX_CHARS, (heading, len(text))
    return out


def slug(text):
    # Capped: one CDSi title runs to 400 characters, past the file system's limit.
    return re.sub(r'[^a-z0-9]+', '-', text.lower()).strip('-')[:80].rstrip('-')


def snomed_lines(rows):
    return [(r['snomed'], r['snomed name'], r['proposed (Claude)'],
             'doubt' if r['unsure'].strip() == 'unsure' else 'reason', r['why proposed']) for r in rows]


def pasted_codes(text):
    """(observation, code) pairs a paste file asks, with folded lines expanded."""
    pairs = set()
    for section in text.split(SEPARATOR.strip()):
        m = re.search(r'\(CDSi observation (\d{3})\)', section)
        if not m:
            continue
        for line in section.splitlines():
            if not line.startswith('- '):
                continue
            family = FAMILY.match(line)
            if family:
                # A family line names every code after its last ': '.
                pairs |= {(m.group(1), c)
                          for c in family_codes(family.group(1), line.rsplit(': ', 1)[1].strip())}
                continue
            token = line[2:].split(' ', 1)[0]
            first, *more = token.split('/')
            pairs.add((m.group(1), first))
            pairs |= {(m.group(1), first[:-1] + x) for x in more}
    return pairs


def committed(repo, path):
    """The last committed text of path: at HEAD, or just before the commit that deleted it."""
    for rev in ('HEAD', None):
        if rev is None:
            last = subprocess.run(['git', 'log', '-1', '--format=%H', '--', path], capture_output=True,
                                  text=True, cwd=repo).stdout.strip()
            if not last:
                return None
            rev = f'{last}^'
        shown = subprocess.run(['git', 'show', f'{rev}:{path}'], capture_output=True, text=True, cwd=repo)
        if shown.returncode == 0:
            return shown.stdout
    return None


def last_build(paste_dir, index_path):
    """Files of the last build: name -> text, from disk or, if deleted, from git."""
    out = {f.name: f.read_text(encoding='utf-8') for f in paste_dir.glob('*.txt')}
    if Path(index_path).exists():
        for name in re.findall(rf'\]\({PASTE_DIR}/([^)]+\.txt)\)', open(index_path, encoding='utf-8').read()):
            if name not in out:
                out_text = committed(paste_dir.parent, f'{PASTE_DIR}/{name}')
                if out_text is None:
                    # Deleted before it was ever committed: its codes would be
                    # asked again under a new name. Commit paste files as soon
                    # as a build writes them.
                    raise SystemExit(f'{name} is in the index but neither on disk nor in git; '
                                     'restore it before rebuilding')
                out[name] = out_text
    return out


def main(sheet, out_path, extra_path, snomed_sheet=None):
    every = list(csv.DictReader(open(sheet, encoding='utf-8'), delimiter='\t'))
    # A paste shows Claude's proposal as the tentative answer, and
    # oe_held_answers.py records that proposal when OpenEvidence says it held.
    # A row whose decision was later set to something else would be asked
    # with a stale answer (2026-12-16: 080 T50.A95A/D/S asked as yes while
    # the sheet had held no since 2026-10-19). Stop before writing anything.
    stale = [(r['observation'], r['icd10cm'], r['decision (yes/no)'], r['proposed (Claude)'])
             for r in asked(every)
             if r['decision (yes/no)'].strip()
             and r['decision (yes/no)'].strip() != r['proposed (Claude)'].strip()]
    if stale:
        raise SystemExit(f'{len(stale)} rows to ask have a decision that differs from the '
                         f'proposal shown as the tentative answer; set the proposal to the '
                         f'decision first: {stale[:10]}')
    snomed_every = (list(csv.DictReader(open(snomed_sheet, encoding='utf-8'), delimiter='\t'))
                    if snomed_sheet else [])
    all_titles = {r['observation']: r['observation title'] for r in every + snomed_every}
    paste_dir = Path(out_path).resolve().parent / PASTE_DIR
    paste_dir.mkdir(exist_ok=True)
    before = last_build(paste_dir, out_path)
    already = set().union(*(pasted_codes(t) for t in before.values())) if before else set()
    rows = [r for r in asked(every) if (r['observation'], r['icd10cm']) not in already]
    snomed_rows = [r for r in asked(snomed_every) if (r['observation'], r['snomed']) not in already]
    for r in rows + snomed_rows:
        r['why proposed'] = self_contained(r['why proposed'], all_titles)
    # Never-reviewed rows that Claude proposes as no (OpenEvidence named them
    # wrong while answering other questions, 2026-12-16) are asked first.
    first = [r for r in rows if r['why it is here'] == WHOLE and r['proposed (Claude)'].strip() == 'no']
    rest = [r for r in rows if r not in first]
    pastes = (combined(sectioned(first, fold, 'ICD-10-CM', all_titles))
              + combined(sectioned(rest, fold, 'ICD-10-CM', all_titles))
              + combined(sectioned(snomed_rows, snomed_lines, 'SNOMED CT', all_titles)))
    n_code_pastes = len(pastes)
    # Every asked code must parse back out of the pastes, or the next build
    # would ask it again and oe_held_answers.py would miss it.
    parsed = set().union(*(pasted_codes(t) for _, t in pastes)) if pastes else set()
    wanted = {(r['observation'], r['icd10cm']) for r in rows} | {(r['observation'], r['snomed'])
                                                                 for r in snomed_rows}
    if parsed != wanted:
        raise SystemExit(f'pastes do not parse back to the codes asked: '
                         f'{sorted(parsed ^ wanted)[:10]}')
    extra = open(extra_path, encoding='utf-8').read().strip()
    for section in re.split(r'^(?=## )', extra, flags=re.M):
        if section.strip():
            heading, _, rest = section.partition('\n')
            text = f'{heading.removeprefix("## ").strip()}\n{rest}'.rstrip() + '\n'
            if len(text) > MAX_CHARS:
                raise SystemExit(f'policy question over {MAX_CHARS} characters: {heading}')
            pastes.append((heading.removeprefix('## ').strip(), text))
    # Code pastes hold only codes no earlier file asked, so all are new; a
    # policy question is new unless an earlier file holds its exact text.
    old_texts = set(before.values())
    policy_texts = {t for _, t in pastes[n_code_pastes:]}
    pastes = pastes[:n_code_pastes] + [(h, t) for h, t in pastes[n_code_pastes:] if t not in old_texts]
    used = [int(n.split('-', 1)[0]) for n in before if n.split('-', 1)[0].isdigit()]
    width = max(3, len(str(max(used, default=0) + len(pastes))))
    names = []
    on_disk = {f.name for f in paste_dir.glob('*.txt')}
    unanswered = {(r['observation'], r['icd10cm']) for r in asked(every)}
    unanswered |= {(r['observation'], r['snomed']) for r in asked(snomed_every)}
    for name in sorted(before):
        text = before[name]
        if name in on_disk:
            names.append((name, text.split('\n', 1)[0], len(text)))
        elif pasted_codes(text) & unanswered or text in policy_texts:
            # Deleted (pasted) but its answers are not applied yet (a policy
            # question stays until it is removed from the extra-questions
            # file). Listed so the next build does not ask it again.
            names.append((name, text.split('\n', 1)[0] + ' (pasted; answers not yet applied)',
                          len(text)))
    for i, (heading, text) in enumerate(pastes, max(used, default=0) + 1):
        name = f'{i:0{width}d}-{slug(heading)}.txt'
        (paste_dir / name).write_text(text, encoding='utf-8')
        names.append((name, heading, len(text)))
        print(f'{name} {len(text)}', flush=True)
    n_icd = sum(1 for h, _ in pastes[:n_code_pastes] if '(ICD-10-CM' in h)
    with open(out_path, 'w', encoding='utf-8') as f:
        f.write(f'# {len(names)} QUESTIONS OPEN ({len(names) - len(pastes)} kept from earlier builds; '
                f'new in this build: {len(rows)} ICD-10-CM codes in {n_icd} pastes, '
                f'{len(snomed_rows)} SNOMED CT codes in {n_code_pastes - n_icd} pastes, plus '
                f'{len(pastes) - n_code_pastes} policy questions)\n\n')
        f.write(f'Each question is one file in {PASTE_DIR}/, at most {MAX_CHARS} characters: open '
                'it, select all, paste it into OpenEvidence. Delete the file once its answers are '
                'applied.\n\n')
        for name, heading, size in names:
            f.write(f'- [{name}]({PASTE_DIR}/{name}) {heading}, {size} characters\n')
    print(f'{len(pastes)} pastes, {len(rows)} ICD-10-CM and {len(snomed_rows)} SNOMED CT codes, '
          f'{len(pastes) - n_code_pastes} extra -> {paste_dir}', flush=True)


if __name__ == '__main__':
    args = sys.argv[1:]
    if '--max-chars' in args:
        i = args.index('--max-chars')
        MAX_CHARS = int(args[i + 1])
        del args[i:i + 2]
    main(*args[:4])
