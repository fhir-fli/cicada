import 'package:cicada/cicada.dart';

final AntigenSupportingData
whoJapaneseEncephalitis = AntigenSupportingData.fromJson({
  'targetDisease': 'Japanese Encephalitis',
  'vaccineGroup': 'JE',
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
              'WHO Immunization in practice (2025), Table 1.6',
        },
        {
          'observationCode': '082',
          'observationTitle':
              'Severe allergic reaction after previous dose of Japanese '
              'Encephalitis',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Japanese Encephalitis '
              'vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.6',
        },
      ],
    },
    'vaccine': {
      'contraindication': [
        {
          'observationCode': '115',
          'observationTitle': 'Severe allergic reaction to protamine sulfate',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to protamine sulfate.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.6',
          'contraindicatedVaccine': [
            {'vaccineType': 'Japanese Encephalitis, VC', 'cvx': '134'},
            {'vaccineType': 'Japanese encephalitis SC', 'cvx': '39'},
            {
              'vaccineType': 'Japanese Encephalitis, unspecified formulation',
              'cvx': '129',
            },
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO JE 2-dose series (inactivated)',
      'targetDisease': 'Japanese Encephalitis',
      'vaccineGroup': 'JE',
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
            'text': 'Lives in or traveling to JE endemic area',
            'code': '1011',
          },
        },
      ],
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '6 months',
              'minAge': '6 months',
              'earliestRecAge': '6 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Japanese Encephalitis, VC',
              'cvx': '134',
              'beginAge': '6 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Japanese Encephalitis, VC',
              'cvx': '134',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Japanese encephalitis SC',
              'cvx': '39',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Japanese Encephalitis, unspecified formulation',
              'cvx': '129',
              'beginAge': '6 months',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '4 weeks',
              'minInt': '4 weeks',
              'earliestRecInt': '4 weeks',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Japanese Encephalitis, VC',
              'cvx': '134',
              'beginAge': '6 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Japanese Encephalitis, VC',
              'cvx': '134',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Japanese encephalitis SC',
              'cvx': '39',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Japanese Encephalitis, unspecified formulation',
              'cvx': '129',
              'beginAge': '6 months',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
