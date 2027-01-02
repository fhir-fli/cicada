import 'package:cicada/cicada.dart';

final AntigenSupportingData whoInfluenza = AntigenSupportingData.fromJson({
  'targetDisease': 'Influenza',
  'vaccineGroup': 'Influenza',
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
              'WHO Immunization in practice (2025), Table 1.18',
        },
        {
          'observationCode': '085',
          'observationTitle':
              'Severe allergic reaction after previous dose of Influenza',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Influenza vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '004',
          'observationTitle':
              'Recipient of a hematopoietic stem cell transplant',
          'contraindicationText':
              'Do not vaccinate if the patient received a hematopoietic '
              'stem cell transplant in the previous 24 months.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '007',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient is pregnant.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '013',
          'observationTitle': 'Severe Combined Immunodeficiency [SCID]',
          'contraindicationText':
              'Do not vaccinate if the patient has severe combined '
              'immunodeficiency.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '014',
          'observationTitle': 'Diabetes',
          'contraindicationText':
              'Do not vaccinate if the patient has: Diabetes.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '015',
          'observationTitle': 'Chronic liver disease',
          'contraindicationText':
              'Do not vaccinate if the patient has: Chronic liver disease.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '016',
          'observationTitle': 'Chronic heart disease',
          'contraindicationText':
              'Do not vaccinate persons who have chronic heart disease.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '017',
          'observationTitle': 'Chronic lung disease',
          'contraindicationText':
              'Do not vaccinate if the patient has: Chronic lung disease.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '027',
          'observationTitle': 'Asthma',
          'contraindicationText': 'Do not vaccinate if the patient has asthma.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '066',
          'observationTitle': 'Chronic renal failure',
          'contraindicationText':
              'Do not vaccinate if the patient has chronic renal failure.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '076',
          'observationTitle': 'Progressive neurologic disorder',
          'contraindicationText':
              'Do not vaccinate if the patient has progressive neurologic '
              'disorder until a treatment regimen has been\r established '
              'and the condition has stabilized.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '1022',
          'observationTitle': 'Immunocompromised individual',
          'contraindicationText':
              'Do not vaccinate if the patient has: Immunocompromised '
              'individual.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '1023',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient has: Pregnant.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '1072',
          'observationTitle': 'Symptomatic HIV infection or AIDS',
          'contraindicationText':
              'Do not vaccinate if the patient has: Symptomatic HIV '
              'infection or AIDS.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '155',
          'observationTitle': 'HIV/AIDS - not severely immunocompromised',
          'contraindicationText':
              'Do not vaccinate if the patient has: HIV/AIDS - not '
              'severely immunocompromised.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '156',
          'observationTitle': 'Generalized malignant neoplasm',
          'contraindicationText':
              'Do not vaccinate if the patient has generalized malignant '
              'neoplasm.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '157',
          'observationTitle': 'Solid organ transplantation',
          'contraindicationText':
              'Do not vaccinate if the patient received a solid organ '
              'transplant.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '159',
          'observationTitle': 'Radiation therapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing radiation '
              'therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '161',
          'observationTitle': 'Chronic kidney disease',
          'contraindicationText':
              'Do not vaccinate if the patient has chronic kidney disease.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '168',
          'observationTitle': 'Chemotherapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing chemotherapy, '
              'including 14 days before the start of therapy and 3 months '
              'after the completion of therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '186',
          'observationTitle': 'HIV Infection',
          'contraindicationText':
              'Do not vaccinate if the patient has an HIV Infection.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '190',
          'observationTitle': 'Active treatment for hematologic malignancies',
          'contraindicationText':
              'Do not vaccinate if the patient has: Active treatment for '
              'hematologic malignancies.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '204',
          'observationTitle': 'Obesity',
          'contraindicationText':
              'Do not vaccinate if the patient has: Obesity.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '206',
          'observationTitle': 'Cerebrovascular disease',
          'contraindicationText':
              'Do not vaccinate if the patient has: Cerebrovascular disease.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '216',
          'observationTitle': 'Iatrogenic Immunosuppression',
          'contraindicationText':
              'Do not vaccinate if the patient has: Iatrogenic '
              'Immunosuppression.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '246',
          'observationTitle': 'Severe immunocompromise',
          'contraindicationText':
              'Do not vaccinate persons with severe immunocompromise.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '253',
          'observationTitle': 'Moderate persistent or severe persistent asthma',
          'contraindicationText':
              'Do not vaccinate with live attenuated influenza vaccine if '
              'the patient has severe asthma.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
        {
          'observationCode': '279',
          'observationTitle': 'Hemoglobinopathy disorder',
          'contraindicationText':
              'Do not vaccinate if the patient has a hemoglobinopathy '
              'disorder.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.18',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
            },
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Influenza priority group series',
      'targetDisease': 'Influenza',
      'vaccineGroup': 'Influenza',
      'seriesType': 'Risk',
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'WHO Priority',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '1',
      },
      'indication': [
        {
          'observationCode': {'text': 'Pregnant', 'code': '1023'},
        },
        {
          'observationCode': {'text': 'Pregnant', 'code': '007'},
        },
        {
          'observationCode': {'text': 'Healthcare worker', 'code': '1020'},
        },
        {
          'observationCode': {'text': 'Health care personnel', 'code': '055'},
        },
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
        {
          'observationCode': {
            'text': 'Chronic medical condition',
            'code': '1024',
          },
        },
        {
          'observationCode': {'text': 'Diabetes', 'code': '014'},
        },
        {
          'observationCode': {'text': 'Chronic liver disease', 'code': '015'},
        },
        {
          'observationCode': {'text': 'Chronic heart disease', 'code': '016'},
        },
        {
          'observationCode': {'text': 'Chronic lung disease', 'code': '017'},
        },
        {
          'observationCode': {'text': 'Asthma', 'code': '027'},
        },
        {
          'observationCode': {'text': 'Chronic renal failure', 'code': '066'},
        },
        {
          'observationCode': {
            'text': 'Progressive neurologic disorder',
            'code': '076',
          },
        },
        {
          'observationCode': {'text': 'Chronic kidney disease', 'code': '161'},
        },
        {
          'observationCode': {'text': 'Obesity', 'code': '204'},
        },
        {
          'observationCode': {'text': 'Cerebrovascular disease', 'code': '206'},
        },
        {
          'observationCode': {
            'text': 'Hemoglobinopathy disorder',
            'code': '279',
          },
        },
        {
          'observationCode': {
            'text': 'WHO influenza priority - young child',
            'code': '1025',
          },
          'description': 'Child aged 6 months to 5 years (WHO priority group)',
          'beginAge': '6 months',
          'endAge': '5 years',
        },
        {
          'observationCode': {
            'text': 'WHO influenza priority - older adult',
            'code': '1026',
          },
          'description':
              'Older adult aged 65 years or older (WHO priority group)',
          'beginAge': '65 years',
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
              'vaccineType': 'Influenza, split virus, quadrivalent, PF',
              'cvx': '150',
              'beginAge': '6 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Influenza, split virus, quadrivalent, PF',
              'cvx': '150',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, split virus, trivalent, preservative',
              'cvx': '141',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
              'beginAge': '2 years',
            },
            {
              'vaccineType': 'influenza, unspecified formulation',
              'cvx': '88',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, split (incl. purified surface antigen)',
              'cvx': '15',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'influenza, whole',
              'cvx': '16',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, high dose, trivalent, PF',
              'cvx': '135',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, split virus, trivalent, PF',
              'cvx': '140',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, seasonal, intradermal, preservative free',
              'cvx': '144',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, trivalent, PF',
              'cvx': '153',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, recombinant, trivalent, PF',
              'cvx': '155',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, split virus, quadrivalent, preservative',
              'cvx': '158',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, injectable, quadrivalent, preservative free, '
                  'pediatric',
              'cvx': '161',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, intradermal, quadrivalent, preservative free',
              'cvx': '166',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, adjuvanted, trivalent, PF',
              'cvx': '168',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, quadrivalent, PF',
              'cvx': '171',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, recombinant, quadrivalent, PF',
              'cvx': '185',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, quadrivalent, preservative',
              'cvx': '186',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, unspecified formulation',
              'cvx': '194',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, high-dose, quadrivalent, PF',
              'cvx': '197',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, pediatric, preservative '
                  'free',
              'cvx': '200',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, preservative free',
              'cvx': '201',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, quadrivalent, with '
                  'preservative',
              'cvx': '202',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, adjuvanted, quadrivalent, PF',
              'cvx': '205',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, Southern Hemisphere, high-dose, quadrivalent',
              'cvx': '231',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, trivalent, preservative',
              'cvx': '320',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, Southern Hemisphere, trivalent, PF',
              'cvx': '331',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, high-dose, trivalent, PF',
              'cvx': '337',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, mRNA, trivalent, PF',
              'cvx': '338',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
              'beginAge': '2 years',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
              'beginAge': '2 years',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
              'beginAge': '2 years',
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
              'vaccineType': 'Influenza, split virus, quadrivalent, PF',
              'cvx': '150',
              'beginAge': '6 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Influenza, split virus, quadrivalent, PF',
              'cvx': '150',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, split virus, trivalent, preservative',
              'cvx': '141',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
              'beginAge': '2 years',
            },
            {
              'vaccineType': 'influenza, unspecified formulation',
              'cvx': '88',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, split (incl. purified surface antigen)',
              'cvx': '15',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'influenza, whole',
              'cvx': '16',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, high dose, trivalent, PF',
              'cvx': '135',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, split virus, trivalent, PF',
              'cvx': '140',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, seasonal, intradermal, preservative free',
              'cvx': '144',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, trivalent, PF',
              'cvx': '153',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, recombinant, trivalent, PF',
              'cvx': '155',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, split virus, quadrivalent, preservative',
              'cvx': '158',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, injectable, quadrivalent, preservative free, '
                  'pediatric',
              'cvx': '161',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, intradermal, quadrivalent, preservative free',
              'cvx': '166',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, adjuvanted, trivalent, PF',
              'cvx': '168',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, quadrivalent, PF',
              'cvx': '171',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, recombinant, quadrivalent, PF',
              'cvx': '185',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, quadrivalent, preservative',
              'cvx': '186',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, unspecified formulation',
              'cvx': '194',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, high-dose, quadrivalent, PF',
              'cvx': '197',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, pediatric, preservative '
                  'free',
              'cvx': '200',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, preservative free',
              'cvx': '201',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, quadrivalent, with '
                  'preservative',
              'cvx': '202',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, adjuvanted, quadrivalent, PF',
              'cvx': '205',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, Southern Hemisphere, high-dose, quadrivalent',
              'cvx': '231',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, trivalent, preservative',
              'cvx': '320',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, Southern Hemisphere, trivalent, PF',
              'cvx': '331',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, high-dose, trivalent, PF',
              'cvx': '337',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, mRNA, trivalent, PF',
              'cvx': '338',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
              'beginAge': '2 years',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
              'beginAge': '2 years',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
              'beginAge': '2 years',
            },
          ],
          'conditionalSkip': [
            {
              'context': 'Both',
              'setLogic': 'n/a',
              'set': [
                {
                  'setID': '1',
                  'setDescription':
                      'A single dose is appropriate for those 9 years or '
                      'older (WHO 2022 position paper)',
                  'condition': [
                    {
                      'conditionID': '1',
                      'conditionType': 'Age',
                      'beginAge': '9 years',
                    },
                  ],
                },
              ],
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 3',
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '4 weeks',
              'minInt': '1 year',
              'earliestRecInt': '1 year',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Influenza, split virus, quadrivalent, PF',
              'cvx': '150',
              'beginAge': '6 months',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Influenza, split virus, quadrivalent, PF',
              'cvx': '150',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, split virus, trivalent, preservative',
              'cvx': '141',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, live, quadrivalent, intranasal',
              'cvx': '149',
              'beginAge': '2 years',
            },
            {
              'vaccineType': 'influenza, unspecified formulation',
              'cvx': '88',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, split (incl. purified surface antigen)',
              'cvx': '15',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'influenza, whole',
              'cvx': '16',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, high dose, trivalent, PF',
              'cvx': '135',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, split virus, trivalent, PF',
              'cvx': '140',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, seasonal, intradermal, preservative free',
              'cvx': '144',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, trivalent, PF',
              'cvx': '153',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, recombinant, trivalent, PF',
              'cvx': '155',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, split virus, quadrivalent, preservative',
              'cvx': '158',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, injectable, quadrivalent, preservative free, '
                  'pediatric',
              'cvx': '161',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, intradermal, quadrivalent, preservative free',
              'cvx': '166',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, adjuvanted, trivalent, PF',
              'cvx': '168',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, quadrivalent, PF',
              'cvx': '171',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, recombinant, quadrivalent, PF',
              'cvx': '185',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, quadrivalent, preservative',
              'cvx': '186',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, unspecified formulation',
              'cvx': '194',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, high-dose, quadrivalent, PF',
              'cvx': '197',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, pediatric, preservative '
                  'free',
              'cvx': '200',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, preservative free',
              'cvx': '201',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, quadrivalent, with '
                  'preservative',
              'cvx': '202',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, adjuvanted, quadrivalent, PF',
              'cvx': '205',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'influenza, Southern Hemisphere, high-dose, quadrivalent',
              'cvx': '231',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, MDCK, trivalent, preservative',
              'cvx': '320',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, Southern Hemisphere, trivalent, PF',
              'cvx': '331',
              'beginAge': '6 months',
            },
            {
              'vaccineType':
                  'Influenza, Southern Hemisphere, high-dose, trivalent, PF',
              'cvx': '337',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'Influenza, mRNA, trivalent, PF',
              'cvx': '338',
              'beginAge': '6 months',
            },
            {
              'vaccineType': 'influenza, live, trivalent, intranasal',
              'cvx': '111',
              'beginAge': '2 years',
            },
            {
              'vaccineType': 'influenza, nasal, unspecified formulation',
              'cvx': '151',
              'beginAge': '2 years',
            },
            {
              'vaccineType':
                  'Influenza, live, trivalent, intranasal, self/caregiver '
                  'admin, PF',
              'cvx': '333',
              'beginAge': '2 years',
            },
          ],
          'recurringDose': 'Yes',
        },
      ],
    },
  ],
});
