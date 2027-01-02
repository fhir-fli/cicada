import 'package:cicada/cicada.dart';

final AntigenSupportingData whoMeningococcal = AntigenSupportingData.fromJson({
  'targetDisease': 'Meningococcal',
  'vaccineGroup': 'Meningococcal',
  'contraindications': {
    'vaccineGroup': {
      'contraindication': [
        {
          'observationCode': '080',
          'observationTitle': 'Adverse reaction to vaccine component',
          'contraindicationText':
              'Do not vaccinate if the patient has had an adverse reaction '
              'to a vaccine component.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.11',
        },
        {
          'observationCode': '095',
          'observationTitle':
              'Severe allergic reaction after previous dose of Meningococcal',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Meningococcal vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.11',
        },
      ],
    },
    'vaccine': {
      'contraindication': [
        {
          'observationCode': '117',
          'observationTitle': 'Severe allergic reaction to diphtheria toxoid',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to diphtheria toxoid.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.11',
          'contraindicatedVaccine': [
            {'vaccineType': 'meningococcal MCV4P', 'cvx': '114'},
            {'vaccineType': 'Meningococcal MCV4O', 'cvx': '136'},
            {
              'vaccineType':
                  'Meningococcal oligosaccharide (MenACWY), (MenB), PF',
              'cvx': '328',
            },
            {
              'vaccineType': 'meningococcal, unspecified formulation',
              'cvx': '108',
            },
            {
              'vaccineType': 'meningococcal MCV4, unspecified formulation',
              'cvx': '147',
            },
          ],
        },
        {
          'observationCode': '118',
          'observationTitle': 'Severe allergic reaction to tetanus toxoid',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to tetanus toxoid.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.11',
          'contraindicatedVaccine': [
            {
              'vaccineType':
                  'Meningococcal Polysaccharide groups A, C, Y, W-135 TT '
                  'Conjugate',
              'cvx': '203',
            },
            {
              'vaccineType':
                  'meningococcal polysaccharide (MenACWY-TT conjugate), '
                  '(MenB), PF',
              'cvx': '316',
            },
            {
              'vaccineType': 'meningococcal, unspecified formulation',
              'cvx': '108',
            },
            {
              'vaccineType': 'meningococcal MCV4, unspecified formulation',
              'cvx': '147',
            },
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Meningococcal conjugate 1-dose series',
      'targetDisease': 'Meningococcal',
      'vaccineGroup': 'Meningococcal',
      'seriesType': 'Risk',
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'Increased Risk',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '1',
      },
      'indication': [
        {
          'observationCode': {
            'text': 'Lives in meningitis belt',
            'code': '1010',
          },
        },
      ],
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '9 months',
              'minAge': '9 months',
              'earliestRecAge': '9 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Meningococcal MCV4O',
              'cvx': '136',
              'beginAge': '9 months',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType':
                  'Meningococcal Polysaccharide groups A, C, Y, W-135 TT '
                  'Conjugate',
              'cvx': '203',
              'beginAge': '9 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'meningococcal, unspecified formulation',
              'cvx': '108',
              'beginAge': '9 months',
            },
            {
              'vaccineType': 'meningococcal MCV4P',
              'cvx': '114',
              'beginAge': '9 months',
            },
            {
              'vaccineType': 'Meningococcal MCV4O',
              'cvx': '136',
              'beginAge': '2 months',
            },
            {
              'vaccineType': 'meningococcal MCV4, unspecified formulation',
              'cvx': '147',
              'beginAge': '9 months',
            },
            {
              'vaccineType':
                  'Meningococcal Polysaccharide groups A, C, Y, W-135 TT '
                  'Conjugate',
              'cvx': '203',
              'beginAge': '9 months',
            },
            {
              'vaccineType':
                  'meningococcal polysaccharide (MenACWY-TT conjugate), '
                  '(MenB), PF',
              'cvx': '316',
              'beginAge': '9 months',
            },
            {
              'vaccineType':
                  'Meningococcal oligosaccharide (MenACWY), (MenB), PF',
              'cvx': '328',
              'beginAge': '9 months',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
