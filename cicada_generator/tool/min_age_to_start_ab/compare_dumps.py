#!/usr/bin/env python3
"""Compares two forecast dumps made by dump_forecasts.dart.txt: the engine one
commit before it read selectSeries.minAgeToStart (47336107), and at the commit
that made it read the field (68c3f0f6). Nothing else differs between the two:
same test cases, same supporting data, same packages. Counts the CDC test
cases the change touched, and whether CDC's expected answer could have shown
it.

usage: compare_dumps.py <before.tsv> <after.tsv> <out.tsv> <out.txt>
"""
import collections
import datetime
import statistics
import sys

GATE = "Patient has not reached the minimum age to start"


def load(path):
    cases = collections.OrderedDict()
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            f = line.rstrip("\n").split("\t")
            key = (f[0], int(f[1]), f[2])
            case = cases.setdefault(
                key, {"dob": None, "assessed": None, "group": {}, "series": {},
                      "expect": {}, "other": []})
            kind = f[3]
            if kind == "CASE":
                case["dob"], case["assessed"] = f[4], f[5]
            elif kind == "GROUP":
                assert f[4] not in case["group"], (key, f[4])
                case["group"][f[4]] = tuple(f[5:])
            elif kind == "SERIES":
                skey = (f[4], f[5], f[6])
                assert skey not in case["series"], (key, skey)
                case["series"][skey] = tuple(f[7:])
            elif kind == "EXPECT":
                assert f[4] not in case["expect"], (key, f[4])
                case["expect"][f[4]] = tuple(f[5:])
            else:
                case["other"].append(tuple(f[3:]))
    return cases


def day(text):
    y, m, d = (int(x) for x in text.split("/"))
    return datetime.date(y, m, d)


def plus_years(text, years):
    y, m, d = (int(x) for x in text.split("/"))
    try:
        return datetime.date(y + years, m, d).strftime("%Y/%m/%d")
    except ValueError:  # 29 February
        return datetime.date(y + years, 3, 1).strftime("%Y/%m/%d")


def completed_years(born, on):
    """Age in whole years, as a calendar counts it."""
    b, o = day(born), day(on)
    return o.year - b.year - ((o.month, o.day) < (b.month, b.day))


def matches(expect, got):
    """The forecast comparison the two suites made at these commits."""
    if got is None:
        return False
    status, num, earliest, recommended, past_due = expect
    if status.lower() != got[0].lower():
        return False
    if num not in ("", "-") and num != got[1]:
        return False
    for want, have in ((earliest, got[2]), (recommended, got[3]),
                       (past_due, got[4])):
        if want and want != have:
            return False
    return True


def main():
    before_all, after_all = load(sys.argv[1]), load(sys.argv[2])
    assert list(before_all) == list(after_all), "the dumps hold different cases"
    lines = []
    say = lines.append
    rows = [("suite", "case", "birth_date", "assessment_date", "vaccine_group",
             "before", "after", "years_from_assessment_to_earliest_before",
             "birth_plus_75_years_before", "cdc_expects",
             "matched_cdc_before", "matched_cdc_after")]

    # The condition workbook's empty rows came through as patients with no id,
    # born 1900 and assessed on the day of the run. They are not CDC cases.
    no_id = [k for k in before_all if k[2] in ("", "null")]
    before = collections.OrderedDict(
        (k, v) for k, v in before_all.items() if k not in no_id)
    after = collections.OrderedDict(
        (k, v) for k, v in after_all.items() if k not in no_id)
    suites = list(collections.OrderedDict((k[0], 1) for k in before))

    def by_suite(keys):
        c = collections.Counter(k[0] for k in keys)
        return ", ".join(f"{c[s]} {s}" for s in suites)

    say(f"CDC cases: {len(before)} ({by_suite(before)}); "
        f"{len(no_id)} lines with no case id left out")
    for dump in (before, after):
        assert all(c["dob"] and not c["other"] for c in dump.values())
        assert all(len(c["expect"]) == 1 for c in dump.values())
    assert all(before[k]["expect"] == after[k]["expect"] for k in before)
    say("Every case was forecast without an error at both commits, and every "
        "case carries one expected forecast, for one vaccine group.")

    changed = collections.OrderedDict()
    series_changed = set()
    gate_cases = collections.defaultdict(set)
    plus75_before, plus75_after = [], []
    years_out = collections.defaultdict(list)
    lost_dates = collections.Counter()
    seen = {"before": 0, "after": 0, "cases": []}
    pass_before = pass_after = 0
    for key, b in before.items():
        a = after[key]
        suite, _, case_id = key
        (expect_group, expect), = b["expect"].items()
        ok_b = matches(expect, b["group"].get(expect_group))
        ok_a = matches(expect, a["group"].get(expect_group))
        pass_before += ok_b
        pass_after += ok_a
        target = plus_years(b["dob"], 75)
        if target in b["group"].get("RSV", ())[2:5]:
            plus75_before.append(key)
        if target in a["group"].get("RSV", ())[2:5]:
            plus75_after.append(key)
        # No other group may carry that date, or the RSV label below is wrong.
        assert not any(target in g[2:5] for n, g in b["group"].items()
                       if n != "RSV"), key
        assert set(b["group"]) == set(a["group"]), key
        for name in sorted(b["group"]):
            gb, ga = b["group"][name], a["group"][name]
            if gb == ga:
                continue
            changed.setdefault(key, []).append(name)
            years = ""
            if gb[2]:
                years = (day(gb[2]) - day(b["assessed"])).days / 365.25
                years_out[name].append(years)
                years = f"{years:.1f}"
                if not ga[2]:
                    lost_dates[name] += 1
            is_expected = name == expect_group
            if is_expected:
                seen["cases"].append(key)
                seen["before"] += ok_b
                seen["after"] += ok_a
            rows.append((suite, case_id, b["dob"], b["assessed"], name,
                         "|".join(gb), "|".join(ga), years,
                         "yes" if target in gb[2:5] else "no",
                         "|".join(expect) if is_expected else "",
                         ("yes" if ok_b else "no") if is_expected else "",
                         ("yes" if ok_a else "no") if is_expected else ""))
        assert set(b["series"]) == set(a["series"]), key
        gated_here = False
        for skey, sa in a["series"].items():
            if sa[3] == GATE:
                gate_cases[skey[2]].add(key)
                gated_here = True
            if b["series"][skey] != sa:
                series_changed.add(key)
        # One thing changed between the commits, so a case can differ only if
        # the new check stopped one of its series.
        assert key not in series_changed or gated_here, key
        assert key not in changed or key in series_changed, key

    say("")
    say(f"Cases whose forecast for at least one vaccine group changed: "
        f"{len(changed)} of {len(before)} ({by_suite(changed)})")
    groups = collections.Counter(n for v in changed.values() for n in v)
    for name, n in groups.most_common():
        cases = [k for k, v in changed.items() if name in v]
        line = f"  {name}: {n} cases ({by_suite(cases)})"
        if years_out[name]:
            ys = years_out[name]
            line += (f"; {len(ys)} had dates before the fix, earliest date "
                     f"{min(ys):.1f} to {max(ys):.1f} years after the "
                     f"assessment date (median {statistics.median(ys):.1f}); "
                     f"{lost_dates[name]} of them have no dates after it")
        say(line)
    say("")
    say(f"RSV forecast at the birth date plus 75 years: {len(plus75_before)} "
        f"cases before the fix ({by_suite(plus75_before)}), "
        f"{len(plus75_after)} after ({by_suite(plus75_after)}).")
    gone = [k for k in plus75_before if k not in plus75_after]
    ages = [completed_years(before[k]["dob"], before[k]["assessed"])
            for k in gone]
    kept_ages = [completed_years(after[k]["dob"], after[k]["assessed"])
                 for k in plus75_after]
    line = f"  removed by the fix: {len(gone)} ({by_suite(gone)})"
    if ages:
        line += (f"; age at assessment in completed years {min(ages)} to "
                 f"{max(ages)}, {sum(1 for x in ages if x < 18)} under 18, "
                 f"{sum(1 for x in ages if x < 2)} under 2")
    say(line)
    stated = [k for k in gone if "RSV" in before[k]["expect"]]
    say(f"  of those, cases whose expected answer is for RSV: {len(stated)} "
        f"({', '.join(k[2] for k in stated)}); for another group: "
        f"{len(gone) - len(stated)}")
    if kept_ages:
        say(f"  kept after the fix: age at assessment in completed years "
            f"{min(kept_ages)} to {max(kept_ages)} (the series may start at "
            f"50)")
    plus50 = [k for k, v in changed.items() if "Pneumococcal" in v
              and plus_years(before[k]["dob"], 50)
              in before[k]["group"]["Pneumococcal"][2:5]]
    if plus50:
        p_ages = [completed_years(before[k]["dob"], before[k]["assessed"])
                  for k in plus50]
        only = [k for k in plus50 if k not in gone]
        say(f"Pneumococcal forecast at the birth date plus 50 years removed "
            f"by the fix: {len(plus50)} cases ({by_suite(plus50)}), age in "
            f"completed years {min(p_ages)} to {max(p_ages)}; {len(only)} of "
            f"them had no RSV forecast removed. Whether these forecasts were "
            f"wrong is not measured here.")
    assert not [k for k in plus75_after if k not in plus75_before]
    say("")
    say(f"Changed forecasts in the one vaccine group the case's expected "
        f"answer names (the only ones a test could see): {len(seen['cases'])} "
        f"cases ({by_suite(seen['cases'])}); matched CDC before the fix "
        f"{seen['before']}, after {seen['after']}")
    for key in seen["cases"]:
        b, a = before[key], after[key]
        (name, expect), = b["expect"].items()
        say(f"  {key[0]} {key[2]} {name}: CDC {'|'.join(expect)} ; before "
            f"{'|'.join(b['group'][name])} ; after {'|'.join(a['group'][name])}")
    unseen = [k for k in changed if k not in seen["cases"]]
    say(f"Cases where every changed forecast was in a group the case has no "
        f"expected answer for: {len(unseen)} ({by_suite(unseen)})")
    say(f"Cases whose expected forecast matched: {pass_before} before, "
        f"{pass_after} after, of {len(before)}")
    say("")
    say(f"Cases where at least one series changed: {len(series_changed)} "
        f"({by_suite(series_changed)}); with no vaccine-group forecast "
        f"changed: {len(series_changed - set(changed))}")
    say("Series the new check stopped, by number of cases:")
    for name, cases in sorted(gate_cases.items(), key=lambda x: -len(x[1])):
        say(f"  {name}: {len(cases)} ({by_suite(cases)})")
    with open(sys.argv[3], "w", encoding="utf-8") as handle:
        for row in rows:
            handle.write("\t".join(str(x) for x in row) + "\n")
    with open(sys.argv[4], "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")
    print("\n".join(lines), flush=True)


if __name__ == "__main__":
    main()
