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

/// The date [birthdate] plus an age. A whole number only: "44.0 years" is
/// not an offset [VaxDate.change] reads (it returned the birth date, measured
/// 2026-12-29, so a Condition with an onset age started at birth), and a
/// part of a year or month has no one length in days.
VaxDate? dateFromAge(VaxDate birthdate, Age age) =>
    _dateFromValue(birthdate, age.value?.valueDouble, age.unit?.valueString);

VaxDate? dateFromQuantity(VaxDate birthdate, Quantity quantity) =>
    _dateFromValue(
      birthdate,
      quantity.value?.valueDouble,
      quantity.unit?.valueString,
    );

/// The last day the patient is still the age given: the day before the next
/// whole unit. Aged 44 years runs to the day before the 45th birthday.
VaxDate? lastDayOfAge(VaxDate birthdate, Quantity age) => _dateFromValue(
  birthdate,
  age.value?.valueDouble,
  age.unit?.valueString,
  more: 1,
)?.change('-1 day');

VaxDate? _dateFromValue(
  VaxDate birthdate,
  double? value,
  String? unit, {
  int more = 0,
}) {
  if (value == null || unit == null || value != value.truncateToDouble()) {
    return null;
  }
  final word = switch (unit.toLowerCase()) {
    'year' || 'years' || 'a' || 'y' => 'years',
    'month' || 'months' || 'm' => 'months',
    'day' || 'days' || 'd' => 'days',
    _ => null,
  };
  return word == null
      ? null
      : birthdate.change('${value.toInt() + more} $word');
}
