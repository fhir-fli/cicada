import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// The codes of CDC's five IIS value sets, as OpenEvidence ruled them on
/// 2026-12-22 (cicada_generator/lib/crosswalk/oe_answers/
/// v2-condition-codes-2026-12-22.md), built 2026-12-27 (V2-PLAN.md step 3b).
/// The rule each test checks is named beside it.
const _cdcUrl =
    'https://phinvads.cdc.gov/vads/ViewCodeSystem.action?id=2.16.840.1.114222.4.5.274';
const _cdcOid = 'urn:oid:2.16.840.1.114222.4.5.274';
const _sct = 'http://snomed.info/sct';
const _cvx = 'http://hl7.org/fhir/sid/cvx';
const _icd = 'http://hl7.org/fhir/sid/icd-10-cm';

AllergyIntolerance _doseReaction(
  String cvx,
  String system,
  String code, {
  String id = 'a1',
}) => AllergyIntolerance.fromJson(<String, dynamic>{
  'resourceType': 'AllergyIntolerance',
  'id': id,
  'patient': {'reference': 'Patient/p1'},
  'code': {
    'coding': [
      {'system': _cvx, 'code': cvx},
    ],
  },
  'reaction': [
    {
      'manifestation': [
        {
          'coding': [
            {'system': system, 'code': code},
          ],
        },
      ],
    },
  ],
});

Map<String, dynamic> _condition(
  String system,
  String code, {
  String id = 'c1',
  String? onset,
}) => <String, dynamic>{
  'resourceType': 'Condition',
  'id': id,
  'subject': {'reference': 'Patient/p1'},
  'code': {
    'coding': [
      {'system': system, 'code': code},
    ],
  },
  'onsetDateTime': ?onset,
};

/// Observation code -> verdict, for one allergy record.
Map<String, AllergyAssertion> _allergyVerdicts(AllergyIntolerance a) => {
  for (final v in allergyObservationVerdicts(a))
    v.observation.observationCode!: v.assertion,
};

/// Observation code -> (verdict, reason), for one Condition.
Map<String, (AllergyAssertion, VerifyReason?)> _conditionVerdicts(
  Map<String, dynamic> condition,
) => {
  for (final v in conditionObservationVerdicts(
    Condition.fromJson(condition),
    VaxDate(2020, 1, 1),
  ))
    v.observation.observationCode!: (v.assertion, v.reason),
};

({List<OperationOutcomeIssue> issues, ImmunizationRecommendation? rec})
_respond({
  required String birthDate,
  String assessmentDate = '2026-12-27',
  List<Map<String, dynamic>> conditions = const [],
  List<Map<String, dynamic>> allergies = const [],
  List<(String, String)> doses = const [],
}) {
  final out = forecastFromParameters(
    Parameters.fromJson(<String, dynamic>{
      'resourceType': 'Parameters',
      'parameter': [
        {'name': 'assessmentDate', 'valueDate': assessmentDate},
        {
          'name': 'patient',
          'resource': {
            'resourceType': 'Patient',
            'id': 'p1',
            'gender': 'female',
            'birthDate': birthDate,
          },
        },
        for (final c in conditions) {'name': 'condition', 'resource': c},
        for (final a in allergies) {'name': 'allergy', 'resource': a},
        for (final (i, (cvx, date)) in doses.indexed)
          {
            'name': 'immunization',
            'resource': {
              'resourceType': 'Immunization',
              'id': 'i$i',
              'status': 'completed',
              'patient': {'reference': 'Patient/p1'},
              'vaccineCode': {
                'coding': [
                  {'system': _cvx, 'code': cvx},
                ],
              },
              'occurrenceDateTime': date,
            },
          },
      ],
    }),
  );
  final issues = <OperationOutcomeIssue>[];
  ImmunizationRecommendation? rec;
  for (final p in out.parameter ?? const <ParametersParameter>[]) {
    final r = p.resource;
    if (r is OperationOutcome) issues.addAll(r.issue);
    if (r is ImmunizationRecommendation) rec = r;
  }
  return (issues: issues, rec: rec);
}

String? _code(OperationOutcomeIssue i) =>
    i.details?.coding?.firstOrNull?.code?.valueString;

List<OperationOutcomeIssue> _withCode(
  List<OperationOutcomeIssue> issues,
  String code,
) => [
  for (final i in issues)
    if (_code(i) == code) i,
];

/// The supportingPatientInformation references of the recommendation for
/// [group].
Set<String> _supporting(ImmunizationRecommendation? rec, String group) => {
  for (final r
      in rec?.recommendation ??
          const <ImmunizationRecommendationRecommendation>[])
    if (r.targetDisease?.text?.valueString == group)
      for (final s in r.supportingPatientInformation ?? const <Reference>[])
        ?s.reference?.valueString,
};

void main() {
  group('reaction codes on a vaccine dose record', () {
    // B2-B5, B7: "none, because ACIP no longer treats them as pertussis
    // precautions"; B6 GBS, a display only. Before 2026-12-27 each made the
    // DTaP record "verify" for 086-088.
    for (final code in ['VXC9', 'VXC10', 'VXC11', 'VXC12', 'VXC13', 'VXC14']) {
      test('$code after DTaP meets no allergy observation', () {
        final v = _allergyVerdicts(_doseReaction('20', _cdcUrl, code));
        for (final obs in ['086', '087', '088']) {
          expect(v[obs], AllergyAssertion.notMet, reason: obs);
        }
      });
    }

    test('the OID form of CDC system reads the same', () {
      final v = _allergyVerdicts(_doseReaction('20', _cdcOid, 'VXC12'));
      expect(v['086'], AllergyAssertion.notMet);
    });

    // B8: "VXC15 -> 028, whatever the attached vaccine".
    test('VXC15 after rotavirus: 028 met, 083 not met', () {
      final v = _allergyVerdicts(_doseReaction('116', _cdcUrl, 'VXC15'));
      expect(v['028'], AllergyAssertion.met);
      expect(v['083'], AllergyAssertion.notMet);
    });

    test('VXC15 after a vaccine without rotavirus still meets 028', () {
      final v = _allergyVerdicts(_doseReaction('03', _cdcUrl, 'VXC15'));
      expect(v['028'], AllergyAssertion.met);
    });

    // B9: disorder of brain, "079 as possible, verify"; 079 is DTP, DTaP or
    // Tdap only.
    test('disorder of brain after DTaP: 079 verify, 086 not met', () {
      final a = _doseReaction('20', _sct, '81308009');
      final v = _allergyVerdicts(a);
      expect(v['079'], AllergyAssertion.verify);
      expect(v['086'], AllergyAssertion.notMet);
      final reason = allergyObservationVerdicts(a)
          .firstWhere((x) => x.observation.observationCode == '079')
          .reason;
      expect(reason, VerifyReason.possibleMatch);
    });

    test('disorder of brain after MMR reaches no 079', () {
      final v = _allergyVerdicts(_doseReaction('03', _sct, '81308009'));
      expect(v.containsKey('079'), isFalse);
    });

    // R2: "anaphylaxis after a diphtheria-containing dose also asserts 117".
    test('anaphylaxis after Td meets 117', () {
      expect(
        _allergyVerdicts(_doseReaction('139', _sct, '39579001'))['117'],
        AllergyAssertion.met,
      );
    });

    test('anaphylaxis after DTaP-IPV-HepB (Pediarix) meets 117', () {
      expect(
        _allergyVerdicts(_doseReaction('110', _sct, '39579001'))['117'],
        AllergyAssertion.met,
      );
    });

    test('anaphylaxis after MMR does not reach 117', () {
      expect(
        _allergyVerdicts(_doseReaction('03', _sct, '39579001')),
        isNot(contains('117')),
      );
    });
  });

  group('condition codes', () {
    const verify = (AllergyAssertion.verify, VerifyReason.possibleMatch);
    // A4, A3, A10, C3, C4: "possible, verify".
    test('VXC20 is 080, possible, verify, and nothing else', () {
      final v = _conditionVerdicts(_condition(_cdcUrl, 'VXC20'));
      expect(v, {'080': verify});
    });
    test('VXC19 thimerosal is 080, possible, verify', () {
      expect(_conditionVerdicts(_condition(_cdcUrl, 'VXC19')), {'080': verify});
    });
    test('VXC26 is 076, possible, verify', () {
      expect(_conditionVerdicts(_condition(_cdcUrl, 'VXC26')), {'076': verify});
    });
    test('hepatitis B disease is 019, possible, verify', () {
      expect(_conditionVerdicts(_condition(_sct, '66071002')), {'019': verify});
    });
    test('hepatitis A disease is 018, possible, verify', () {
      expect(_conditionVerdicts(_condition(_sct, '40468003')), {'018': verify});
    });
    // A13, B8.
    test('aluminum allergy is 112', () {
      expect(
        _conditionVerdicts(_condition(_sct, '402306009'))['112']?.$1,
        AllergyAssertion.met,
      );
    });
    test('VXC15 as a condition is 028', () {
      expect(
        _conditionVerdicts(_condition(_cdcUrl, 'VXC15'))['028']?.$1,
        AllergyAssertion.met,
      );
    });
    // A7 and R3: 030, counted on its own date only.
    test('VXC23 meets 030 for the day it was recorded', () {
      final verdicts = conditionObservationVerdicts(
        Condition.fromJson(_condition(_cdcUrl, 'VXC23', onset: '2026-12-20')),
        VaxDate(2020, 1, 1),
      );
      final v = verdicts.single;
      expect(v.observation.observationCode, '030');
      expect(v.assertion, AllergyAssertion.met);
      // R4 Period.end includes its date: the period is that day alone.
      expect(v.observation.period?.end?.valueString, startsWith('2026-12-20'));
      expect(v.observation.isCurrentOn(VaxDate(2026, 12, 20)), isTrue);
      expect(v.observation.isCurrentOn(VaxDate(2026, 12, 21)), isFalse);
    });
  });

  group('the response', () {
    test('hepatitis A disease to verify: HepA still due, the record listed '
        'on the HepA recommendation', () {
      final r = _respond(
        birthDate: '2024-06-01',
        conditions: [_condition(_sct, '40468003', id: 'hepa')],
      );
      final issues = _withCode(r.issues, 'record-to-verify');
      expect(issues, hasLength(1));
      expect(
        issues.single.details?.text?.valueString,
        allOf(
          contains('possible match'),
          contains('the vaccine against that disease is not needed'),
        ),
      );
      expect(_supporting(r.rec, 'HepA'), contains('Condition/hepa'));
      final hepA = r.rec!.recommendation.firstWhere(
        (x) => x.targetDisease?.text?.valueString == 'HepA',
      );
      expect(
        hepA.forecastStatus.coding?.first.code?.valueString,
        isNot(anyOf('immune', 'complete')),
      );
    });

    test('VXC23 from last week: 030 to re-check, no acute-illness note', () {
      final r = _respond(
        birthDate: '1990-01-01',
        conditions: [
          _condition(_cdcUrl, 'VXC23', id: 'fever', onset: '2026-12-20'),
        ],
      );
      final recheck = _withCode(r.issues, 'record-to-verify');
      expect(recheck, hasLength(1));
      expect(
        recheck.single.details?.text?.valueString,
        contains('confirm the illness has resolved'),
      );
      expect(_withCode(r.issues, 'acute-illness-precaution'), isEmpty);
    });

    test(
      'VXC23 recorded today: an acute-illness note, nothing to re-check',
      () {
        final r = _respond(
          birthDate: '1990-01-01',
          conditions: [
            _condition(_cdcUrl, 'VXC23', id: 'fever', onset: '2026-12-27'),
          ],
        );
        expect(_withCode(r.issues, 'acute-illness-precaution'), hasLength(1));
        expect(_withCode(r.issues, 'record-to-verify'), isEmpty);
      },
    );

    test('VXC24 recorded today: an acute-illness note', () {
      final r = _respond(
        birthDate: '1990-01-01',
        conditions: [_condition(_cdcUrl, 'VXC24', onset: '2026-12-27')],
      );
      expect(_withCode(r.issues, 'acute-illness-precaution'), hasLength(1));
    });

    test('rabies exposure 3 days ago: urgent note; 20 days ago: none', () {
      final recent = _respond(
        birthDate: '1990-01-01',
        conditions: [_condition(_cdcUrl, 'VXC7', onset: '2026-12-24')],
      );
      final alert = _withCode(recent.issues, 'rabies-exposure');
      expect(alert, hasLength(1));
      expect(alert.single.details?.text?.valueString, startsWith('Urgent'));
      final old = _respond(
        birthDate: '1990-01-01',
        conditions: [_condition(_cdcUrl, 'VXC7', onset: '2026-12-07')],
      );
      expect(_withCode(old.issues, 'rabies-exposure'), isEmpty);
    });

    test('immune thrombocytopenia (a SNOMED subtype) before MMR: a note', () {
      final r = _respond(
        birthDate: '2025-11-01',
        conditions: [_condition(_sct, '2897005')],
      );
      expect(
        _withCode(r.issues, 'mmr-thrombocytopenia-precaution'),
        hasLength(1),
      );
    });

    test('ICD-10-CM D69.3 before MMR: a note', () {
      final r = _respond(
        birthDate: '2025-11-01',
        conditions: [_condition(_icd, 'D69.3')],
      );
      expect(
        _withCode(r.issues, 'mmr-thrombocytopenia-precaution'),
        hasLength(1),
      );
    });

    test('thrombocytopenia after both MMR doses: no note', () {
      final r = _respond(
        birthDate: '2015-01-01',
        conditions: [_condition(_sct, '302215000')],
        doses: [('03', '2016-01-05'), ('03', '2019-01-05')],
      );
      expect(_withCode(r.issues, 'mmr-thrombocytopenia-precaution'), isEmpty);
    });

    test('VXC25 Arthus: the Arthus note with its defer date', () {
      final r = _respond(
        birthDate: '2010-01-01',
        conditions: [_condition(_cdcUrl, 'VXC25', id: 'arthus')],
        doses: [('115', '2024-03-01')],
      );
      final notes = _withCode(r.issues, 'arthus-precaution');
      expect(notes, hasLength(1));
      expect(notes.single.details?.text?.valueString, contains('2034-03-01'));
    });

    test('GBS after Td: the tetanus note; after MMR: none', () {
      final td = _respond(
        birthDate: '1990-01-01',
        allergies: [_doseReaction('139', _cdcUrl, 'VXC13').toJson()],
      );
      expect(_withCode(td.issues, 'gbs-tetanus-precaution'), hasLength(1));
      expect(_withCode(td.issues, 'allergy-to-verify'), isEmpty);
      final mmr = _respond(
        birthDate: '1990-01-01',
        allergies: [_doseReaction('03', _cdcUrl, 'VXC13').toJson()],
      );
      expect(_withCode(mmr.issues, 'gbs-tetanus-precaution'), isEmpty);
      expect(_withCode(mmr.issues, 'gbs-influenza-precaution'), isEmpty);
    });

    test('VXC23 with an abatement date still to come: 030 holds, no '
        're-check', () {
      final c = _condition(_cdcUrl, 'VXC23', id: 'fever', onset: '2026-12-20')
        ..['abatementDateTime'] = '2026-12-30';
      final r = _respond(birthDate: '1990-01-01', conditions: [c]);
      expect(_withCode(r.issues, 'record-to-verify'), isEmpty);
      expect(_withCode(r.issues, 'acute-illness-precaution'), hasLength(1));
    });

    test('VXC23 with no date: listed to confirm, never met, with the note', () {
      final verdict = conditionObservationVerdicts(
        Condition.fromJson(_condition(_cdcUrl, 'VXC23')),
        VaxDate(2020, 1, 1),
      ).single;
      expect(verdict.assertion, AllergyAssertion.verify);
      expect(verdict.reason, VerifyReason.illnessUndated);
      final r = _respond(
        birthDate: '1990-01-01',
        conditions: [_condition(_cdcUrl, 'VXC23', id: 'fever')],
      );
      final text = _withCode(
        r.issues,
        'record-to-verify',
      ).single.details?.text?.valueString;
      expect(text, contains('has no date'));
      expect(text, isNot(contains('has passed')));
      expect(
        _withCode(
          r.issues,
          'acute-illness-precaution',
        ).single.details?.text?.valueString,
        contains('with no date'),
      );
    });

    // R3 asks VXC24 for "a default expiry or a re-verify flag" too; it has
    // no observation, so the note asks.
    test('VXC24 with no date: the note asks to confirm it is current', () {
      final r = _respond(
        birthDate: '1990-01-01',
        conditions: [_condition(_cdcUrl, 'VXC24', id: 'ill')],
      );
      expect(
        _withCode(
          r.issues,
          'acute-illness-precaution',
        ).single.details?.text?.valueString,
        contains('Confirm whether it is current'),
      );
    });

    test('VXC23 dated only by its recorded date, today: 030 met, the note', () {
      final c = _condition(_cdcUrl, 'VXC23', id: 'fever')
        ..['recordedDate'] = '2026-12-27';
      final r = _respond(birthDate: '1990-01-01', conditions: [c]);
      expect(_withCode(r.issues, 'record-to-verify'), isEmpty);
      expect(_withCode(r.issues, 'acute-illness-precaution'), hasLength(1));
    });

    Map<String, dynamic> status(String code) => {
      'coding': [
        {
          'system': 'http://terminology.hl7.org/CodeSystem/condition-clinical',
          'code': code,
        },
      ],
    };

    // Third review 2026-12-27: an end date alone is a date.
    test('VXC23 with only a past abatement: nothing to verify, no note', () {
      final c = _condition(_cdcUrl, 'VXC23', id: 'fever')
        ..['abatementDateTime'] = '2020-01-10'
        ..['clinicalStatus'] = status('inactive');
      final r = _respond(birthDate: '1990-01-01', conditions: [c]);
      expect(_withCode(r.issues, 'record-to-verify'), isEmpty);
      expect(_withCode(r.issues, 'acute-illness-precaution'), isEmpty);
    });

    test('VXC23 with only an abatement still to come: met, the dated note', () {
      final c = _condition(_cdcUrl, 'VXC23', id: 'fever')
        ..['abatementDateTime'] = '2026-12-30'
        ..['clinicalStatus'] = status('inactive');
      final r = _respond(birthDate: '1990-01-01', conditions: [c]);
      expect(_withCode(r.issues, 'record-to-verify'), isEmpty);
      expect(
        _withCode(
          r.issues,
          'acute-illness-precaution',
        ).single.details?.text?.valueString,
        isNot(contains('no date')),
      );
    });

    test('resolved with no date: VXC23 and VXC24 ask nothing', () {
      final r = _respond(
        birthDate: '1990-01-01',
        conditions: [
          _condition(_cdcUrl, 'VXC23', id: 'fever')
            ..['clinicalStatus'] = status('resolved'),
          _condition(_cdcUrl, 'VXC24', id: 'ill')
            ..['clinicalStatus'] = status('resolved'),
        ],
      );
      expect(_withCode(r.issues, 'record-to-verify'), isEmpty);
      expect(_withCode(r.issues, 'acute-illness-precaution'), isEmpty);
    });

    // "Rabies exposure in previous 10 days": a record dated only by its
    // recorded date is dated by it.
    test('rabies exposure recorded 7 days ago, no onset: alerted, dated', () {
      final c = _condition(_cdcUrl, 'VXC7', id: 'bite')
        ..['recordedDate'] = '2026-12-20';
      final r = _respond(birthDate: '1990-01-01', conditions: [c]);
      expect(
        _withCode(
          r.issues,
          'rabies-exposure',
        ).single.details?.text?.valueString,
        contains('on 2026/12/20'),
      );
    });

    test('VXC23 whose abatement has passed: neither re-check nor note', () {
      final c = _condition(_cdcUrl, 'VXC23', id: 'fever', onset: '2026-12-01')
        ..['abatementDateTime'] = '2026-12-10';
      final r = _respond(birthDate: '1990-01-01', conditions: [c]);
      expect(_withCode(r.issues, 'record-to-verify'), isEmpty);
      expect(_withCode(r.issues, 'acute-illness-precaution'), isEmpty);
    });

    // An abatement on an active Condition breaks con-4 and is not read, so
    // the record re-checks rather than vanishing.
    test('VXC23 active with an abatement date: re-checked after its date', () {
      final c = _condition(_cdcUrl, 'VXC23', id: 'fever', onset: '2026-12-20')
        ..['abatementDateTime'] = '2026-12-30'
        ..['clinicalStatus'] = {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/condition-clinical',
              'code': 'active',
            },
          ],
        };
      final r = _respond(birthDate: '1990-01-01', conditions: [c]);
      expect(
        _withCode(
          r.issues,
          'record-to-verify',
        ).single.details?.text?.valueString,
        contains('has passed'),
      );
    });

    test('rabies exposure with no date: alerted, saying so', () {
      final r = _respond(
        birthDate: '1990-01-01',
        conditions: [_condition(_cdcUrl, 'VXC7')],
      );
      expect(
        _withCode(
          r.issues,
          'rabies-exposure',
        ).single.details?.text?.valueString,
        contains('with no date'),
      );
    });

    // 079 contraindicates the pertussis-containing vaccines; DT and Td stay.
    Set<String> blocked(ImmunizationRecommendation? rec) => {
      for (final x
          in rec?.recommendation ??
              const <ImmunizationRecommendationRecommendation>[])
        if (x.targetDisease?.text?.valueString == 'DTaP/Tdap/Td')
          for (final c in x.contraindicatedVaccineCode ?? <CodeableConcept>[])
            for (final k in c.coding ?? <Coding>[]) k.code.toString(),
    };

    test('disorder of brain 3 days after a DTaP dose: 079 met, DTaP '
        'contraindicated', () {
      final a = _doseReaction('20', _sct, '81308009').toJson();
      ((a['reaction'] as List).first as Map)['onset'] = '2025-03-04';
      final r = _respond(
        birthDate: '2024-11-01',
        allergies: [a],
        doses: [('20', '2025-03-01')],
      );
      expect(_withCode(r.issues, 'record-to-verify'), isEmpty);
      expect(blocked(r.rec), contains('20'));
    });

    test('disorder of brain 30 days after a DTaP dose: 079 to verify', () {
      final a = _doseReaction('20', _sct, '81308009').toJson();
      ((a['reaction'] as List).first as Map)['onset'] = '2025-03-31';
      final r = _respond(
        birthDate: '2024-11-01',
        allergies: [a],
        doses: [('20', '2025-03-01')],
      );
      expect(_withCode(r.issues, 'record-to-verify'), hasLength(1));
      expect(blocked(r.rec), isNot(contains('20')));
    });

    test('GBS after an influenza dose: the influenza note', () {
      final r = _respond(
        birthDate: '1990-01-01',
        allergies: [_doseReaction('150', _cdcUrl, 'VXC13').toJson()],
      );
      expect(_withCode(r.issues, 'gbs-influenza-precaution'), hasLength(1));
      expect(_withCode(r.issues, 'gbs-tetanus-precaution'), isEmpty);
    });

    // CDC's reaction codes describe what followed a dose; on a substance
    // record they decide nothing (review 2026-12-27).
    test(
      'gelatin allergy, severe, with a disorder of brain: 102 still met',
      () {
        final gelatin = AllergyIntolerance.fromJson(<String, dynamic>{
          'resourceType': 'AllergyIntolerance',
          'id': 'g',
          'patient': {'reference': 'Patient/p1'},
          'code': {
            'coding': [
              {'system': _sct, 'code': '294847001'},
            ],
          },
          'reaction': [
            {
              'manifestation': [
                {
                  'coding': [
                    {'system': _sct, 'code': '81308009'},
                  ],
                },
              ],
              'severity': 'severe',
            },
          ],
        });
        expect(_allergyVerdicts(gelatin)['102'], AllergyAssertion.met);
      },
    );

    test('a DTaP recorded as a procedure raises no allergy to verify', () {
      final out = forecastFromParameters(
        Parameters.fromJson(<String, dynamic>{
          'resourceType': 'Parameters',
          'parameter': [
            {'name': 'assessmentDate', 'valueDate': '2026-12-27'},
            {
              'name': 'patient',
              'resource': {
                'resourceType': 'Patient',
                'id': 'p1',
                'birthDate': '2024-01-01',
              },
            },
            {
              'name': 'procedure',
              'resource': {
                'resourceType': 'Procedure',
                'id': 'pr1',
                'status': 'completed',
                'subject': {'reference': 'Patient/p1'},
                'code': {
                  'coding': [
                    {'system': _cvx, 'code': '20'},
                  ],
                },
                'performedDateTime': '2024-03-01',
              },
            },
          ],
        }),
      );
      final codes = [
        for (final p in out.parameter ?? const <ParametersParameter>[])
          if (p.resource case final OperationOutcome o)
            for (final i in o.issue) _code(i),
      ];
      expect(codes, isNot(contains('allergy-to-verify')));
    });

    test('fever after DTaP: no allergy to verify', () {
      final r = _respond(
        birthDate: '2024-01-01',
        allergies: [_doseReaction('20', _cdcUrl, 'VXC12').toJson()],
      );
      expect(_withCode(r.issues, 'allergy-to-verify'), isEmpty);
    });
  });
}
