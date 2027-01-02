import 'package:cicada/cicada.dart';

final AntigenSupportingData whoRabies = AntigenSupportingData.fromJson({
  'targetDisease': 'Rabies',
  'vaccineGroup': 'Rabies',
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
              'WER 2018;93(16): give an alternative rabies vaccine '
              'product; no contraindication after an exposure',
        },
        {
          'observationCode': '113',
          'observationTitle':
              'Severe allergic reaction after previous dose of Rabies',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Rabies vaccine.',
          'contraindicationGuidance':
              'WER 2018;93(16): give an alternative rabies vaccine '
              'product; no contraindication after an exposure',
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Rabies pre-exposure 2-dose series',
      'targetDisease': 'Rabies',
      'vaccineGroup': 'Rabies',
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
            'text': 'High risk of rabies exposure',
            'code': '1015',
          },
        },
        {
          'observationCode': {'text': 'Rabies researchers', 'code': '053'},
        },
        {
          'observationCode': {
            'text': 'Veterinarians and their staff',
            'code': '060',
          },
        },
        {
          'observationCode': {'text': 'Animal handlers', 'code': '061'},
        },
        {
          'observationCode': {
            'text':
                'Persons whose activities bring them into frequent contact '
                'with rabies virus or potentially rabid animals',
            'code': '062',
          },
        },
        {
          'observationCode': {
            'text': 'Persons working in rabies vaccine production facilities',
            'code': '217',
          },
        },
        {
          'observationCode': {
            'text':
                'Persons performing testing for rabies in diagnostic '
                'laboratories',
            'code': '218',
          },
        },
        {
          'observationCode': {
            'text': 'Persons who frequently handle bats',
            'code': '219',
          },
        },
        {
          'observationCode': {
            'text':
                'Persons who frequently enter high-density bat environments',
            'code': '221',
          },
        },
      ],
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'preferableVaccine': [
            {
              'vaccineType': 'Rabies - IM Diploid cell culture',
              'cvx': '175',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Rabies - IM fibroblast culture',
              'cvx': '176',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'rabies, intradermal injection',
              'cvx': '40',
              'forecastVaccineType': 'N',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'Rabies, intramuscular injection', 'cvx': '18'},
            {'vaccineType': 'rabies, intradermal injection', 'cvx': '40'},
            {'vaccineType': 'Rabies, unspecified formulation', 'cvx': '90'},
            {'vaccineType': 'Rabies - IM Diploid cell culture', 'cvx': '175'},
            {'vaccineType': 'Rabies - IM fibroblast culture', 'cvx': '176'},
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '7 days',
              'minInt': '7 days',
              'earliestRecInt': '7 days',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Rabies - IM Diploid cell culture',
              'cvx': '175',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Rabies - IM fibroblast culture',
              'cvx': '176',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'rabies, intradermal injection',
              'cvx': '40',
              'forecastVaccineType': 'N',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'Rabies, intramuscular injection', 'cvx': '18'},
            {'vaccineType': 'rabies, intradermal injection', 'cvx': '40'},
            {'vaccineType': 'Rabies, unspecified formulation', 'cvx': '90'},
            {'vaccineType': 'Rabies - IM Diploid cell culture', 'cvx': '175'},
            {'vaccineType': 'Rabies - IM fibroblast culture', 'cvx': '176'},
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
