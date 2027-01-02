import 'package:cicada/cicada.dart';

final AntigenSupportingData whoTuberculosis = AntigenSupportingData.fromJson({
  'targetDisease': 'Tuberculosis',
  'vaccineGroup': 'BCG',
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
              'WHO Immunization in practice (2025), Table 1.20',
        },
        {
          'observationCode': '007',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient is pregnant.',
          'contraindicationGuidance': 'WHO position paper, WER 2018;93(8)',
        },
        {
          'observationCode': '1023',
          'observationTitle': 'Pregnant',
          'contraindicationText':
              'Do not vaccinate if the patient has: Pregnant.',
          'contraindicationGuidance': 'WHO position paper, WER 2018;93(8)',
        },
        {
          'observationCode': '013',
          'observationTitle': 'Severe Combined Immunodeficiency [SCID]',
          'contraindicationText':
              'Do not vaccinate if the patient has severe combined '
              'immunodeficiency.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '151',
          'observationTitle':
              'Persistent complement, properdin, or factor B deficiency',
          'contraindicationText':
              'Do not vaccinate if the patient has: Persistent complement, '
              'properdin, or factor B deficiency.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '152',
          'observationTitle':
              'Phagocytic function - Chronic granulomatous disease',
          'contraindicationText':
              'Do not vaccinate if the patient has phagocytic function - '
              'chronic granulomatous disease.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '004',
          'observationTitle':
              'Recipient of a hematopoietic stem cell transplant',
          'contraindicationText':
              'Do not vaccinate if the patient received a hematopoietic '
              'stem cell transplant in the previous 24 months.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '155',
          'observationTitle': 'HIV/AIDS - not severely immunocompromised',
          'contraindicationText':
              'Do not vaccinate if the patient has: HIV/AIDS - not '
              'severely immunocompromised.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '186',
          'observationTitle': 'HIV Infection',
          'contraindicationText':
              'Do not vaccinate if the patient has an HIV Infection.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '1072',
          'observationTitle': 'Symptomatic HIV infection or AIDS',
          'contraindicationText':
              'Do not vaccinate if the patient has: Symptomatic HIV '
              'infection or AIDS.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '156',
          'observationTitle': 'Generalized malignant neoplasm',
          'contraindicationText':
              'Do not vaccinate if the patient has generalized malignant '
              'neoplasm.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '198',
          'observationTitle': 'Cancer',
          'contraindicationText':
              'Do not vaccinate if the patient has: Cancer.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '189',
          'observationTitle': 'Active treatment for solid tumors',
          'contraindicationText':
              'Do not vaccinate if the patient has: Active treatment for '
              'solid tumors.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '190',
          'observationTitle': 'Active treatment for hematologic malignancies',
          'contraindicationText':
              'Do not vaccinate if the patient has: Active treatment for '
              'hematologic malignancies.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '157',
          'observationTitle': 'Solid organ transplantation',
          'contraindicationText':
              'Do not vaccinate if the patient received a solid organ '
              'transplant.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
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
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '159',
          'observationTitle': 'Radiation therapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing radiation '
              'therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '168',
          'observationTitle': 'Chemotherapy',
          'contraindicationText':
              'Do not vaccinate if the patient is undergoing chemotherapy, '
              'including 14 days before the start of therapy and 3 months '
              'after the completion of therapy.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '216',
          'observationTitle': 'Iatrogenic Immunosuppression',
          'contraindicationText':
              'Do not vaccinate if the patient has: Iatrogenic '
              'Immunosuppression.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '246',
          'observationTitle': 'Severe immunocompromise',
          'contraindicationText':
              'Do not vaccinate persons with severe immunocompromise.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
        {
          'observationCode': '1022',
          'observationTitle': 'Immunocompromised individual',
          'contraindicationText':
              'Do not vaccinate if the patient has: Immunocompromised '
              'individual.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.20; vaccinate '
              'if HIV infected, on antiretroviral therapy, clinically well '
              'and immunologically stable',
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Tuberculosis 1-dose series',
      'targetDisease': 'Tuberculosis',
      'vaccineGroup': 'BCG',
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
              'absMinAge': '0 days',
              'minAge': '0 days',
              'earliestRecAge': '0 days',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'BCG',
              'cvx': '19',
              'beginAge': '0 days',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'BCG', 'cvx': '19', 'beginAge': '0 days'},
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
