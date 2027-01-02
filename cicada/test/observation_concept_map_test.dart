// Real chart codes through the matcher, checked against CDC's Coded
// Observations data, HL7's code systems and the reviewed policy
// (cicada_generator/lib/crosswalk/observation_map_policy.json), not against
// what the matcher happens to return.
//
// Written 2026-10-18. Before it, the hand-typed crosswalk filed asplenia
// (ICD-10 D73.0) under 018, laboratory evidence of hepatitis A immunity, and
// the matcher kept only the first observation a code reached. CDC's test
// cases send CDSi observation codes directly and never reach this path,
// which is how both survived.
import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

const _snomed = 'http://snomed.info/sct';
const _icd10 = 'http://hl7.org/fhir/sid/icd-10-cm';
const _loinc = 'http://loinc.org';
const _rxnorm = 'http://www.nlm.nih.gov/research/umls/rxnorm';
const _cvx = 'http://hl7.org/fhir/sid/cvx';
const _phinvs = 'urn:oid:2.16.840.1.114222.4.5.274';
const _interp =
    'http://terminology.hl7.org/CodeSystem/v3-ObservationInterpretation';

List<String> _codes(
  String system,
  String code, {
  Set<(String, String)> results = const <(String, String)>{},
}) => observationsFromCodeableConcept(
  CodeableConcept(
    coding: [Coding(system: FhirUri(system), code: FhirCode(code))],
  ),
  results: results,
).map((o) => o.observationCode ?? '').toList();

Observation _lab(String loinc, String status, String interpretation) =>
    Observation.fromJson(<String, dynamic>{
      'resourceType': 'Observation',
      'status': status,
      'code': {
        'coding': [
          {'system': _loinc, 'code': loinc},
        ],
      },
      'interpretation': [
        {
          'coding': [
            {'system': _interp, 'code': interpretation},
          ],
        },
      ],
    });

void main() {
  setUp(() => setForecastMode(ForecastMode.cdc));

  group("CDC's own codes", () {
    // Coded Observations 4.65-508: 707147002 Asplenia is 160's code.
    test('SNOMED asplenia is 160', () {
      expect(_codes(_snomed, '707147002'), ['160']);
    });

    // CDC files 13645005 COPD under both 017 and 214. A patient's
    // observations are a set (logic spec 4.6 Table A-2, DEFPATIENT-008).
    test('COPD reaches both observations CDC files it under', () {
      expect(_codes(_snomed, '13645005'), containsAll(<String>['017', '214']));
    });

    // CDC files 86406008 under 026 and 186. 026 also needs perinatal
    // infection, CD4 and MMR before therapy, which no code carries.
    test('HIV infection is 186 and never 026 from a code', () {
      final found = _codes(_snomed, '86406008');
      expect(found, contains('186'));
      expect(found, isNot(contains('026')));
    });

    // CDC files AIDS (62479008) under 154 and 155, which differ by CD4.
    // AIDS is a subtype of HIV infection in SNOMED, so it reaches 186.
    test('AIDS asserts neither severity and reaches HIV infection', () {
      final found = _codes(_snomed, '62479008');
      expect(found, isNot(contains('154')));
      expect(found, isNot(contains('155')));
      expect(found, contains('186'));
    });

    // VXC20 is "allergy to previous dose of THIS vaccine" and names none.
    test('VXC20 alone asserts no vaccine allergy', () {
      expect(_codes(_phinvs, 'VXC20'), isEmpty);
    });

    // CDC files CVX 110 (DTaP-HepB-IPV) under the allergy observation of
    // each of its antigens.
    test('a CVX code reaches every antigen CDC files it under', () {
      expect(
        _codes(_cvx, '110'),
        containsAll(<String>['081', '086', '087', '088', '097']),
      );
    });
  });

  // CDC's Coded Observations list only some products under each "after
  // previous dose of" observation; the rest come from CDC's cvx-to-antigen map
  // (policy previous_dose_cvx, 2026-12-26). Displays from the CVX code system.
  group('previous-dose products from the cvx-to-antigen map', () {
    test('Imovax and RabAvert are rabies (113)', () {
      expect(_codes(_cvx, '175'), ['113']);
      expect(_codes(_cvx, '176'), ['113']);
    });

    // CDC files CVX 25 under 099 as "Yellow Fever"; CVX 25 is typhoid, oral.
    test('oral typhoid is typhoid, never yellow fever', () {
      expect(_codes(_cvx, '25'), ['084']);
      for (final yf in ['37', '183', '184']) {
        expect(_codes(_cvx, yf), ['099'], reason: yf);
      }
    });

    test('a combination product reaches each antigen it carries', () {
      // DTaP-IPV/Hib, non-US (CVX 170): polio, pertussis, diphtheria,
      // tetanus, Hib; and 117, the pneumococcal contraindication a severe
      // reaction after any diphtheria-containing dose asserts (OpenEvidence
      // 2026-12-22, R2; policy cross_vaccine).
      expect(
        _codes(_cvx, '170'),
        unorderedEquals(<String>['081', '086', '087', '088', '098', '117']),
      );
    });

    test('newer pneumococcal and meningococcal products', () {
      for (final pcv in ['215', '216', '327']) {
        expect(_codes(_cvx, pcv), ['094'], reason: pcv);
      }
      // MenABCWY (316, 328) carries both meningococcal antigens.
      for (final pentavalent in ['316', '328']) {
        expect(
          _codes(_cvx, pentavalent),
          unorderedEquals(<String>['095', '116']),
          reason: pentavalent,
        );
      }
      // "Unknown serogroups" does not say MenB: CDC lists it under 095 only.
      expect(_codes(_cvx, '167'), ['095']);
    });

    // A generic observation (122, 085) blocks the whole vaccine group; a
    // formulation's own observation (287, 288, 192, 193, 194) blocks only
    // its type. Only an unknown type reaches the generic one (OpenEvidence
    // 2026-12-26, previous-dose-influenza-covid-2026-12-26.md).
    test('a formulation observation takes only its formulation', () {
      // Moderna 207 and CDC's own Pfizer 208: mRNA (287) only.
      expect(_codes(_cvx, '207'), ['287']);
      expect(_codes(_cvx, '208'), ['287']);
      // Novavax 211 and 313: 288 only.
      expect(_codes(_cvx, '211'), ['288']);
      expect(_codes(_cvx, '313'), ['288']);
      // Unspecified COVID-19 products: 122. Janssen (212): nothing.
      expect(_codes(_cvx, '213'), ['122']);
      expect(_codes(_cvx, '500'), ['122']);
      expect(_codes(_cvx, '212'), isEmpty);
      // Influenza by type: egg-based 192 (CDC's own 150 and 111 moved off
      // 085; nasal 151; high-dose Southern Hemisphere 231), cell-culture
      // 193 (CDC's 153), recombinant 194 (CDC's 155); unknown 085.
      for (final egg in ['150', '111', '151', '168', '231', '333']) {
        expect(_codes(_cvx, egg), ['192'], reason: egg);
      }
      for (final cc in ['153', '320']) {
        expect(_codes(_cvx, cc), ['193'], reason: cc);
      }
      for (final riv in ['155', '185']) {
        expect(_codes(_cvx, riv), ['194'], reason: riv);
      }
      for (final unknown in ['88', '201', '338']) {
        expect(_codes(_cvx, unknown), ['085'], reason: unknown);
      }
      // Recombinant zoster is not live zoster (100); unspecified zoster
      // reaches neither formulation.
      expect(_codes(_cvx, '187'), ['172']);
      expect(_codes(_cvx, '188'), isEmpty);
    });
  });

  group('ICD-10-CM', () {
    test('asplenia is never hepatitis A immunity', () {
      for (final code in ['D73.0', 'Q89.01', 'Z90.81']) {
        expect(_codes(_icd10, code), isNot(contains('018')), reason: code);
      }
    });

    test('chronic kidney disease is never hepatitis B immunity', () {
      expect(_codes(_icd10, 'N18.4'), isNot(contains('019')));
    });

    // NLM maps every SNOMED concept that lands on N18.4 from under CDC's
    // chronic kidney disease codes.
    test('CKD stage 4 is 161', () {
      expect(_codes(_icd10, 'N18.4'), contains('161'));
    });

    // A15.1 is a WHO ICD-10 code, not ICD-10-CM. Until 2026-10-18 the
    // derivation also read NLM's SNOMED to WHO ICD-10 map set, and A15.1
    // asserted 031 tuberculosis in the ICD-10-CM group.
    test('a WHO-only ICD-10 code asserts nothing as ICD-10-CM', () {
      expect(_codes(_icd10, 'A15.1'), isEmpty);
    });

    // NLM writes T80.52X? for "any 7th character"; the chart carries
    // T80.52XA. The expanded code must be in the map. Anaphylaxis after a
    // vaccine is 080, "Adverse reaction to vaccine component".
    test('placeholder 7th characters are expanded to real codes', () {
      expect(_codes(_icd10, 'T80.52XA'), ['080']);
      expect(observationConceptMap[_icd10], contains('T80.52XA'));
      expect(observationConceptMap[_icd10], isNot(contains('T80.52X?')));
    });

    // 080 contraindicates every vaccine. OpenEvidence 2026-10-19: an adverse
    // effect of any kind is not a severe allergy to a vaccine component.
    test('an unspecified vaccine adverse effect is not 080', () {
      expect(_codes(_icd10, 'T50.A95A'), isEmpty);
      expect(_codes(_icd10, 'T50.Z95A'), isEmpty);
    });

    // Some CDC SNOMED codes are broader than the observation they are filed
    // under (observation_map_policy.json broad_codes, 2026-10-21). Before,
    // 400047006 Peripheral vascular disease alone put 586 vessel injuries
    // under 254 chronic cardiovascular disease. A code reached only through
    // a broad code now counts only on a reviewed yes. Each pair below is one
    // code that stopped counting and one that still counts.
    group('a broad CDC code alone asserts nothing', () {
      const cases = <String, ({String no, String yes})>{
        '017': (no: 'J32.8', yes: 'J42'), // chronic sinusitis; bronchitis
        '254': (no: 'S65.009A', yes: 'Q21.3'), // artery injury; tetralogy
        '258': (no: 'L03.021', yes: 'D61.3'), // lymphangitis; aplastic anemia
        '016': (no: 'M48.9', yes: 'I42.9'), // spondylopathy; cardiomyopathy
        '269': (no: 'T86.8401', yes: 'T86.11'), // corneal; kidney transplant
        '080': (no: 'T50.B95A', yes: 'T80.52XA'), // adverse effect; anaphylaxis
      };
      cases.forEach((observation, pair) {
        test(observation, () {
          expect(_codes(_icd10, pair.no), isNot(contains(observation)));
          expect(_codes(_icd10, pair.yes), contains(observation));
        });
      });

      test('venous thrombosis is not chronic cardiovascular disease', () {
        expect(_codes(_icd10, 'I82.211'), isNot(contains('254')));
      });

      // SNOMED files adenosine deaminase deficiency under SCID; OpenEvidence
      // 2026-10-19: unspecified ADA deficiency is not SCID.
      test('unspecified ADA deficiency is not SCID', () {
        expect(_codes(_icd10, 'D81.30'), isNot(contains('013')));
      });

      // OpenEvidence 2026-10-21: other psychoactive substance does not
      // establish an illegal drug.
      test('other psychoactive substance use is not illicit drug use', () {
        expect(_codes(_icd10, 'F19.939'), isNot(contains('040')));
      });

      // OpenEvidence 2026-10-21 (policy question): 254 is the RSV condition,
      // cardiac plus chronic arterial and aortic disease; the pneumococcal
      // "chronic heart disease" wording belongs to 016. Celiac artery
      // compression is external compression, not vessel disease.
      test('chronic arterial disease is 254, external compression is not', () {
        expect(_codes(_icd10, 'I70.0'), contains('254'));
        expect(_codes(_icd10, 'I71.9'), contains('254'));
        expect(_codes(_icd10, 'I77.4'), isNot(contains('254')));
      });
    });

    // OpenEvidence 2026-12-14, chronic heart disease part 2: three codes it
    // moved from no to yes.
    group('OpenEvidence 2026-12-14', () {
      test('pre-existing hypertensive heart disease in pregnancy is 016', () {
        expect(_codes(_icd10, 'O10.319'), contains('016'));
        expect(_codes(_icd10, 'O10.32'), contains('016'));
      });

      test('chronic passive congestion of liver is 016', () {
        expect(_codes(_icd10, 'K76.1'), contains('016'));
      });

      // NLM's SNOMED CT map reaches no concept on E11.3211 or P01.0, so until
      // 2026-12-14 the derivation never saw them. Each went on the review
      // sheet as a candidate that counts only once reviewed yes. OpenEvidence
      // ruled E11.3211 yes on 2026-12-16 (diabetes with retinopathy) and P01.0
      // no under 007 on 2026-12-14 (a newborn-record code; the infant is not
      // pregnant).
      test('a code outside the NLM map counts only as reviewed', () {
        expect(_codes(_icd10, 'E11.3211'), contains('014'));
        expect(_codes(_icd10, 'E11.9'), contains('014'));
        expect(_codes(_icd10, 'P01.0'), isNot(contains('007')));
      });

      // OpenEvidence 2026-12-17, asked about sibling codes it had answered
      // both ways in different conversations, and two rulings Claude
      // disputed: one answer for the whole family, and both rulings reversed.
      test('sibling codes carry one answer', () {
        // C83.0 small cell B-cell lymphoma is lymphoma, not leukemia.
        for (final code in ['C83.01', 'C83.03', 'C83.08']) {
          expect(_codes(_icd10, code), contains('179'), reason: code);
          expect(_codes(_icd10, code), isNot(contains('178')), reason: code);
        }
        // Zoster is the herpes zoster observation, never varicella.
        expect(_codes(_icd10, 'B02.9'), contains('025'));
        expect(_codes(_icd10, 'B02.9'), isNot(contains('024')));
        // Every myelodysplastic syndrome code is cancer.
        expect(_codes(_icd10, 'D46.9'), contains('198'));
        expect(_codes(_icd10, 'D46.0'), contains('198'));
      });

      test('Z79.82 is long-term aspirin therapy; Korsakoff is dementia', () {
        // 034 is otherwise never taken from a code (an aspirin order does
        // not say long-term); Z79.82's title does.
        expect(_codes(_icd10, 'Z79.82'), contains('034'));
        expect(_codes(_icd10, 'F10.26'), contains('202'));
        expect(_codes(_icd10, 'F10.96'), contains('202'));
      });
    });

    // OpenEvidence 2026-10-21 rulings on the broad-code rows that differ
    // from Claude's tentative answers.
    group('OpenEvidence 2026-10-21', () {
      // Types 4a-c and 5 follow coronary revascularization (Thygesen 2018).
      test('other myocardial infarction type is chronic heart disease', () {
        expect(_codes(_icd10, 'I21.A9'), contains('016'));
      });

      test('patent foramen ovale is not chronic cardiovascular disease', () {
        expect(_codes(_icd10, 'Q21.12'), isNot(contains('254')));
      });

      // Cerebrovascular disease has its own CDSi condition.
      test('cerebrovascular syphilis is 206, not 254', () {
        final found = _codes(_icd10, 'A52.04');
        expect(found, contains('206'));
        expect(found, isNot(contains('254')));
      });

      // ACIP files hematologic malignancy under immunocompromise; the code
      // still reaches CDC's cancer observations.
      test('leukemia is not a chronic hematologic disorder', () {
        final found = _codes(_icd10, 'C91.10');
        expect(found, isNot(contains('258')));
        expect(found, containsAll(<String>['178', '198']));
      });

      test('iron deficiency is not a chronic hematologic disorder', () {
        expect(_codes(_icd10, 'D50.1'), isNot(contains('258')));
      });

      // CDC names most DiGeorge syndrome as a partial defect; a complete
      // defect needs immunologic evidence the code does not carry.
      test('DiGeorge syndrome is a partial T-lymphocyte defect', () {
        expect(_codes(_icd10, 'D82.1'), contains('148'));
      });

      // CDC lists 77128003 under both 147 and 148: the concept can be
      // either, but the code alone is not a complete defect.
      test('SNOMED DiGeorge sequence is partial, not complete', () {
        final found = _codes(_snomed, '77128003');
        expect(found, contains('148'));
        expect(found, isNot(contains('147')));
      });

      // The three transplant conditions are nested: stem cell -> 004 + 269,
      // solid organ -> 157 + 269, unspecified or other tissue -> 269 only;
      // skin, bone and corneal grafts need no lasting immunosuppression.
      // Every billable T86 and Z94 code in ICD-10-CM (UMLS 2025AB).
      test(
        'every transplant code reaches exactly its transplant conditions',
        () {
          const stemCell = {'004', '269'};
          const solidOrgan = {'157', '269'};
          const transplantOnly = {'269'};
          const none = <String>{};
          final expected = <String, Set<String>>{
            for (final c in [
              'T86.00', 'T86.01', 'T86.02', 'T86.03', 'T86.09', 'T86.5', //
              'Z94.81', 'Z94.84',
            ])
              c: stemCell,
            for (final c in [
              'T86.10', 'T86.11', 'T86.12', 'T86.13', 'T86.19', 'Z94.0', //
              'T86.20', 'T86.21', 'T86.22', 'T86.23', 'T86.290', 'T86.298',
              'Z94.1', 'T86.30', 'T86.31', 'T86.32', 'T86.33', 'T86.39',
              'Z94.3', 'T86.40', 'T86.41', 'T86.42', 'T86.43', 'T86.49',
              'Z94.4', 'T86.810', 'T86.811', 'T86.812', 'T86.818', 'T86.819',
              'Z94.2', 'T86.850', 'T86.851', 'T86.852', 'T86.858', 'T86.859',
              'Z94.82', 'Z94.83',
            ])
              c: solidOrgan,
            for (final c in [
              'T86.890',
              'T86.891',
              'T86.892',
              'T86.898',
              'T86.899',
              'Z94.89', //
              'T86.90', 'T86.91', 'T86.92', 'T86.93', 'T86.99', 'Z94.9',
            ])
              c: transplantOnly,
            for (final c in [
              'T86.820', 'T86.821', 'T86.822', 'T86.828', 'T86.829', 'Z94.5', //
              'T86.830', 'T86.831', 'T86.832', 'T86.838', 'T86.839', 'Z94.6',
              'T86.8401', 'T86.8402', 'T86.8403', 'T86.8409', 'T86.8411',
              'T86.8412', 'T86.8413', 'T86.8419', 'T86.8421', 'T86.8422',
              'T86.8423', 'T86.8429', 'T86.8481', 'T86.8482', 'T86.8483',
              'T86.8489', 'T86.8491', 'T86.8492', 'T86.8493', 'T86.8499',
              'Z94.7',
            ])
              c: none,
          };
          expect(expected, hasLength(91));
          for (final MapEntry(key: code, value: want) in expected.entries) {
            final found = _codes(
              _icd10,
              code,
            ).where(const {'004', '157', '269'}.contains).toSet();
            expect(found, want, reason: code);
          }
        },
      );
    });

    // OpenEvidence 2026-10-20: ACIP's chronic renal failure is stage 4-5
    // or ESRD; an unstaged CKD code is chronic kidney disease only.
    test('unstaged CKD is 161, not chronic renal failure', () {
      for (final code in ['I12.9', 'N18.9']) {
        final found = _codes(_icd10, code);
        expect(found, contains('161'), reason: code);
        expect(found, isNot(contains('066')), reason: code);
      }
    });

    // OpenEvidence 2026-10-20: the DTaP/Tdap precaution holds until the
    // encephalopathy is documented static (Liang 2018, MMWR RR 67(2)).
    test('unspecified encephalopathy is 076 until shown static', () {
      for (final code in ['G93.40', 'G93.49', 'P91.811']) {
        expect(_codes(_icd10, code), contains('076'), reason: code);
      }
      expect(_codes(_icd10, 'P91.819'), isNot(contains('076')));
    });

    test('HIV disease is never travel, Ebola work or perinatal HIV', () {
      final found = _codes(_icd10, 'B20');
      for (final wrong in ['026', '142', '183']) {
        expect(found, isNot(contains(wrong)), reason: wrong);
      }
    });
  });

  group('laboratory results', () {
    Set<(String, String)> results(String loinc, String status, String i) =>
        resultsOfObservation(_lab(loinc, status, i));

    test('a positive hepatitis B surface antibody is 019, not 024', () {
      final found = _codes(
        _loinc,
        '16935-9',
        results: results('16935-9', 'final', 'POS'),
      );
      expect(found, ['019']);
    });

    test('a positive hepatitis A IgG is 018, not 025', () {
      final found = _codes(
        _loinc,
        '32018-4',
        results: results('32018-4', 'final', 'POS'),
      );
      expect(found, ['018']);
    });

    test('a negative measles IgG is not immunity', () {
      expect(
        _codes(_loinc, '7962-4', results: results('7962-4', 'final', 'NEG')),
        isEmpty,
      );
    });

    test('a measles IgG with no result is not immunity', () {
      expect(_codes(_loinc, '7962-4'), isEmpty);
    });

    // R4B observation-status: preliminary may be incomplete or unverified.
    test('a preliminary positive is not yet immunity', () {
      expect(
        _codes(
          _loinc,
          '7962-4',
          results: results('7962-4', 'preliminary', 'POS'),
        ),
        isEmpty,
      );
    });

    // v3 ObservationInterpretation RR is Reactive, a presence finding.
    test('a reactive rubella IgG is immunity', () {
      expect(
        _codes(_loinc, '8014-3', results: results('8014-3', 'final', 'RR')),
        ['022'],
      );
    });
  });

  group('medications', () {
    // CDC's 033 is influenza antivirals; acyclovir treats herpes viruses.
    test('acyclovir is not an influenza antiviral', () {
      expect(_codes(_rxnorm, '281'), isEmpty);
    });

    // 033 needs the date: "within the previous 48 hours".
    test('oseltamivir alone does not assert 033', () {
      expect(_codes(_snomed, '412261005'), isEmpty);
    });
  });

  // CDC-REPORT.md finding 9: 21 of CDC's 277 SNOMED values in 4.66-508 are
  // retired, so a chart coded today carries the concept that replaced them.
  // Replacements are SNOMED's own historical associations
  // (cicada_generator/results/snomed_history.tsv) or the reviewed decision in
  // observation_map_policy.json retired_snomed.
  group('what replaces a retired CDC code', () {
    // 300916003 Latex allergy, POSSIBLY EQUIVALENT TO 1003755004.
    test('current latex allergy is 104', () {
      expect(_codes(_snomed, '1003755004'), contains('104'));
    });

    // 53438000, POSSIBLY EQUIVALENT TO 1287742003 Radiotherapy.
    test('radiotherapy is 159', () {
      expect(_codes(_snomed, '1287742003'), contains('159'));
    });

    // 429311000124103, SAME AS 1303851004.
    test('current HPV vaccine reaction is 090', () {
      expect(_codes(_snomed, '1303851004'), contains('090'));
    });

    // 451291000124104 REPLACED BY 801201000124105, the recombinant
    // glycoprotein E vaccine only: 172, never live zoster's 100.
    test('recombinant zoster vaccine reaction is 172 and not 100', () {
      final found = _codes(_snomed, '801201000124105');
      expect(found, contains('172'));
      expect(found, isNot(contains('100')));
    });

    // 46177005 End-stage renal disease REPLACED BY 433146000 (Ontoserver,
    // 2026-11-30 release; retired after UMLS 2025AB).
    test('chronic kidney disease stage 5 is 114', () {
      expect(_codes(_snomed, '433146000'), contains('114'));
    });

    // 422608009's third association, 786919007 Sexually assaultive
    // behaviour, is the person committing it.
    test('sexually assaultive behaviour is not 169', () {
      expect(_codes(_snomed, '786919007'), isNot(contains('169')));
      expect(_codes(_snomed, '56890008'), contains('169'));
    });

    // 12271241000119109's associations are gender identities, not
    // transgender.
    test('identifies as female gender is not 075', () {
      expect(_codes(_snomed, '446141000124107'), isNot(contains('075')));
      expect(_codes(_snomed, '1384187000'), contains('075'));
    });

    // The retired code stays: older charts carry it.
    test('the retired code itself still matches', () {
      expect(_codes(_snomed, '300916003'), contains('104'));
    });
  });

  // SNOMED subtypes match through snomed_closure.dart, rebuilt from the map's
  // asserting codes by cicada_generator/tool/build_snomed_closure.py. Before
  // 2026-11-29 it had no generator and was last built 2026-09-03.
  group('SNOMED subtypes', () {
    // 65147003 Twin pregnancy is a Multiple pregnancy, a Pregnancy (77386006).
    test('twin pregnancy is 007', () {
      expect(_codes(_snomed, '65147003'), contains('007'));
    });

    // Under 1287742003 Radiotherapy, which replaces CDC's retired 53438000
    // and is a broad code for 159, so its subtypes count only as
    // SNOMED-SUBTYPE-REVIEW.tsv decides them. OpenEvidence 2026-12-12:
    // brachytherapy yes; intracoronary brachytherapy (in-stent restenosis,
    // not neoplasm) no.
    test('brachytherapy is 159 once decided yes', () {
      expect(_codes(_snomed, '152198000'), contains('159'));
    });

    test('intracoronary brachytherapy, decided no, is not 159', () {
      expect(_codes(_snomed, '431667009'), isNot(contains('159')));
    });

    // OpenEvidence 2026-12-12, policy question: clonal myeloid neoplasms
    // are chronic disorders of blood-cell production, and CDC does not name
    // them as immunocompromising regardless of treatment, so they are 258.
    test('polycythemia vera is a chronic hematologic disorder', () {
      expect(_codes(_snomed, '109992005'), contains('258'));
      expect(_codes(_icd10, 'D45'), contains('258'));
    });

    test('myelodysplastic syndrome with excess blasts is 258', () {
      expect(_codes(_icd10, 'D46.20'), contains('258'));
    });

    // OpenEvidence 2026-12-12 follow-up: the chronic myeloid leukemias are
    // myeloproliferative or overlap neoplasms (WHO 5th ed.) and CDC does not
    // name them as immunocompromising regardless of treatment.
    test('chronic myeloid leukemia is a chronic hematologic disorder', () {
      expect(_codes(_snomed, '92818009'), contains('258'));
      expect(_codes(_icd10, 'C92.10'), contains('258'));
    });

    test('primary myelofibrosis (D47.4) is 258', () {
      expect(_codes(_icd10, 'D47.4'), contains('258'));
    });

    // OpenEvidence 2026-12-12: CDC names amyotrophic lateral sclerosis and
    // muscular dystrophy as examples of 260 with no qualifier, and lists
    // only the respiratory consequence codes; the diagnosis counts alone.
    test('amyotrophic lateral sclerosis is 260', () {
      expect(_codes(_snomed, '86044005'), contains('260'));
      expect(_codes(_icd10, 'G12.21'), contains('260'));
    });

    test('Duchenne muscular dystrophy is 260', () {
      expect(_codes(_icd10, 'G71.01'), contains('260'));
    });

    test('oculopharyngeal muscular dystrophy is 260', () {
      expect(_codes(_snomed, '77097004'), contains('260'));
    });

    // OpenEvidence 2026-12-12: CDC lists no SNOMED code for 209.
    test('TTS after an adenovirus-vector COVID-19 vaccine is 209', () {
      expect(_codes(_snomed, '1340018008'), contains('209'));
    });

    test('VITT is 209', () {
      expect(_codes(_snomed, '1156746003'), contains('209'));
    });

    // A subtype reached only through a broad CDC code asserts nothing until
    // SNOMED-SUBTYPE-REVIEW.tsv decides it yes (write_snomed_closure.py), as
    // for the ICD-10-CM rows. OpenEvidence 2026-10-21 ruled lymphoid and
    // acute malignancy is not 258 and venous disease is not 254.
    test("Hodgkin's disease is not a chronic hematologic disorder", () {
      expect(_codes(_snomed, '93493001'), isNot(contains('258')));
    });

    test('fever after a vaccine is not a vaccine-component allergy', () {
      expect(_codes(_snomed, '123471000119103'), isNot(contains('080')));
    });

    test(
      'chronic deep vein thrombosis is not chronic cardiovascular disease',
      () {
        expect(_codes(_snomed, '15760351000119105'), isNot(contains('254')));
      },
    );

    // 363346000 Malignant neoplastic disease is CDC's code for 198 Cancer.
    // The 2026-09-03 closure held none of its descendants.
    test('a specific malignancy is 198', () {
      expect(_codes(_snomed, '93210001'), contains('198'));
    });

    // 111411000119103 sat under 46177005 End-stage renal disease, retired in
    // 2026; older charts carry it. Its subtypes come from UMLS 2025AB.
    test('ESRD due to hypertension is still 114', () {
      expect(_codes(_snomed, '111411000119103'), contains('114'));
    });
  });

  // 1287742003 Radiotherapy is a broad code for 159
  // (observation_map_policy.json broad_codes): through UMLS's links from
  // disorders due to it, it reached sunburn and light eruptions.
  test('sunburn is not 159', () {
    expect(_codes(_icd10, 'L55.0'), isNot(contains('159')));
  });

  // OpenEvidence, 2026-11-29 (CROSSWALK-REVIEW.tsv 'decided by').
  group('OpenEvidence rulings, 2026-11-29', () {
    test('transsexualism is 075', () {
      expect(_codes(_icd10, 'F64.0'), contains('075'));
    });

    // ACIP's radiation rules cover therapy current or within about 3 months.
    test('acute radiodermatitis is 159, chronic is not', () {
      expect(_codes(_icd10, 'L58.0'), contains('159'));
      expect(_codes(_icd10, 'L58.1'), isNot(contains('159')));
    });

    // Names no product and no severity.
    test(
      'a reaction to any varicella-zoster vaccine is neither 100 nor 172',
      () {
        expect(_codes(_snomed, '1303852006'), isNot(contains('100')));
        expect(_codes(_snomed, '1303852006'), isNot(contains('172')));
      },
    );
  });

  test('a code the map does not hold asserts nothing', () {
    expect(_codes(_icd10, 'S52.501A'), isEmpty);
    expect(_codes('http://example.org/unknown', '160'), isEmpty);
  });

  test('a direct CDSi observation code still passes through', () {
    expect(
      _codes(
        'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
        '160',
      ),
      ['160'],
    );
  });

  test('WHO mode reads the reviewed map and its own codes, and asserts only '
      'observations the WHO schedule lists', () {
    setForecastMode(ForecastMode.who);
    addTearDown(() => setForecastMode(ForecastMode.cdc));
    expect(_codes(_snomed, '77386006'), contains('007'));
    expect(_codes(_snomed, '62479008'), contains('1072'));
    // 161152002 is "Social problem". Until 2027-01-01 this test asserted that
    // it meant living in a meningitis belt (WHO-DATA-AUDIT.md, row 3).
    expect(_codes(_snomed, '161152002'), isEmpty);
    final listed = {
      for (final o in whoScheduleSupportingData.observations!.observation!)
        o.observationCode,
    };
    expect(listed, containsAll(_codes(_icd10, 'B20')));
  });
}
