"""Tests for the yearly ICD-10-CM step and the pregnancy table.

icd10cm_release.py, release_census.py and build_pregnancy_rules.py write files
the map and the engine read, and had no tests (reviewer, 2026-12-18 and
2026-12-19). Standard library only (unittest): no Python tool in cicada had a
test, so this adds no dependency. Run by tool_check_all.sh:
  python3 -m unittest discover -s cicada_generator/tool/tests
"""
import csv
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

TOOL = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOL))

import build_pregnancy_rules  # noqa: E402
import icd10cm_release  # noqa: E402
import release_census  # noqa: E402


def write_tsv(path, header, rows):
    with open(path, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, delimiter='\t', lineterminator='\n')
        w.writerow(header)
        w.writerows(rows)


def read_tsv(path):
    return list(csv.DictReader(open(path, encoding='utf-8', newline=''), delimiter='\t'))


class Icd10cmRelease(unittest.TestCase):
    def test_dotted(self):
        self.assertEqual(icd10cm_release.dotted('I4281'), 'I42.81')
        self.assertEqual(icd10cm_release.dotted('A09'), 'A09')
        self.assertEqual(icd10cm_release.dotted('O3143X9'), 'O31.43X9')

    def test_cms_codes_reads_fixed_width(self):
        # CMS's layout: code in columns 1-7 without the dot, name from column 9.
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / 'codes.txt'
            p.write_text('I4281   Arrhythmogenic cardiomyopathy\n'
                         'A09     Infectious gastroenteritis and colitis, unspecified\n',
                         encoding='latin-1')
            self.assertEqual(icd10cm_release.cms_codes(p), {
                'I42.81': 'Arrhythmogenic cardiomyopathy',
                'A09': 'Infectious gastroenteritis and colitis, unspecified',
            })

    def test_added_and_retired(self):
        # UMLS holds I42.0 billable; the release splits it into I42.00/I42.01.
        umls = {'I42': 'Cardiomyopathy', 'I42.0': 'Dilated cardiomyopathy',
                'A09': 'Infectious gastroenteritis'}
        with tempfile.TemporaryDirectory() as d:
            cms = Path(d) / 'codes.txt'
            cms.write_text('I4200   Dilated cardiomyopathy, unspecified\n'
                           'I4201   Familial-genetic dilated cardiomyopathy\n'
                           'A09     Infectious gastroenteritis\n', encoding='latin-1')
            out = Path(d) / 'out.tsv'
            with mock.patch.object(icd10cm_release.umls_snomed, 'icd10cm_codes',
                                   return_value=umls):
                icd10cm_release.main(cms, 'META', 'FY2027', out)
            rows = {(r['icd10cm'], r['change']) for r in read_tsv(out)}
        self.assertEqual(rows, {('I42.00', 'added'), ('I42.01', 'added'),
                                ('I42.0', 'retired')})


SHEET = ['decision (yes/no)', 'observation', 'observation title', 'icd10cm', 'icd10cm name',
         'proposed (Claude)']


class ReleaseCensus(unittest.TestCase):
    def run_census(self, sheet_rows, added):
        with tempfile.TemporaryDirectory() as d:
            sheet, rel, out = Path(d) / 's.tsv', Path(d) / 'r.tsv', Path(d) / 'o.tsv'
            write_tsv(sheet, SHEET, sheet_rows)
            write_tsv(rel, ['icd10cm', 'name', 'change', 'release'],
                      [[c, n, 'added', 'FY2027'] for c, n in added])
            release_census.main(sheet, rel, out)
            return [(r['observation'], r['icd10cm'], r['kind']) for r in read_tsv(out)]

    def test_sibling_category_and_neither(self):
        sheet = [['yes', '254', 'Chronic cardiovascular disease', 'I49.8', 'Other arrhythmias', 'yes'],
                 ['yes', '254', 'Chronic cardiovascular disease', 'I47.20', 'VT', 'yes']]
        got = self.run_census(sheet, [('I49.81', 'Brugada'), ('I47.22', 'CPVT'),
                                      ('Z86.17', 'History of C. difficile')])
        # I47.22 shares its parent I47.2 with I47.20: a sibling. I49.81 is a
        # child of I49.8, not a sibling (its parent I49.8 is the counted code
        # itself, whose parent is I49): same category.
        self.assertEqual(got, [('254', 'I47.22', 'sibling'),
                               ('254', 'I49.81', 'same category')])

    def test_a_no_counts_for_nothing(self):
        sheet = [['no', '254', 'Chronic cardiovascular disease', 'I49.8', 'Other arrhythmias', 'yes']]
        self.assertEqual(self.run_census(sheet, [('I49.81', 'Brugada')]), [])

    def test_a_code_already_on_the_sheet_is_not_a_pair(self):
        sheet = [['yes', '254', 'Chronic cardiovascular disease', 'I49.8', 'Other arrhythmias', 'yes'],
                 ['no', '254', 'Chronic cardiovascular disease', 'I49.81', 'Brugada', 'no']]
        self.assertEqual(self.run_census(sheet, [('I49.81', 'Brugada')]), [])


class PregnancyWeeks(unittest.TestCase):
    """OpenEvidence 2026-12-19: weeks a pregnancy code counts from its date."""

    def weeks(self, code, name='Supervision of normal pregnancy'):
        return build_pregnancy_rules.weeks_counted(code, name)

    def test_z3a(self):
        self.assertEqual(self.weeks('Z3A.10'), 32)
        self.assertEqual(self.weeks('Z3A.36'), 6)
        self.assertEqual(self.weeks('Z3A.01'), 42)
        self.assertEqual(self.weeks('Z3A.00'), 42)
        self.assertEqual(self.weeks('Z3A.49'), 2)

    def test_trimester(self):
        self.assertEqual(self.weeks('O26.891', 'Other specified, first trimester'), 42)
        self.assertEqual(self.weeks('O26.892', 'Other specified, second trimester'), 28)
        self.assertEqual(self.weeks('O26.893', 'Other specified, third trimester'), 14)

    def test_stated_term(self):
        self.assertEqual(self.weeks('O48.1', 'Prolonged pregnancy'), 2)
        self.assertEqual(self.weeks('O48.0', 'Post-term pregnancy'), 2)
        self.assertEqual(self.weeks('O47.1', 'False labor at or after 37 completed weeks of gestation'), 5)
        self.assertEqual(self.weeks('O32.4XX0', 'Maternal care for high head at term, not applicable'), 5)

    def test_short(self):
        self.assertTrue(build_pregnancy_rules.is_short('O03.9', 'Spontaneous abortion'))
        self.assertTrue(build_pregnancy_rules.is_short(
            'O00.101', 'Right tubal pregnancy without intrauterine pregnancy'))
        self.assertFalse(build_pregnancy_rules.is_short(
            'O00.111', 'Right tubal pregnancy with intrauterine pregnancy'))
        self.assertFalse(build_pregnancy_rules.is_short('Z3A.36', 'Weeks of gestation 36'))
        self.assertFalse(build_pregnancy_rules.is_short('O07.4', 'Failed attempted termination'))

    def test_end_codes_leave_out_continuing_pregnancy(self):
        # Antepartum care, external version, fetal reduction, cerclage removal.
        for code in ('59425', '59426', '59412', '59866', '59871'):
            self.assertNotIn(code, build_pregnancy_rules.CPT_END)
        # Ectopic extraction does not end an intrauterine pregnancy.
        self.assertFalse(any('10D2'.startswith(p) for p in build_pregnancy_rules.PCS_END_PREFIXES))
        # O07 failed termination: the pregnancy may continue.
        self.assertFalse(any('O07'.startswith(p) for p in build_pregnancy_rules.END_PREFIXES))

    def test_bad_z3a_stops(self):
        with self.assertRaises(SystemExit):
            self.weeks('Z3A.05')


if __name__ == '__main__':
    unittest.main()
