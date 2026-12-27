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
  'type': ?type,
  'criticality': ?criticality,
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
        'severity': ?severity,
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

  group('reaction groups follow live SNOMED links only', () {
    // SNOMED retired the links that once filed acute myocardial infarction
    // and acute heart failure under a shock concept, and acute contact
    // dermatitis under a skin-reaction concept. Concepts reached only that
    // way are out unless the policy's retired_link_back puts them back.
    AllergyIntolerance neo(String reaction) =>
        _allergy(_sct, '294468006', reactions: [reaction]);
    const acuteMi = '57054005';
    const acuteHeartFailure = '56675007';
    const acuteContactDermatitis = '111189002';

    test('acute myocardial infarction alone is no severe reaction', () {
      expect(severeAloneReactions, isNot(contains(acuteMi)));
      expect(severeAloneReactions, isNot(contains(acuteHeartFailure)));
      expect(_verdict(neo(acuteMi), '107'), AllergyAssertion.verify);
    });
    test('acute contact dermatitis is not an allergic skin reaction', () {
      expect(skinReactions, isNot(contains(acuteContactDermatitis)));
    });
    test('delayed reactions that lost their link stay out of "met"', () {
      AllergyIntolerance severe(String r) =>
          _allergy(_sct, '294468006', reactions: [r], severity: 'severe');
      // Erythema nodosum caused by drug: delayed, verify.
      expect(_verdict(severe('297940005'), '107'), AllergyAssertion.verify);
      // BCG skin complication and prurigo nodularis: not an immediate allergy.
      expect(_verdict(severe('238430004'), '107'), AllergyAssertion.notMet);
      expect(_verdict(severe('63501000'), '107'), AllergyAssertion.notMet);
      // Lists other than the three allergic ones keep their retired-link
      // members until OpenEvidence answers: SJS/TEN spectrum and toxic
      // myocarditis stay verify, a BCG granuloma not met.
      expect(_verdict(severe('768946000'), '107'), AllergyAssertion.verify);
      expect(_verdict(severe('31993003'), '107'), AllergyAssertion.verify);
      expect(_verdict(severe('238431000'), '107'), AllergyAssertion.notMet);
    });
    test('concepts put back by name keep their group', () {
      expect(
        severeAloneReactions,
        containsAll(<String>['5248000', '373674001']),
      );
      // Injection site urticaria was put back as skin until OpenEvidence
      // 2026-12-26 ruled it unrecognised.
      expect(skinReactions, contains('1172686000'));
      expect(_verdict(neo('5248000'), '107'), AllergyAssertion.met);
    });
  });

  group('broad reaction roots count only themselves', () {
    // Claude's 2026-12-26 audit: Shock, Hypotension, Flushing, Itching,
    // Dyspnea, Vomiting and Abdominal pain brought in every condition SNOMED
    // files under them; policy root_only and allergic_exclude.
    AllergyIntolerance neo(String reaction) =>
        _allergy(_sct, '294468006', reactions: [reaction]);
    const septicShock = '76571007';
    const cardiogenicShock = '89138009';
    const orthostaticHypotension = '28651003';
    const hereditaryAngioedema = '82966003';
    const menopausalFlushing = '198436008';
    const dysmenorrhea = '266599000';

    test('septic shock and orthostatic hypotension are no severe reaction', () {
      expect(severeAloneReactions, isNot(contains(septicShock)));
      expect(severeAloneReactions, isNot(contains(cardiogenicShock)));
      expect(severeAloneReactions, isNot(contains(orthostaticHypotension)));
      // OpenEvidence 2026-12-26: a term naming another cause is non-allergic,
      // so a record marked severe does not count either.
      expect(_verdict(neo(septicShock), '107'), AllergyAssertion.notMet);
      expect(
        _verdict(
          _allergy(
            _sct,
            '294468006',
            reactions: [septicShock],
            severity: 'severe',
          ),
          '107',
        ),
        AllergyAssertion.notMet,
      );
      expect(_verdict(neo('27942005'), '107'), AllergyAssertion.met);
    });
    test('hereditary angioedema and hot flashes are not allergic skin', () {
      expect(skinReactions, isNot(contains(hereditaryAngioedema)));
      expect(skinReactions, isNot(contains(menopausalFlushing)));
      expect(skinReactions, containsAll(<String>['41291007', '402387002']));
    });
    test('dysmenorrhea is not a second organ system', () {
      expect(otherSystemReactions, isNot(contains(dysmenorrhea)));
      expect(otherSystemReactions, contains('21522001'));
    });
    test('urticaria from a blood product stays allergic skin', () {
      expect(skinReactions, contains('402414002'));
    });
    test('listed subtypes, old-record codes and anaphylactic shock stay', () {
      // Expiratory wheezing, drug-induced hypotension, Shock unspecified
      // (retired).
      expect(
        severeAloneReactions,
        containsAll(<String>['9763007', '234171009', '274729009']),
      );
      // On examination - BP reading very low (retired), under a kept code.
      expect(severeAloneReactions, contains('163022004'));
      expect(_verdict(neo('735173007'), '107'), AllergyAssertion.met);
    });
    test('excluded concepts stay out, put-back subtypes included', () {
      // Mastocytosis (retired); Hunger pain, a subtype of a put-back.
      expect(skinReactions, isNot(contains('78745000')));
      expect(otherSystemReactions, isNot(contains('162043005')));
    });
  });

  group('OpenEvidence 2026-12-26 reaction rulings', () {
    AllergyIntolerance neo(String reaction, {String? severity}) =>
        _allergy(_sct, '294468006', reactions: [reaction], severity: severity);
    test('asystole and pulseless electrical activity are cardiac arrest', () {
      expect(
        severeAloneReactions,
        containsAll(<String>['397829000', '234172002']),
      );
      expect(_verdict(neo('397829000'), '107'), AllergyAssertion.met);
    });
    test('ventricular fibrillation and hypotonic-hyporesponsive episode go '
        'to the clinician', () {
      for (final code in ['71908006', '890091002']) {
        expect(severeAloneReactions, isNot(contains(code)));
        expect(nonAllergicReactions, isNot(contains(code)));
        expect(overrideReactions, isNot(contains(code)));
      }
      expect(_verdict(neo('71908006'), '107'), AllergyAssertion.verify);
    });
    test('physical, chronic and insect-bite urticaria and one-eye itching are '
        'not allergic skin', () {
      for (final code in [
        '51611005', '7632005', '73098005', '10347006', '74774004', //
        '238694002', '1335905003', '16227771000119102', //
        // Traumatic and reflex urticaria: physical triggers (Grey 2026-12-27,
        // following the same ruling).
        '74026008', '238693008', '403584000', //
      ]) {
        expect(skinReactions, isNot(contains(code)), reason: code);
      }
      // Papular urticaria (prurigo simplex) is not cleared either.
      expect(overrideReactions, isNot(contains('55608001')));
      // Itching of eye stays.
      expect(skinReactions, contains('74776002'));
    });
    test('named-cause shock, arrest, flushing and bradykinin angioedema are '
        'non-allergic', () {
      expect(
        nonAllergicReactions,
        containsAll(<String>[
          '76571007', '424571008', '198436008', '403607004', '82966003', //
          '55490007',
        ]),
      );
      expect(
        _verdict(neo('403607004', severity: 'severe'), '107'),
        AllergyAssertion.notMet,
      );
    });
    test('latex contact urticaria counts as skin, not cleared', () {
      for (final code in ['402304007', '1172686000']) {
        expect(latexNotCountedReactions, isNot(contains(code)));
        expect(overrideReactions, isNot(contains(code)));
        expect(skinReactions, contains(code));
      }
    });
    test('injection-site urticaria goes to the clinician', () {
      expect(skinReactions, isNot(contains('95394008')));
      expect(overrideReactions, isNot(contains('95394008')));
      expect(alumNotCountedReactions, isNot(contains('95394008')));
      expect(alumNotCountedReactions, isNot(contains('863894003')));
      expect(overrideReactions, contains('863894003'));
      // Injection site erythema, a subtype the ruling did not name, stays.
      expect(alumNotCountedReactions, contains('213338000'));
    });
    test('allergic diarrhea and headache are not non-allergic', () {
      for (final code in ['49237006', '4448006', '145611000119107']) {
        expect(nonAllergicReactions, isNot(contains(code)));
      }
    });
    test('dialysis and contrast reactions and eczema terms go to the '
        'clinician', () {
      for (final code in ['402396002', '241951000', '236540009', '236539007']) {
        expect(severeAloneReactions, isNot(contains(code)));
      }
      for (final code in ['84479000', '402188000']) {
        expect(skinReactions, isNot(contains(code)));
        expect(overrideReactions, isNot(contains(code)));
      }
      expect(severeAloneReactions, contains('35001004'));
    });
  });

  group('OpenEvidence 2026-12-26 substance rulings', () {
    test('egg dishes and argininosuccinic acid are not the substance', () {
      for (final code in ['226021002', '227638008', '75871008']) {
        expect(snomedClosure[code], isNull, reason: code);
      }
      expect(snomedClosure['227630001'], contains('102263004'));
    });
    test('aluminium hydroxide combination antacids are not alum', () {
      // Single-ingredient aluminium hydroxide stays, in SNOMED and RxNorm.
      expect(snomedClosure['774506007'], contains('80399002'));
      expect(observationConceptMap[_rx]!['612'], isNotNull);
      expect(observationConceptMap[_rx]!['1009149'], isNull);
      expect(
        snomedClosure['418373003'] ?? const <String>[],
        isNot(contains('80399002')),
      );
    });
    test('newborn findings do not end a pregnancy', () {
      for (final code in ['30828007', '22137006', '390959009']) {
        expect(pregnancyEndSnomed, isNot(contains(code)));
      }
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

    Map<String, dynamic> neomycin({bool anaphylaxis = false}) => _allergy(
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
                'system': 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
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

    // A medication record names a product given or ordered, not a reaction
    // (review 2026-12-26). CVX 150 is one CDC itself lists under 085; 175
    // (Imovax) reaches 113 through the cvx-to-antigen map.
    test('a vaccine recorded as a medication raises no allergy', () {
      for (final (type, field) in [
        ('MedicationAdministration', 'effectiveDateTime'),
        ('MedicationStatement', 'effectiveDateTime'),
        ('MedicationRequest', 'authoredOn'),
      ]) {
        for (final cvx in ['150', '175']) {
          final params = request(neomycin()).toJson();
          (params['parameter'] as List).removeLast();
          (params['parameter'] as List).add({
            'name': 'medication',
            'resource': {
              'resourceType': type,
              'id': 'm1',
              'status': type == 'MedicationRequest' ? 'active' : 'completed',
              if (type == 'MedicationRequest') 'intent': 'order',
              'medicationCodeableConcept': {
                'coding': [
                  {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
                ],
              },
              'subject': {'reference': 'Patient/p1'},
              field: '2026-01-10',
            },
          });
          final result = evaluateForForecast(Parameters.fromJson(params));
          final json = buildImmdsResponse(result).toJson().toString();
          expect(
            json,
            isNot(contains('allergy-to-verify')),
            reason: '$type $cvx',
          );
          expect(
            (result.vaccineGroupForecasts['Influenza'] ?? const []).any(
              (f) => f.status == SeriesStatus.contraindicated,
            ),
            isFalse,
            reason: '$type $cvx',
          );
        }
      }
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
        final json = a.toJson()
          ..remove('id')
          ..['code'] = {...(a.code!.toJson()), 'text': 'Neomycin'};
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

  group(
    'vasculitis and immune-complex reactions (OpenEvidence 2026-12-25)',
    () {
      // oe_answers/allergy-agep-vasculitis-2026-12-25.md and
      // allergy-immune-complex-arthus-2026-12-25.md.
      const cvx = 'http://hl7.org/fhir/sid/cvx';
      const arthus = '402413008';
      const serumSickness = '403608009';
      const igaVasculitis = '191306005';

      AllergyIntolerance neo(String reaction) =>
          _allergy(_rx, '7299', reactions: [reaction], severity: 'severe');

      test('immune-complex vasculitis to a component is not met', () {
        expect(_verdict(neo(igaVasculitis), '107'), AllergyAssertion.notMet);
        expect(_verdict(neo('724600007'), '107'), AllergyAssertion.notMet);
        expect(_verdict(neo('75053002'), '107'), AllergyAssertion.notMet);
        expect(allergyRecordNote(neo(igaVasculitis), '107'), isNull);
      });

      test('unspecified, ANCA and EGPA vasculitis stay verify', () {
        expect(_verdict(neo('31996006'), '107'), AllergyAssertion.verify);
        expect(_verdict(neo('722191003'), '107'), AllergyAssertion.verify);
        // EGPA sits under Hypersensitivity angiitis, a not-met root.
        expect(_verdict(neo('82275008'), '107'), AllergyAssertion.verify);
      });

      test('Goodpasture and systemic rheumatoid vasculitis verify; nailfold '
          'not met', () {
        expect(_verdict(neo('50581000'), '107'), AllergyAssertion.verify);
        expect(_verdict(neo('1149219001'), '107'), AllergyAssertion.verify);
        expect(_verdict(neo('38877003'), '107'), AllergyAssertion.verify);
        expect(_verdict(neo('1149218009'), '107'), AllergyAssertion.notMet);
        expect(_verdict(neo('402433007'), '107'), AllergyAssertion.notMet);
      });

      test('the more serious verdict wins: IgA vasculitis plus unspecified '
          'vasculitis is verify', () {
        final a = _allergy(
          _rx,
          '7299',
          reactions: [igaVasculitis, '31996006'],
          severity: 'severe',
        );
        expect(_verdict(a, '107'), AllergyAssertion.verify);
      });

      test('Arthus after a Td dose: not met, the precaution note', () {
        final td = _allergy(cvx, '09', reactions: [arthus]);
        expect(_verdict(td, '088'), AllergyAssertion.notMet);
        expect(allergyRecordNote(td, '088'), AllergyNote.arthusPrecaution);
        expect(allergyRecordNote(td, '087'), AllergyNote.arthusPrecaution);
      });

      test('serum sickness after MMR or rabies vaccine: the dose notes', () {
        final mmr = _allergy(cvx, '03', reactions: [serumSickness]);
        expect(_verdict(mmr, '091'), AllergyAssertion.notMet);
        expect(
          allergyRecordNote(mmr, '091'),
          AllergyNote.immuneComplexAfterDose,
        );
        final rabies = _allergy(_sct, '293118001', reactions: [serumSickness]);
        expect(
          allergyRecordNote(rabies, '113'),
          AllergyNote.rabiesImmuneComplex,
        );
      });

      List<OperationOutcomeIssue> notes(
        AllergyIntolerance a, {
        List<Map<String, dynamic>> doses = const [],
      }) {
        final params = Parameters.fromJson(<String, dynamic>{
          'resourceType': 'Parameters',
          'parameter': [
            {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
            {
              'name': 'patient',
              'resource': {
                'resourceType': 'Patient',
                'id': 'p1',
                'birthDate': '1990-01-01',
              },
            },
            {'name': 'allergy', 'resource': a.toJson()},
            ...doses,
          ],
        });
        return [
          for (final p
              in buildImmdsResponse(evaluateForForecast(params)).parameter ??
                  const <ParametersParameter>[])
            if (p.resource is OperationOutcome)
              for (final i in (p.resource! as OperationOutcome).issue)
                if (i.details?.coding?.first.system?.valueString?.endsWith(
                      '/clinical-check',
                    ) ??
                    false)
                  i,
        ];
      }

      Map<String, dynamic> dose(String id, String cvxCode, String date) => {
        'name': 'immunization',
        'resource': {
          'resourceType': 'Immunization',
          'id': id,
          'status': 'completed',
          'patient': {'reference': 'Patient/p1'},
          'vaccineCode': {
            'coding': [
              {'system': cvx, 'code': cvxCode},
            ],
          },
          'occurrenceDateTime': date,
        },
      };

      String code(OperationOutcomeIssue i) =>
          i.details!.coding!.first.code!.valueString!;

      test('the Arthus note dates its deferral from the last tetanus dose', () {
        final n = notes(
          _allergy(cvx, '09', reactions: [arthus], id: 'td'),
          doses: [
            dose('i1', '115', '2018-03-01'),
            dose('i2', '09', '2021-06-10'),
          ],
        );
        expect(n.map(code), ['arthus-precaution']);
        final text = n.single.details!.text!.valueString!;
        // The record is named in the expression, never by id in the text.
        expect(text, isNot(contains('AllergyIntolerance/')));
        expect(
          n.single.expression!.single.valueString,
          'Parameters.parameter.resource.ofType(AllergyIntolerance)'
          ".where(id='td')",
        );
        expect(text, contains('Defer DTaP, Tdap, DT and Td until 2031-06-10'));
        expect(text, contains('(2021-06-10)'));
      });

      test('the Arthus note without a dated tetanus dose has no date', () {
        final n = notes(_allergy(cvx, '09', reactions: [arthus]));
        expect(
          n.single.details!.text!.valueString,
          contains('no dated tetanus-toxoid dose is recorded'),
        );
      });

      test('the Arthus note after 10 years defers nothing', () {
        final n = notes(
          _allergy(cvx, '09', reactions: [arthus]),
          doses: [dose('i1', '09', '2014-01-05')],
        );
        expect(
          n.single.details!.text!.valueString,
          contains('no longer defers a dose'),
        );
      });

      test('serum sickness after MMR: one note naming the vaccines, coded with '
          'the observations', () {
        final n = notes(_allergy(cvx, '03', reactions: [serumSickness]));
        expect(n.map(code), ['immune-complex-after-dose']);
        expect(
          n.single.details!.text!.valueString,
          contains('after a previous dose of Measles, Mumps, Rubella'),
        );
        expect(
          [
            for (final c in n.single.details!.coding!.skip(1))
              c.code!.valueString,
          ],
          ['091', '092', '093'],
        );
      });

      test('rabies: the rabies note, not the general one', () {
        final n = notes(
          _allergy(_sct, '293118001', reactions: [serumSickness]),
        );
        expect(n.map(code), ['rabies-immune-complex']);
        expect(
          n.single.details!.text!.valueString,
          contains('Do not withhold post-exposure prophylaxis'),
        );
      });

      // CDC lists only CVX 18, 40 and 90 under 113; Imovax (175) and RabAvert
      // (176), the US rabies vaccines, come from CDC's cvx-to-antigen map
      // (policy previous_dose_cvx, 2026-12-26).
      test('rabies by Imovax or RabAvert: the rabies note', () {
        for (final product in ['175', '176']) {
          final n = notes(_allergy(cvx, product, reactions: [serumSickness]));
          expect(n.map(code), ['rabies-immune-complex'], reason: product);
        }
      });

      test('Pediarix: the Arthus precaution for DTaP, the general note for '
          'polio and hepatitis B (review 2026-12-25)', () {
        final n = notes(_allergy(cvx, '110', reactions: [arthus], id: 'ped'));
        expect(n.map(code), ['arthus-precaution', 'immune-complex-after-dose']);
        List<String?> obs(OperationOutcomeIssue i) => [
          for (final c in i.details!.coding!.skip(1)) c.code!.valueString,
        ];
        expect(obs(n[0]), ['086', '087', '088']);
        expect(obs(n[1]), ['081', '097']);
        expect(
          n[1].details!.text!.valueString,
          contains('after a previous dose of Hepatitis B, Polio'),
        );
      });

      test('a record with no id still lists its observations', () {
        final rec = AllergyIntolerance.fromJson(
          _allergy(cvx, '03', reactions: [serumSickness]).toJson()
            ..remove('id'),
        );
        final n = notes(rec);
        expect(n.single.expression, isNull);
        expect(
          [
            for (final c in n.single.details!.coding!.skip(1))
              c.code!.valueString,
          ],
          ['091', '092', '093'],
        );
      });

      test(
        'an observation another record meets is left out of text and codes',
        () {
          final n = notes(
            _allergy(cvx, '94', reactions: [serumSickness], id: 'mmrv'),
            doses: [
              {
                'name': 'allergy',
                'resource': _allergy(
                  cvx,
                  '21',
                  reactions: [_anaphylaxis],
                  id: 'var',
                ).toJson(),
              },
            ],
          );
          final general = n.singleWhere(
            (i) => code(i) == 'immune-complex-after-dose',
          );
          expect(
            [
              for (final c in general.details!.coding!.skip(1))
                c.code!.valueString,
            ],
            ['091', '092', '093'],
          );
          expect(
            general.details!.text!.valueString,
            isNot(contains('Varicella')),
          );
        },
      );

      test(
        'organ involvement of IgA vasculitis follows it: not met, noted',
        () {
          for (final organ in ['236504007', '85381000119105', '880012008']) {
            expect(
              _verdict(neo(organ), '107'),
              AllergyAssertion.notMet,
              reason: organ,
            );
            final mmr = _allergy(
              cvx,
              '03',
              reactions: [organ],
              severity: 'severe',
            );
            expect(
              _verdict(mmr, '091'),
              AllergyAssertion.notMet,
              reason: organ,
            );
            expect(
              allergyRecordNote(mmr, '091'),
              AllergyNote.immuneComplexAfterDose,
              reason: organ,
            );
          }
        },
      );

      test('the immune-complex parent concept and retired giant cell arteritis '
          'are not met', () {
        for (final c in ['83699005', '87511001', '155442004']) {
          expect(_verdict(neo(c), '107'), AllergyAssertion.notMet, reason: c);
        }
        final mmr = _allergy(cvx, '03', reactions: ['83699005']);
        expect(
          allergyRecordNote(mmr, '091'),
          AllergyNote.immuneComplexAfterDose,
        );
      });

      test(
        'nailfold vasculitis with gangrene, ulcer or neuropathy is verify',
        () {
          for (final extra in [
            '195304004',
            '195302000',
            '46742003',
            '386033004',
          ]) {
            final a = _allergy(
              _rx,
              '7299',
              reactions: ['1149218009', extra],
              severity: 'severe',
            );
            expect(_verdict(a, '107'), AllergyAssertion.verify, reason: extra);
          }
        },
      );

      test('Arthus after Hib PRP-T: the carrier verify note and the general '
          'note for Hib', () {
        final n = notes(
          _allergy(cvx, '48', reactions: [arthus], id: 'hib'),
          doses: [dose('i1', '09', '2021-06-10')],
        );
        expect(n.map(code), [
          'arthus-carrier-verify',
          'immune-complex-after-dose',
        ]);
        expect(
          n[0].details!.text!.valueString,
          contains('would defer them until 2031-06-10'),
        );
        expect(n[1].details!.text!.valueString, contains('dose of Hib'));
      });

      test('the carrier note needs no observation and no other record removes '
          'it (second review 2026-12-25)', () {
        // MenQuadfi (CVX 203) reached no observation until 2026-12-26; CDC's
        // cvx-to-antigen map now files it under 095 (policy
        // previous_dose_cvx), so it also takes the general note, as Hib
        // PRP-T does. The carrier note still comes first and alone of its
        // kind.
        final menQuadfi = notes(_allergy(cvx, '203', reactions: [arthus]));
        expect(menQuadfi.map(code), [
          'arthus-carrier-verify',
          'immune-complex-after-dose',
        ]);
        expect(
          menQuadfi[1].details!.text!.valueString,
          contains('dose of Meningococcal'),
        );
        final n = notes(
          _allergy(cvx, '48', reactions: [arthus], id: 'a'),
          doses: [
            {
              'name': 'allergy',
              'resource': _allergy(
                cvx,
                '48',
                reactions: [_anaphylaxis],
                id: 'b',
              ).toJson(),
            },
          ],
        );
        expect(n.map(code), ['arthus-carrier-verify']);
      });

      test('a due-to child of a verify vasculitis is verify, not met', () {
        // neo() carries severity severe: an unrecognised code would be met.
        // A child reached only through a retired SNOMED link (Janeway
        // lesion, due to infective endocarditis, which a retired link put
        // under Arteritis) does not join: it stays not met, an embolic lesion
        // the policy's retired_link_back keeps in the override group.
        expect(
          _verdict(
            _allergy(_rx, '7299', reactions: ['414550002'], severity: 'severe'),
            '107',
          ),
          AllergyAssertion.notMet,
        );
        for (final c in ['1263517001', '317931000119101', '866047004']) {
          expect(_verdict(neo(c), '107'), AllergyAssertion.verify, reason: c);
        }
      });

      test('only digital gangrene triggers the nailfold rule; histioid '
          'leprosy and blood-product urticaria are not immune-complex', () {
        // Gangrenous disorder itself is unrecognised (verify, no severe
        // reaction), not the nailfold rule's severe-delayed verify.
        final hernia = _allergy(
          _rx,
          '7299',
          reactions: ['1149218009', '372070002'],
        );
        expect(
          allergyRecordDecision(hernia, '107', [hernia.code!]).reason,
          VerifyReason.noSevereReaction,
        );
        final finger = _allergy(
          _rx,
          '7299',
          reactions: ['1149218009', '195304004'],
        );
        expect(
          allergyRecordDecision(finger, '107', [finger.code!]).reason,
          VerifyReason.severeDelayedReaction,
        );
        expect(
          allergyRecordNote(
            _allergy(cvx, '03', reactions: ['402414002']),
            '091',
          ),
          isNull,
        );
        expect(
          allergyRecordNote(
            _allergy(cvx, '03', reactions: ['240412005']),
            '091',
          ),
          isNull,
        );
      });

      test('a dated deferral says to suppress reminders', () {
        final n = notes(
          _allergy(cvx, '09', reactions: [arthus]),
          doses: [dose('i1', '09', '2021-06-10')],
        );
        expect(
          n.single.details!.text!.valueString,
          contains('suppress reminders until then'),
        );
      });

      test(
        'a tetanus dose reported from memory still starts the Arthus clock',
        () {
          final recalled = dose('i2', '09', '2023-02-01');
          (recalled['resource'] as Map<String, dynamic>)['reportOrigin'] = {
            'coding': [
              {
                'system':
                    'http://terminology.hl7.org/CodeSystem/immunization-origin',
                'code': 'recall',
              },
            ],
          };
          final n = notes(
            _allergy(cvx, '09', reactions: [arthus]),
            doses: [dose('i1', '09', '2019-06-10'), recalled],
          );
          final arthusNote = n.singleWhere(
            (i) => code(i) == 'arthus-precaution',
          );
          expect(
            arthusNote.details!.text!.valueString,
            contains('until 2033-02-01'),
          );
        },
      );

      test('a component-only immune-complex reaction gets no note', () {
        expect(notes(neo(igaVasculitis)), isEmpty);
      });
    },
  );
}
