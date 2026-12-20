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

String? _end(Period p) => p.end?.valueString;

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
    if (abatement != null) 'abatementDateTime': abatement,
  },
};

Map<String, dynamic> _procedure(String id, String system, String code) => {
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
    'performedDateTime': '2026-01-01',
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
      expect(_end(p.single), '2025-08-13');
    });

    test('a code with no weeks counts 42 weeks', () {
      final p = pregnancyPeriods([_rec('Z34.90', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-10-22');
    });

    test('second trimester counts 28 weeks', () {
      final p = pregnancyPeriods([_rec('O26.892', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-07-16');
    });

    test('Z3A.49, past 42 weeks, counts a 2-week grace', () {
      final p = pregnancyPeriods([_rec('Z3A.49', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-01-15');
    });

    test('ectopic without intrauterine pregnancy counts 6 weeks', () {
      final p = pregnancyPeriods([_rec('O00.101', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-02-12');
    });

    test('ectopic with intrauterine pregnancy counts as continuing', () {
      final p = pregnancyPeriods([_rec('O00.111', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-10-22');
    });

    test('spontaneous abortion counts 6 weeks', () {
      final p = pregnancyPeriods([_rec('O03.9', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-02-12');
    });

    test('with no onset, the recorded date is used', () {
      final p = pregnancyPeriods([
        _rec('Z3A.10', recorded: '2025-01-01'),
      ], []);
      expect(p.single.start, isNull);
      expect(_end(p.single), '2025-08-13');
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

    test('an earlier delivery code ends nothing', () {
      final p = pregnancyPeriods(
        [_rec('Z3A.10', onset: '2025-01-01')],
        [VaxDate(2024, 6, 1)],
      );
      expect(_end(p.single), '2025-08-13');
    });

    test('records of one pregnancy share the earliest ceiling', () {
      // Implied last menstrual periods 2024-10-23 and 2024-12-04: within
      // 6 weeks, one pregnancy; ceilings 2025-08-13 and 2025-09-24.
      final p = pregnancyPeriods([
        _rec('Z3A.10', onset: '2025-01-01'),
        _rec('O26.892', onset: '2025-03-12'),
      ], []);
      expect(p.map(_end), ['2025-08-13', '2025-08-13']);
    });

    test('Z3A.36 (6 weeks left) is grouped like any continuing code', () {
      final p = pregnancyPeriods([
        _rec('Z3A.30', onset: '2025-06-01'),
        _rec('Z3A.36', onset: '2025-07-01'),
      ], []);
      expect(p.map(_end), ['2025-08-12', '2025-08-12']);
    });

    test('prolonged pregnancy (O48.1) counts a 2-week grace', () {
      final p = pregnancyPeriods([_rec('O48.1', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-01-15');
    });

    test('false labor at or after 37 weeks (O47.1) counts 5 weeks', () {
      final p = pregnancyPeriods([_rec('O47.1', onset: '2025-01-01')], []);
      expect(_end(p.single), '2025-02-05');
    });

    test('a group is measured from its first record, not chained', () {
      final p = pregnancyPeriods([
        _rec('Z34.90', onset: '2025-01-01'),
        _rec('Z34.90', onset: '2025-02-05'),
        _rec('Z34.90', onset: '2025-03-12'),
      ], []);
      expect(p.map(_end), ['2025-10-22', '2025-10-22', '2025-12-31']);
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
      expect(p.map(_end), ['2025-08-13', '2026-08-13']);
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
      final r = _forecast([
        _condition('x', '091', '2025-05-01', system: cdsi),
      ]);
      expect(r.agMap['Measles']?.contraindication, isTrue);
    });

    test('an abated group contraindication no longer applies', () {
      final r = _forecast([
        _condition(
          'x',
          '091',
          '2025-05-01',
          system: cdsi,
          abatement: '2025-06-01',
        ),
      ]);
      expect(r.agMap['Measles']?.contraindication, isFalse);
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
