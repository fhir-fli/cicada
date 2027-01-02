import 'package:cicada/cicada.dart';

final AntigenSupportingData whoHpv = AntigenSupportingData.fromJson({
  'targetDisease': 'HPV',
  'vaccineGroup': 'HPV',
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
              'WHO Immunization in practice (2025), Table 1.5',
        },
        {
          'observationCode': '090',
          'observationTitle':
              'Severe allergic reaction after previous dose of HPV',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of HPV vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.5',
        },
        {
          'observationCode': '007',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient is pregnant.',
          'contraindicationGuidance': 'WHO position paper, WER 2022;97(50)',
        },
        {
          'observationCode': '1023',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient has: Pregnant.',
          'contraindicationGuidance': 'WHO position paper, WER 2022;97(50)',
        },
      ],
    },
    'vaccine': {
      'contraindication': [
        {
          'observationCode': '110',
          'observationTitle': 'Hypersensitivity to yeast',
          'contraindicationText':
              'Do not vaccinate if the patient has a hypersensitivity to '
              'yeast.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Module 5 section 3.2 '
              '(any ingredient); yeast-made products as in CDSi, CVX 118 '
              'is not',
          'contraindicatedVaccine': [
            {'vaccineType': 'HPV, quadrivalent', 'cvx': '62'},
            {'vaccineType': 'HPV9', 'cvx': '165'},
            {'vaccineType': 'HPV, unspecified formulation', 'cvx': '137'},
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO HPV 1-dose series',
      'targetDisease': 'HPV',
      'vaccineGroup': 'HPV',
      'seriesType': 'Standard',
      'equivalentSeriesGroups': '3',
      'requiredGender': ['Female'],
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'Standard',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '1',
        'minAgeToStart': '9 years',
        'maxAgeToStart': '20 years',
      },
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '9 years',
              'minAge': '9 years',
              'earliestRecAge': '9 years',
              'latestRecAge': '14 years',
              'maxAge': '20 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'HPV9',
              'cvx': '165',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'HPV9', 'cvx': '165', 'beginAge': '9 years'},
            {
              'vaccineType': 'HPV, quadrivalent',
              'cvx': '62',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, unspecified formulation',
              'cvx': '137',
              'beginAge': '9 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO HPV 2-dose series (>=21y)',
      'targetDisease': 'HPV',
      'vaccineGroup': 'HPV',
      'seriesType': 'Standard',
      'equivalentSeriesGroups': '3',
      'requiredGender': ['Female'],
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'Standard',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '2',
        'minAgeToStart': '21 years',
      },
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '9 years',
              'minAge': '21 years',
              'earliestRecAge': '21 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'HPV9',
              'cvx': '165',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'HPV9', 'cvx': '165', 'beginAge': '9 years'},
            {
              'vaccineType': 'HPV, quadrivalent',
              'cvx': '62',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, unspecified formulation',
              'cvx': '137',
              'beginAge': '9 years',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '5 months',
              'minInt': '6 months',
              'earliestRecInt': '6 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'HPV9',
              'cvx': '165',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'HPV9', 'cvx': '165', 'beginAge': '9 years'},
            {
              'vaccineType': 'HPV, quadrivalent',
              'cvx': '62',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, unspecified formulation',
              'cvx': '137',
              'beginAge': '9 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO HPV 3-dose series (immunocompromised)',
      'targetDisease': 'HPV',
      'vaccineGroup': 'HPV',
      'seriesType': 'Risk',
      'requiredGender': ['Female'],
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'Immunocompromised',
        'seriesGroup': '3',
        'seriesPriority': 'A',
        'seriesPreference': '1',
        'minAgeToStart': '9 years',
      },
      'indication': [
        {
          'observationCode': {
            'text': 'Immunocompromised individual',
            'code': '1022',
          },
        },
        {
          'observationCode': {'text': 'Immunocompromised', 'code': '003'},
        },
        {
          'observationCode': {
            'text': 'Severe Combined Immunodeficiency [SCID]',
            'code': '013',
          },
        },
        {
          'observationCode': {
            'text': 'B-lymphocyte [humoral] - Severe antibody deficiencies',
            'code': '145',
          },
        },
        {
          'observationCode': {
            'text':
                'T-lymphocyte [cell-mediated and humoral] - Complete defects',
            'code': '147',
          },
        },
        {
          'observationCode': {
            'text':
                'T-lymphocyte [cell-mediated and humoral] - Partial defects',
            'code': '148',
          },
        },
        {
          'observationCode': {
            'text':
                'T-lymphocyte [cell-mediated and humoral] - '
                'interferon-gamma or interferon-alpha deficiencies',
            'code': '150',
          },
        },
        {
          'observationCode': {
            'text':
                'Phagocytic function - Leukocyte adhesion defect, and '
                'myeloperoxidase deficiency',
            'code': '153',
          },
        },
        {
          'observationCode': {
            'text': 'HIV/AIDS - severely immunocompromised',
            'code': '154',
          },
        },
        {
          'observationCode': {
            'text': 'Generalized malignant neoplasm',
            'code': '156',
          },
        },
        {
          'observationCode': {
            'text': 'Solid organ transplantation',
            'code': '157',
          },
        },
        {
          'observationCode': {
            'text': 'Immunosuppressive therapy',
            'code': '158',
          },
        },
        {
          'observationCode': {'text': 'Radiation therapy', 'code': '159'},
        },
        {
          'observationCode': {'text': 'Chemotherapy', 'code': '168'},
        },
        {
          'observationCode': {
            'text': 'Active treatment for hematologic malignancies',
            'code': '190',
          },
        },
        {
          'observationCode': {'text': 'Severe immunocompromise', 'code': '246'},
        },
        {
          'observationCode': {
            'text': 'HIV/AIDS - not severely immunocompromised',
            'code': '155',
          },
        },
        {
          'observationCode': {'text': 'HIV Infection', 'code': '186'},
        },
        {
          'observationCode': {
            'text': 'Recipient of a hematopoietic stem cell transplant',
            'code': '004',
          },
        },
        {
          'observationCode': {
            'text': 'Iatrogenic Immunosuppression',
            'code': '216',
          },
        },
        {
          'observationCode': {
            'text': 'Symptomatic HIV infection or AIDS',
            'code': '1072',
          },
        },
        {
          'observationCode': {
            'text':
                'Current leukemia, lymphoma, myeloma, other blood cancer '
                'or metastatic cancer',
            'code': '1073',
          },
        },
        {
          'observationCode': {
            'text':
                'Immunodeficiency other than a mild antibody, complement '
                'or phagocyte defect',
            'code': '1074',
          },
        },
        {
          'observationCode': {
            'text':
                'Primary immunodeficiency short of severe (mild antibody, '
                'complement, phagocyte, interferon-gamma axis)',
            'code': '1076',
          },
        },
      ],
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '9 years',
              'minAge': '9 years',
              'earliestRecAge': '9 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'HPV9',
              'cvx': '165',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'HPV9', 'cvx': '165', 'beginAge': '9 years'},
            {
              'vaccineType': 'HPV, quadrivalent',
              'cvx': '62',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, unspecified formulation',
              'cvx': '137',
              'beginAge': '9 years',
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
              'earliestRecInt': '2 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'HPV9',
              'cvx': '165',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'HPV9', 'cvx': '165', 'beginAge': '9 years'},
            {
              'vaccineType': 'HPV, quadrivalent',
              'cvx': '62',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, unspecified formulation',
              'cvx': '137',
              'beginAge': '9 years',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 3',
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '12 weeks',
              'minInt': '4 months',
              'earliestRecInt': '4 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'HPV9',
              'cvx': '165',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'HPV9', 'cvx': '165', 'beginAge': '9 years'},
            {
              'vaccineType': 'HPV, quadrivalent',
              'cvx': '62',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, bivalent',
              'cvx': '118',
              'beginAge': '9 years',
            },
            {
              'vaccineType': 'HPV, unspecified formulation',
              'cvx': '137',
              'beginAge': '9 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
