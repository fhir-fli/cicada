import 'package:cicada/cicada.dart';

final AntigenSupportingData whoRotavirus = AntigenSupportingData.fromJson({
  'targetDisease': 'Rotavirus',
  'vaccineGroup': 'Rotavirus',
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
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '083',
          'observationTitle':
              'Severe allergic reaction after previous dose of Rotavirus',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Rotavirus vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '028',
          'observationTitle': 'Intussusception',
          'contraindicationText':
              'Do not vaccinate if the patient has intussusception.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '004',
          'observationTitle':
              'Recipient of a hematopoietic stem cell transplant',
          'contraindicationText':
              'Do not vaccinate if the patient received a hematopoietic '
              'stem cell transplant in the previous 24 months.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '013',
          'observationTitle': 'Severe Combined Immunodeficiency [SCID]',
          'contraindicationText':
              'Do not vaccinate if the patient has severe combined '
              'immunodeficiency.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '147',
          'observationTitle':
              'T-lymphocyte [cell-mediated and humoral] - Complete defects',
          'contraindicationText':
              'Do not vaccinate if the patient has complete cell-mediated '
              'or humoral T-lymphocyte defects [e.g., severe combined '
              'immunodeficiency [SCID] disease, complete DiGeorge '
              'syndrome].',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '148',
          'observationTitle':
              'T-lymphocyte [cell-mediated and humoral] - Partial defects',
          'contraindicationText':
              'Do not vaccinate if the patient has partial cell-mediated '
              'or humoral T-lymphocyte defects [e.g., most patients with '
              'DiGeorge syndrome, Wiskott-Aldrich syndrome, ataxia- '
              'telangiectasia].',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '154',
          'observationTitle': 'HIV/AIDS - severely immunocompromised',
          'contraindicationText':
              'Do not vaccinate if the patient has HIV/AIDS and is '
              'severely immunocompromised [See the CDC general '
              'recommendations for a definition of "severely '
              'immunocompromised"].',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '156',
          'observationTitle': 'Generalized malignant neoplasm',
          'contraindicationText':
              'Do not vaccinate if the patient has generalized malignant '
              'neoplasm.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '157',
          'observationTitle': 'Solid organ transplantation',
          'contraindicationText':
              'Do not vaccinate if the patient received a solid organ '
              'transplant.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '159',
          'observationTitle': 'Radiation therapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing radiation '
              'therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '168',
          'observationTitle': 'Chemotherapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing chemotherapy, '
              'including 14 days before the start of therapy and 3 months '
              'after the completion of therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '190',
          'observationTitle': 'Active treatment for hematologic malignancies',
          'contraindicationText':
              'Do not vaccinate if the patient has: Active treatment for '
              'hematologic malignancies.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '216',
          'observationTitle': 'Iatrogenic Immunosuppression',
          'contraindicationText':
              'Do not vaccinate if the patient has: Iatrogenic '
              'Immunosuppression.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '246',
          'observationTitle': 'Severe immunocompromise',
          'contraindicationText':
              'Do not vaccinate persons with severe immunocompromise.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '1072',
          'observationTitle': 'Symptomatic HIV infection or AIDS',
          'contraindicationText':
              'Do not vaccinate if the patient has: Symptomatic HIV '
              'infection or AIDS.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '1073',
          'observationTitle':
              'Current leukemia, lymphoma, myeloma, other blood cancer or '
              'metastatic cancer',
          'contraindicationText':
              'Do not vaccinate if the patient has: Current leukemia, '
              'lymphoma, myeloma, other blood cancer or metastatic cancer.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '1074',
          'observationTitle':
              'Immunodeficiency other than a mild antibody, complement or '
              'phagocyte defect',
          'contraindicationText':
              'Do not vaccinate if the patient has: Immunodeficiency other '
              'than a mild antibody, complement or phagocyte defect.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
        {
          'observationCode': '1022',
          'observationTitle': 'Immunocompromised individual',
          'contraindicationText':
              'Do not vaccinate if the patient has: Immunocompromised '
              'individual.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.16 and Table 5.1',
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Rotavirus 2-dose series (RV1)',
      'targetDisease': 'Rotavirus',
      'vaccineGroup': 'Rotavirus',
      'seriesType': 'Standard',
      'selectSeries': {
        'defaultSeries': 'Yes',
        'productPath': 'Yes',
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
              'vaccineType': 'rotavirus, monovalent',
              'cvx': '119',
              'beginAge': '6 weeks',
              'endAge': '8 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'rotavirus, monovalent',
              'cvx': '119',
              'beginAge': '6 weeks',
              'endAge': '8 months',
            },
            {
              'vaccineType': 'rotavirus, unspecified formulation',
              'cvx': '122',
              'beginAge': '6 weeks',
              'endAge': '8 months',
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
              'maxAge': '8 months',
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
              'vaccineType': 'rotavirus, monovalent',
              'cvx': '119',
              'beginAge': '6 weeks',
              'endAge': '8 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'rotavirus, monovalent',
              'cvx': '119',
              'beginAge': '6 weeks',
              'endAge': '8 months',
            },
            {
              'vaccineType': 'rotavirus, unspecified formulation',
              'cvx': '122',
              'beginAge': '6 weeks',
              'endAge': '8 months',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO Rotavirus 3-dose series (RV5)',
      'targetDisease': 'Rotavirus',
      'vaccineGroup': 'Rotavirus',
      'seriesType': 'Standard',
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'Yes',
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
              'vaccineType': 'rotavirus, pentavalent',
              'cvx': '116',
              'beginAge': '6 weeks',
              'endAge': '8 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'rotavirus, pentavalent',
              'cvx': '116',
              'beginAge': '6 weeks',
              'endAge': '8 months',
            },
            {
              'vaccineType': 'rotavirus, unspecified formulation',
              'cvx': '122',
              'beginAge': '6 weeks',
              'endAge': '8 months',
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
              'maxAge': '8 months',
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
              'vaccineType': 'rotavirus, pentavalent',
              'cvx': '116',
              'beginAge': '6 weeks',
              'endAge': '8 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'rotavirus, pentavalent',
              'cvx': '116',
              'beginAge': '6 weeks',
              'endAge': '8 months',
            },
            {
              'vaccineType': 'rotavirus, unspecified formulation',
              'cvx': '122',
              'beginAge': '6 weeks',
              'endAge': '8 months',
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
              'maxAge': '8 months',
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
              'vaccineType': 'rotavirus, pentavalent',
              'cvx': '116',
              'beginAge': '6 weeks',
              'endAge': '8 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'rotavirus, pentavalent',
              'cvx': '116',
              'beginAge': '6 weeks',
              'endAge': '8 months',
            },
            {
              'vaccineType': 'rotavirus, unspecified formulation',
              'cvx': '122',
              'beginAge': '6 weeks',
              'endAge': '8 months',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
