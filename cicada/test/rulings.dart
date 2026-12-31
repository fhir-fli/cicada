// ignore_for_file: lines_longer_than_80_chars
// The mismatch lines are the suite's own output, quoted whole so a failure
// can be searched for verbatim.

// The CDC test rows this project has ruled against, with the ruling.
//
// A ruled case still asserts every field: the engine must differ from CDC's
// row in exactly the recorded way (the suite's own mismatch lines). If it
// comes to match the row, the ruling is stale and the case fails until the
// entry is deleted; if it differs in any new way, that is a regression
// against the ruling. Nothing here is skipped.
//
// Every ruling names where it is written: CDSI-OE-ADJUDICATED.md (the
// OpenEvidence archive, by section), CDC-REPORT.md (the findings sent to
// CDC, by number) and CDSI-DISPUTED-CASES.md (the rows themselves). The
// mismatch lines were taken from the suite run of 2026-09-23 (1,379 passed,
// these 26), not typed. Three were added on 2026-12-30, when the suite began
// comparing the evaluations the engine reports (29 in all; lines from that
// day's run). A fourth, 2023-UC-0049, was added and deleted the same day:
// CDC's row was right (the Aged Out risk series is a best patient series by
// Table 8-14 rule 2 and carries the dose as Valid). Six were added on
// 2026-12-31 (35 in all), when a dose-number step that no rule states was
// removed: 2016-UC-0058, -0093, -0094, -0132, -0166 and -0167.

/// One ruled case: where the ruling is written, and the exact lines the
/// suite must produce for it.
class Ruling {
  const new({required this.citation, required this.mismatches});

  /// The document and section that records the decision.
  final String citation;

  /// The suite's mismatch lines, in the order the suite produces them.
  final List<String> mismatches;
}

/// CDC test id -> ruling.
const rulings = <String, Ruling>{
  '2016-UC-0032': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §9 (2026-08-24): no latest recommended '
        'interval exists on that MMR dose in 4.65-508 or 4.64; CDC-REPORT.md '
        '§5',
    mismatches: ['[MMR] pastDue: expected=2021/05/27 actual=2015/05/28'],
  ),
  '2016-UC-0057': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §10 (2026-08-24): the high-risk Hib 2-dose '
        'rule applies only at 12–59 months (MMWR 63(RR-01)); a 5-month-old '
        'stays on the routine series; CDC-REPORT.md §5',
    mismatches: [
      '[Hib] earliest: expected=2015/08/10 actual=2015/02/07',
      '[Hib] recommended: expected=2015/08/10 actual=2015/02/07',
    ],
  ),
  '2016-UC-0058': Ruling(
    citation:
        'CDSI-DISPUTED-CASES.md 2016-UC-0058; CDC-REPORT.md §21 (2026-12-31, '
        'written for CDC, not yet sent): one of the two Hib doses counts in the risk child 2-dose series, so FORECASTDN-1 makes the next dose number 2; the row adds the dose that counts only in the routine series. '
        'Status and dates agree with the row',
    mismatches: ['[Hib] doseNum: expected=3 actual=2'],
  ),
  '2016-UC-0060': Ruling(
    citation:
        'CDSI-DISPUTED-CASES.md 2016-UC-0060: the row is named "36 months of '
        'age ... asplenia" but its dates give a 2.5-month-old and its '
        'observation is 004, stem cell transplant, sent with no date '
        '(DEFPATIENT-012 requires one) and with no transplant date (171). '
        '004 indicates "Hib risk 3-dose series" from 6 weeks of age (Table '
        '5-4); its dose 1 counts from 171 (CALCDTINT-9). By the '
        'specification alone, Table 6-17 assumes 01/01/1900 for the missing '
        'date, both doses count and dose 3 is dose 2 + 4 weeks, 2013-08-05; '
        "CDC's date is dose 2 + 8 weeks, which no Hib series gives as the "
        'earliest date for the patient in the dates (worked out 2026-12-28). '
        'The engine departs from Table 6-17 here on purpose: OpenEvidence '
        '2026-12-29 (oe_answers/undated-transplant-hib-2026-12-29.md), '
        '"Count none of the doses on record unless one can be shown to fall '
        'at least 6 months after the transplant", and with no dated '
        'transplant record "give no firm due date". So neither dose counts '
        'toward the transplant series, its forecast is for dose 1 and '
        'carries no dates, with reason transplant-date-needed; '
        'CDC-REPORT.md finding 16',
    mismatches: [
      // Since 2026-12-30 the suite compares the evaluations the engine
      // reports. The row names them standard; under the ruling the forecast,
      // and so the reported series, is the transplant (risk) series.
      'dose 2016-UC-0060_dose1: not found in any evaluated series (expected Valid, seriesType=standard)',
      'dose 2016-UC-0060_dose2: not found in any evaluated series (expected Valid, seriesType=standard)',
      '[Hib] doseNum: expected=3 actual=1',
      '[Hib] earliest: expected=2013/09/02 actual=',
      '[Hib] recommended: expected=2013/09/02 actual=',
    ],
  ),
  '2016-UC-0077': Ruling(
    citation:
        'CDSI-DISPUTED-CASES.md 2016-UC-0077; CDC-REPORT.md §18 (2026-12-30, '
        "written for CDC, not yet sent): the row's Series_Type is standard; "
        '"HPV risk 2-dose series" is indicated by 169 and every standard HPV '
        'series names series group 2 as equivalent, so Table 8-14 rule 3 '
        'selects the risk series alone. Status (Valid) and forecast agree '
        'with the row',
    mismatches: [
      'dose 2016-UC-0077_dose1: not found in any evaluated series (expected Valid, seriesType=standard)',
    ],
  ),
  '2016-UC-0079': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §9 (2026-08-24): history of sexual abuse is a '
        'routine-age trigger, not a risk series (MMWR 65(49)); the indication '
        'ends at 11 and she is 12 at assessment (Table 5-4); CDC-REPORT.md §5',
    mismatches: [
      'dose 2016-UC-0079_dose2: not found in any evaluated series (expected Valid, seriesType=risk)',
    ],
  ),
  '2016-UC-0084': Ruling(
    citation:
        'CDSI-DISPUTED-CASES.md 2016-UC-0084; CDC-REPORT.md §18 (2026-12-30, '
        'written for CDC, not yet sent): as 2016-UC-0077, "HPV risk male '
        '2-dose series". Status (Valid) and forecast agree with the row',
    mismatches: [
      'dose 2016-UC-0084_dose1: not found in any evaluated series (expected Valid, seriesType=standard)',
    ],
  ),
  '2016-UC-0087': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §9 (2026-08-24): no HPV risk series is '
        'indicated by observation 036 any more (MMWR 65(49), 68(32)); '
        'CDC-REPORT.md §5',
    mismatches: [
      'dose 2016-UC-0087_dose2: not found in any evaluated series (expected Valid, seriesType=risk)',
    ],
  ),
  '2016-UC-0088': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §9 (2026-08-24): no HPV risk series is '
        'indicated by observation 036 any more (MMWR 65(49), 68(32)); '
        'CDC-REPORT.md §5',
    mismatches: [
      'dose 2016-UC-0088_dose2: not found in any evaluated series (expected Valid, seriesType=risk)',
      'dose 2016-UC-0088_dose3: not found in any evaluated series (expected Valid, seriesType=risk)',
    ],
  ),
  '2016-UC-0093': Ruling(
    citation:
        'CDSI-DISPUTED-CASES.md 2016-UC-0093; CDC-REPORT.md §21 (2026-12-31, '
        'written for CDC, not yet sent): the MMR dose at 6 months is valid '
        'only in the travel risk series, which is Complete; the standard '
        '2-dose series has no satisfied target dose, so FORECASTDN-1 makes '
        'the next dose number 1. Dates and status agree with the row',
    mismatches: ['[MMR] doseNum: expected=2 actual=1'],
  ),
  '2016-UC-0094': Ruling(
    citation:
        'CDSI-DISPUTED-CASES.md 2016-UC-0094; CDC-REPORT.md §21 (2026-12-31, '
        'written for CDC, not yet sent): both MMR doses came before '
        'antiretroviral therapy, so neither satisfies a target dose of the '
        '2-dose ART series and FORECASTDN-1 makes the next dose number 1. '
        'Dates and status agree with the row',
    mismatches: ['[MMR] doseNum: expected=3 actual=1'],
  ),
  '2016-UC-0110': Ruling(
    citation:
        "CDSI-OE-ADJUDICATED.md §8 (2026-08-24): the asplenic infant's 4th "
        'MenACWY dose anchors to 12 months of age, not dose 3 + 6 months '
        '(MMWR 69(9)); CDC-REPORT.md §5',
    mismatches: [
      '[Meningococcal] earliest: expected=2016/02/04 actual=2016/02/14',
    ],
  ),
  '2016-UC-0130': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §1 and §2 (2026-08-19): no ACIP basis for a '
        "Tdap dated before conception, and past-due is FORECASTDT-3's "
        'minus-one-day convention; CDC-REPORT.md §5',
    mismatches: [
      '[DTaP] earliest: expected=2016/02/27 actual=2017/02/27',
      '[DTaP] recommended: expected=2016/02/27 actual=2017/02/27',
      '[DTaP] pastDue: expected=2017/05/01 actual=2017/04/30',
    ],
  ),
  '2016-UC-0132': Ruling(
    citation:
        'CDSI-DISPUTED-CASES.md 2016-UC-0132; CDC-REPORT.md §21 (2026-12-31, '
        'written for CDC, not yet sent): none of the four childhood polio doses counts in the risk adult series, so FORECASTDN-1 makes the next dose number 1; the row numbers it after them. '
        'Status and dates agree with the row',
    mismatches: ['[IPOL] doseNum: expected=5 actual=1'],
  ),
  '2016-UC-0133': Ruling(
    citation:
        'CDSI-DISPUTED-CASES.md 2016-UC-0133; CDC-REPORT.md §18 (2026-12-30, '
        'written for CDC, not yet sent): the row expects five valid doses, '
        'each standard. "Polio 4-dose series" is complete at dose 4 and '
        'evaluates dose 5 Extraneous (Table 6-31); only "Polio risk adult '
        'series" evaluates it Valid. Until 2026-12-30 the suite passed this '
        'on a standard series that is not a best patient series',
    mismatches: [
      'dose 2016-UC-0133_dose5: evalStatus expected=Valid reason=null seriesType=standard',
    ],
  ),
  '2016-UC-0153': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §11 (re-ruled 2026-08-25): the 2-year floor '
        'on the 2–5 year risk series is a CDC supporting-data defect; the '
        'engine stays conformant to the data it ships, a documented '
        'non-conformance; CDC-REPORT.md §3',
    mismatches: [
      // Since 2026-12-30: Table 8-14 rule 3 (the standard series names group
      // 2 as equivalent) leaves the risk series alone, so the reported
      // evaluation and the dose number are the risk series', which under the
      // 2-year floor has not counted the dose.
      'dose 2016-UC-0153_dose1: not found in any evaluated series (expected Valid, seriesType=standard)',
      '[Pneumococcal] doseNum: expected=2 actual=1',
      '[Pneumococcal] earliest: expected=2013/07/03 actual=2015/01/08',
      '[Pneumococcal] recommended: expected=2013/07/03 actual=2015/01/08',
    ],
  ),
  '2016-UC-0165': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §7 (2026-08-19): current ACIP anchors the '
        'next pneumococcal dose 5 years after the LAST pneumococcal dose '
        '(PCV13 2017-08-01), the PPSV23 anchoring is superseded (MMWR 72(3), '
        '74(1))',
    mismatches: [
      '[Pneumococcal] earliest: expected=2021/08/01 actual=2022/08/01',
      '[Pneumococcal] recommended: expected=2021/08/01 actual=2022/08/01',
    ],
  ),
  '2016-UC-0166': Ruling(
    citation:
        'CDSI-DISPUTED-CASES.md 2016-UC-0166; CDC-REPORT.md §21 (2026-12-31, '
        'written for CDC, not yet sent): one of the four PCV13 doses counts in the risk 2-5 years series, so FORECASTDN-1 makes the next dose number 2; the row numbers it after all four. '
        'Status and dates agree with the row',
    mismatches: ['[Pneumococcal] doseNum: expected=5 actual=2'],
  ),
  '2016-UC-0167': Ruling(
    citation:
        'CDSI-DISPUTED-CASES.md 2016-UC-0167; CDC-REPORT.md §21 (2026-12-31, '
        'written for CDC, not yet sent): one of the five pneumococcal doses counts in the risk 6-18 years series, so FORECASTDN-1 makes the next dose number 2; the row numbers it after all five. '
        'Status and dates agree with the row',
    mismatches: ['[Pneumococcal] doseNum: expected=6 actual=2'],
  ),
  '2016-UC-0173': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §7 (2026-08-19): pneumococcal 5-year anchor '
        'is the last pneumococcal dose (MMWR 72(3), 74(1)); CDC-REPORT.md §5',
    mismatches: [
      '[Pneumococcal] earliest: expected=2021/08/21 actual=2022/08/21',
      '[Pneumococcal] recommended: expected=2021/08/21 actual=2022/08/21',
    ],
  ),
  '2016-UC-0178': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §7 (2026-08-19): pneumococcal 5-year anchor '
        'is the last pneumococcal dose (MMWR 72(3), 74(1)); CDC-REPORT.md §5',
    mismatches: [
      '[Pneumococcal] earliest: expected=2016/08/03 actual=2017/08/03',
      '[Pneumococcal] recommended: expected=2016/08/03 actual=2017/08/03',
    ],
  ),
  '2016-UC-0198': Ruling(
    citation:
        "CDSI-OE-ADJUDICATED.md §6 (2026-08-19) ruled CDC's row clinically "
        'right, but the rule that made it pass appeared in no CDSi '
        'specification and was removed (8a8475e9, see cicada-spec-audit); the '
        '"Meningococcal ACWY risk 2-23 month" series stays open to an adult, '
        'CDC-REPORT.md §2. CDC replied that it is a known issue and that a '
        'maximum age to start would not fix it, since SELECTSCORE-2 applies '
        "that field to Standard series only. Fails deliberately until CDC's "
        'data or specification changes',
    mismatches: [
      '[Meningococcal] earliest: expected=1979/07/13 actual=1977/07/13',
      '[Meningococcal] recommended: expected=1979/07/13 actual=1978/02/13',
    ],
  ),
  '2016-UC-0203': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §9 (2026-08-24): 116 is a contraindication '
        'code and indicates no MenB series; Contraindicated with no forecast '
        'is right; CDC-REPORT.md §5',
    mismatches: [
      'dose 2016-UC-0203_dose1: not found in any evaluated series (expected Valid, seriesType=risk)',
    ],
  ),
  '2017-UC-0015': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §5 (2026-08-19): ACIP extended CVD 103-HgR to '
        'ages 2–17 in February 2022 (MMWR 71(2)); the 18-year row predates '
        'it; CDC-REPORT.md §5',
    mismatches: [
      '[Cholera] earliest: expected=2000/02/17 actual=1984/02/17',
      '[Cholera] recommended: expected=2000/02/17 actual=1984/02/17',
    ],
  ),
  '2018-0022': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §12 (2026-08-25): "Age: Too Young" is the '
        'right reason (Heplisav-B is the correct product, 5 days short of 18) '
        "and HepB's data carries inadvertentVaccine empty on all 62 doses; "
        'CDC-REPORT.md §4',
    mismatches: [
      // The same two reasons as before 4.66; age first since the dose's
      // Table 6-29 allowable-age outcome reports the age itself.
      'dose 2018-0022_dose1: evalReason expected=Inadvertent Vaccine actual=Age: Too Young,Not a preferable or allowable vaccine',
    ],
  ),
  '2020-UC-0003': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §9 (2026-08-24): MenB at 16–23 is shared '
        'clinical decision-making, a Standard series, not risk (MMWR 69(9), '
        '73(49)); CDC-REPORT.md §5',
    mismatches: [
      'dose 2020-UC-0003_dose1: not found in any evaluated series (expected Valid, seriesType=risk)',
      'dose 2020-UC-0003_dose2: not found in any evaluated series (expected Not Valid, seriesType=risk)',
      '[Meningococcal B] doseNum: expected=2 actual=3',
    ],
  ),
  '2022-UC-0017': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §9 (2026-08-24): the dose carries minInt 1 '
        'year in the data, not 8 weeks; CDC-REPORT.md §5',
    mismatches: [
      '[Pneumococcal] earliest: expected=2022/03/21 actual=2023/01/24',
    ],
  ),
  '2022-UC-0030': Ruling(
    citation:
        'CDC reply to CDC-REPORT.md §1 '
        '(cdc_answers/cdsi-findings-1-9-reply.md): observations 235 and 240 '
        'were removed on purpose, the data is right and the case will be '
        'updated or removed; ACIP 2023 (MMWR 2025;74(22)) made HCP caring '
        'for mpox patients case by case',
    mismatches: [
      'dose 2022-UC-0030_dose1: not found in any evaluated series (expected Valid, seriesType=risk)',
      '[Orthopoxvirus] no forecast produced',
    ],
  ),
  '2022-UC-0031': Ruling(
    citation:
        'CDC reply to CDC-REPORT.md §1 '
        '(cdc_answers/cdsi-findings-1-9-reply.md): observations 235 and 240 '
        'were removed on purpose, the data is right and the case will be '
        'updated or removed; ACIP 2023 (MMWR 2025;74(22)) made HCP caring '
        'for mpox patients case by case',
    mismatches: [
      'dose 2022-UC-0031_dose1: not found in any evaluated series (expected Valid, seriesType=risk)',
      'dose 2022-UC-0031_dose2: not found in any evaluated series (expected Valid, seriesType=risk)',
      '[Orthopoxvirus] no forecast produced',
    ],
  ),
  '2023-UC-0047': Ruling(
    citation:
        'CDC-REPORT.md §5 (the shipped RSV data carries only the 2025-26 '
        'season; the row is a 2023-season row) and §6 (observation 017 is '
        'named only by the 50–74 years series)',
    mismatches: [
      '[RSV] status: expected=not complete actual=aged out',
      '[RSV] doseNum: expected=1 actual=',
      '[RSV] earliest: expected=2023/10/01 actual=',
      '[RSV] recommended: expected=2023/10/01 actual=',
    ],
  ),
  '2023-UC-0048': Ruling(
    citation:
        'CDC-REPORT.md §5: the shipped RSV data carries only the 2025-26 '
        'season; two years on, the infant passes the 20-month maximum age '
        'before the season opens',
    mismatches: [
      '[RSV] status: expected=not complete actual=aged out',
      '[RSV] doseNum: expected=1 actual=',
      '[RSV] earliest: expected=2023/11/03 actual=',
      '[RSV] recommended: expected=2023/11/03 actual=',
    ],
  ),
  '2023-UC-0050': Ruling(
    citation:
        'CDC-REPORT.md §5: the shipped RSV data carries only the 2025-26 '
        'season; two years on, the child passes the 20-month maximum age '
        'before the season opens',
    mismatches: [
      '[RSV] status: expected=not complete actual=aged out',
      '[RSV] doseNum: expected=2 actual=',
      '[RSV] earliest: expected=2023/12/12 actual=',
      '[RSV] recommended: expected=2023/12/12 actual=',
    ],
  ),
  '2023-UC-0051': Ruling(
    citation:
        'CDC-REPORT.md §5: the shipped RSV pregnancy series opens on the '
        "current season's start (2026-09-01 in data 4.66); the row expects "
        'the 2023 season. Since 2026-12-24 the maternal window (2023-10-11 '
        'through 2023-11-14) has no day in that season, so the series is '
        'not recommended, "window closed" (OpenEvidence 2026-12-24, '
        'oe_answers/engine-pregnancy-dating-recall-2026-12-24.md 1b and '
        '"RSV also needs its seasonal limit"). The row is compared with the '
        "pregnant series' own forecast (one forecast for each best patient "
        'series since 2026-12-30), which is Not Recommended and so carries '
        'no dates and no dose number (sections 7.4 and 7.5)',
    mismatches: [
      '[RSV] status: expected=not complete actual=not recommended',
      '[RSV] doseNum: expected=1 actual=',
      '[RSV] earliest: expected=2023/10/11 actual=',
      '[RSV] recommended: expected=2023/10/11 actual=',
      '[RSV] pastDue: expected=2023/11/14 actual=',
    ],
  ),
  '2025-UC-0010': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §9 (2026-08-24): 172 is a contraindication '
        'code and indicates no Zoster risk series; CDC-REPORT.md §5',
    mismatches: [
      'dose 2025-UC-0010_dose1: not found in any evaluated series (expected Valid, seriesType=risk)',
    ],
  ),
  '2025-UC-0015': Ruling(
    citation:
        'CDSI-OE-ADJUDICATED.md §2 (2026-08-19): ACIP defines no overdue '
        "date; past-due is CDSi FORECASTDT-3's minus-one-day convention, "
        'which CDC applies elsewhere; CDC-REPORT.md §5',
    mismatches: ['[HPV] pastDue: expected=2025/06/30 actual=2025/06/29'],
  ),
};
