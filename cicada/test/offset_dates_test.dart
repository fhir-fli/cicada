import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// A FHIR dateTime with a time and an offset states its own calendar date:
/// 2026-12-27T01:00:00+03:00 is the 27th where it was written. R4
/// datatypes, read 2026-12-27 in hl7.fhir.r4.core#4.0.1
/// StructureDefinition-dateTime.json, verbatim: "If hours and minutes are
/// specified, a time zone SHALL be populated." CDSi dates have no time
/// (Logic Spec 4.6 Table 6-3 compares "Date administered > lot number
/// expiration date"), so the date written is the one evaluated. These run
/// in whatever zone the machine has; run them under several TZ values.
void main() {
  final birth = VaxDate(2020, 1, 1);

  Immunization dose(String occurrence, [String? expiration]) =>
      Immunization.fromJson({
        'resourceType': 'Immunization',
        'id': 'd1',
        'status': 'completed',
        'vaccineCode': {
          'coding': [
            {'system': 'http://hl7.org/fhir/sid/cvx', 'code': '43'},
          ],
        },
        'patient': {'reference': 'Patient/p'},
        'occurrenceDateTime': occurrence,
        'expirationDate': ?expiration,
      });

  group('date administered', () {
    test('01:00 at +03:00 is the 27th', () {
      expect(
        VaxDose.fromImmunization(
          dose('2026-12-27T01:00:00+03:00'),
          birth,
        ).dateGiven,
        VaxDate(2026, 12, 27),
      );
    });

    test('23:00 at -05:00 is the 27th', () {
      expect(
        VaxDose.fromImmunization(
          dose('2026-12-27T23:00:00-05:00'),
          birth,
        ).dateGiven,
        VaxDate(2026, 12, 27),
      );
    });

    test('a plain date is that date', () {
      expect(
        VaxDose.fromImmunization(dose('2026-12-27'), birth).dateGiven,
        VaxDate(2026, 12, 27),
      );
    });
  });

  group('lot expiration (Table 6-3, CALCDTLOTEXP-1)', () {
    test('given late on the day the lot expires: not expired', () {
      expect(
        VaxDose.fromImmunization(
          dose('2026-12-27T23:00:00-05:00', '2026-12-27'),
          birth,
        ).evalReason,
        isNot(EvalReason.expired),
      );
    });

    test('given the day after the lot expires: expired', () {
      expect(
        VaxDose.fromImmunization(
          dose('2026-12-28T00:30:00+03:00', '2026-12-27'),
          birth,
        ).evalReason,
        EvalReason.expired,
      );
    });

    test('a month-and-year expiration runs to the last day of the month', () {
      expect(
        VaxDose.fromImmunization(
          dose('2026-12-15', '2026-12'),
          birth,
        ).evalReason,
        isNot(EvalReason.expired),
      );
      expect(
        VaxDose.fromImmunization(
          dose('2027-01-01', '2026-12'),
          birth,
        ).evalReason,
        EvalReason.expired,
      );
    });
    test('a dose on the expiration date itself is not expired', () {
      expect(
        VaxDose.fromImmunization(
          dose('2026-12-27', '2026-12-27'),
          birth,
        ).evalReason,
        isNot(EvalReason.expired),
      );
    });

    test('a year-only expiration takes the 12/31/2999 default', () {
      expect(
        VaxDose.fromImmunization(dose('2027-06-01', '2026'), birth).evalReason,
        isNot(EvalReason.expired),
      );
    });
  });

  group('condition dates', () {
    test('onset and abatement keep the day written', () {
      final period = periodOfCondition(
        Condition.fromJson({
          'resourceType': 'Condition',
          'clinicalStatus': {
            'coding': [
              {
                'system':
                    'http://terminology.hl7.org/CodeSystem/condition-clinical',
                'code': 'resolved',
              },
            ],
          },
          'subject': {'reference': 'Patient/p'},
          'onsetDateTime': '2026-12-27T01:00:00+03:00',
          'abatementDateTime': '2027-01-05T23:30:00-08:00',
        }),
        birth,
      );
      expect(period.start.toString(), '2026-12-27');
      // Resolved on the 5th: the last day of the condition is the 4th (R4
      // Period.end includes its date).
      expect(period.end.toString(), '2027-01-04');
    });
  });

  group('observation periods', () {
    test('a period starting 01:00 at +03:00 holds on the 27th', () {
      final observation = VaxObservation(
        observationCode: '030',
        period: Period.fromJson({'start': '2026-12-27T01:00:00+03:00'}),
      );
      expect(observation.isCurrentOn(VaxDate(2026, 12, 27)), isTrue);
      expect(observation.isCurrentOn(VaxDate(2026, 12, 26)), isFalse);
    });

    // Whether an end is inclusive is not this file's question (R4 Period.end
    // includes its date); here an end with a time reads like its own date.
    test('an end 23:00 at -05:00 on the 27th reads as the 27th', () {
      VaxObservation ending(String end) => VaxObservation(
        observationCode: '030',
        period: Period.fromJson({'start': '2026-12-20', 'end': end}),
      );
      for (final day in [26, 27, 28]) {
        expect(
          ending('2026-12-27T23:00:00-05:00')
              .isCurrentOn(VaxDate(2026, 12, day)),
          ending('2026-12-27').isCurrentOn(VaxDate(2026, 12, day)),
          reason: 'December $day',
        );
      }
    });
  });
}
