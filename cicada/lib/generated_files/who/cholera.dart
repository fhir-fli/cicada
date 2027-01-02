import 'package:cicada/cicada.dart';

final AntigenSupportingData whoCholera = AntigenSupportingData.fromJson({
  'targetDisease': 'Cholera',
  'vaccineGroup': 'Cholera',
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
              'WHO Immunization in practice (2025), Table 1.1',
        },
        {
          'observationCode': '119',
          'observationTitle':
              'Severe allergic reaction after previous dose of cholera',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of cholera vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.1',
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Cholera single-dose series',
      'targetDisease': 'Cholera',
      'vaccineGroup': 'Cholera',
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
            'text': 'Lives in or traveling to cholera endemic/outbreak area',
            'code': '1013',
          },
        },
      ],
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '1 year',
              'minAge': '1 year',
              'earliestRecAge': '1 year',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'cholera, BivWC',
              'cvx': '173',
              'beginAge': '1 year',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'cholera, BivWC',
              'cvx': '173',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'cholera, unspecified formulation',
              'cvx': '26',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'cholera, WC-rBS',
              'cvx': '172',
              'beginAge': '6 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO Cholera oral 2-dose series',
      'targetDisease': 'Cholera',
      'vaccineGroup': 'Cholera',
      'seriesType': 'Risk',
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'Increased Risk',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '2',
      },
      'indication': [
        {
          'observationCode': {
            'text': 'Lives in or traveling to cholera endemic/outbreak area',
            'code': '1013',
          },
        },
      ],
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '1 year',
              'minAge': '1 year',
              'earliestRecAge': '1 year',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'cholera, BivWC',
              'cvx': '173',
              'beginAge': '1 year',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'cholera, BivWC',
              'cvx': '173',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'cholera, unspecified formulation',
              'cvx': '26',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'cholera, WC-rBS',
              'cvx': '172',
              'beginAge': '6 years',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '2 weeks',
              'minInt': '2 weeks',
              'earliestRecInt': '2 weeks',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'cholera, BivWC',
              'cvx': '173',
              'beginAge': '1 year',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'cholera, BivWC',
              'cvx': '173',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'cholera, unspecified formulation',
              'cvx': '26',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'cholera, WC-rBS',
              'cvx': '172',
              'beginAge': '6 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
