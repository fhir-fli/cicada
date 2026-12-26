"""Tests for build_observation_concept_map.previous_dose_cvx (policy previous_dose_cvx).

The step adds the CVX products CDC's Coded Observations leave out of each
"Severe allergic reaction after previous dose of X" observation. Its stops are
the only thing keeping a wrong policy entry out of the map, so each is
checked against a broken copy of the real policy (review 2026-12-26: a
miscased display text used to add nothing and stop nothing).
"""
import copy
import json
import sys
import unittest
from pathlib import Path

TOOL = Path(__file__).resolve().parent.parent
ROOT = TOOL.parents[1]
sys.path.insert(0, str(TOOL))

import build_observation_concept_map as build  # noqa: E402

SCHEDULE = ROOT / 'cicada_generator/lib/generated_files/schedule_supporting_data.json'
POLICY = json.load(open(ROOT / 'cicada_generator/lib/crosswalk/observation_map_policy.json',
                        encoding='utf-8'))
GRADES = {k: v for k, v in POLICY['code_grades'].items() if not k.startswith('_')}
OBSERVATIONS = build.cdc_observations(SCHEDULE)
NAMES = build.cvx_displays()


def run(policy=POLICY, grades=GRADES):
    return build.previous_dose_cvx(SCHEDULE, policy, grades, OBSERVATIONS, NAMES)


def broken(change):
    policy, grades = copy.deepcopy(POLICY), dict(GRADES)
    change(policy['previous_dose_cvx'], grades)
    return policy, grades


class PreviousDoseCvx(unittest.TestCase):
    def test_rows(self):
        rows = {(obs, code) for obs, _, code, _ in run()}
        # Imovax and RabAvert under rabies; yellow fever's own products.
        self.assertTrue({('113', '175'), ('113', '176')} <= rows)
        self.assertTrue({('099', '37'), ('099', '183'), ('099', '184')} <= rows)
        # Formulation observations take their formulation only.
        self.assertIn(('288', '211'), rows)
        self.assertNotIn(('287', '211'), rows)
        # OpenEvidence 2026-12-26: influenza by type (CDC's 2026-27 Table 3);
        # only unknown types under the generic 085 and 122.
        by = lambda o: {c for x, c in rows if x == o}
        self.assertEqual(by('193'), {'153', '171', '186', '320'})
        self.assertEqual(by('194'), {'155', '185'})
        self.assertTrue({'111', '151', '168', '231', '333', '337'} <= by('192'))
        self.assertEqual(by('085'), {'194', '200', '201', '202', '331', '338'})
        self.assertEqual(by('122'), {'213', '500'})
        self.assertFalse(by('122') & by('287'))
        self.assertNotIn(('116', '167'), rows)
        self.assertFalse({c for o, c in rows if o in ('100', '172')})

    def test_stops(self):
        cases = {
            'miscased display': lambda s, g: s['products']['288'].update(display_contains='rs-nanoparticle'),
            'products antigen wrong for CDC CVX': lambda s, g: s['products']['288'].update(antigen='Influenza'),
            'observation in neither table': lambda s, g: s['antigen'].pop('113'),
            'CDC CVX without the antigen': lambda s, g: g.pop('CVX|25|099'),
            'excluded code not of the antigen': lambda s, g: s['antigen']['116']['exclude_cvx'].update({'999': 'x'}),
            'excluded display matching nothing': lambda s, g: s['antigen'].update(
                {'113': {'antigen': 'Rabies', 'exclude_display': ['zzz']}}),
            'none entry whose CDC CVX lack its antigen': lambda s, g: s['products']['122'].update(antigen='Influenza'),
            'not a previous-dose observation': lambda s, g: s['products'].update({'007': {'none': 'x'}}),
            'cvx entry naming a code without the antigen': lambda s, g: s['products']['193']['cvx'].append('03'),
            'in both tables': lambda s, g: s['products'].update({'113': {'none': 'x'}}),
        }
        for label, change in cases.items():
            with self.subTest(label), self.assertRaises(SystemExit):
                run(*broken(change))


if __name__ == '__main__':
    unittest.main()
