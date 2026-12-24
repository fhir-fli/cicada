"""Gives every difference against Microsoft's FHIR-Converter a reason.

    python3 -I tool/classify_msconv.py <rules.tsv> <out.tsv> <msg.hl7> <diff.tsv> ...

Takes message/diff pairs as written by tool/compare_bundles.py. A resource
one side builds and the other has no counterpart for ("unpaired") becomes one
row, with the message segments holding its text values, found by searching
the message; a difference inside a paired resource is grouped by side,
resource type and path across all messages. Each row takes the first rule
(rules.tsv: kind, side, resource, segments-or-path, value, class, reason;
regular expressions, matched in full) that matches it. Exits non-zero if a
row matches no rule or a rule matches no row, so the list stays complete.
"""
import collections
import csv
import re
import sys


def segments_holding(message, values):
    """Segment ids whose text holds any of the resource's longer values."""
    segs = [s for s in re.split(r'[\r\n]+', message) if s.strip()]
    hits = collections.Counter()
    for v in values:
        if len(v) < 4 or v.startswith(('http', 'urn:')) or v.isdigit() and len(v) < 6:
            continue
        for s in segs:
            if v in s:
                hits[s[:3]] += 1
    return sorted(hits)


def main():
    rules_f, out_f, *pairs = sys.argv[1:]
    rules = list(csv.DictReader(open(rules_f), delimiter='\t'))
    used = [0] * len(rules)
    rows = []
    paired = collections.defaultdict(lambda: [0, set(), []])
    for msg_f, diff_f in zip(pairs[::2], pairs[1::2]):
        name = diff_f.rsplit('/', 1)[-1].replace('.diff.tsv', '')
        message = open(msg_f, encoding='utf-8-sig').read()
        unpaired = collections.defaultdict(list)
        for r in csv.DictReader(open(diff_f), delimiter='\t'):
            if r['paired'] == 'unpaired':
                unpaired[(r['side'], r['resourceType'], r['resource'])].append(r)
            else:
                k = (r['side'], r['resourceType'], r['path'])
                paired[k][0] += int(r['count'])
                paired[k][1].add(name)
                if len(paired[k][2]) < 4 and r['value'] not in paired[k][2]:
                    paired[k][2].append(r['value'])
        for (side, rtype, rid), leaves in sorted(unpaired.items()):
            values = [x['value'].strip('"') for x in leaves]
            segs = segments_holding(message, values)
            rows.append(['resource', side, rtype, ' '.join(segs) or '(none)',
                         f'{name} {rid}: ' + '; '.join(values[:4]),
                         sum(int(x['count']) for x in leaves)])
    for (side, rtype, path), (n, names, values) in sorted(paired.items()):
        rows.append(['leaf', side, rtype, path,
                     ','.join(sorted(names)) + ': ' + ' | '.join(values), n])
    unmatched = 0
    with open(out_f, 'w') as fh:
        fh.write('kind\tside\tresource\tsegments or path\twhere and values\t'
                 'leaves\tclass\treason\n')
        for row in rows:
            kind, side, rtype, key, values, n = row
            hit = None
            for i, rule in enumerate(rules):
                if (rule['kind'] == kind
                        and re.fullmatch(rule['side'], side)
                        and re.fullmatch(rule['resource'], rtype)
                        and re.fullmatch(rule['segments or path'], key)
                        and re.fullmatch(rule['value'], values, re.S)):
                    hit = i
                    break
            if hit is None:
                unmatched += 1
                print('NO RULE:', '\t'.join(str(x) for x in row)[:220],
                      flush=True)
                cls, reason = '', ''
            else:
                used[hit] += 1
                cls, reason = rules[hit]['class'], rules[hit]['reason']
            fh.write('\t'.join(str(x).replace('\t', ' ').replace('\n', ' ')
                               for x in [*row, cls, reason]) + '\n')
            fh.flush()
    unused = [i for i, u in enumerate(used) if not u]
    for i in unused:
        print('UNUSED RULE', i + 2, rules[i]['class'],
              rules[i]['segments or path'], flush=True)
    print(f'{len(rows)} rows, {unmatched} with no rule, {len(unused)} unused '
          f'rules', flush=True)
    sys.exit(1 if unmatched or unused else 0)


main()
