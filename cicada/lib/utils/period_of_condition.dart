import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

Period periodOfCondition(Condition condition, VaxDate birthdate) {
  VaxDate? startDate;
  VaxDate? endDate;

  /// Check to see if it's active, if it is, then we know we don't have to look
  /// for an end time
  final activeIndex = condition.clinicalStatus?.coding?.indexWhere(
    (element) =>
        element.system ==
            FhirUri(
              'http://terminology.hl7.org/CodeSystem/condition-clinical',
            ) &&
        element.code.toString().toLowerCase() == 'active',
  );

  /// If there's a valid onsetDateTime it's easy
  if (condition.onsetDateTime?.valueDateTime != null) {
    startDate = VaxDate.tryFhir(condition.onsetDateTime);
  }
  /// If it's an age, we have to look through the age Object
  else if (condition.onsetAge != null) {
    startDate = dateFromAge(birthdate, condition.onsetAge!);
  } else if (condition.onsetRange != null) {
    if (condition.onsetRange?.low != null) {
      startDate = dateFromQuantity(birthdate, condition.onsetRange!.low!);
    } else if (condition.onsetRange!.high != null) {
      startDate = dateFromQuantity(birthdate, condition.onsetRange!.high!);
    }
  } else if (condition.onsetString?.valueString != null) {
    final fhirDateTime = FhirDateTime.tryParse(
      condition.onsetString!.valueString,
    );
    if (fhirDateTime?.valueDateTime != null) {
      startDate = VaxDate.tryFhir(fhirDateTime);
    }
  }

  if (activeIndex == null || activeIndex == -1) {
    /// If there's a valid abatementDateTime it's easy
    if (condition.abatementDateTime?.valueDateTime != null) {
      endDate = VaxDate.tryFhirEnd(condition.abatementDateTime);
    }
    /// If it's an age, we have to look through the age Object
    else if (condition.abatementAge != null) {
      endDate = dateFromAge(birthdate, condition.abatementAge!);
    } else if (condition.abatementRange != null) {
      if (condition.abatementRange?.low != null) {
        endDate = dateFromQuantity(birthdate, condition.abatementRange!.low!);
      } else if (condition.abatementRange!.high != null) {
        endDate = dateFromQuantity(birthdate, condition.abatementRange!.high!);
      }
    } else if (condition.abatementString?.valueString != null) {
      endDate = VaxDate.tryFhirEnd(
        FhirDateTime.tryParse(condition.abatementString!.valueString),
      );
    }
  }

  // The abatement is the first day the condition no longer applies
  // (OpenEvidence 2026-12-27, oe_answers/condition-end-date-2026-12-27.md,
  // question 1: "the end date should be the first day the condition no longer
  // applies"; CDSi gives an observation one date and no end-date rule, logic
  // specification v4.6 DEFPATIENT-012), so the period's last day is the day
  // before: R4 Period.end, read 2026-12-27 in hl7.fhir.r4.core#4.0.1
  // StructureDefinition-Period.json, verbatim: "The high value includes any
  // matching date/time." An abatement without a day is the last day of its
  // month ([VaxDate.tryFhirEnd]). Lasting histories and transplants ignore it
  // ([observationIgnoresEnd]).
  return Period(
    start: startDate?.toFhirDateTime(),
    end: endDate?.change('-1 day').toFhirDateTime(),
  );
}

/// The date [birthdate] plus an age. The unit is read from the UCUM code
/// first (R4B Age, invariant age-1: "There SHALL be a code if there is a
/// value and it SHALL be an expression of time", hl7.fhir.r4b.core#4.3.0
/// StructureDefinition-Age.json), then from the unit text. A part of a year
/// is whole months and a part of a month whole days of 30, rounded down:
/// [VaxDate.change] reads whole numbers only ("44.0 years" returned the
/// birth date, measured 2026-12-29, so a Condition with an onset age started
/// at birth).
VaxDate? dateFromAge(VaxDate birthdate, Age age) => _dateFromValue(
  birthdate,
  age.value?.valueDouble,
  age.code?.valueString,
  age.unit?.valueString,
  ucum: age.system?.toString() == _ucum,
);

VaxDate? dateFromQuantity(VaxDate birthdate, Quantity quantity) =>
    _dateFromValue(
      birthdate,
      quantity.value?.valueDouble,
      quantity.code?.valueString,
      quantity.unit?.valueString,
      ucum: quantity.system?.toString() == _ucum,
    );

/// The last day the patient is still the age given: the day before the next
/// whole unit. Aged 44 years runs to the day before the 45th birthday.
VaxDate? lastDayOfAge(VaxDate birthdate, Quantity age) => _dateFromValue(
  birthdate,
  age.value?.valueDouble?.floorToDouble(),
  age.code?.valueString,
  age.unit?.valueString,
  ucum: age.system?.toString() == _ucum,
  more: 1,
)?.change('-1 day');

const _ucum = 'http://unitsofmeasure.org';

VaxDate? _dateFromValue(
  VaxDate birthdate,
  double? value,
  String? code,
  String? unit, {
  required bool ucum,
  int more = 0,
}) {
  if (value == null || value < 0) return null;
  // A UCUM code is the computable unit, so it decides when it is one; a
  // code that is not UCUM's ("yr", a SNOMED CT unit) leaves the unit text.
  // A UCUM code is the computable unit and decides: one that is not years,
  // months, weeks or days gives no date. A code with no system named is
  // read as UCUM's when it is one of those four, and never as the unit text
  // when it is another UCUM length the text's letters could be mistaken for
  // (m is the metre); any other code ("yr", a SNOMED CT unit) leaves the
  // unit text.
  const codes = {'a': 'years', 'mo': 'months', 'wk': 'weeks', 'd': 'days'};
  if (code != null && codes[code] == null) {
    if (ucum || const {'min', 'h', 's', 'ms', 'us', 'ns', 'm'}.contains(code)) {
      return null;
    }
  }
  final word =
      codes[code] ??
      switch (unit?.trim().toLowerCase()) {
        'year' || 'years' || 'yr' || 'yrs' || 'a' || 'y' => 'years',
        'month' || 'months' || 'mo' || 'mos' || 'm' => 'months',
        'week' || 'weeks' || 'wk' || 'wks' || 'w' => 'weeks',
        'day' || 'days' || 'd' => 'days',
        _ => null,
      };
  if (word == null) return null;
  // Past the last date the engine holds ([VaxDate.max]) there is no date.
  final years =
      value / const {'years': 1, 'months': 12, 'weeks': 52, 'days': 365}[word]!;
  if (birthdate.year + years >= VaxDate.max().year) return null;
  final whole = value.floor();
  final part = value - whole;
  final date = birthdate.change('${whole + more} $word');
  return switch (word) {
    _ when part == 0 => date,
    'years' => date.change('${(part * 12).floor()} months'),
    'months' => date.change('${(part * 30).floor()} days'),
    'weeks' => date.change('${(part * 7).floor()} days'),
    _ => date,
  };
}
