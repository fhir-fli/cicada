# CDSi questions OpenEvidence has already ruled on

🛑 **An archive. Do not paste any of it into OpenEvidence again.** OE has twice
re-answered a settled question because it was still sitting in the queue.

Open questions are written in `cicada_generator/lib/crosswalk/oe_policy_questions.md`
and pasted one file at a time from `OE-PASTE/` (listed in `CHART-CODE-OE-QUESTIONS.md`,
whose first line gives the open count). This file holds
only what was decided and where it was applied; the question write-ups were
deleted on 2026-09-04 and remain in git history (`CDSI-OE-QUERIES.md`).

Fourteen sections were adjudicated between 2026-08-19 and 2026-08-28. The
question write-ups are gone; what follows is what was decided and where it was
applied. Full working is in the git history of this file.

## ✅ ADJUDICATED 2026-08-19 — all seven

Grey ran every section through OpenEvidence with ACIP/MMWR citations.
**cicada is right against current ACIP in six of the seven; the meningococcal
case is a real defect in cicada.**

| section | verdict | nature |
|---|---|---|
| 1. `2016-UC-0130` Tdap year | **cicada** | no ACIP basis for a Tdap dated before conception; CDC cell defective |
| 1./2. past-due minus-1-day | **cicada** (convention) | ACIP defines no overdue date; it is CDSi's FORECASTDT-3, and CDC applies it elsewhere |
| 3. orthopox HCP (obs 235) | **superseded 2026-12-28: CDC data right, CDC row stale** | CDC removed 235 and 240 on purpose; ACIP 2023 (MMWR 2025;74(22), PMID 40531798) puts health care personnel caring for mpox patients on a case-by-case basis after a site biosafety risk assessment; cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md |
| 4. RSV chronic lung disease | **cicada / current data** | the criterion is CLD **of prematurity requiring medical support**, not generic CLD |
| 5. cholera minimum age | **cicada** | ACIP extended CVD 103-HgR to ages 2–17 in Feb 2022; the 18-year row predates it |
| 6. `2016-UC-0198` meningococcal | 🔴 **CDC row — cicada was clinically wrong** | a 39-year-old microbiologist gets **1 MenACWY dose**, boosted every 5 years; not an infant schedule — **fixed in `228b8935`** |
| 7. pneumococcal 5-year anchor | **cicada** | current ACIP: PCV20/PCV21 ≥5 years after the **last** pneumococcal dose; the PPSV23 anchoring is superseded |

Sources: MMWR — pertussis 67(2) and 69(3); ACOG Committee Opinion 718; JYNNEOS
71(22); nirsevimab 72(34) with the 2025 child schedule; cholera 71(2);
meningococcal 69(9) with the 2025 adult schedule; pneumococcal 72(3) and
74(1).

**Three things to report to CDC** (the third added 2026-08-25), all
supporting-data defects rather than
engine defects:

1. Observation **235** (healthcare personnel caring for patients infected with
   more virulent orthopoxviruses) is defined in the schedule supporting data
   and named by no series in 4.65-508, though ACIP still recommends JYNNEOS
   pre-exposure vaccination for that group on a shared-clinical-decision-making
   basis. **Superseded 2026-12-28:** CDC replied that 235 and 240 were removed on purpose
   ("a change in the recommendation language"); ACIP 2023 (MMWR 2025;74(22)) puts health care
   personnel caring for mpox patients on a case-by-case basis after a site-specific biosafety
   risk assessment. Not a defect (cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md).
2. The **"Meningococcal ACWY risk 2-23 month" series carries no maximum age to
   start**, and none of its doses carry a maximum age, so a 39-year-old is
   scorable in it — and it outranks the adult 1-dose series on series priority.
   See section 6. cicada now works around this by preferring, among risk series
   of *differing* priority in one series group, the one whose applicable
   indication begins latest in life (`228b8935`); a maximum age to start on the
   infant series would make the workaround unnecessary.

3. **The "Pneumococcal risk 2-5 years Chronic Medical Conditions" series serves
   two different children on one dose, and gates both with an absolute age.**
   Its first dose carries an interval (8 weeks from the most recent PCV) *and*
   an absolute minimum age of 2 years with no grace. FORECASTDTCAN-1 is an AND —
   the earliest date is the latest of every constraint — so a child who is
   already **mid-series** inherits an age gate written for the child *starting*
   the pathway at 24 months with no countable conjugate dose, and is pushed to a
   date with no clinical basis for her. ACIP is explicit that interrupting the
   schedule does not restart it, so her earlier dose counts and the next is due
   on the interval from it. CDC's own test row `2016-UC-0153` reports the
   interval date and ignores the age floor its data publishes, which is the
   contradiction in miniature.

   **The fix is not to delete the 2-year floor** — the fresh-start child still
   needs it — **but to make it conditional on dose history**, exactly as the
   vaccine-group aggregation already conditions the forecast dose *number* on
   the union of valid doses across series. Today a countable prior dose carries
   into the **count** and not into the **schedule**, and that asymmetry is what
   produces the defect. Alternatively, split the pathway into a starting series
   and a continuing series.

   Verified against 4.64 as well as 4.65-508, so it is not new to this release.
   cicada already computes the clinically correct date — its standard
   "Pneumococcal dose 2 at 7 months series" forecasts 2013-06-05 for this child
   — but the risk series takes the vaccine group forecast, so that answer is not
   the one reported.

**And one defective test row, reported separately** — not a data defect, because
the data is self-consistent. `2018-0022` expects a HepB dose to evaluate as
"Inadvertent Vaccine", and `AntigenSupportingData- HepB-508.xml` carries that
element on all 62 of its target doses with **every one empty**. No conformant
engine can produce that reason for hepatitis B. OE adjudicated the clinically
correct reason as **"Age: Too Young"** anyway (§12), so the fix is to correct the
row, not to add an inadvertent-vaccine definition. Lesser severity than the three
above.

---

## ✅ ADJUDICATED 2026-08-24 — sections 8, 9 and 10

Grey ran the three new sections through OpenEvidence. **cicada is clinically
correct in all three**; each CDC row is stale against the current supporting
data, or — in section 10 — testing a patient whose dates contradict its own
name. No engine change follows from any of them.

| section | verdict | basis |
|---|---|---|
| 8. `2016-UC-0110` MenACWY 4th dose | **cicada** — the 4th dose is anchored to **12 months of age**, not to dose 3 + 6 months | asplenia MenACWY-CRM primary series is 2, 4, 6 and 12 months (MMWR 69(9); MenQuadfi label gives 2, 4, 6, 12–18 months). There is no ACIP basis for a dose ten days before the first birthday |
| 9. HPV, history of sexual abuse (`2016-UC-0079`) | **cicada** — routine, not a risk series | ACIP recommends **routine** HPV from age 9 for this history: a routine-age trigger, not separate dosing. Past the routine start age the child is simply in catch-up (MMWR 65(49)) |
| 9. HPV, MSM (`2016-UC-0087`, `2016-UC-0088`) | **cicada** — routine/catch-up, no distinct schedule | HPV "as for all males", catch-up through 26, SCDM 27–45 (MMWR 65(49), 68(32)) |
| 9. MenB "seeks protection" (`2020-UC-0003`) | **cicada** — SCDM **standard** series, not risk | MenB at 16–23 is shared clinical decision-making; risk-based MenB is reserved for asplenia, complement deficiency or inhibitor use, microbiologists and outbreaks (MMWR 69(9), 73(49)) |
| 9. contraindication codes (`2016-UC-0203`, `2025-UC-0010`) | **cicada** | 116 and 172 indicate no series; Contraindicated with no forecast is right, and the status already matched CDC |
| 9. `2016-UC-0032`, `2022-UC-0017` | **cicada** | interval and latest-recommended conventions settled in the earlier batch; the recommended dates already match CDC |
| 10. `2016-UC-0057` Hib at 5 months | **cicada** — routine infant schedule | the high-risk Hib provision (2 doses 8 weeks apart for 0–1 prior doses) applies **only at 12–59 months** — a catch-up rule that does not begin until the first birthday (MMWR 63(RR-01)). A 5-month-old with one dose continues the routine primary series |

**On the group question in section 9:** current ACIP does **not** define distinct
risk schedules for these behavioural and exposure groups separate from the
routine or SCDM recommendation. The rows are stale against CDC's own newer
supporting data.

Sources: MMWR 69(9) meningococcal · 73(49) MenB-4C · 65(49) and 68(32) HPV ·
63(RR-01) Hib · MenQuadfi label · ACIP child/adolescent and adult schedules
(addenda updated 2 July 2025).

---

## 11. 🔴 `2016-UC-0153` — ADJUDICATED AGAINST cicada, twice

**Re-ruled 2026-08-25 on the full evidence** (the interval anchor and the age
floor both put to OE). The verdict stands and sharpens:

- **cicada's 2015-01-08 is clinically wrong.** ACIP does not defer a partially
  vaccinated high-risk child's next PCV dose to the second birthday. Interruption
  "does not require reinstitution of the entire series or the addition of extra
  doses" — her 4-month PCV13 counts, and the interval anchors to it (MMWR 71(37)).
- **The minimum interval is 8 weeks, or 4 weeks for a dose given in infancy**, so
  her next dose was due around **2013-06-05** — earlier even than CDC's row. By
  the 2016 assessment she is simply overdue.
- 🔑 **The 2-year floor on that series' dose 1 is the underlying DATA defect, not
  just a stale test row.** It is right for a child *initiating* the 2–5-year risk
  pathway with no countable prior conjugate dose, and wrong as a gate on a child
  already mid-series. **Report to CDC:** the risk series needs a countable
  childhood PCV dose to carry into the *schedule*, not only into the dose count,
  so the interval anchors to it rather than to the age floor.

🛑 **MEASURED AND REJECTED — do not retry the obvious fix.** Bypassing the
minimum age whenever an interval anchors to a countable prior dose was
prototyped and run against both suites:

| | before | after |
|---|---|---|
| healthy | 1 failure | **150 failures** |
| condition | 24 failures | 26 failures |
| `2016-UC-0153` | failing | **still failing** |

It breaks 149 healthy cases, adds 2 condition failures, and does not even fix
the case it was written for — because the **recommended** date is gated
separately by `earliestRecAge`, also 2 years, so a full conform would need a
second deviation on top of the first. A minimum age is load-bearing across the
whole schedule (MMR at 12 months, HPV at 9, MenACWY dose 2 at 16); a countable
prior dose is far too common a condition to hang a bypass on.

⚠️ Also found while measuring: the minimum age date is applied **twice** in
`_computeCandidateEarliestDate` — once initialising the candidate and again
after the other contributors. Harmless (the same value maxed in twice) but it
silently undoes any change made between the two, which invalidated the first
run of this experiment.

🔑 **The clinically right answer is already in cicada's output — the series
structure hides it.** OE puts the true interval at **4 weeks**, not 8, for a dose
given in infancy, i.e. about **2013-06-05**. cicada's own standard pathway
produces exactly that: the "Pneumococcal dose 2 at 7 months series" counts her
infant dose and forecasts `earliest=2013/06/05`. So the engine computes the
correct catch-up date and then reports the risk series' date instead, because a
risk series that still needs a dose takes the vaccine group forecast.

That is worth putting in the CDC report: the collision is between **two rules
written for two different children living on the same series dose** — the
2-year floor belongs to the child *initiating* the 2–5-year pathway with no
countable conjugate dose, and there is no separate pathway for the child who is
already mid-series. Splitting those, or making the floor conditional on the
absence of a countable prior dose, would resolve it in the data where it
belongs.

**Disposition: cicada is left conformant to CDSi, and the defect is reported to
CDC as a data problem.** The risk series needs a way for a countable childhood
PCV dose to carry into the *schedule* rather than only the dose count — either a
second series for the mid-series child, or an age floor that does not apply once
a prior conjugate dose exists. `2016-UC-0153` stays a known, documented
non-conformance.

### The case

The last of the failing cases never put to OE. A child born 2013-01-08 with
**cochlear implants** (observation 011) received a single PCV13 (CVX 133) on
2013-05-08, at 4 months of age, and is **assessed on 2016-02-12, aged 3 years
1 month**. Both candidate answers are therefore dates in the past; the question
is which schedule she is on now.

| | date | what it is |
|---|---|---|
| CDC's row | **2013-07-03** | her infant dose plus 8 weeks — the next dose of the routine infant PCV series |
| cicada | **2015-01-08** | her **second birthday** — the start of the 2-to-5-year high-risk series |

**Why cicada answers that.** Two patient series survive selection. The standard
"Pneumococcal 4-dose series" counted her infant dose and forecasts its next
target dose; the risk series *"Pneumococcal risk 2-5 years Chronic Medical
Conditions PCV-PCV-PPSV"* is indicated by observation 011 and carries a minimum
age to start of **2 years** (maximum 6), with dose 1 at an absolute minimum age
of 2 years and dose 2 eight weeks later. Her single infant dose does not count
in that series — it was given at 4 months, below its 2-year minimum — so the
series is unstarted and its first dose is dated to her second birthday. Where a
risk series still needs a dose, the vaccine group forecast takes it, so the
group answers 2015-01-08.

Neither answer is a defect in arithmetic: CDC's is exactly 8 weeks after her
infant dose, cicada's is exactly her second birthday, and each follows the
series it comes from.

**Question for OE:** a child with a cochlear implant who received one PCV13 at 4
months and is now 3 years old — does current ACIP have her complete the routine
infant PCV catch-up (the next dose 8 weeks after the first), or does she move to
the 2-to-5-year high-risk schedule for cochlear implants, whose first dose
cannot be given before 24 months? The answer decides whether CDC's row is stale
in the same way as the eleven in section 9, or whether cicada is choosing the
wrong series for an incompletely vaccinated high-risk child.

---

## 12. ✅ `2018-0022` — ADJUDICATED FOR cicada, 2026-08-25

**"Age: Too Young" is the better description; CDC's "Inadvertent Vaccine" is
both the weaker clinical fit and impossible to produce from their own data.**

- *Too young* says the **right product** was given before the patient reached
  its minimum age — a timing error. *Inadvertent* says the **wrong product** was
  given. Heplisav-B is the correct adult HepB product in the correct series; she
  is five days short of 18. That is a timing defect, not a product defect.
- The pair `2018-0019` (−4 days, Valid on the grace) and `2018-0022` (−5 days,
  Not Valid) exists to test the **age grace boundary**. Age is the only variable
  that changes between them; nothing about product selection does. A reason of
  "inadvertent" would fail the second case for something the pair does not vary.
- The labels imply different corrective actions. *Too young* means repeat the
  same product once she is old enough — which is exactly what both engines
  forecast (2026-08-05, immediately, as she is now of age). *Inadvertent* invites
  the reviewer to reconsider **which** vaccine to use, which is actively
  misleading here.


The last failing healthy case, and the only one of the 1,064 that disagrees.
Previously filed as "not our bug" in the 37-case batch; raised again because the
reason CDC asserts is one their own supporting data cannot produce.

A patient born 2008-08-10 receives her **first** Heplisav-B (CVX 189, MVX DVX)
on 2026-08-05 — **18 years minus 5 days** — and is assessed the same day.

**CDC and cicada agree on everything except the reason:**

| field | CDC | cicada |
|---|---|---|
| series status | Not complete | Not complete ✅ |
| forecast # | 1 | 1 ✅ |
| earliest / recommended / past due | 2026-08-05 | all three ✅ |
| dose evaluation status | **Not Valid** | **Not Valid** ✅ |
| dose evaluation **reason** | **Inadvertent Vaccine** | *Age: Too Young* (Heplisav-B series) / *Not a preferable or allowable vaccine* (the others) |

**Why cicada says what it says.** Heplisav-B is licensed from 18 years, and the
"HepB Heplisav-B 2-dose series" carries a minimum age of 18 years with the usual
four-day grace. Five days early falls outside that grace, so the dose is not
valid on age. This case is deliberately paired with `2018-0019`, the same
scenario at **18 years minus 4 days**, where the grace does apply and the dose is
Valid — cicada gets that one right, and gets the *status* right here too.

🔑 **The reason CDC asserts does not exist in their data for this antigen** —
checked in CDC's published XML, not in our generated copy of it.
`AntigenSupportingData- HepB-508.xml` carries the `inadvertentVaccine` element
on **every** target dose, **62 of them, and every one is empty**
(`<inadvertentVaccine/>`); **not one is populated**. For contrast, in the same
release Polio populates 93, COVID-19 90, Tetanus and Diphtheria 36 each, RSV 34,
Pneumococcal 15, HPV 14 and Pertussis 6.

So the slot is present for hepatitis B and deliberately left blank, and no CDSi
engine reading this data can return "Inadvertent Vaccine" for a HepB dose —
CDC's own included. Our generator is faithful here: it emits zero for HepB,
matching the source.

**And cicada handles inadvertent vaccines correctly everywhere the data supports
them.** 15 healthy cases assert an "Inadvertent Vaccine" evaluation; **14 pass**.
The only failure is this one, the only HepB case among them. So this is not a
missing capability in the engine — it is the one antigen where CDC's test row
asks for a reason CDC's own data does not define.

**Questions for OE:**

1. Clinically, for a first Heplisav-B given 5 days before the 18th birthday: is
   the right characterisation that the patient was **too young** for the product,
   or that the **wrong product** was administered for her age band — i.e.
   inadvertent? Both make the dose invalid; they say different things to a
   reviewer reading the record, and they differ in what should be done next.
2. If "inadvertent" is right, then 4.65-508's HepB supporting data is missing an
   inadvertent-vaccine definition that CDC's own test row depends on, and this
   is a fourth data defect to report alongside orthopox observation 235 (since withdrawn: CDC removed 235 on purpose, reply 2026-12-28).

🔑 **Report this as a defective test EXPECTATION, not as missing data.** The HepB
supporting data is self-consistent: it defines no inadvertent vaccines, and no
conformant engine can emit that reason for a HepB dose. Since "too young" is the
clinically correct reason anyway, there is **no reason to populate an
inadvertent-vaccine definition** to satisfy the row — the row's reason is simply
wrong. That makes it a **lesser-severity** finding than the orthopox
observation-235 gap, where the data really is missing something ACIP recommends.
(Withdrawn 2026-12-28: CDC removed 235 on purpose; see the summary row for §3.)

**Do not conform.** cicada is right on status, forecast number, all three dates and the reason.

---

## 13. ✅ ADJUDICATED 2026-08-28 — the date administered is clinically forced

**OE: a genuine specification gap, and the clinically correct reading is the
date administered of the dose being evaluated — the reference date Tables 6-6
and 6-8 already carry. Table 6-7 omitting it is a drafting omission, not a
deliberate "end-state" instruction.**

All three candidate reference points give different answers, and only
date-administered satisfies both governing cases at once:

- **Dialysis HepB (`2024-UC-0019`) is decisive.** ACIP maintains a *separate*
  4-dose hemodialysis/immunocompromised HepB schedule as a distinct special
  situation from the routine 3-dose adult series (MMWR 72(6)). All four doses
  must count toward the risk series, and the standard group reaching Complete
  part-way through them must not suppress them.
- **Polio lab worker (`2016-UC-0133`) fails the opposite way** under an
  end-state reading: a single adult IPV booster given decades after a completed
  childhood series must not seed a fresh risk series as its dose 1.

🔴 **Consequence of the removal.** cicada's date-anchored behaviour was removed
for spec fidelity on 2026-08-28 (`842f89ad`). OE's note: that is defensible as
fidelity to the literal text, but **it knowingly produces a clinically wrong
evaluation for the dialysis patient** until CDC corrects Table 6-7. That
conformance-versus-correctness trade-off is a decision for the owner, not a
silent default.

**Report to CDC:** Table 6-7 needs the Conditional Skip Reference Date that
Tables 6-6 and 6-8 have.

---

## 14. ✅ ADJUDICATED 2026-08-28 — the spec is clearer than our implementation

**OE: two forecasts is the intended output.** On the three questions:

1. **Yes.** Per FORECASTVG-1 and Chapter 9, a patient with an active risk
   indication is intended to receive two forecasts for one vaccine group. The
   MMR traveller in the spec's own example is the paradigm case.
2. **No "present only one" rule exists.** The spec assumes both are returned;
   choosing one to display is left to the implementation or the consumer.
3. **No spec-blessed tie-break**, so cicada's risk-priority-with-conditions
   heuristic is an invented convention.

Clinically this is why the model exists: the routine age-based schedule and the
risk/travel schedule are different recommendations that can coexist and diverge
— the early-infant MMR travel dose that does not count toward the routine
2-dose series is the textbook case — and ACIP presents routine and special
situations in parallel, not merged.

🔑 **If we conform, the two cases that drove our heuristic stop being arguments
for suppressing a forecast and become arguments for how to label and order two.**
Each series group reports its own status independently, which is what the
two-forecast model gives.

✅ **Done 2026-08-28.** `vaccineGroupForecasts` is now
`Map<String, List<VaccineGroupForecast>>` — one entry per series group — and
`$immds-forecast` emits a recommendation for each. Measured over the condition
suite: 181 cases have a vaccine group carrying two forecasts, and the response
carries one recommendation per forecast in every one.

---

## 15. ✅ ADJUDICATED 2026-09-04 — Tdap in pregnancy, gated on recorded sex

**OE: a pregnant patient whose record says `male` should receive Tdap, and the
`requiredGender` on that series cannot add a correct exclusion, only a wrong
one.** ACIP recommends Tdap "during each pregnancy, irrespective of history",
with the only modifiers being gestational timing of 27–36 weeks and
history-independence — never sex (MMWR 69(3); ACOG Committee Opinion 718; AAP
Red Book, Immunization in Pregnancy).

On the three questions as put:

1. **No patient exists for whom the gate is right.** To satisfy the indication a
   patient must actually be pregnant, which already entails the anatomy the gate
   is a crude proxy for. The conditions are logically nested — pregnancy is a
   subset of pregnancy-capable — so the gate carries no independent clinical
   information. The only patients it changes are those whose recorded
   administrative sex diverges from their pregnancy-capable anatomy, and for
   every one of them the change is a false exclusion.
2. **Yes**, they should receive it. The `Unknown` / `other` / absent behaviour is
   correct; `male` being excluded is the outlier and it is the wrong one.
3. **Report it to CDC as a supporting-data defect, and keep our behaviour as a
   documented, series-scoped deviation.** OE set out both positions: the
   strict-conformance one, that an engine which drops published conditions when
   it judges them wrong stops implementing CDSi; and the safety one, that this
   particular gate can only produce false exclusions from a universally
   recommended maternal vaccine, so failing open has no false-positive cost —
   unlike a minimum-age floor, where bypassing pulls a dose genuinely too early.

🛑 **Do not generalise it.** The HPV pairs are a different situation: duplicated
male and non-male series with identical schedules, where the gate routes rather
than excludes.

**The framing to use with CDC**, which is OE's: CDSi already lists `Female` *and*
`Unknown`, so the gate was deliberately widened to fail open for ambiguity. The
defect is that `male` was not also included, which is arbitrary once the
indication already guarantees pregnancy. Better still, recast the gate as an
anatomy or pregnancy-capability condition rather than an administrative-sex one
(Dufendach, *Pediatrics* 2024;154(4):e2024068509).

Applied: `_pregnancyOutranksGender` in `cicada/lib/utils/relevant_series.dart`,
with two tests, one of which was made to fail by disabling the deviation.

## 16. 🔴 ADJUDICATED 2026-09-21 AGAINST cicada — a dose after the assessment date is evaluated

**OE: the engine was out of spec; CDC's expected results are correct.** Healthy
cases `2026-0043`, `2026-0050`, `2026-0052` and `2026-0060` each carry a dose
dated after the case's assessment date and expect it Valid and the HPV series
complete. cicada had excluded such doses since 2026-09-02, reading "Assessment
Date: current date" as a rule that a later dose has not happened.

OE: "current date" is the assessment date's default source, not a validity
rule. Evaluation tests each dose administered against its target dose (ages,
intervals, conditions); none of those compares against the assessment date,
which governs forecasting only. The four rows are consistent with the spec, not
test-data defects.

**Checked against the spec text, 2026-09-21.** Every table listing "Assessment
Date / current date" puts it in the column headed "Assumed Value if Empty"
(e.g. Table 6-4, Table 7-9). Section 3.3 anchors supporting-data selection on
"the administration date in the case of an evaluation or the assessment date in
the case of a forecast"; CONDSKIP-2 does the same for the conditional-skip
reference date. The assessment date appears only in forecast, indication,
contraindication and seasonal checks. OE is right.

⚠️ **One error in OE's reasoning, not in its verdict.** It said `2026-0052`'s
first two doses already complete a 2-dose series. They do not: the 2-dose
series sets dose 2 at `absMinInt` "5 months - 4 days" from dose 1, so from
2015-07-21 the earliest valid dose 2 is 2015-12-17, and it was given 2015-12-16.
The third dose completes the 3-dose start-under-15 series, which is what CDC
expects and what cicada now returns.

Applied: doses after the assessment date are evaluated and counted, and noted
at severity `information` in the `outcome` parameter. The CDC-REPORT finding
that called these four rows defective was withdrawn. Whole suite back to 26
failures, the classified set.

## 17. ✅ ADJUDICATED 2026-09-21 — a dose before birth is withheld, as a labelled deviation

**OE: withholding the dose and flagging it as a data-quality problem is
defensible and the better clinical behaviour, but it is a departure from what
the CDSi process alone produces.** The spec's process would return Not Valid,
Too Young, and an engine that did so would not violate the spec. That label is
clinically misleading: the remedy for a genuinely too-young dose is to repeat
it, the wrong action for a dose that could not have been given to this patient
on that date. The likelier truth is a wrong birth date, a wrong administration
date, or a record under the wrong patient.

Not the same as section 16: a dose after the assessment date is a real dose
against a back-dated clock; a dose before birth is impossible. The "no rule
removes it, so evaluate it" argument does not transfer.

Minimum under either design: flag the impossible date for a person to correct,
never feed it to catch-up as an ordinary invalid dose. OE found no CDC or AIRA
guidance on pre-birth doses in what it could retrieve.

**AIRA's guidance, found and read 2026-09-21** (it governs data entering an
immunization information system, not a forecaster, so it supports this rather
than binds it):
- *Data Quality Assurance in Immunization Information Systems*, AIRA MIROW,
  August 2022, business rule **BR111**, verbatim: "A vaccination event date
  should not be before (less than) the patient's date of birth." Chapter on
  validity calls it an **impossible error**: "not possibly correct in any
  circumstance due to the laws of time and nature ... These issues are invalid
  and inaccurate and either should not enter the IIS or should be flagged and
  rectified by an IIS-AO or IIS program."
- The retired 2008 edition (*Incoming Data*, 02-11-2008, Table 3), rule
  **BR101**, verbatim: "Vaccination Encounter Date must not be before Patient
  Date of Birth." Recommended action: batch, reject the patient and all related
  vaccination event submissions; user interface, reject the vaccination event.
  Possible interpretations it lists: the encounter date is wrong, the birth
  date is wrong, both, or the patient identification is wrong ("could be a
  sibling"). Those are the three things cicada's warning tells the reader to
  check.
- Neither says to evaluate such a dose. Both treat it as a record to stop and
  correct.

The same guides also cover section 16's neighbour: 2008 BR103 / 2022 BR113 say
a vaccination date must not be after the **submission** date, the real clock.
That is not the assessment date, which section 16 established can be set
earlier than a recorded dose.

**OE's caution, checked 2026-09-21:** if a CDC case contained such a dose with
an expected result, conformance would require matching it. None does: 0 of
2,957 doses across all 1,064 healthy and 337 condition cases precede the birth
date (the scan finds doses given on the day of birth, so it reads the dates).
No configuration switch is needed while that holds.

Applied: labelled 🛑 DELIBERATE DEVIATION FROM CDSi in
`patient_for_assessment.dart` and on `ImplausibleDoseReason`.

## 18. ✅ ADJUDICATED 2026-11-09 — "undergoing elective splenectomy" comes from an open order

**OE: drive 002 from an active ServiceRequest, not from a Procedure.** The
trigger is the moment splenectomy is indicated or scheduled; vaccinate 4–6
weeks before if possible and at least 2 weeks before. A Procedure record
exists only on or after the day of surgery, too late. An emergency
splenectomy reaches the engine as a completed Procedure and is asplenia (160),
so the CPT codes stay under 160. Sources OE cited: Malpica et al., *Am J
Hematol* 2019; Casciani et al., *JAMA Surg* 2020; AAP Red Book 2024–2027;
Ladhani et al., BSH guideline, *Br J Haematol* 2024; Rubin & Schaffner, *NEJM*
2014; Lenti et al., *Nat Rev Dis Primers* 2022.

On the two edges asked: (1) the order's urgent/routine label does not matter;
planned versus emergency does, and an urgent-but-planned splenectomy is still
vaccinated now. (2) Partial splenectomy and splenorrhaphy: no CDC/ACIP
recommendation; do not map them to 002 or 160.

Facts checked before asking, 2026-11-09: CDSi 4.65 ScheduleSupportingData.xml
gives 002 `<codedValues/>` (no code); the CPT splenectomy codes once under 002
were ours, moved to 160 by Grey on 2026-10-18. R4B event-status `preparation`
is "staging activities have begun (e.g. surgical suite preparation)". HL7's R4
examples: 16 Procedures (15 completed, 1 not-done, none in preparation); the
one planned surgery (myringotomy) is a ServiceRequest, active, intent order.

Applied: `_isOpenRequest` and `_plannedObservations` in
`patient_for_assessment.dart` (status active; every intent but option;
doNotPerform not true; an order whose code asserts 160 asserts 002);
`test/planned_procedure_test.dart`; the test generator sends 002 as an active
ServiceRequest (`assign_resource.py`, `test_case_generator.dart`).

Not applied: OE's suggestions to age out stale active orders ("a set number of
months", no number given), to use occurrence[x] to raise urgency, and a soft
advisory for partial splenectomy. On-hold, which OE called a judgment call, is
not counted.

## 19. ✅ ADJUDICATED 2026-11-09 — Hep A dose 2 past due: CDSi 4.65 stands, the NIST case is stale

**OE: use the 4.65 value (latest recommended interval "19 months + 4 weeks").**
ACIP sets no overdue date for hepatitis A dose 2; "past due" is a CDSi
convention, so the supporting data governs an engine that claims CDSi
conformance. ACIP 2020 (Nelson et al., MMWR Recomm Rep 2020;69(5):1-38): Havrix
dose 2 at 6-12 months, Vaqta at 6-18 months, minimum 6 months, products
interchangeable, an interrupted series never restarts. The 2018 NIST value
(12 months + 4 weeks) tracks the Havrix bound; 4.65 tracks Vaqta's and does not
depend on the product. Do not branch by product unless CDSi does. Past due only
drives reminder and recall; it does not change dose validity.

Facts checked before asking, 2026-11-09: CDC's CDSi page (updated 2026-08-14)
lists Supporting Data 4.65 as current. `AntigenSupportingData- HepA-508.xlsx`
(4.65) gives dose 2 "19 months + 4 weeks"; its Change History has no entry for
the value. CDC's healthy test cases v4.46 (August 2026) agree: 6 cases
(2013-0188, -0190, -0191, 2019-0011, 2026-0001, -0005) give dose 1 on
2026-08-05 and expect past due 2028-04-01. FITS AART-CONF-5 (created and last
updated 2018-10-09): dose 1 2026-11-02, expects 2027-11-29; cicada returns
2028-06-29. Both use CDSi's minus-one-day convention.

Applied: nothing to change in the engine. The FITS WARNING on AART-CONF-5 past
due is expected; it goes to NIST as a stale case.
