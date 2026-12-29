"""Tests for min_age_to_start_ab/compare_dumps: the suite's forecast comparison
and the count of changed cases, on a three-case pair of dumps."""
import contextlib
import io
import pathlib
import sys
import tempfile
import unittest

sys.path.insert(
    0, str(pathlib.Path(__file__).resolve().parents[1] / 'min_age_to_start_ab'))
import compare_dumps  # noqa: E402

T = '\t'


def case(suite, index, case_id, born, group_rows, expect, series_reason=''):
    key = T.join([suite, str(index), case_id])
    out = [T.join([key, 'EXPECT'] + expect),
           T.join([key, 'CASE', born, '2025/11/10'])]
    for row in group_rows:
        out.append(T.join([key, 'GROUP'] + row))
    out.append(T.join([key, 'SERIES', 'RSV', '3', 'RSV 75 years+ 1-dose series',
                       '50 years', 'true', 'Not Complete', series_reason,
                       '', '', '']))
    return out


def dump(fixed):
    reason = compare_dumps.GATE if fixed else ''
    rsv = (['RSV', 'Not Complete', '1', '', '', '', ''] if fixed else
           ['RSV', 'Not Complete', '1', '2095/01/01', '2095/01/01',
            '2095/01/01', ''])
    polio = ['Polio', 'Not Complete', '1', '2025/11/10', '2025/11/10', '', '']
    lines = []
    # A child: RSV at birth plus 75 years before, no dates after; the case
    # tests polio, so no test could see it.
    lines += case('healthy', 0, 'A', '2020/01/01', [rsv, polio],
                  ['Polio', 'Not complete', '1', '2025/11/10', '2025/11/10', ''],
                  reason)
    # The same change in a case that tests RSV.
    lines += case('condition', 0, 'B', '2020/01/01', [rsv],
                  ['RSV', 'Not Complete', '1', '2023/10/01', '2023/10/01', ''],
                  reason)
    # A 60-year-old: birth plus 75 years both times, nothing changes.
    lines += case('healthy', 1, 'C', '1965/01/01',
                  [['RSV', 'Not Complete', '1', '2040/01/01', '2040/01/01',
                    '2040/01/01', '']],
                  ['RSV', 'Not complete', '1', '2040/01/01', '2040/01/01', ''])
    # An empty workbook row: left out.
    lines += case('condition', 1, 'null', '1900/01/01', [rsv],
                  ['RSV', 'Complete', '', '', '', ''], reason)
    return '\n'.join(lines) + '\n'


class Matches(unittest.TestCase):
    got = ('Not Complete', '2', '2025/12/08', '2025/12/08', '2026/01/04', '')

    def test_status_ignores_case_and_empty_fields_are_not_compared(self):
        self.assertTrue(compare_dumps.matches(
            ('Not complete', '-', '', '2025/12/08', ''), self.got))

    def test_a_date_that_differs_fails(self):
        self.assertFalse(compare_dumps.matches(
            ('Not complete', '2', '2025/12/09', '', ''), self.got))

    def test_a_dose_number_that_differs_fails(self):
        self.assertFalse(compare_dumps.matches(
            ('Not complete', '1', '', '', ''), self.got))

    def test_no_forecast_fails(self):
        self.assertFalse(compare_dumps.matches(('Complete', '', '', '', ''), None))


class PlusYears(unittest.TestCase):
    def test_leap_day(self):
        self.assertEqual(compare_dumps.plus_years('2024/02/29', 75), '2099/03/01')
        self.assertEqual(compare_dumps.plus_years('2023/11/03', 75), '2098/11/03')


class CompletedYears(unittest.TestCase):
    def test_a_birthday_is_the_new_age(self):
        self.assertEqual(
            compare_dumps.completed_years('2006/02/01', '2024/02/01'), 18)
        self.assertEqual(
            compare_dumps.completed_years('2006/02/01', '2024/01/31'), 17)
        self.assertEqual(
            compare_dumps.completed_years('1965/05/29', '2015/05/28'), 49)


class Compare(unittest.TestCase):
    def run_compare(self, before, after):
        with tempfile.TemporaryDirectory() as tmp:
            tmp = pathlib.Path(tmp)
            (tmp / 'b.tsv').write_text(before)
            (tmp / 'a.tsv').write_text(after)
            argv = sys.argv
            sys.argv = ['x', str(tmp / 'b.tsv'), str(tmp / 'a.tsv'),
                        str(tmp / 'o.tsv'), str(tmp / 'o.txt')]
            try:
                with contextlib.redirect_stdout(io.StringIO()):
                    compare_dumps.main()
            finally:
                sys.argv = argv
            return ((tmp / 'o.txt').read_text(),
                    (tmp / 'o.tsv').read_text().splitlines())

    def test_counts(self):
        text, rows = self.run_compare(dump(False), dump(True))
        self.assertIn('CDC cases: 3 (2 healthy, 1 condition); 1 lines with no '
                      'case id left out', text)
        self.assertIn('changed: 2 of 3 (1 healthy, 1 condition)', text)
        self.assertIn('3 cases before the fix (2 healthy, 1 condition), 1 '
                      'after (1 healthy, 0 condition)', text)
        self.assertIn('removed by the fix: 2 (1 healthy, 1 condition); age at '
                      'assessment in completed years 5 to 5, 2 under 18, 0 '
                      'under 2', text)
        self.assertIn('expected answer is for RSV: 1 (B); for another group: 1',
                      text)
        self.assertIn('a test could see): 1 cases (0 healthy, 1 condition); '
                      'matched CDC before the fix 0, after 0', text)
        self.assertIn('no expected answer for: 1 (1 healthy, 0 condition)', text)
        self.assertEqual(len(rows), 3)

    def test_same_dump_twice_changes_nothing(self):
        text, rows = self.run_compare(dump(False), dump(False))
        self.assertIn('changed: 0 of 3', text)
        self.assertEqual(len(rows), 1)


if __name__ == '__main__':
    unittest.main()
