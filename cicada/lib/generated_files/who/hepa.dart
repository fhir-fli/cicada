import 'package:cicada/cicada.dart';

final AntigenSupportingData whoHepa = AntigenSupportingData.fromJson({
  'targetDisease': 'HepA',
  'vaccineGroup': 'HepA',
  'contraindications': {
    'vaccineGroup': {
      'contraindication': [
        {
          'observationCode': '096',
          'observationTitle':
              'Severe allergic reaction after previous dose of Hepatitis A',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Hepatitis A vaccine.',
          'contraindicationGuidance': 'WHO position paper, WER 2022;97(40)',
        },
        {
          'observationCode': '080',
          'observationTitle': 'Adverse reaction to vaccine component',
          'contraindicationText':
              'Do not vaccinate if the patient has had an adverse reaction '
              'to a vaccine component.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Module 5 section 3.2',
        },
      ],
    },
    'vaccine': {
      'contraindication': [
        {
          'observationCode': '004',
          'observationTitle':
              'Recipient of a hematopoietic stem cell transplant',
          'contraindicationText':
              'Do not vaccinate if the patient received a hematopoietic '
              'stem cell transplant in the previous 24 months.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '007',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient is pregnant.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '013',
          'observationTitle': 'Severe Combined Immunodeficiency [SCID]',
          'contraindicationText':
              'Do not vaccinate if the patient has severe combined '
              'immunodeficiency.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '097',
          'observationTitle':
              'Severe allergic reaction after previous dose of Hepatitis B',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Hepatitis B vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.4',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A-Hep B', 'cvx': '104'},
            {'vaccineType': 'Hep A-Hep B, pediatric/adolescent', 'cvx': '193'},
          ],
        },
        {
          'observationCode': '1022',
          'observationTitle': 'Immunocompromised individual',
          'contraindicationText':
              'Do not vaccinate if the patient has: Immunocompromised '
              'individual.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '1023',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient has: Pregnant.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '1072',
          'observationTitle': 'Symptomatic HIV infection or AIDS',
          'contraindicationText':
              'Do not vaccinate if the patient has: Symptomatic HIV '
              'infection or AIDS.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '1073',
          'observationTitle':
              'Current leukemia, lymphoma, myeloma, other blood cancer or '
              'metastatic cancer',
          'contraindicationText':
              'Do not vaccinate if the patient has: Current leukemia, '
              'lymphoma, myeloma, other blood cancer or metastatic cancer.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '1074',
          'observationTitle':
              'Immunodeficiency other than a mild antibody, complement or '
              'phagocyte defect',
          'contraindicationText':
              'Do not vaccinate if the patient has: Immunodeficiency other '
              'than a mild antibody, complement or phagocyte defect.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '110',
          'observationTitle': 'Hypersensitivity to yeast',
          'contraindicationText':
              'Do not vaccinate if the patient has a hypersensitivity to '
              'yeast.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.4',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A-Hep B', 'cvx': '104'},
            {'vaccineType': 'Hep A-Hep B, pediatric/adolescent', 'cvx': '193'},
          ],
        },
        {
          'observationCode': '145',
          'observationTitle':
              'B-lymphocyte [humoral] - Severe antibody deficiencies',
          'contraindicationText':
              'Do not vaccinate if the patient has severe B-lymphocyte '
              '[humoral] - antibody deficiencies [e.g., X-linked '
              'agammaglobulinemia and common variable immunodeficiency].',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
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
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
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
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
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
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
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
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '154',
          'observationTitle': 'HIV/AIDS - severely immunocompromised',
          'contraindicationText':
              'Do not vaccinate if the patient has HIV/AIDS and is '
              'severely immunocompromised [See the CDC general '
              'recommendations for a definition of "severely '
              'immunocompromised"].',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '156',
          'observationTitle': 'Generalized malignant neoplasm',
          'contraindicationText':
              'Do not vaccinate if the patient has generalized malignant '
              'neoplasm.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '157',
          'observationTitle': 'Solid organ transplantation',
          'contraindicationText':
              'Do not vaccinate if the patient received a solid organ '
              'transplant.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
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
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '159',
          'observationTitle': 'Radiation therapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing radiation '
              'therapy.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '168',
          'observationTitle': 'Chemotherapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing chemotherapy, '
              'including 14 days before the start of therapy and 3 months '
              'after the completion of therapy.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '190',
          'observationTitle': 'Active treatment for hematologic malignancies',
          'contraindicationText':
              'Do not vaccinate if the patient has: Active treatment for '
              'hematologic malignancies.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '216',
          'observationTitle': 'Iatrogenic Immunosuppression',
          'contraindicationText':
              'Do not vaccinate if the patient has: Iatrogenic '
              'Immunosuppression.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
        {
          'observationCode': '246',
          'observationTitle': 'Severe immunocompromise',
          'contraindicationText':
              'Do not vaccinate persons with severe immunocompromise.',
          'contraindicationGuidance': 'WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A, live attenuated', 'cvx': '169'},
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO HepA single-dose series',
      'targetDisease': 'HepA',
      'vaccineGroup': 'HepA',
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
            'text': 'Lives in HepA intermediate/high endemicity area',
            'code': '1027',
          },
          'description':
              'Patient lives in a hepatitis A intermediate or high '
              'endemicity area',
        },
      ],
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '12 months',
              'minAge': '12 months',
              'earliestRecAge': '12 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hep A, ped/adol, 2 dose',
              'cvx': '83',
              'beginAge': '12 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hep A, ped/adol, 2 dose',
              'cvx': '83',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A, adult',
              'cvx': '52',
              'beginAge': '19 years',
            },
            {
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A, pediatric, unspecified formulation',
              'cvx': '31',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A, ped/adol, 3 dose',
              'cvx': '84',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A, unspecified formulation',
              'cvx': '85',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A, live attenuated',
              'cvx': '169',
              'beginAge': '18 months',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO HepA 2-dose series',
      'targetDisease': 'HepA',
      'vaccineGroup': 'HepA',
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
            'text': 'Lives in HepA intermediate/high endemicity area',
            'code': '1027',
          },
          'description':
              'Patient lives in a hepatitis A intermediate or high '
              'endemicity area',
        },
      ],
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '12 months',
              'minAge': '12 months',
              'earliestRecAge': '12 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hep A, ped/adol, 2 dose',
              'cvx': '83',
              'beginAge': '12 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hep A, ped/adol, 2 dose',
              'cvx': '83',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A, adult',
              'cvx': '52',
              'beginAge': '19 years',
            },
            {
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A, pediatric, unspecified formulation',
              'cvx': '31',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A, ped/adol, 3 dose',
              'cvx': '84',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A, unspecified formulation',
              'cvx': '85',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '12 months',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'age': [
            {
              'absMinAge': '18 months',
              'minAge': '18 months',
              'earliestRecAge': '18 months',
            },
          ],
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '6 months',
              'minInt': '6 months',
              'earliestRecInt': '6 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hep A, ped/adol, 2 dose',
              'cvx': '83',
              'beginAge': '12 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hep A, ped/adol, 2 dose',
              'cvx': '83',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A, adult',
              'cvx': '52',
              'beginAge': '19 years',
            },
            {
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A, pediatric, unspecified formulation',
              'cvx': '31',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A, ped/adol, 3 dose',
              'cvx': '84',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A, unspecified formulation',
              'cvx': '85',
              'beginAge': '12 months',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '12 months',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
