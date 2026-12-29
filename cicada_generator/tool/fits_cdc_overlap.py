"""Count how many FITS test cases repeat one of CDC's CDSi test cases.

FITS sends no case name, only a patient, an assessment date and doses, and it
moves every date of a case by the same number of days. So a case is identified
by what does not move: sex, days from birth to assessment, and each dose as
(days before assessment, CVX, MVX).

Inputs
  1. the archive of one FITS run (every request FITS sent), kept on branch
     fits-2026-11-02:
       git show origin/fits-2026-11-02:fits-capture/2026-11-02-full-run-1126.tar.xz > run.tar.xz
  2. CDC's healthy cases as FHIR (cicada_generator/lib/test_cases/test_cases.ndjson)
  3. CDC's condition cases as FHIR (.../condition_test_cases.ndjson)
  4. the output TSV: one row per FITS request, written and flushed as it goes
  5. the summary text file

How closely a FITS request matches a CDC case:
  exact       sex, age, and every dose's day, CVX and MVX agree
  no-mvx      as exact, manufacturer ignored
  near        as no-mvx, every day count within NEAR_DAYS days. FITS and CDC
              each write a case's dates afresh from their own start date and
              the results differ by 0 to 3 days, never more: with NEAR_DAYS
              at 10 the pairing is the same (checked 2026-12-28). CDC's
              own v4.46 and v4.47 differ from each other the same way. The
              cause (probably month lengths, 31 - 28 = 3) is not measured.
  none        no CDC case has these doses at these ages
A near match alone cannot tell CDC's boundary cases apart ("interval 28-4
days" and "28-5 days" differ by one day). FITS sends CDC's healthy cases in
the order of CDC's workbook (whose sheet is named "FITS Exported TestCases":
CDC's cases are an export from FITS). So the count that matters is the
alignment: the longest run of FITS requests that can each be paired with a
different CDC healthy case, both lists in order. Requests left over (one sent
before CDC's block, the rest after it) are not CDC healthy cases; some still
have the inputs of one.
A CDC condition case is never a repeat: FITS sends no condition records.

usage: fits_cdc_overlap.py run.tar.xz test_cases.ndjson condition_test_cases.ndjson out.tsv summary.txt
"""
import collections
import datetime
import json
import sys
import tarfile
import xml.etree.ElementTree as ET

NS = {'f': 'http://hl7.org/fhir'}
NEAR_DAYS = 3


def day(text):
    return datetime.date.fromisoformat(text[:10])


def cvx(code):
    return code.lstrip('0') or '0'


def fits_cases(archive):
    cases = []
    with tarfile.open(archive) as tar:
        members = [m for m in tar.getmembers() if m.name.endswith('_request.xml')]
        members.sort(key=lambda m: int(m.name.rsplit('_', 2)[1]))
        for member in members:
            root = ET.parse(tar.extractfile(member)).getroot()
            sex = born = assessed = None
            doses = []
            other = 0
            for parameter in root.findall('f:parameter', NS):
                name = parameter.find('f:name', NS).get('value')
                if name == 'patient':
                    patient = parameter.find('f:resource/f:Patient', NS)
                    sex = patient.find('f:gender', NS).get('value')
                    born = day(patient.find('f:birthDate', NS).get('value'))
                elif name == 'assessmentDate':
                    assessed = day(parameter.find('f:valueDate', NS).get('value'))
                elif name == 'immunization':
                    dose = parameter.find('f:resource/f:Immunization', NS)
                    codes = dose.findall('f:vaccineCode/f:coding/f:code', NS)
                    if len(codes) != 1:
                        sys.exit(f'{member.name}: {len(codes)} vaccine codes')
                    maker = dose.find('f:contained/f:Organization/f:identifier/f:value', NS)
                    doses.append((
                        day(dose.find('f:occurrenceDateTime', NS).get('value')),
                        cvx(codes[0].get('value')),
                        maker.get('value') if maker is not None else ''))
                else:
                    other += 1
            cases.append(case(member.name.rsplit('_', 2)[1], sex, born, assessed, doses, other))
    return cases


def cdc_cases(path, suite):
    cases = []
    with open(path) as lines:
        for line in lines:
            resource = json.loads(line)
            sex = born = assessed = None
            doses = []
            other = 0
            for parameter in resource['parameter']:
                name = parameter['name']
                if name == 'patient':
                    sex = parameter['resource']['gender']
                    born = day(parameter['resource']['birthDate'])
                elif name == 'assessmentDate':
                    assessed = day(parameter['valueDate'])
                elif name == 'immunization':
                    dose = parameter['resource']
                    codes = [c['code'] for c in dose['vaccineCode']['coding']
                             if c.get('system') == 'http://hl7.org/fhir/sid/cvx']
                    if len(codes) != 1:
                        sys.exit(f"{resource['id']}: {len(codes)} CVX codes")
                    maker = dose.get('manufacturer', {}).get('identifier', {}).get('value', '')
                    doses.append((day(dose['occurrenceDateTime']), cvx(codes[0]), maker))
                else:
                    other += 1
            made = case(resource['id'].replace('parameters-', ''), sex, born, assessed, doses, other)
            made['suite'] = suite
            cases.append(made)
    return cases


def case(ident, sex, born, assessed, doses, other):
    if sex is None or born is None or assessed is None:
        sys.exit(f'{ident}: no sex, birth date or assessment date')
    return {
        'id': ident,
        'sex': sex,
        'age': (assessed - born).days,
        # (days before assessment, CVX, MVX), oldest dose first
        'doses': sorted(((assessed - when).days, code, maker) for when, code, maker in doses),
        'other': other,
    }


def key_codes(c):
    """What every match must share exactly: sex and the CVX codes given."""
    return (c['sex'], tuple(sorted(v for _, v, _ in c['doses'])))


def closeness(a, b):
    """exact, no-mvx, near or None for two cases with the same key_codes.

    Doses are compared vaccine by vaccine (each CVX's doses in date order), so
    two different vaccines given a day apart still match when a shift swaps
    their order.
    """
    def by_code(c):
        doses = collections.defaultdict(list)
        for days, code, maker in sorted(c['doses']):
            doses[code].append((days, maker))
        return doses

    da, db = by_code(a), by_code(b)
    if {k: len(v) for k, v in da.items()} != {k: len(v) for k, v in db.items()}:
        return None
    pairs = [(x, y) for code in da for x, y in zip(da[code], db[code])]
    gaps = [abs(a['age'] - b['age'])] + [abs(x[0] - y[0]) for x, y in pairs]
    if max(gaps) > NEAR_DAYS:
        return None
    if max(gaps) > 0:
        return 'near'
    return 'exact' if all(x[1] == y[1] for x, y in pairs) else 'no-mvx'


def align(candidates, order):
    """Longest pairing of requests to distinct CDC cases with both in order.

    candidates: per FITS request, the set of CDC positions it may be.
    Returns per FITS request the CDC position paired with it, or None.
    """
    n, m = len(candidates), order
    best = [[0] * (m + 1) for _ in range(n + 1)]
    for i in range(n - 1, -1, -1):
        row, below, mine = best[i], best[i + 1], candidates[i]
        for j in range(m - 1, -1, -1):
            value = below[j] if below[j] >= row[j + 1] else row[j + 1]
            if j in mine and below[j + 1] + 1 > value:
                value = below[j + 1] + 1
            row[j] = value
    paired = [None] * n
    i = j = 0
    while i < n and j < m:
        if j in candidates[i] and best[i][j] == best[i + 1][j + 1] + 1:
            paired[i] = j
            i += 1
            j += 1
        elif best[i + 1][j] >= best[i][j + 1]:
            i += 1
        else:
            j += 1
    return paired


def main():
    archive, healthy_path, condition_path, out_path, summary_path = sys.argv[1:6]
    fits = fits_cases(archive)
    healthy = cdc_cases(healthy_path, 'healthy')
    cdc = healthy + cdc_cases(condition_path, 'condition')
    position = {c['id']: i for i, c in enumerate(healthy)}
    if len(position) != len(healthy):
        sys.exit('a CDC healthy case id is repeated')

    by_codes = collections.defaultdict(list)
    for c in cdc:
        by_codes[key_codes(c)].append(c)

    order = ['exact', 'no-mvx', 'near', 'none']
    matches = []   # per FITS request: [(closeness, CDC case)], closest first
    for f in fits:
        found = [(closeness(f, c), c) for c in by_codes.get(key_codes(f), [])]
        found = [(how, c) for how, c in found if how]
        found.sort(key=lambda m: order.index(m[0]))
        matches.append(found)
    paired = align(
        [{position[c['id']] for _, c in found if c['suite'] == 'healthy'} for found in matches],
        len(healthy))

    tiers = collections.Counter()
    in_order = collections.Counter()
    left_healthy = collections.Counter()
    left_condition = collections.Counter()
    with open(out_path, 'w') as out:
        out.write('fits_request\tsex\tage_days\tdoses (days before assessment:CVX:MVX)\t'
                  'closest\tcdc_case_in_order\thow_close\t'
                  'cdc_cases_matched (id suite condition_records how_close)\n')
        out.flush()
        for f, found, pair in zip(fits, matches, paired):
            closest = found[0][0] if found else 'none'
            tiers[closest] += 1
            pair_how = ''
            if pair is not None:
                pair_how = next(how for how, c in found if c['id'] == healthy[pair]['id'])
                in_order[pair_how] += 1
            elif any(c['suite'] == 'healthy' for _, c in found):
                left_healthy[next(how for how, c in found if c['suite'] == 'healthy')] += 1
            elif found:
                left_condition[closest] += 1
            out.write('\t'.join([
                f['id'], f['sex'], str(f['age']),
                ' '.join(f'{d}:{v}:{m}' for d, v, m in f['doses']),
                closest,
                healthy[pair]['id'] if pair is not None else '',
                pair_how,
                '; '.join(f"{c['id']} {c['suite']} {c['other']} {how}" for how, c in found),
            ]) + '\n')
            out.flush()

    def split(counter):
        return ', '.join(f'{t} {counter[t]}' for t in order[:-1] if counter[t]) or 'none'

    total = sum(in_order.values())
    lines = [
        f'FITS requests in the archive: {len(fits)}',
        f'FITS requests carrying anything but a patient, a date and doses: '
        f"{sum(1 for f in fits if f['other'])}",
        f"distinct FITS inputs: {len({(f['sex'], f['age'], tuple(f['doses'])) for f in fits})}",
        f'CDC cases: {len(cdc)} ({len(healthy)} healthy, {len(cdc) - len(healthy)} condition)',
        f"CDC condition cases with no condition record: "
        f"{sum(1 for c in cdc if c['suite'] == 'condition' and not c['other'])}",
        '',
        'FITS requests by their closest CDC case (before ordering):',
    ]
    lines += [f'  {tier}\t{tiers[tier]}' for tier in order]
    lines += [
        '',
        f'Paired one to one with a CDC healthy case, in CDC workbook order: {total} '
        f'of {len(fits)} FITS requests = {total} of {len(healthy)} CDC healthy cases',
        f'  how close: {split(in_order)}',
        f'Not paired, same inputs as some CDC healthy case: {sum(left_healthy.values())}',
        f'  how close: {split(left_healthy)}',
        f'Not paired, same doses as a CDC condition case only (FITS sent no condition): '
        f'{sum(left_condition.values())}',
        f'  how close: {split(left_condition)}',
        f"Inputs no CDC case has: {tiers['none']}",
    ]
    with open(summary_path, 'w') as summary:
        summary.write('\n'.join(lines) + '\n')
        summary.flush()
    print('\n'.join(lines), flush=True)


if __name__ == '__main__':
    main()
