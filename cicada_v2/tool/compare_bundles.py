"""Compares two FHIR Bundles resource by resource, both ways.

    python3 -I tool/compare_bundles.py <ours.json> <theirs.json> <out.tsv>

Each resource is flattened to (path, value) leaves; list indices, ids and
reference targets are left out, since the two converters number and name
resources differently. Resources of one type are paired greedily, most shared
leaves first, when they share at least MIN_SHARE of the smaller one's leaves
(a shared code system alone does not make two resources the same); the rest
are unpaired. Writes one row per leaf found on one side only, naming the resource
(its id in that bundle) and whether it was paired, and prints the totals.
"""
import collections
import json
import sys

SKIP = {'id', 'fullUrl', 'reference'}
MIN_SHARE = 0.3


def leaves(node, path, out):
    if isinstance(node, dict):
        for k, v in node.items():
            if k in SKIP:
                continue
            leaves(v, f'{path}.{k}' if path else k, out)
    elif isinstance(node, list):
        for v in node:
            leaves(v, path, out)
    else:
        out[(path, json.dumps(node))] += 1


def resources(f):
    by_type = collections.defaultdict(list)
    for e in json.load(open(f)).get('entry', []):
        r = e['resource']
        c = collections.Counter()
        leaves(r, '', c)
        del c[('resourceType', json.dumps(r['resourceType']))]
        by_type[r['resourceType']].append((r.get('id', '?'), c))
    return by_type


def pair(ours, theirs):
    """Greedy pairing by shared leaf count; returns pairs and leftovers."""
    scores = []
    for i, (_, a) in enumerate(ours):
        for j, (_, b) in enumerate(theirs):
            shared = sum((a & b).values())
            smaller = min(sum(a.values()), sum(b.values())) or 1
            if shared / smaller >= MIN_SHARE:
                scores.append((shared, i, j))
    scores.sort(key=lambda s: (-s[0], s[1], s[2]))
    used_a, used_b, pairs = set(), set(), []
    for _, i, j in scores:
        if i not in used_a and j not in used_b:
            used_a.add(i)
            used_b.add(j)
            pairs.append((i, j))
    left_a = [i for i in range(len(ours)) if i not in used_a]
    left_b = [j for j in range(len(theirs)) if j not in used_b]
    return pairs, left_a, left_b


def main():
    ours_f, theirs_f, out = sys.argv[1:4]
    ours, theirs = resources(ours_f), resources(theirs_f)
    same = only_a = only_b = 0
    with open(out, 'w') as fh:
        fh.write('side\tresourceType\tresource\tpaired\tpath\tvalue\tcount\n')

        def row(side, rtype, rid, paired, path, value, n):
            fh.write(f'{side}\t{rtype}\t{rid}\t{paired}\t{path}\t{value}\t{n}\n')
            fh.flush()

        for rtype in sorted(set(ours) | set(theirs)):
            a, b = ours.get(rtype, []), theirs.get(rtype, [])
            pairs, left_a, left_b = pair(a, b)
            for i, j in pairs:
                ca, cb = a[i][1], b[j][1]
                same += sum((ca & cb).values())
                for (p, v), n in sorted((ca - cb).items()):
                    only_a += n
                    row('ours only', rtype, a[i][0], 'paired', p, v, n)
                for (p, v), n in sorted((cb - ca).items()):
                    only_b += n
                    row('theirs only', rtype, b[j][0], 'paired', p, v, n)
            for i in left_a:
                for (p, v), n in sorted(a[i][1].items()):
                    only_a += n
                    row('ours only', rtype, a[i][0], 'unpaired', p, v, n)
            for j in left_b:
                for (p, v), n in sorted(b[j][1].items()):
                    only_b += n
                    row('theirs only', rtype, b[j][0], 'unpaired', p, v, n)
    print(f'{same} leaves in both; ours only {only_a}; theirs only {only_b}',
          flush=True)


main()
