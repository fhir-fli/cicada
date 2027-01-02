import 'package:cicada/cicada.dart';

final AntigenSupportingData whoPneumococcal = AntigenSupportingData.fromJson({
  'targetDisease': 'Pneumococcal',
  'vaccineGroup': 'PCV',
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
              'WHO Immunization in practice (2025), Table 1.14',
        },
        {
          'observationCode': '094',
          'observationTitle':
              'Severe allergic reaction after previous dose of Pneumococcal',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Pneumococcal vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.14',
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
              'WHO position paper, WER 2025;100(39): CRM197 or diphtheria '
              'toxoid carrier',
          'contraindicatedVaccine': [
            {'vaccineType': 'Pneumococcal conjugate PCV 13', 'cvx': '133'},
            {'vaccineType': 'pneumococcal conjugate PCV10', 'cvx': '177'},
            {'vaccineType': 'Pneumococcal conjugate PCV 15', 'cvx': '215'},
            {'vaccineType': 'Pneumococcal conjugate PCV 20', 'cvx': '216'},
            {
              'vaccineType': 'Pneumococcal Conjugate, unspecified formulation',
              'cvx': '152',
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
              'WHO position paper, WER 2025;100(39): one PCV10 has a '
              'tetanus toxoid carrier',
          'contraindicatedVaccine': [
            {'vaccineType': 'pneumococcal conjugate PCV10', 'cvx': '177'},
            {
              'vaccineType': 'Pneumococcal Conjugate, unspecified formulation',
              'cvx': '152',
            },
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Pneumococcal 2+1 series',
      'targetDisease': 'Pneumococcal',
      'vaccineGroup': 'PCV',
      'seriesType': 'Standard',
      'selectSeries': {
        'defaultSeries': 'Yes',
        'productPath': 'No',
        'seriesGroupName': 'Standard',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '1',
      },
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '6 weeks',
              'minAge': '6 weeks',
              'earliestRecAge': '6 weeks',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal Conjugate, unspecified formulation',
              'cvx': '152',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 20',
              'cvx': '216',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'age': [
            {
              'absMinAge': '14 weeks',
              'minAge': '14 weeks',
              'earliestRecAge': '14 weeks',
            },
          ],
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '4 weeks',
              'minInt': '8 weeks',
              'earliestRecInt': '8 weeks',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal Conjugate, unspecified formulation',
              'cvx': '152',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 20',
              'cvx': '216',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 3',
          'age': [
            {
              'absMinAge': '9 months',
              'minAge': '9 months',
              'earliestRecAge': '9 months',
              'latestRecAge': '18 months',
            },
          ],
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '4 weeks',
              'minInt': '4 months',
              'earliestRecInt': '4 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal Conjugate, unspecified formulation',
              'cvx': '152',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 20',
              'cvx': '216',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO Pneumococcal 3+0 series',
      'targetDisease': 'Pneumococcal',
      'vaccineGroup': 'PCV',
      'seriesType': 'Standard',
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'Standard',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '2',
      },
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '6 weeks',
              'minAge': '6 weeks',
              'earliestRecAge': '6 weeks',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal Conjugate, unspecified formulation',
              'cvx': '152',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 20',
              'cvx': '216',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'age': [
            {
              'absMinAge': '10 weeks',
              'minAge': '10 weeks',
              'earliestRecAge': '10 weeks',
            },
          ],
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
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal Conjugate, unspecified formulation',
              'cvx': '152',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 20',
              'cvx': '216',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 3',
          'age': [
            {
              'absMinAge': '14 weeks',
              'minAge': '14 weeks',
              'earliestRecAge': '14 weeks',
            },
          ],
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
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Pneumococcal conjugate PCV 13',
              'cvx': '133',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal Conjugate, unspecified formulation',
              'cvx': '152',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 15',
              'cvx': '215',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'pneumococcal conjugate PCV10',
              'cvx': '177',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Pneumococcal conjugate PCV 20',
              'cvx': '216',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
