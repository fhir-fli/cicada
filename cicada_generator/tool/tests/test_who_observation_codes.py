"""The WHO-only chart codes: the table in the engine is the one the definitions
give, and remission, history and minor thymus findings are left out."""
import importlib.util
import os
import re
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location(
    'build_who_observation_codes',
    os.path.join(HERE, '..', 'build_who_observation_codes.py'))
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)


class WhoObservationCodes(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.codes = tool.build(tool.load(), tool.read_rows(), tool.asserted())
        cls.words = tool.read_words()
        tool.add_words(cls.codes, cls.words)

    def test_engine_table_is_current(self):
        want = {(s, c, o) for o, by in self.codes.items()
                for s, cs in by.items() for c in cs}
        got = set()
        system = None
        with open(tool.OUT, encoding='utf-8') as f:
            for line in f:
                if m := re.match(r"  '((?:http|urn)[^']+)': \{", line):
                    system = m.group(1)
                elif m := re.match(r"    '([^']+)': \[(.*)\],", line):
                    got |= {(system, m.group(1), o)
                            for o in re.findall(r"'(\d+)'", m.group(2))}
        self.assertEqual(want, got)

    def test_members(self):
        cancer = self.codes['1073']
        self.assertIn('C91.00', cancer[tool.ICD])
        self.assertIn('C79.9', cancer[tool.ICD])
        self.assertNotIn('C91.01', cancer[tool.ICD])
        self.assertNotIn('C50.911', cancer[tool.ICD])
        self.assertFalse([c for c in cancer[tool.ICD] if c.startswith('Z')])
        self.assertIn('91857003', cancer[tool.SCT])
        self.assertNotIn('91856007', cancer[tool.SCT])
        self.assertIn('420403001', self.codes['1072'][tool.SCT])
        self.assertNotIn('262779007', self.codes['1075'][tool.SCT])

    def test_word_search_is_decided(self):
        self.assertGreater(len(self.words), 1900)
        self.assertFalse([c for c, (_, d) in self.words.items() if not d])
        self.assertEqual('1073', self.words['109995007'][1])  # myelodysplastic
        solid = self.codes['157'][tool.SCT]
        self.assertIn('161671001', solid)  # H/O: liver recipient
        self.assertNotIn('161667004', solid)  # H/O: heart valve recipient
        with self.assertRaises(SystemExit):
            tool.add_words(self.codes, {'1': ('new concept', '')})


if __name__ == '__main__':
    unittest.main()
