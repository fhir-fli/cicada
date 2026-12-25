import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// Allergy records against CDC's vaccine-component allergy observations,
/// as OpenEvidence ruled on 2026-12-13 (two answers, cicada/CLAUDE.md).
///
/// "Severe allergic reaction to" and "after previous dose of" observations
/// need a severe allergic reaction, CDC's own unqualified codes included; a
/// record without one is "verify": forecast as not met, and reported. The
/// other allergy observations count on the substance alone, except an
/// intolerance whose every reaction is non-allergic.
const _sct = 'http://snomed.info/sct';
const _rx = 'http://www.nlm.nih.gov/research/umls/rxnorm';

AllergyIntolerance _allergy(
  String system,
  String code, {
  String? type,
  String? criticality,
  List<String> reactions = const <String>[],
  String? severity,
  String id = 'a1',
}) => AllergyIntolerance.fromJson(<String, dynamic>{
  'resourceType': 'AllergyIntolerance',
  'id': id,
  'patient': {'reference': 'Patient/p1'},
  'code': {
    'coding': [
      {'system': system, 'code': code},
    ],
  },
  if (type != null) 'type': type,
  if (criticality != null) 'criticality': criticality,
  if (reactions.isNotEmpty || severity != null)
    'reaction': [
      {
        'manifestation': [
          for (final r in reactions)
            {
              'coding': [
                {'system': _sct, 'code': r},
              ],
            },
        ],
        if (severity != null) 'severity': severity,
      },
    ],
});

/// The verdict the record gives [observation], or null if it reaches none.
AllergyAssertion? _verdict(AllergyIntolerance a, String observation) {
  for (final v in allergyObservationVerdicts(a)) {
    if (v.observation.observationCode == observation) return v.assertion;
  }
  return null;
}

const _anaphylaxis = '39579001';
const _urticaria = '126485001';
const _dyspnea = '267036007';
const _contactDermatitis = '40275004';
const _sjs = '73442001';
const _diarrhea = '62315008';
const _vomiting = '422400008';
const _bloating = '116289008';

void main() {
  group('severe-tier: CDC code 294468006 Allergy to neomycin (107)', () {
    AllergyIntolerance neo({
      String? criticality,
      List<String> reactions = const <String>[],
      String? severity,
    }) => _allergy(
      _sct,
      '294468006',
      criticality: criticality,
      reactions: reactions,
      severity: severity,
    );

    test('with no reaction, severity or criticality is verify', () {
      expect(_verdict(neo(), '107'), AllergyAssertion.verify);
      expect(observationsFromAllergies([neo()]), isEmpty);
    });
    test('anaphylaxis is met', () {
      expect(
        _verdict(neo(reactions: [_anaphylaxis]), '107'),
        AllergyAssertion.met,
      );
    });
    test('reaction severity severe is met', () {
      expect(_verdict(neo(severity: 'severe'), '107'), AllergyAssertion.met);
    });
    test('criticality high is met', () {
      expect(_verdict(neo(criticality: 'high'), '107'), AllergyAssertion.met);
    });
    test('criticality high with only contact dermatitis is not met', () {
      expect(
        _verdict(
          neo(criticality: 'high', reactions: [_contactDermatitis]),
          '107',
        ),
        AllergyAssertion.notMet,
      );
    });
    test('urticaria alone is verify; with dyspnea it is met', () {
      expect(
        _verdict(neo(reactions: [_urticaria]), '107'),
        AllergyAssertion.verify,
      );
      expect(
        _verdict(neo(reactions: [_urticaria, _dyspnea]), '107'),
        AllergyAssertion.met,
      );
    });
    test('Stevens-Johnson syndrome goes to verify even when severe', () {
      expect(
        _verdict(neo(reactions: [_sjs], severity: 'severe'), '107'),
        AllergyAssertion.verify,
      );
    });
  });

  group('substance codes the map now carries', () {
    test('RxNorm 7299 neomycin, unqualified, is a 107 candidate', () {
      expect(_verdict(_allergy(_rx, '7299'), '107'), AllergyAssertion.verify);
    });
    test('RxNorm MIN bacitracin / neomycin / polymyxin B reaches 107 and '
        '109', () {
      final a = _allergy(_rx, '477619', reactions: [_anaphylaxis]);
      expect(_verdict(a, '107'), AllergyAssertion.met);
      expect(_verdict(a, '109'), AllergyAssertion.met);
    });
    test('SNOMED 111088007 Latex alone meets 104', () {
      expect(
        _verdict(_allergy(_sct, '111088007'), '104'),
        AllergyAssertion.met,
      );
    });
    test('latex with only contact dermatitis does not meet 104', () {
      expect(
        _verdict(
          _allergy(_sct, '111088007', reactions: [_contactDermatitis]),
          '104',
        ),
        AllergyAssertion.notMet,
      );
    });
  });

  group('PEG 3350 (188, met by the substance alone)', () {
    test('intolerance with only diarrhea is not met', () {
      expect(
        _verdict(
          _allergy(_rx, '221147', type: 'intolerance', reactions: [_diarrhea]),
          '188',
        ),
        AllergyAssertion.notMet,
      );
    });
    test('allergy with only diarrhea is verify', () {
      expect(
        _verdict(
          _allergy(_rx, '221147', type: 'allergy', reactions: [_diarrhea]),
          '188',
        ),
        AllergyAssertion.verify,
      );
    });
    test('intolerance with no reaction is met', () {
      expect(
        _verdict(_allergy(_rx, '221147', type: 'intolerance'), '188'),
        AllergyAssertion.met,
      );
    });
  });

  group('no type (OpenEvidence 2026-12-13, third answer)', () {
    test('PEG with only diarrhea is not met', () {
      expect(
        _verdict(_allergy(_rx, '221147', reactions: [_diarrhea]), '188'),
        AllergyAssertion.notMet,
      );
    });
    test('PEG with urticaria is met, as type allergy', () {
      expect(
        _verdict(_allergy(_rx, '221147', reactions: [_urticaria]), '188'),
        AllergyAssertion.met,
      );
    });
    test('PEG with an unrecognised manifestation is verify', () {
      // 271737000 Anemia: neither allergic nor in the non-allergic list.
      expect(
        _verdict(_allergy(_rx, '221147', reactions: ['271737000']), '188'),
        AllergyAssertion.verify,
      );
    });
    test('PEG with no manifestation is met on the substance', () {
      expect(_verdict(_allergy(_rx, '221147'), '188'), AllergyAssertion.met);
    });
    test('egg with vomiting is verify; with only bloating, not met', () {
      expect(
        _verdict(_allergy(_sct, '102263004', reactions: [_vomiting]), '101'),
        AllergyAssertion.verify,
      );
      expect(
        _verdict(_allergy(_sct, '102263004', reactions: [_bloating]), '101'),
        AllergyAssertion.notMet,
      );
    });
  });

  group('egg (101)', () {
    test('intolerance with vomiting is met: vomiting after egg can be '
        'allergic', () {
      expect(
        _verdict(
          _allergy(
            _sct,
            '102263004',
            type: 'intolerance',
            reactions: [_vomiting],
          ),
          '101',
        ),
        AllergyAssertion.met,
      );
    });
    test('intolerance with only bloating is not met', () {
      expect(
        _verdict(
          _allergy(
            _sct,
            '102263004',
            type: 'intolerance',
            reactions: [_bloating],
          ),
          '101',
        ),
        AllergyAssertion.notMet,
      );
    });
  });

  group('aminoglycosides', () {
    test('a class record with anaphylaxis meets 106, 107 and 108', () {
      final a = _allergy(_sct, '14443002', reactions: [_anaphylaxis]);
      for (final obs in ['106', '107', '108']) {
        expect(_verdict(a, obs), AllergyAssertion.met, reason: obs);
      }
    });
    test('a class record without a severe reaction reaches nothing', () {
      final a = _allergy(_sct, '14443002');
      for (final obs in ['106', '107', '108']) {
        expect(_verdict(a, obs), isNull, reason: obs);
      }
    });
    test('Allergy to aminoglycoside (finding) with anaphylaxis meets 106, '
        '107 and 108', () {
      final a = _allergy(_sct, '294462007', reactions: [_anaphylaxis]);
      for (final obs in ['106', '107', '108']) {
        expect(_verdict(a, obs), AllergyAssertion.met, reason: obs);
      }
    });
    test('a class record with only criticality high reaches nothing: the '
        'ruling asks for a reaction', () {
      final a = _allergy(_sct, '14443002', criticality: 'high');
      for (final obs in ['106', '107', '108']) {
        expect(_verdict(a, obs), isNull, reason: obs);
      }
    });
    test('tobramycin with anaphylaxis flags 106 and 107, not 108', () {
      final a = _allergy(_rx, '10627', reactions: [_anaphylaxis]);
      expect(_verdict(a, '106'), AllergyAssertion.verify);
      expect(_verdict(a, '107'), AllergyAssertion.verify);
      expect(_verdict(a, '108'), isNull);
    });
  });

  group('Conditions', () {
    final birth = VaxDate(2020, 1, 1);
    Condition condition(String system, String code, {String? severity}) =>
        Condition.fromJson(<String, dynamic>{
          'resourceType': 'Condition',
          'subject': {'reference': 'Patient/p1'},
          'code': {
            'coding': [
              {'system': system, 'code': code},
            ],
          },
          if (severity != null)
            'severity': {
              'coding': [
                {'system': _sct, 'code': severity},
              ],
            },
        });
    String? verdict(Condition c, String obs) {
      for (final v in conditionObservationVerdicts(c, birth)) {
        if (v.observation.observationCode == obs) return v.assertion.name;
      }
      return null;
    }

    test('Allergy to neomycin with no severity is verify', () {
      expect(verdict(condition(_sct, '294468006'), '107'), 'verify');
    });
    test('with severity severe it is met', () {
      expect(
        verdict(condition(_sct, '294468006', severity: '24484000'), '107'),
        'met',
      );
    });
    test('a direct CDSi observation code is met as stated', () {
      expect(
        verdict(
          condition(
            'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
            '107',
          ),
          '107',
        ),
        'met',
      );
    });
  });

  group('forecast and response', () {
    Parameters request(Map<String, dynamic> allergy) =>
        Parameters.fromJson(<String, dynamic>{
          'resourceType': 'Parameters',
          'parameter': [
            {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
            {
              'name': 'patient',
              'resource': {
                'resourceType': 'Patient',
                'id': 'p1',
                'birthDate': '2024-10-01',
              },
            },
            {'name': 'allergy', 'resource': allergy},
          ],
        });

    Map<String, dynamic> neomycin({bool anaphylaxis = false}) =>
        _allergy(
          _rx,
          '7299',
          id: 'neo',
          reactions: anaphylaxis ? [_anaphylaxis] : const <String>[],
        ).toJson();

    List<VaccineGroupForecast> mmr(ForecastResult r) =>
        r.vaccineGroupForecasts['MMR'] ?? const <VaccineGroupForecast>[];

    test('an unqualified neomycin allergy does not contraindicate MMR, and '
        'is reported for checking', () {
      final result = evaluateForForecast(request(neomycin()));
      expect(mmr(result), isNotEmpty);
      expect(
        mmr(result).any((f) => f.status == SeriesStatus.contraindicated),
        isFalse,
      );
      final json = buildImmdsResponse(result).toJson().toString();
      expect(json, contains('allergy-to-verify'));
      expect(json, contains('AllergyIntolerance/neo'));
    });

    test('an Observation carrying CDSi 107 directly contraindicates MMR', () {
      final params = request(neomycin(anaphylaxis: true)).toJson();
      (params['parameter'] as List).removeLast();
      (params['parameter'] as List).add({
        'name': 'observation',
        'resource': {
          'resourceType': 'Observation',
          'id': 'o1',
          'status': 'final',
          'code': {
            'coding': [
              {
                'system':
                    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
                'code': '107',
              },
            ],
          },
          'subject': {'reference': 'Patient/p1'},
        },
      });
      final result = evaluateForForecast(Parameters.fromJson(params));
      expect(
        mmr(result).every((f) => f.status == SeriesStatus.contraindicated),
        isTrue,
      );
      final json = buildImmdsResponse(result).toJson().toString();
      expect(json, isNot(contains('allergy-to-verify')));
    });

    test('the allergy-to-verify issue names the record in expression', () {
      // OpenEvidence 2026-12-25 (v2-reply-2026-12-25.md, 7): the note goes
      // with every recommendation the allergy affects, so a reader must be
      // able to match the issue to supportingPatientInformation.
      final result = evaluateForForecast(request(neomycin()));
      final issues = <OperationOutcomeIssue>[
        for (final p
            in buildImmdsResponse(result).parameter ??
                const <ParametersParameter>[])
          if (p.resource is OperationOutcome)
            ...(p.resource! as OperationOutcome).issue,
      ];
      final verify = issues.where(
        (i) =>
            i.details?.coding?.first.code?.valueString == 'allergy-to-verify',
      );
      expect(verify, isNotEmpty);
      // R4 issue.expression is "A simple subset of FHIRPath".
      expect(
        verify.every(
          (i) =>
              i.expression?.map((e) => e.valueString).toList().toString() ==
              '[Parameters.parameter.resource.ofType(AllergyIntolerance)'
                  ".where(id='neo')]",
        ),
        isTrue,
      );
      // And the observation it may meet: 107, neomycin.
      expect(
        verify.every(
          (i) =>
              i.details?.coding?.any(
                (c) =>
                    (c.system?.valueString ?? '').endsWith(
                      '/cdsi-observation-codes',
                    ) &&
                    c.code?.valueString == '107',
              ) ??
              false,
        ),
        isTrue,
      );
    });

    test('an unqualified neomycin allergy is not reported when another '
        'record already meets 107', () {
      final params = request(neomycin(anaphylaxis: true)).toJson();
      (params['parameter'] as List).add({
        'name': 'allergy',
        'resource': _allergy(_rx, '7299', id: 'neo2').toJson(),
      });
      final result = evaluateForForecast(Parameters.fromJson(params));
      expect(
        mmr(result).every((f) => f.status == SeriesStatus.contraindicated),
        isTrue,
      );
      final json = buildImmdsResponse(result).toJson().toString();
      expect(json, isNot(contains('allergy-to-verify')));
      expect(json, isNot(contains('AllergyIntolerance/neo2')));
    });

    test('a neomycin allergy with anaphylaxis contraindicates MMR', () {
      final result = evaluateForForecast(request(neomycin(anaphylaxis: true)));
      expect(
        mmr(result).every((f) => f.status == SeriesStatus.contraindicated),
        isTrue,
      );
      final json = buildImmdsResponse(result).toJson().toString();
      expect(json, isNot(contains('allergy-to-verify')));
    });
  });

  group('the warning gives the record its real reason (2026-12-25)', () {
    // Until 2026-12-25 every warning said "records no severe allergic
    // reaction", false for four of the six paths to verify.
    String warning(Map<String, dynamic> record, String observation) {
      final params = Parameters.fromJson(<String, dynamic>{
        'resourceType': 'Parameters',
        'parameter': [
          {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
          {
            'name': 'patient',
            'resource': {
              'resourceType': 'Patient',
              'id': 'p1',
              'birthDate': '2024-10-01',
            },
          },
          record,
        ],
      });
      final texts = <String>[
        for (final p
            in buildImmdsResponse(evaluateForForecast(params)).parameter ??
                const <ParametersParameter>[])
          if (p.resource is OperationOutcome)
            for (final i in (p.resource! as OperationOutcome).issue)
              if (i.details?.coding?.first.code?.valueString ==
                      'allergy-to-verify' &&
                  (i.details?.text?.valueString ?? '').contains(
                    'observation $observation ',
                  ))
                i.details!.text!.valueString!,
      ];
      expect(texts, hasLength(1), reason: texts.toString());
      return texts.single;
    }

    Map<String, dynamic> allergy(AllergyIntolerance a) => {
      'name': 'allergy',
      'resource': a.toJson(),
    };

    test('no severe reaction recorded', () {
      final t = warning(allergy(_allergy(_rx, '7299', id: 'n')), '107');
      expect(t, contains('records no severe allergic reaction'));
    });

    test('a Condition with no severity', () {
      final t = warning({
        'name': 'condition',
        'resource': {
          'resourceType': 'Condition',
          'id': 'c',
          'subject': {'reference': 'Patient/p1'},
          'code': {
            'coding': [
              {'system': _sct, 'code': '294468006'},
            ],
          },
        },
      }, '107');
      expect(t, contains('carries no coded severity of severe'));
      expect(t, isNot(contains('records no severe allergic reaction')));
    });

    test('Stevens-Johnson syndrome marked severe', () {
      final t = warning(
        allergy(_allergy(_rx, '7299', reactions: [_sjs], severity: 'severe')),
        '107',
      );
      expect(t, contains('severe delayed reaction (Stevens-Johnson'));
      expect(t, isNot(contains('records no severe allergic reaction')));
    });

    test('tobramycin with anaphylaxis, for neomycin and gentamicin', () {
      final record = allergy(
        _allergy(
          _rx,
          '10627',
          reactions: [_anaphylaxis],
          severity: 'severe',
          id: 'tob',
        ),
      );
      for (final obs in ['106', '107']) {
        final t = warning(record, obs);
        expect(t, contains('aminoglycoside no vaccine contains'));
        expect(t, isNot(contains('records no severe allergic reaction')));
      }
    });

    test('typed allergy with only non-allergic reactions', () {
      final t = warning(
        allergy(
          _allergy(_rx, '221147', type: 'allergy', reactions: [_diarrhea]),
        ),
        '188',
      );
      expect(t, contains('every reaction it lists is non-allergic'));
    });

    test('AGEP marked severe is named as such', () {
      final t = warning(
        allergy(
          _allergy(_rx, '7299', reactions: ['702617007'], severity: 'severe'),
        ),
        '107',
      );
      expect(t, contains('acute generalized exanthematous pustulosis'));
    });

    test('a Condition with severity only as text says no coded severity', () {
      final t = warning({
        'name': 'condition',
        'resource': {
          'resourceType': 'Condition',
          'id': 'c',
          'subject': {'reference': 'Patient/p1'},
          'code': {
            'coding': [
              {'system': _sct, 'code': '294468006'},
            ],
          },
          'severity': {'text': 'Severe'},
        },
      }, '107');
      expect(t, contains('no coded severity of severe (SNOMED CT 24484000)'));
    });

    test('two records with no id and one display give both reasons, in '
        'either order', () {
      Map<String, dynamic> noId(AllergyIntolerance a) {
        final json =
            a.toJson()
              ..remove('id')
              ..['code'] = {
                ...(a.code!.toJson()),
                'text': 'Neomycin',
              };
        return {'name': 'allergy', 'resource': json};
      }

      final plain = noId(_allergy(_rx, '7299'));
      final sjs = noId(
        _allergy(_rx, '7299', reactions: [_sjs], severity: 'severe'),
      );
      String both(List<Map<String, dynamic>> records) {
        final params = Parameters.fromJson(<String, dynamic>{
          'resourceType': 'Parameters',
          'parameter': [
            {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
            {
              'name': 'patient',
              'resource': {
                'resourceType': 'Patient',
                'id': 'p1',
                'birthDate': '2024-10-01',
              },
            },
            ...records,
          ],
        });
        return [
          for (final p
              in buildImmdsResponse(evaluateForForecast(params)).parameter ??
                  const <ParametersParameter>[])
            if (p.resource is OperationOutcome)
              for (final i in (p.resource! as OperationOutcome).issue)
                if ((i.details?.text?.valueString ?? '').contains(
                  'observation 107 ',
                ))
                  i.details!.text!.valueString!,
        ].single;
      }

      final a = both([plain, sjs]);
      expect(a, both([sjs, plain]));
      expect(a, contains('records no severe allergic reaction'));
      expect(a, contains('severe delayed reaction'));
    });

    test('no type and an unrecognised reaction', () {
      final t = warning(
        allergy(_allergy(_rx, '221147', reactions: ['271737000'])),
        '188',
      );
      expect(t, contains('no allergy or intolerance type'));
    });
  });
}
