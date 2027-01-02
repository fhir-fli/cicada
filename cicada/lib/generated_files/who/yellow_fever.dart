import 'package:cicada/cicada.dart';

final AntigenSupportingData whoYellowFever = AntigenSupportingData.fromJson({
  'targetDisease': 'Yellow Fever',
  'vaccineGroup': 'Yellow Fever',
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
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '099',
          'observationTitle':
              'Severe allergic reaction after previous dose of Yellow Fever',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Yellow Fever vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '101',
          'observationTitle': 'Allergic reaction to egg protein',
          'contraindicationText':
              'Do not vaccinate if the patient has a history of egg allergy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '102',
          'observationTitle': 'Severe allergic reaction to gelatin',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to gelatin.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '105',
          'observationTitle': 'Severe allergic reaction to chicken protein',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to chicken protein.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '146',
          'observationTitle':
              'B-lymphocyte [humoral] - Less severe antibody deficiencies',
          'contraindicationText':
              'Do not vaccinate if the patient has less severe '
              'B-lymphocyte [humoral] - antibody deficiencies [e.g., '
              'selective IgA deficiency and IgG subclass deficiency].',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '149',
          'observationTitle':
              'T-lymphocyte [cell-mediated and humoral] - '
              'interferon-gamma/Interleukin 12 axis deficiencies',
          'contraindicationText':
              'Do not vaccinate with live attenuated typhoid virus [Ty21a] '
              'if the patient has T-lymphocyte [cell-mediated and humoral] '
              '- interferon-gamma/Interleukin 12 axis deficiencies.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '151',
          'observationTitle':
              'Persistent complement, properdin, or factor B deficiency',
          'contraindicationText':
              'Do not vaccinate if the patient has: Persistent complement, '
              'properdin, or factor B deficiency.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '152',
          'observationTitle':
              'Phagocytic function - Chronic granulomatous disease',
          'contraindicationText':
              'Do not vaccinate if the patient has phagocytic function - '
              'chronic granulomatous disease.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '1075',
          'observationTitle': 'Disorder of the thymus',
          'contraindicationText':
              'Do not vaccinate if the patient has: Disorder of the thymus.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '1076',
          'observationTitle':
              'Primary immunodeficiency short of severe (mild antibody, '
              'complement, phagocyte, interferon-gamma axis)',
          'contraindicationText':
              'Do not vaccinate if the patient has: Primary '
              'immunodeficiency short of severe (mild antibody, '
              'complement, phagocyte, interferon-gamma axis).',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '004',
          'observationTitle':
              'Recipient of a hematopoietic stem cell transplant',
          'contraindicationText':
              'Do not vaccinate if the patient received a hematopoietic '
              'stem cell transplant in the previous 24 months.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '013',
          'observationTitle': 'Severe Combined Immunodeficiency [SCID]',
          'contraindicationText':
              'Do not vaccinate if the patient has severe combined '
              'immunodeficiency.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '145',
          'observationTitle':
              'B-lymphocyte [humoral] - Severe antibody deficiencies',
          'contraindicationText':
              'Do not vaccinate if the patient has severe B-lymphocyte '
              '[humoral] - antibody deficiencies [e.g., X-linked '
              'agammaglobulinemia and common variable immunodeficiency].',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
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
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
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
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '150',
          'observationTitle':
              'T-lymphocyte [cell-mediated and humoral] - interferon-gamma '
              'or interferon-alpha deficiencies',
          'contraindicationText':
              'Do not vaccinate if the patient has cell-mediated or '
              'humoral T-lymphocyte defects related to interferon-gamma or '
              'interferon-alpha deficiencies.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '153',
          'observationTitle':
              'Phagocytic function - Leukocyte adhesion defect, and '
              'myeloperoxidase deficiency',
          'contraindicationText':
              'Do not vaccinate if the patient has a phagocytic function '
              'defect [e.g. leukocyte adhesion defect and myeloperoxidase '
              'deficiency].',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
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
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '156',
          'observationTitle': 'Generalized malignant neoplasm',
          'contraindicationText':
              'Do not vaccinate if the patient has generalized malignant '
              'neoplasm.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '157',
          'observationTitle': 'Solid organ transplantation',
          'contraindicationText':
              'Do not vaccinate if the patient received a solid organ '
              'transplant.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '158',
          'observationTitle': 'Immunosuppressive therapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing '
              'immunosuppressive therapy. Immunosuppressive medications '
              'include those given to prevent solid organ transplant '
              'rejection, human immune mediators like interleukins and '
              'colony-stimulating factors, immune modulators like '
              'levamisol and BCG bladder-tumor therapy, and medicines like '
              'tumor necrosis factor alpha inhibitors and anti-B cell '
              'antibodies.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '159',
          'observationTitle': 'Radiation therapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing radiation '
              'therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '168',
          'observationTitle': 'Chemotherapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing chemotherapy, '
              'including 14 days before the start of therapy and 3 months '
              'after the completion of therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '190',
          'observationTitle': 'Active treatment for hematologic malignancies',
          'contraindicationText':
              'Do not vaccinate if the patient has: Active treatment for '
              'hematologic malignancies.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '216',
          'observationTitle': 'Iatrogenic Immunosuppression',
          'contraindicationText':
              'Do not vaccinate if the patient has: Iatrogenic '
              'Immunosuppression.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '246',
          'observationTitle': 'Severe immunocompromise',
          'contraindicationText':
              'Do not vaccinate persons with severe immunocompromise.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '1072',
          'observationTitle': 'Symptomatic HIV infection or AIDS',
          'contraindicationText':
              'Do not vaccinate if the patient has: Symptomatic HIV '
              'infection or AIDS.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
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
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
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
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
        {
          'observationCode': '1022',
          'observationTitle': 'Immunocompromised individual',
          'contraindicationText':
              'Do not vaccinate if the patient has: Immunocompromised '
              'individual.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.22 and Table '
              '5.1; WER 2013;88(27)',
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Yellow Fever 1-dose series',
      'targetDisease': 'Yellow Fever',
      'vaccineGroup': 'Yellow Fever',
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
            'text': 'Lives in or traveling to YF endemic area',
            'code': '1012',
          },
        },
      ],
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '6 months',
              'minAge': '9 months',
              'earliestRecAge': '9 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Yellow Fever',
              'cvx': '37',
              'beginAge': '9 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Yellow Fever',
              'cvx': '37',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Yellow fever vaccine - alt',
              'cvx': '183',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Yellow fever, unspecified formulation',
              'cvx': '184',
              'beginAge': '6 months',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
