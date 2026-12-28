import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// OpenEvidence 2026-12-19 (cicada CLAUDE.md, "policy answer"): a pregnancy
/// code counts at most to 42 weeks of gestation from its date, a short window
/// for ectopic-without-intrauterine, molar and spontaneous-abortion codes, and
/// ends at a later delivery, postpartum or loss code. Until then an active or
/// undated pregnancy counted for ever.
const _icd = 'http://hl7.org/fhir/sid/icd-10-cm';

CodeableConcept _code(String code) => CodeableConcept(
  coding: [Coding(system: FhirUri(_icd), code: FhirCode(code))],
);

PregnancyRecord _rec(String code, {String? onset, String? recorded}) => (
  code: _code(code),
  period: Period(start: onset == null ? null : FhirDateTime.fromString(onset)),
  recordedDate: recorded == null ? null : FhirDateTime.fromString(recorded),
);

/// The first day the record no longer counts as pregnant. Period.end is the
/// last day it does (R4 Period.end includes its date), so this is the day
/// after it; the expected dates below are first days not pregnant.
String? _end(Period p) => p.end == null
    ? null
    : VaxDate.fromFhir(p.end!).change('1 day').toFhirDateTime().valueString;

Map<String, dynamic> _condition(
  String id,
  String code,
  String onset, {
  String system = _icd,
  String? abatement,
}) => {
  'name': 'condition',
  'resource': {
    'resourceType': 'Condition',
    'id': id,
    'clinicalStatus': {
      'coding': [
        {
          'system': 'http://terminology.hl7.org/CodeSystem/condition-clinical',
          'code': abatement == null ? 'active' : 'resolved',
        },
      ],
    },
    'subject': {'reference': 'Patient/1'},
    'code': {
      'coding': [
        {'system': system, 'code': code},
      ],
    },
    'onsetDateTime': onset,
    'abatementDateTime': ?abatement,
  },
};

Map<String, dynamic> _procedure(
  String id,
  String system,
  String code, {
  Map<String, String>? period,
}) => {
  'name': 'procedure',
  'resource': {
    'resourceType': 'Procedure',
    'id': id,
    'status': 'completed',
    'subject': {'reference': 'Patient/1'},
    'code': {
      'coding': [
        {'system': system, 'code': code},
      ],
    },
    if (period == null) 'performedDateTime': '2026-01-01',
    'performedPeriod': ?period,
  },
};

Map<String, dynamic> _observation(
  String id,
  String system,
  String code, {
  String date = '2026-01-01',
}) => {
  'name': 'observation',
  'resource': {
    'resourceType': 'Observation',
    'id': id,
    'status': 'final',
    'subject': {'reference': 'Patient/1'},
    'code': {
      'coding': [
        {'system': system, 'code': code},
      ],
    },
    'effectiveDateTime': date,
  },
};

const _sct = 'http://snomed.info/sct';
const _cpt = 'http://www.ama-assn.org/go/cpt';
const _pcs = 'http://www.cms.gov/Medicare/Coding/ICD10';

CodeableConcept _in(String system, String code) => CodeableConcept(
  coding: [Coding(system: FhirUri(system), code: FhirCode(code))],
);

ForecastResult _forecast(
  List<Map<String, dynamic>> conditions, {
  String birthDate = '2000-01-01',
}) => evaluateForForecast(
  Parameters.fromJson(<String, dynamic>{
    'resourceType': 'Parameters',
    'parameter': [
      {'name': 'assessmentDate', 'valueDate': '2026-01-15'},
      {
        'name': 'patient',
        'resource': {
          'resourceType': 'Patient',
          'id': '1',
          'birthDate': birthDate,
          'gender': 'female',
        },
      },
      ...conditions,
    ],
  }),
);

bool _tdapRiskSeries(ForecastResult r) =>
    r.agMap['Pertussis']?.groups.values.any(
      (g) => g.series.any(
        (s) => (s.series.seriesName ?? '').toLowerCase().contains('risk'),
      ),
    ) ??
    false;

bool _hpvBlocked(ForecastResult r) => r.agMap['HPV']?.contraindication ?? false;

void main() {
  group('pregnancyPeriods', () {
    test('Z3A.10 counts the 32 weeks left to 42', () {
      final p = pregnancyPeriods([_rec('Z3A.10', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-08-19');
    });

    test('a code with no weeks counts 42 weeks', () {
      final p = pregnancyPeriods([_rec('Z34.90', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-10-28');
    });

    test('second trimester counts 28 weeks', () {
      final p = pregnancyPeriods([_rec('O26.892', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-07-22');
    });

    test('Z3A.49, past 42 weeks, counts a 2-week grace', () {
      final p = pregnancyPeriods([_rec('Z3A.49', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-01-21');
    });

    test('ectopic without intrauterine pregnancy counts 6 weeks', () {
      final p = pregnancyPeriods([_rec('O00.101', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-02-12');
    });

    test('ectopic with intrauterine pregnancy counts as continuing', () {
      final p = pregnancyPeriods([_rec('O00.111', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-10-28');
    });

    test('spontaneous abortion counts 6 weeks', () {
      final p = pregnancyPeriods([_rec('O03.9', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-02-12');
    });

    test('with no onset, the recorded date is used', () {
      final p = pregnancyPeriods([_rec('Z3A.10', recorded: '2025-01-01')], []);
      expect(p.single.start, isNull);
      expect(_end(p.single), '2025-08-19');
    });

    test('an undated record keeps its open period', () {
      final p = pregnancyPeriods([_rec('Z3A.10')], []);
      expect(p.single.end, isNull);
    });

    test('a later delivery code ends it on its date', () {
      final p = pregnancyPeriods(
        [_rec('Z3A.10', onset: '2025-01-01')],
        [VaxDate(2025, 6, 1)],
      );
      expect(_end(p.single), '2025-06-01');
    });

    test('a delivery code the same day as Z3A.30 ends it that day', () {
      // OpenEvidence 2026-12-24 (1f): an end code counts when it falls 4 or
      // more weeks after week 0; Z3A.30 puts week 0 30 weeks earlier.
      final p = pregnancyPeriods(
        [_rec('Z3A.30', onset: '2025-06-01')],
        [VaxDate(2025, 6, 1)],
      );
      expect(_end(p.single), '2025-06-01');
    });

    test('an end code under 4 weeks after week 0 ends nothing', () {
      // Z3A.08 recorded 2025-03-01 puts week 0 at 2025-01-04 at the latest;
      // an end code on 2025-01-20 is under 4 weeks after it (1f), so it
      // belongs to no pregnancy this record dates.
      final p = pregnancyPeriods(
        [_rec('Z3A.08', onset: '2025-03-01')],
        [VaxDate(2025, 1, 20)],
      );
      expect(_end(p.single), '2025-10-31');
    });

    test('a code with no gestational age ends at a later delivery', () {
      // Z34.90 sets no week 0; a delivery 19 days later ends it then. Measured
      // from the record's own date it ended nothing and ran to 2027-05-28.
      final p = pregnancyPeriods(
        [_rec('Z34.90', onset: '2026-08-01')],
        [VaxDate(2026, 8, 20)],
      );
      expect(_end(p.single), '2026-08-20');
    });

    test('a code with no gestational age ignores an earlier delivery', () {
      final p = pregnancyPeriods(
        [_rec('Z34.90', onset: '2026-08-01')],
        [VaxDate(2026, 7, 20)],
      );
      expect(_end(p.single), '2027-05-28');
    });

    test('an end code recorded before a late dating record ends it', () {
      // Z3A.30 recorded 2025-06-01 puts week 0 at 2024-11-03; a delivery
      // dated 2025-05-25 is well over 4 weeks after week 0 (1f: "due dates
      // entered late").
      final p = pregnancyPeriods(
        [_rec('Z3A.30', onset: '2025-06-01')],
        [VaxDate(2025, 5, 25)],
      );
      expect(_end(p.single), '2025-05-25');
    });

    test('an earlier delivery code ends nothing', () {
      final p = pregnancyPeriods(
        [_rec('Z3A.10', onset: '2025-01-01')],
        [VaxDate(2024, 6, 1)],
      );
      expect(_end(p.single), '2025-08-19');
    });

    test('records of one pregnancy share the earliest ceiling', () {
      // Implied last menstrual periods 2024-10-23 and 2024-12-04: within
      // 6 weeks, one pregnancy; ceilings 2025-08-13 and 2025-09-24.
      final p = pregnancyPeriods([
        _rec('Z3A.10', onset: '2025-01-01'),
        _rec('O26.892', onset: '2025-03-12'),
      ], []);
      expect(p.map(_end), ['2025-08-19', '2025-08-19']);
    });

    test('Z3A.36 (6 weeks left) is grouped like any continuing code', () {
      final p = pregnancyPeriods([
        _rec('Z3A.30', onset: '2025-06-01'),
        _rec('Z3A.36', onset: '2025-07-01'),
      ], []);
      expect(p.map(_end), ['2025-08-18', '2025-08-18']);
    });

    test('prolonged pregnancy (O48.1) counts a 2-week grace', () {
      final p = pregnancyPeriods([_rec('O48.1', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-01-21');
    });

    test('false labor at or after 37 weeks (O47.1) counts 5 weeks', () {
      final p = pregnancyPeriods([_rec('O47.1', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-02-11');
    });

    test('a group is measured from its first record, not chained', () {
      final p = pregnancyPeriods([
        _rec('Z34.90', onset: '2025-01-01'),
        _rec('Z34.90', onset: '2025-02-05'),
        _rec('Z34.90', onset: '2025-03-12'),
      ], []);
      expect(p.map(_end), ['2025-10-28', '2025-10-28', '2026-01-06']);
    });

    test('a short code is not ended by its own date', () {
      final p = pregnancyPeriods(
        [_rec('O03.9', onset: '2025-01-01')],
        [VaxDate(2025, 1, 1)],
      );
      expect(_end(p.single), '2025-02-12');
    });

    test('records more than 6 weeks apart are different pregnancies', () {
      final p = pregnancyPeriods([
        _rec('Z3A.10', onset: '2025-01-01'),
        _rec('Z3A.10', onset: '2026-01-01'),
      ], []);
      expect(p.map(_end), ['2025-08-19', '2026-08-19']);
    });
  });

  group('endsPregnancy', () {
    test('delivery and loss in every code system', () {
      expect(endsPregnancy(_in(_icd, 'Z37.0')), isTrue);
      expect(endsPregnancy(_in(_icd, 'O80')), isTrue);
      expect(endsPregnancy(_in(_sct, '86569001')), isTrue); // postpartum state
      expect(endsPregnancy(_in(_sct, '11466000')), isTrue); // cesarean section
      expect(endsPregnancy(_in(_sct, '17369002')), isTrue); // miscarriage
      expect(endsPregnancy(_in(_cpt, '59400')), isTrue);
      expect(endsPregnancy(_in(_cpt, '59840')), isTrue);
      expect(endsPregnancy(_in(_pcs, '10E0XZZ')), isTrue);
      expect(endsPregnancy(_in(_pcs, '10A07ZZ')), isTrue);
    });

    test('every address HL7 Terminology lists for a system', () {
      expect(
        endsPregnancy(
          _in('http://terminology.hl7.org/CodeSystem/icd10PCS', '10E0XZZ'),
        ),
        isTrue,
      );
      expect(
        endsPregnancy(_in('urn:oid:2.16.840.1.113883.6.12', '59400')),
        isTrue,
      );
      expect(
        endsPregnancy(
          _in('http://terminology.hl7.org/CodeSystem/icd10CM', 'Z37.0'),
        ),
        isTrue,
      );
      expect(
        endsPregnancy(_in('urn:oid:2.16.840.1.113883.6.96', '86569001')),
        isTrue,
      );
    });

    // Review 2026-12-19: walking retired SNOMED links brought these in.
    test('no concept reached only through a retired link', () {
      for (final code in [
        '12483006', // osteotomy of clavicle, via retired Cleidotomy
        '240290003', // aspiration of fetal pleural effusion
        '387615001', // removal of ectopic pregnancy
        '199089009', // pregnancy care of habitual aborter
        '386625001', // nonobstetric trachelotomy
      ]) {
        expect(pregnancyEndSnomed.contains(code), isFalse, reason: code);
      }
    });

    test('subtrees where the pregnancy may continue', () {
      for (final code in [
        '609525000', // miscarriage of tubal ectopic pregnancy
        '16836811000119108', // under it
        '102878001', // recurrent miscarriage
        '1351929005', // single live birth from multiple pregnancy
      ]) {
        expect(pregnancyEndSnomed.contains(code), isFalse, reason: code);
      }
    });

    test('codes where the pregnancy continues', () {
      expect(endsPregnancy(_in(_sct, '237245006')), isFalse); // vanishing twin
      expect(endsPregnancy(_in(_sct, '77386006')), isFalse); // pregnancy
      expect(endsPregnancy(_in(_cpt, '59425')), isFalse); // antepartum care
      expect(endsPregnancy(_in(_cpt, '59866')), isFalse); // fetal reduction
      expect(endsPregnancy(_in(_pcs, '10D20ZZ')), isFalse); // ectopic
      expect(endsPregnancy(_in(_icd, 'O07.4')), isFalse); // failed termination
    });
  });

  group('forecast', () {
    test('a SNOMED postpartum Condition ends a current pregnancy', () {
      final r = _forecast([
        _condition('p', 'Z3A.30', '2025-12-01'),
        _condition('pp', '86569001', '2026-01-01', system: _sct),
      ]);
      expect(_tdapRiskSeries(r), isFalse);
      expect(_hpvBlocked(r), isFalse);
    });

    for (final (system, code, what) in [
      (_cpt, '59400', 'a CPT delivery'),
      (_sct, '11466000', 'a SNOMED cesarean section'),
      (_pcs, '10E0XZZ', 'an ICD-10-PCS delivery'),
    ]) {
      test('$what Procedure ends a current pregnancy', () {
        final r = _forecast([
          _condition('p', 'Z3A.30', '2025-12-01'),
          _procedure('d', system, code),
        ]);
        expect(_tdapRiskSeries(r), isFalse);
        expect(_hpvBlocked(r), isFalse);
      });
    }

    test('an Observation recording the birth ends it', () {
      final r = _forecast([
        _condition('p', 'Z3A.30', '2025-12-01'),
        _observation('o', _sct, '289256000'), // mother delivered
      ]);
      expect(_hpvBlocked(r), isFalse);
    });

    test('an end Condition dated only by its recorded date ends it', () {
      final end = {
        'name': 'condition',
        'resource': {
          'resourceType': 'Condition',
          'id': 'pp',
          'subject': {'reference': 'Patient/1'},
          'code': {
            'coding': [
              {'system': _icd, 'code': 'Z39.2'},
            ],
          },
          'recordedDate': '2026-01-01',
        },
      };
      final r = _forecast([_condition('p', 'Z3A.30', '2025-12-01'), end]);
      expect(_hpvBlocked(r), isFalse);
    });

    // A global obstetric code may span the first prenatal visit to the
    // postpartum visit; it ends the pregnancy at its end, not its start.
    test('a CPT global code with a period ends it at the period end', () {
      final before = _forecast([
        _condition('p', 'Z3A.30', '2025-12-01'),
        _procedure(
          'g',
          _cpt,
          '59400',
          period: {'start': '2025-12-01', 'end': '2026-02-01'},
        ),
      ]);
      expect(before.agMap['HPV']?.contraindication, isTrue);
      final after = _forecast([
        _condition('p', 'Z3A.30', '2025-12-01'),
        _procedure(
          'g',
          _cpt,
          '59400',
          period: {'start': '2025-06-01', 'end': '2026-01-01'},
        ),
      ]);
      expect(_hpvBlocked(after), isFalse);
    });

    test('a Pregnant record that is not a Condition is ended too', () {
      final r = _forecast([
        _observation('preg', _sct, '77386006', date: '2025-12-01'),
        _procedure('d', _cpt, '59409'),
      ]);
      expect(_hpvBlocked(r), isFalse);
      final still = _forecast([
        _observation('preg', _sct, '77386006', date: '2025-12-01'),
      ]);
      expect(_hpvBlocked(still), isTrue);
    });

    test('a CPT antepartum-care Procedure does not', () {
      final r = _forecast([
        _condition('p', 'Z3A.30', '2025-12-01'),
        _procedure('a', _cpt, '59425'),
      ]);
      expect(_hpvBlocked(r), isTrue);
    });

    test('a current pregnancy gets Tdap and blocks HPV', () {
      final r = _forecast([_condition('p', 'Z3A.30', '2025-12-01')]);
      expect(_tdapRiskSeries(r), isTrue);
      expect(_hpvBlocked(r), isTrue);
    });

    test('an active pregnancy from 2024 does neither', () {
      final r = _forecast([_condition('p', 'Z3A.30', '2024-06-01')]);
      expect(_tdapRiskSeries(r), isFalse);
      expect(_hpvBlocked(r), isFalse);
    });

    test('a spontaneous abortion 5 days ago still blocks HPV', () {
      final r = _forecast([_condition('a', 'O03.9', '2026-01-10')]);
      expect(_hpvBlocked(r), isTrue);
      expect(_tdapRiskSeries(r), isTrue);
    });

    test('varicella: born before 1980 and pregnant now is not immune', () {
      final r = _forecast([
        _condition('p', 'Z3A.30', '2025-12-01'),
      ], birthDate: '1975-01-01');
      expect(r.agMap['Varicella']?.evidenceOfImmunity, isFalse);
    });

    test('varicella: born before 1980, pregnant in 2024, is immune', () {
      final r = _forecast([
        _condition('p', 'Z3A.30', '2024-06-01'),
      ], birthDate: '1975-01-01');
      expect(r.agMap['Varicella']?.evidenceOfImmunity, isTrue);
    });

    // Table 7-5 reads "active patient observations"; the vaccine-level check
    // already applied the period, the group-level one now does too.
    const cdsi =
        'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes';
    test('an active group contraindication still applies', () {
      final r = _forecast([_condition('x', '091', '2025-05-01', system: cdsi)]);
      expect(r.agMap['Measles']?.contraindication, isTrue);
    });

    // 031 Tuberculosis: a state that clears on its end date (OpenEvidence
    // 2026-12-27, oe_answers/condition-end-date-2026-12-27.md, question 1).
    test('an abated group contraindication no longer applies', () {
      final r = _forecast([
        _condition(
          'x',
          '031',
          '2025-05-01',
          system: cdsi,
          abatement: '2025-06-01',
        ),
      ]);
      expect(r.agMap['Measles']?.contraindication, isFalse);
    });

    // Until 2026-12-27 this record (091, severe allergic reaction after a
    // measles dose) stopped counting at its abatement. OpenEvidence
    // 2026-12-27: a permanent history "Does not clear; flag for clinician
    // review".
    test('an abated allergy contraindication still applies', () {
      final r = _forecast([
        _condition(
          'x',
          '091',
          '2025-05-01',
          system: cdsi,
          abatement: '2025-06-01',
        ),
      ]);
      expect(r.agMap['Measles']?.contraindication, isTrue);
    });

    test('a delivery code ends a current pregnancy', () {
      final r = _forecast([
        _condition('p', 'Z3A.30', '2025-12-01'),
        _condition('d', 'Z37.0', '2026-01-01'),
      ]);
      expect(_tdapRiskSeries(r), isFalse);
      expect(_hpvBlocked(r), isFalse);
    });
  });
}
