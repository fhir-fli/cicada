import 'package:cicada/cicada.dart';

final AntigenSupportingData whoMeasles = AntigenSupportingData.fromJson({
  'targetDisease': 'Measles',
  'vaccineGroup': 'MR',
  'immunity': {
    'clinicalHistory': [
      {
        'guidelineCode': '020',
        'guidelineTitle': 'Laboratory Evidence of Immunity for Measles',
      },
      {
        'guidelineCode': '1071',
        'guidelineTitle': 'Laboratory evidence of immunity for Measles',
      },
    ],
  },
  'contraindications': {
    'vaccineGroup': {
      'contraindication': [
        {
          'observationCode': '007',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient is pregnant.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '080',
          'observationTitle': 'Adverse reaction to vaccine component',
          'contraindicationText':
              'Do not vaccinate if the patient has had an adverse reaction '
              'to a vaccine component.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '102',
          'observationTitle': 'Severe allergic reaction to gelatin',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to gelatin.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '107',
          'observationTitle': 'Severe allergic reaction to neomycin',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to neomycin.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '004',
          'observationTitle':
              'Recipient of a hematopoietic stem cell transplant',
          'contraindicationText':
              'Do not vaccinate if the patient received a hematopoietic '
              'stem cell transplant in the previous 24 months.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '013',
          'observationTitle': 'Severe Combined Immunodeficiency [SCID]',
          'contraindicationText':
              'Do not vaccinate if the patient has severe combined '
              'immunodeficiency.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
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
              'WHO Immunization in practice (2025), Table 1.10',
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
              'WHO Immunization in practice (2025), Table 1.10',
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
              'WHO Immunization in practice (2025), Table 1.10',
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
              'WHO Immunization in practice (2025), Table 1.10',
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
              'WHO Immunization in practice (2025), Table 1.10',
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
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '156',
          'observationTitle': 'Generalized malignant neoplasm',
          'contraindicationText':
              'Do not vaccinate if the patient has generalized malignant '
              'neoplasm.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '157',
          'observationTitle': 'Solid organ transplantation',
          'contraindicationText':
              'Do not vaccinate if the patient received a solid organ '
              'transplant.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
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
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '159',
          'observationTitle': 'Radiation therapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing radiation '
              'therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '168',
          'observationTitle': 'Chemotherapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing chemotherapy, '
              'including 14 days before the start of therapy and 3 months '
              'after the completion of therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '190',
          'observationTitle': 'Active treatment for hematologic malignancies',
          'contraindicationText':
              'Do not vaccinate if the patient has: Active treatment for '
              'hematologic malignancies.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '216',
          'observationTitle': 'Iatrogenic Immunosuppression',
          'contraindicationText':
              'Do not vaccinate if the patient has: Iatrogenic '
              'Immunosuppression.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '246',
          'observationTitle': 'Severe immunocompromise',
          'contraindicationText':
              'Do not vaccinate persons with severe immunocompromise.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '1072',
          'observationTitle': 'Symptomatic HIV infection or AIDS',
          'contraindicationText':
              'Do not vaccinate if the patient has: Symptomatic HIV '
              'infection or AIDS.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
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
              'WHO Immunization in practice (2025), Table 1.10',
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
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '091',
          'observationTitle':
              'Severe allergic reaction after previous dose of Measles',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Measles vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '1023',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient has: Pregnant.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
        {
          'observationCode': '1022',
          'observationTitle': 'Immunocompromised individual',
          'contraindicationText':
              'Do not vaccinate if the patient has: Immunocompromised '
              'individual.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.10',
        },
      ],
    },
    'vaccine': {
      'contraindication': [
        {
          'observationCode': '031',
          'observationTitle': 'Tuberculosis',
          'contraindicationText':
              'Do not vaccinate if the patient has active untreated '
              'tuberculosis.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '092',
          'observationTitle':
              'Severe allergic reaction after previous dose of Mumps',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Mumps vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.12',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '093',
          'observationTitle':
              'Severe allergic reaction after previous dose of Rubella',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Rubella vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.17',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '125',
          'observationTitle': 'Tetanus IG administration',
          'contraindicationText':
              'Do not vaccinate if the patient has had Tetanus IG '
              'administered in the previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '126',
          'observationTitle': 'Hep A IG administration',
          'contraindicationText':
              'Do not vaccinate if the patient has had Hepatitis A IG '
              'administered in the previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '127',
          'observationTitle': 'Hep B IG administration',
          'contraindicationText':
              'Do not vaccinate if the patient has had Hepatitis B IG '
              'administered in the previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '128',
          'observationTitle': 'Rabies IG administration',
          'contraindicationText':
              'Do not vaccinate if the patient has had Rabies IG '
              'administered in the previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '129',
          'observationTitle': 'Varicella IG administration',
          'contraindicationText':
              'Do not vaccinate if the patient has had Varicella IG '
              'administered in the previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '130',
          'observationTitle':
              'Measles prophylaxis IG administration - Standard',
          'contraindicationText':
              'Do not vaccinate if the patient has had Measles IG at a '
              'standard dose [0.25 mL/kg] administered in the previous 3 '
              'months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '131',
          'observationTitle':
              'Measles prophylaxis IG administration - Immunocompromised '
              'Contact',
          'contraindicationText':
              'Do not vaccinate if the patient has had Measles IG at an '
              'immunocompromised dose [0.5 mL/kg] administered in the '
              'previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '132',
          'observationTitle': 'RBC [adenine-saline added] blood transfusion',
          'contraindicationText':
              'Do not vaccinate if the patient has received a blood '
              'transfusion of adenine-saline added RBCs in the previous 3 '
              'months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '133',
          'observationTitle': 'Packed RBC blood transfusion',
          'contraindicationText':
              'Do not vaccinate if the patient has received a blood '
              'transfusion of packed RBCs in the previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '134',
          'observationTitle': 'Whole blood transfusion',
          'contraindicationText':
              'Do not vaccinate if the patient has received a whole blood '
              'transfusion in the previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '135',
          'observationTitle': 'Plasma/platelet products blood transfusion',
          'contraindicationText':
              'Do not vaccinate if the patient has received a blood '
              'transfusion of plasma or platelet product in the previous 3 '
              'months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '136',
          'observationTitle': 'Cytomegalovirus IGIV',
          'contraindicationText':
              'Do not vaccinate if the patient has received '
              'Cytomegalovirus IGIV in the previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '137',
          'observationTitle':
              'IGIV - Replacement therapy for immune deficiencies',
          'contraindicationText':
              'Do not vaccinate if the patient has received IGIV '
              '[Replacement therapy for immune deficiencies] in the '
              'previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '138',
          'observationTitle':
              'IGIV - Immune thrombocytopenic purpura treatment',
          'contraindicationText':
              'Do not vaccinate if the patient has received IGIV [Immune '
              'thrombocytopenic purpura treatment [400 mg/kg IV]] in the '
              'previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '139',
          'observationTitle': 'IGIV - Postexposure varicella prophylaxis',
          'contraindicationText':
              'Do not vaccinate if the patient has received IGIV '
              '[Postexposure varicella prophylaxis] in the previous 3 '
              'months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '140',
          'observationTitle':
              'IGIV - Immune thrombocytopenic purpura treatment',
          'contraindicationText':
              'Do not vaccinate if the patient has received IGIV [Immune '
              'thrombocytopenic purpura treatment [1000 mg/kg IV]] in the '
              'previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
        {
          'observationCode': '141',
          'observationTitle': 'IGIV - Kawasaki disease',
          'contraindicationText':
              'Do not vaccinate if the patient has received IGIV [Kawasaki '
              'disease] in the previous 3 months.',
          'contraindicationGuidance': 'WHO position paper, WER 2020;95(27)',
          'contraindicatedVaccine': [
            {'vaccineType': 'MMR', 'cvx': '03'},
            {'vaccineType': 'M/R', 'cvx': '04'},
            {'vaccineType': 'MMRV', 'cvx': '94'},
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Measles 2-dose series (9-month schedule)',
      'targetDisease': 'Measles',
      'vaccineGroup': 'MR',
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
              'absMinAge': '9 months',
              'minAge': '9 months',
              'earliestRecAge': '9 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'M/R',
              'cvx': '04',
              'beginAge': '6 months',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'MMR',
              'cvx': '03',
              'beginAge': '6 months',
              'forecastVaccineType': 'N',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'M/R', 'cvx': '04', 'beginAge': '6 months'},
            {'vaccineType': 'MMR', 'cvx': '03', 'beginAge': '6 months'},
            {'vaccineType': 'measles', 'cvx': '05', 'beginAge': '6 months'},
            {'vaccineType': 'MMRV', 'cvx': '94', 'beginAge': '12 months'},
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'age': [
            {
              'absMinAge': '10 months',
              'minAge': '15 months',
              'earliestRecAge': '15 months',
            },
          ],
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '4 weeks',
              'minInt': '4 weeks',
              'earliestRecInt': '6 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'M/R',
              'cvx': '04',
              'beginAge': '6 months',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'MMR',
              'cvx': '03',
              'beginAge': '6 months',
              'forecastVaccineType': 'N',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'M/R', 'cvx': '04', 'beginAge': '6 months'},
            {'vaccineType': 'MMR', 'cvx': '03', 'beginAge': '6 months'},
            {'vaccineType': 'measles', 'cvx': '05', 'beginAge': '6 months'},
            {'vaccineType': 'MMRV', 'cvx': '94', 'beginAge': '12 months'},
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO Measles 2-dose series (12-month schedule)',
      'targetDisease': 'Measles',
      'vaccineGroup': 'MR',
      'seriesType': 'Standard',
      'selectSeries': {
        'defaultSeries': 'Yes',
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
              'absMinAge': '9 months',
              'minAge': '12 months',
              'earliestRecAge': '12 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'M/R',
              'cvx': '04',
              'beginAge': '6 months',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'MMR',
              'cvx': '03',
              'beginAge': '6 months',
              'forecastVaccineType': 'N',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'M/R', 'cvx': '04', 'beginAge': '6 months'},
            {'vaccineType': 'MMR', 'cvx': '03', 'beginAge': '6 months'},
            {'vaccineType': 'measles', 'cvx': '05', 'beginAge': '6 months'},
            {'vaccineType': 'MMRV', 'cvx': '94', 'beginAge': '12 months'},
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'age': [
            {
              'absMinAge': '13 months',
              'minAge': '4 years',
              'earliestRecAge': '4 years',
            },
          ],
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '4 weeks',
              'minInt': '4 weeks',
              'earliestRecInt': '3 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'M/R',
              'cvx': '04',
              'beginAge': '6 months',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'MMR',
              'cvx': '03',
              'beginAge': '6 months',
              'forecastVaccineType': 'N',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'M/R', 'cvx': '04', 'beginAge': '6 months'},
            {'vaccineType': 'MMR', 'cvx': '03', 'beginAge': '6 months'},
            {'vaccineType': 'measles', 'cvx': '05', 'beginAge': '6 months'},
            {'vaccineType': 'MMRV', 'cvx': '94', 'beginAge': '12 months'},
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
