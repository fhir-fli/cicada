"""Tests for fits_cdc_overlap: how close two cases are, and the in-order pairing."""
import pathlib
import random
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import fits_cdc_overlap as overlap  # noqa: E402


def case(sex, age, doses):
    return {'id': 'x', 'sex': sex, 'age': age, 'doses': sorted(doses), 'other': 0}


class Closeness(unittest.TestCase):
    base = case('female', 400, [(300, '107', 'PMC'), (0, '107', 'PMC')])

    def test_identical_is_exact(self):
        self.assertEqual(overlap.closeness(self.base, dict(self.base)), 'exact')

    def test_other_maker_is_no_mvx(self):
        other = case('female', 400, [(300, '107', ''), (0, '107', 'PMC')])
        self.assertEqual(overlap.closeness(self.base, other), 'no-mvx')

    def test_three_days_is_near_and_four_is_not(self):
        three = case('female', 403, [(297, '107', 'PMC'), (0, '107', 'PMC')])
        four = case('female', 400, [(304, '107', 'PMC'), (0, '107', 'PMC')])
        self.assertEqual(overlap.closeness(self.base, three), 'near')
        self.assertIsNone(overlap.closeness(self.base, four))

    def test_other_vaccine_at_the_same_dose_is_no_match(self):
        other = case('female', 400, [(300, '107', 'PMC'), (0, '20', 'PMC')])
        self.assertIsNone(overlap.closeness(self.base, other))

    def test_two_vaccines_a_day_apart_may_swap_order(self):
        one = case('female', 400, [(10, '20', ''), (9, '10', '')])
        other = case('female', 400, [(9, '20', ''), (10, '10', '')])
        self.assertEqual(overlap.closeness(one, other), 'near')

    def test_a_different_count_of_one_vaccine_is_no_match(self):
        other = case('female', 400, [(300, '107', 'PMC'), (0, '107', 'PMC'), (0, '107', 'PMC')])
        self.assertIsNone(overlap.closeness(self.base, other))

    def test_sex_and_codes_are_in_the_key(self):
        male = case('male', 400, self.base['doses'])
        self.assertNotEqual(overlap.key_codes(self.base), overlap.key_codes(male))


class Align(unittest.TestCase):
    def test_order_picks_between_two_candidates(self):
        # Requests 0 and 1 could each be CDC case 0 or 1; order gives one each.
        self.assertEqual(overlap.align([{0, 1}, {0, 1}, {2}], 3), [0, 1, 2])

    def test_a_case_out_of_order_is_left_unpaired(self):
        self.assertEqual(overlap.align([{0}, {1}, {0}], 2), [0, 1, None])

    def test_no_candidate_is_unpaired(self):
        self.assertEqual(overlap.align([{0}, set(), {1}], 2), [0, None, 1])

    def test_reversed_order_pairs_one(self):
        self.assertEqual(sum(p is not None for p in overlap.align([{2}, {1}, {0}], 3)), 1)

    def test_pairing_is_the_largest_possible(self):
        # Every small case against trying all pairings.
        rng = random.Random(20261228)
        for _ in range(3000):
            n, m = rng.randint(0, 6), rng.randint(0, 6)
            cands = [{j for j in range(m) if rng.random() < 0.4} for _ in range(n)]
            got = overlap.align(cands, m)
            used = [p for p in got if p is not None]
            self.assertEqual(used, sorted(set(used)))
            self.assertTrue(all(p is None or p in c for p, c in zip(got, cands)))
            self.assertEqual(len(used), self.brute(cands, 0, 0))

    def brute(self, cands, i, low):
        if i == len(cands):
            return 0
        best = self.brute(cands, i + 1, low)
        for j in cands[i]:
            if j >= low:
                best = max(best, 1 + self.brute(cands, i + 1, j + 1))
        return best


if __name__ == '__main__':
    unittest.main()
