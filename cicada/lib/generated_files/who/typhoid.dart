import 'package:cicada/cicada.dart';

final AntigenSupportingData whoTyphoid = AntigenSupportingData.fromJson({
  'targetDisease': 'Typhoid',
  'vaccineGroup': 'Typhoid',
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
              'WHO Immunization in practice (2025), Table 1.21',
        },
        {
          'observationCode': '084',
          'observationTitle':
              'Severe allergic reaction after previous dose of Typhoid',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Typhoid vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.21',
        },
      ],
    },
    'vaccine': {
      'contraindication': [
        {
          'observationCode': '003',
          'observationTitle': 'Immunocompromised',
          'contraindicationText':
              'Do not vaccinate if the patient is immunocompromised.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '004',
          'observationTitle':
              'Recipient of a hematopoietic stem cell transplant',
          'contraindicationText':
              'Do not vaccinate if the patient received a hematopoietic '
              'stem cell transplant in the previous 24 months.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '007',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient is pregnant.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '013',
          'observationTitle': 'Severe Combined Immunodeficiency [SCID]',
          'contraindicationText':
              'Do not vaccinate if the patient has severe combined '
              'immunodeficiency.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '035',
          'observationTitle':
              'Antimicrobial or antimalarial taken within 72 hours',
          'contraindicationText':
              'Do not vaccinate if the patient  has taken antimicrobial or '
              'antimalarial medications  within the previous 72 hours.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '1022',
          'observationTitle': 'Immunocompromised individual',
          'contraindicationText':
              'Do not vaccinate if the patient has: Immunocompromised '
              'individual.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '1023',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient has: Pregnant.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '1072',
          'observationTitle': 'Symptomatic HIV infection or AIDS',
          'contraindicationText':
              'Do not vaccinate if the patient has: Symptomatic HIV '
              'infection or AIDS.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '117',
          'observationTitle': 'Severe allergic reaction to diphtheria toxoid',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to diphtheria toxoid.',
          'contraindicationGuidance':
              'WHO position paper, WER 2026;101(32): carrier is tetanus '
              'toxoid, diphtheria toxoid or CRM197 by product, and CVX 190 '
              'does not say which: give a product with another carrier',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid conjugate vaccine (TCV)', 'cvx': '190'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '118',
          'observationTitle': 'Severe allergic reaction to tetanus toxoid',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to tetanus toxoid.',
          'contraindicationGuidance':
              'WHO position paper, WER 2026;101(32): carrier is tetanus '
              'toxoid, diphtheria toxoid or CRM197 by product, and CVX 190 '
              'does not say which: give a product with another carrier',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid conjugate vaccine (TCV)', 'cvx': '190'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '146',
          'observationTitle':
              'B-lymphocyte [humoral] - Less severe antibody deficiencies',
          'contraindicationText':
              'Do not vaccinate if the patient has less severe '
              'B-lymphocyte [humoral] - antibody deficiencies [e.g., '
              'selective IgA deficiency and IgG subclass deficiency].',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '151',
          'observationTitle':
              'Persistent complement, properdin, or factor B deficiency',
          'contraindicationText':
              'Do not vaccinate if the patient has: Persistent complement, '
              'properdin, or factor B deficiency.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '152',
          'observationTitle':
              'Phagocytic function - Chronic granulomatous disease',
          'contraindicationText':
              'Do not vaccinate if the patient has phagocytic function - '
              'chronic granulomatous disease.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '156',
          'observationTitle': 'Generalized malignant neoplasm',
          'contraindicationText':
              'Do not vaccinate if the patient has generalized malignant '
              'neoplasm.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '157',
          'observationTitle': 'Solid organ transplantation',
          'contraindicationText':
              'Do not vaccinate if the patient received a solid organ '
              'transplant.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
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
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '159',
          'observationTitle': 'Radiation therapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing radiation '
              'therapy.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '168',
          'observationTitle': 'Chemotherapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing chemotherapy, '
              'including 14 days before the start of therapy and 3 months '
              'after the completion of therapy.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '190',
          'observationTitle': 'Active treatment for hematologic malignancies',
          'contraindicationText':
              'Do not vaccinate if the patient has: Active treatment for '
              'hematologic malignancies.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '216',
          'observationTitle': 'Iatrogenic Immunosuppression',
          'contraindicationText':
              'Do not vaccinate if the patient has: Iatrogenic '
              'Immunosuppression.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
        {
          'observationCode': '246',
          'observationTitle': 'Severe immunocompromise',
          'contraindicationText':
              'Do not vaccinate persons with severe immunocompromise.',
          'contraindicationGuidance': 'WER 2026;101(32)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Typhoid oral, live, attenuated', 'cvx': '25'},
            {'vaccineType': 'typhoid, unspecified formulation', 'cvx': '91'},
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Typhoid conjugate 1-dose series',
      'targetDisease': 'Typhoid',
      'vaccineGroup': 'Typhoid',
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
            'text': 'Lives in typhoid endemic area',
            'code': '1014',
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
              'earliestRecAge': '9 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Typhoid conjugate vaccine (TCV)',
              'cvx': '190',
              'beginAge': '6 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Typhoid conjugate vaccine (TCV)',
              'cvx': '190',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Typhoid capsular polysaccharide',
              'cvx': '101',
              'beginAge': '2 years',
            },
            {
              'vaccineType': 'Typhoid oral, live, attenuated',
              'cvx': '25',
              'beginAge': '6 years',
            },
            {
              'vaccineType': 'typhoid, unspecified formulation',
              'cvx': '91',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'typhoid, parenteral',
              'cvx': '41',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'typhoid, parenteral, AKD (U.S. military)',
              'cvx': '53',
              'beginAge': '6 months',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
