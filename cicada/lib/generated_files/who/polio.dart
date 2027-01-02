import 'package:cicada/cicada.dart';

final AntigenSupportingData whoPolio = AntigenSupportingData.fromJson({
  'targetDisease': 'Polio',
  'vaccineGroup': 'Polio',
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
        },
        {
          'observationCode': '081',
          'observationTitle':
              'Severe allergic reaction after previous dose of Polio',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Polio vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
        },
        {
          'observationCode': '107',
          'observationTitle': 'Severe allergic reaction to neomycin',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to neomycin.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
        },
        {
          'observationCode': '108',
          'observationTitle': 'Severe allergic reaction to streptomycin',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to streptomycin.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
        },
        {
          'observationCode': '109',
          'observationTitle': 'Severe allergic reaction to polymyxin B',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to polymyxin B.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '013',
          'observationTitle': 'Severe Combined Immunodeficiency [SCID]',
          'contraindicationText':
              'Do not vaccinate if the patient has severe combined '
              'immunodeficiency.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '086',
          'observationTitle':
              'Severe allergic reaction after previous dose of Pertussis',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Pertussis vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.13; give DT or '
              'Td: diphtheria and tetanus doses are still needed',
          'contraindicatedVaccine': [
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
          ],
        },
        {
          'observationCode': '087',
          'observationTitle':
              'Severe allergic reaction after previous dose of Diphtheria',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Diphtheria vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.2',
          'contraindicatedVaccine': [
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {'vaccineType': 'DT, IPV adsorbed', 'cvx': '195'},
          ],
        },
        {
          'observationCode': '088',
          'observationTitle':
              'Severe allergic reaction after previous dose of Tetanus',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Tetanus vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.19',
          'contraindicatedVaccine': [
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {'vaccineType': 'DT, IPV adsorbed', 'cvx': '195'},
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
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
          ],
        },
        {
          'observationCode': '098',
          'observationTitle':
              'Severe allergic reaction after previous dose of Hib',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Hib vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.3',
          'contraindicatedVaccine': [
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
          ],
        },
        {
          'observationCode': '1022',
          'observationTitle': 'Immunocompromised individual',
          'contraindicationText':
              'Do not vaccinate if the patient has: Immunocompromised '
              'individual.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '1072',
          'observationTitle': 'Symptomatic HIV infection or AIDS',
          'contraindicationText':
              'Do not vaccinate if the patient has: Symptomatic HIV '
              'infection or AIDS.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '1075',
          'observationTitle': 'Disorder of the thymus',
          'contraindicationText':
              'Do not vaccinate if the patient has: Disorder of the thymus.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
          ],
        },
        {
          'observationCode': '111',
          'observationTitle':
              'Hypersensitivity to the preservative 2-phenoxyethanol',
          'contraindicationText':
              'Do not vaccinate if the patient has a hypersensitivity to '
              'the preservative 2-phenoxyethanol.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15',
          'contraindicatedVaccine': [
            {'vaccineType': 'IPV', 'cvx': '10'},
            {
              'vaccineType': 'Poliovirus, inactivated, fractional-dose (fIPV)',
              'cvx': '324',
            },
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {'vaccineType': 'DT, IPV adsorbed', 'cvx': '195'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '117',
          'observationTitle': 'Severe allergic reaction to diphtheria toxoid',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to diphtheria toxoid.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.2',
          'contraindicatedVaccine': [
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {'vaccineType': 'DT, IPV adsorbed', 'cvx': '195'},
          ],
        },
        {
          'observationCode': '118',
          'observationTitle': 'Severe allergic reaction to tetanus toxoid',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to tetanus toxoid.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.19',
          'contraindicatedVaccine': [
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {'vaccineType': 'DT, IPV adsorbed', 'cvx': '195'},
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '151',
          'observationTitle':
              'Persistent complement, properdin, or factor B deficiency',
          'contraindicationText':
              'Do not vaccinate if the patient has: Persistent complement, '
              'properdin, or factor B deficiency.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '152',
          'observationTitle':
              'Phagocytic function - Chronic granulomatous disease',
          'contraindicationText':
              'Do not vaccinate if the patient has phagocytic function - '
              'chronic granulomatous disease.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '156',
          'observationTitle': 'Generalized malignant neoplasm',
          'contraindicationText':
              'Do not vaccinate if the patient has generalized malignant '
              'neoplasm.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '157',
          'observationTitle': 'Solid organ transplantation',
          'contraindicationText':
              'Do not vaccinate if the patient received a solid organ '
              'transplant.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '159',
          'observationTitle': 'Radiation therapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing radiation '
              'therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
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
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '190',
          'observationTitle': 'Active treatment for hematologic malignancies',
          'contraindicationText':
              'Do not vaccinate if the patient has: Active treatment for '
              'hematologic malignancies.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '216',
          'observationTitle': 'Iatrogenic Immunosuppression',
          'contraindicationText':
              'Do not vaccinate if the patient has: Iatrogenic '
              'Immunosuppression.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
        {
          'observationCode': '246',
          'observationTitle': 'Severe immunocompromise',
          'contraindicationText':
              'Do not vaccinate persons with severe immunocompromise.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.15; WER '
              '2022;97(25)',
          'contraindicatedVaccine': [
            {'vaccineType': 'OPV', 'cvx': '02'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178'},
            {'vaccineType': 'OPV, Unspecified', 'cvx': '182'},
            {'vaccineType': 'polio, unspecified formulation', 'cvx': '89'},
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Polio 4-dose series (OPV+IPV)',
      'targetDisease': 'Polio',
      'vaccineGroup': 'Polio',
      'seriesType': 'Standard',
      'equivalentSeriesGroups': '2',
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
              'vaccineType': 'OPV bivalent',
              'cvx': '178',
              'beginAge': '0 days',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'OPV bivalent', 'cvx': '178', 'beginAge': '0 days'},
            {'vaccineType': 'OPV', 'cvx': '02', 'beginAge': '0 days'},
            {'vaccineType': 'IPV', 'cvx': '10', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'polio, unspecified formulation',
              'cvx': '89',
              'beginAge': '0 days',
            },
            {'vaccineType': 'DTaP-IPV', 'cvx': '130', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'OPV, Unspecified',
              'cvx': '182',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Poliovirus, inactivated, fractional-dose (fIPV)',
              'cvx': '324',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hep B-IPV',
              'cvx': '110',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT, IPV adsorbed',
              'cvx': '195',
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
              'vaccineType': 'OPV bivalent',
              'cvx': '178',
              'beginAge': '0 days',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'OPV bivalent', 'cvx': '178', 'beginAge': '0 days'},
            {'vaccineType': 'OPV', 'cvx': '02', 'beginAge': '0 days'},
            {'vaccineType': 'IPV', 'cvx': '10', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'polio, unspecified formulation',
              'cvx': '89',
              'beginAge': '0 days',
            },
            {'vaccineType': 'DTaP-IPV', 'cvx': '130', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'OPV, Unspecified',
              'cvx': '182',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Poliovirus, inactivated, fractional-dose (fIPV)',
              'cvx': '324',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hep B-IPV',
              'cvx': '110',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT, IPV adsorbed',
              'cvx': '195',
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
              'vaccineType': 'IPV',
              'cvx': '10',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'OPV bivalent',
              'cvx': '178',
              'beginAge': '0 days',
              'forecastVaccineType': 'N',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'OPV bivalent', 'cvx': '178', 'beginAge': '0 days'},
            {'vaccineType': 'OPV', 'cvx': '02', 'beginAge': '0 days'},
            {'vaccineType': 'IPV', 'cvx': '10', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'polio, unspecified formulation',
              'cvx': '89',
              'beginAge': '0 days',
            },
            {'vaccineType': 'DTaP-IPV', 'cvx': '130', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'OPV, Unspecified',
              'cvx': '182',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Poliovirus, inactivated, fractional-dose (fIPV)',
              'cvx': '324',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hep B-IPV',
              'cvx': '110',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT, IPV adsorbed',
              'cvx': '195',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 4',
          'age': [
            {
              'absMinAge': '9 months',
              'minAge': '9 months',
              'earliestRecAge': '9 months',
            },
          ],
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '4 months',
              'minInt': '4 months',
              'earliestRecInt': '4 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'IPV',
              'cvx': '10',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'IPV', 'cvx': '10', 'beginAge': '6 weeks'},
            {'vaccineType': 'OPV bivalent', 'cvx': '178', 'beginAge': '0 days'},
            {'vaccineType': 'OPV', 'cvx': '02', 'beginAge': '0 days'},
            {
              'vaccineType': 'Poliovirus, inactivated, fractional-dose (fIPV)',
              'cvx': '324',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hep B-IPV',
              'cvx': '110',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
            },
            {'vaccineType': 'DTaP-IPV', 'cvx': '130', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT, IPV adsorbed',
              'cvx': '195',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'OPV, Unspecified',
              'cvx': '182',
              'beginAge': '0 days',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO Polio IPV-only 3-dose series (OPV contraindicated)',
      'targetDisease': 'Polio',
      'vaccineGroup': 'Polio',
      'seriesType': 'Risk',
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'Increased Risk',
        'seriesGroup': '2',
        'seriesPriority': 'A',
        'seriesPreference': '1',
      },
      'indication': [
        {
          'observationCode': {
            'text': 'Recipient of a hematopoietic stem cell transplant',
            'code': '004',
          },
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
                'B-lymphocyte [humoral] - Less severe antibody deficiencies',
            'code': '146',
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
                'interferon-gamma/Interleukin 12 axis deficiencies',
            'code': '149',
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
            'text': 'Persistent complement, properdin, or factor B deficiency',
            'code': '151',
          },
        },
        {
          'observationCode': {
            'text': 'Phagocytic function - Chronic granulomatous disease',
            'code': '152',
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
          'observationCode': {
            'text': 'Iatrogenic Immunosuppression',
            'code': '216',
          },
        },
        {
          'observationCode': {'text': 'Severe immunocompromise', 'code': '246'},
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
          'observationCode': {'text': 'Disorder of the thymus', 'code': '1075'},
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
            'text': 'Immunocompromised individual',
            'code': '1022',
          },
        },
      ],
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
              'vaccineType': 'IPV',
              'cvx': '10',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'IPV', 'cvx': '10', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'Poliovirus, inactivated, fractional-dose (fIPV)',
              'cvx': '324',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hep B-IPV',
              'cvx': '110',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
            },
            {'vaccineType': 'DTaP-IPV', 'cvx': '130', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT, IPV adsorbed',
              'cvx': '195',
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
              'fromPrevious': 'N',
              'fromTargetDose': '1',
              'absMinInt': '4 weeks',
              'minInt': '4 weeks',
              'earliestRecInt': '4 weeks',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'IPV',
              'cvx': '10',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'IPV', 'cvx': '10', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'Poliovirus, inactivated, fractional-dose (fIPV)',
              'cvx': '324',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hep B-IPV',
              'cvx': '110',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
            },
            {'vaccineType': 'DTaP-IPV', 'cvx': '130', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT, IPV adsorbed',
              'cvx': '195',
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
              'fromPrevious': 'N',
              'fromTargetDose': '2',
              'absMinInt': '4 weeks',
              'minInt': '4 weeks',
              'earliestRecInt': '4 weeks',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'IPV',
              'cvx': '10',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'IPV', 'cvx': '10', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'Poliovirus, inactivated, fractional-dose (fIPV)',
              'cvx': '324',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hep B-IPV',
              'cvx': '110',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
            },
            {'vaccineType': 'DTaP-IPV', 'cvx': '130', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT, IPV adsorbed',
              'cvx': '195',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
