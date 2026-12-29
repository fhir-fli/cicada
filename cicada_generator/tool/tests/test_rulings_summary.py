"""RULINGS-SUMMARY.md must be what rulings_summary.py writes from today's
rulings, and every ruled case must have an outcome."""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import rulings_summary  # noqa: E402


class Summary(unittest.TestCase):
    def test_every_ruling_is_read(self):
        rulings = rulings_summary.read_rulings()
        text = rulings_summary.RULINGS.read_text(encoding='utf-8')
        self.assertEqual(len(rulings), text.count(': Ruling('))
        for case, (citation, mismatches) in rulings.items():
            self.assertTrue(citation, case)
            self.assertTrue(mismatches, case)
        # One known row, whole.
        self.assertEqual(
            rulings['2025-UC-0015'][1],
            ['[HPV] pastDue: expected=2025/06/30 actual=2025/06/29'])
        # A citation in mixed quote styles, whole.
        self.assertEqual(
            rulings['2016-UC-0110'][0],
            "CDSI-OE-ADJUDICATED.md §8 (2026-08-24): the asplenic infant's "
            '4th MenACWY dose anchors to 12 months of age, not dose 3 + 6 '
            'months (MMWR 69(9)); CDC-REPORT.md §5')
        # A comment inside a list is not a mismatch line.
        self.assertEqual(len(rulings['2018-0022'][1]), 1)

    def test_cdc_replies_are_read_verbatim(self):
        replies = rulings_summary.read_replies()
        self.assertEqual(sorted(replies), [str(n) for n in range(1, 10)])
        self.assertEqual(replies['8'], 'Thank you for cataching this.')

    def test_file_is_current(self):
        self.assertEqual(
            rulings_summary.OUT.read_text(encoding='utf-8'),
            rulings_summary.build(),
            'run cicada_generator/tool/rulings_summary.py')


if __name__ == '__main__':
    unittest.main()
