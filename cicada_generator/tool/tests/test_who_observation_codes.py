"""The WHO-only chart codes: the table in the engine is the one the definitions
give, and remission, history and minor thymus findings are left out."""
import csv
import importlib.util
import json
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
        with open(tool.DEFS, encoding='utf-8') as f:
            cls.defs = {k: v for k, v in json.load(f).items() if k != '_'}
        rows = []
        for path, root, code in ((tool.SUBTYPES, 'root', 'code'),
                                 (tool.CLOSURE, 'ancestor', 'descendant')):
            with open(path, encoding='utf-8', newline='') as f:
                rows += [(r[root], r[code], r['display'])
                         for r in csv.DictReader(f, delimiter='\t')]
        cls.codes = tool.build(cls.defs, rows, tool.asserted())

    def test_engine_table_is_current(self):
        want = {(s, c, o) for o, by in self.codes.items()
                for s, cs in by.items() for c in cs}
        got = set()
        system = None
        with open(tool.OUT, encoding='utf-8') as f:
            for line in f:
                if m := re.match(r"  '(http[^']+)': \{", line):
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


if __name__ == '__main__':
    unittest.main()
