import 'package:cicada/cicada.dart';

final AntigenSupportingData whoHepb = AntigenSupportingData.fromJson({
  'targetDisease': 'HepB',
  'vaccineGroup': 'HepB',
  'immunity': {
    'clinicalHistory': [
      {
        'guidelineCode': '019',
        'guidelineTitle':
            'Laboratory Evidence of Immunity or confirmation of Hepatitis '
            'B disease',
      },
      {
        'guidelineCode': '1070',
        'guidelineTitle':
            'Serologic evidence of immunity (anti-HBs ≥10 mIU/mL)',
      },
    ],
  },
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
              'WHO Immunization in practice (2025), Table 1.4',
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
        },
        {
          'observationCode': '110',
          'observationTitle': 'Hypersensitivity to yeast',
          'contraindicationText':
              'Do not vaccinate if the patient has a hypersensitivity to '
              'yeast.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.4',
        },
      ],
    },
    'vaccine': {
      'contraindication': [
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
          'contraindicatedVaccine': [
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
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
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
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
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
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
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
          ],
        },
        {
          'observationCode': '096',
          'observationTitle':
              'Severe allergic reaction after previous dose of Hepatitis A',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Hepatitis A vaccine.',
          'contraindicationGuidance': 'WHO position paper, WER 2022;97(40)',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hep A-Hep B', 'cvx': '104'},
            {'vaccineType': 'Hep A-Hep B, pediatric/adolescent', 'cvx': '193'},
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
            {'vaccineType': 'Hib-Hep B', 'cvx': '51'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
          ],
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
          'contraindicatedVaccine': [
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
          ],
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
          'contraindicatedVaccine': [
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
          ],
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
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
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
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
          ],
        },
        {
          'observationCode': '118',
          'observationTitle': 'Severe allergic reaction to tetanus toxoid',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to tetanus toxoid.',
          'contraindicationGuidance':
              'WHO position paper, WER 2013;88(39): tetanus toxoid carrier',
          'contraindicatedVaccine': [
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO HepB 3-dose series',
      'targetDisease': 'HepB',
      'vaccineGroup': 'HepB',
      'seriesType': 'Standard',
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'Standard',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '1',
        'maxAgeToStart': '12 months',
      },
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '0 days',
              'minAge': '0 days',
              'earliestRecAge': '0 days',
              'latestRecAge': '24 hours',
              'maxAge': '12 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hep B, adult', 'cvx': '43', 'beginAge': '0 days'},
            {
              'vaccineType': 'Hep B, unspecified formulation',
              'cvx': '45',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hib-Hep B', 'cvx': '51', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Hep B, adolescent/high risk infant',
              'cvx': '42',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, dialysis',
              'cvx': '44',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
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
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'Hep B, adjuvanted',
              'cvx': '189',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'HepB recombinant, 3-antigen, Al(OH)3',
              'cvx': '220',
              'beginAge': '18 years',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'age': [
            {
              'absMinAge': '4 weeks',
              'minAge': '4 weeks',
              'earliestRecAge': '6 weeks',
              'maxAge': '7 years',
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
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hep B, adult', 'cvx': '43', 'beginAge': '0 days'},
            {'vaccineType': 'Hib-Hep B', 'cvx': '51', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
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
              'vaccineType': 'Hep B, adolescent/high risk infant',
              'cvx': '42',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, dialysis',
              'cvx': '44',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, unspecified formulation',
              'cvx': '45',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'Hep B, adjuvanted',
              'cvx': '189',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'HepB recombinant, 3-antigen, Al(OH)3',
              'cvx': '220',
              'beginAge': '18 years',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 3',
          'age': [
            {
              'absMinAge': '8 weeks',
              'minAge': '8 weeks',
              'earliestRecAge': '14 weeks',
              'maxAge': '7 years',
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
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hep B, adult', 'cvx': '43', 'beginAge': '0 days'},
            {'vaccineType': 'Hib-Hep B', 'cvx': '51', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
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
              'vaccineType': 'Hep B, adolescent/high risk infant',
              'cvx': '42',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, dialysis',
              'cvx': '44',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, unspecified formulation',
              'cvx': '45',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'Hep B, adjuvanted',
              'cvx': '189',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'HepB recombinant, 3-antigen, Al(OH)3',
              'cvx': '220',
              'beginAge': '18 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO HepB 3-dose series (0, 1, 6 months)',
      'targetDisease': 'HepB',
      'vaccineGroup': 'HepB',
      'seriesType': 'Standard',
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'Standard',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '2',
        'minAgeToStart': '12 months',
        'maxAgeToStart': '15 years',
      },
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '0 days',
              'minAge': '12 months',
              'earliestRecAge': '12 months',
              'maxAge': '15 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
              'endAge': '15 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hep B, adult',
              'cvx': '43',
              'beginAge': '15 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hep B, adult', 'cvx': '43', 'beginAge': '0 days'},
            {
              'vaccineType': 'Hep B, unspecified formulation',
              'cvx': '45',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hib-Hep B', 'cvx': '51', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Hep B, adolescent/high risk infant',
              'cvx': '42',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, dialysis',
              'cvx': '44',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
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
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'Hep B, adjuvanted',
              'cvx': '189',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'HepB recombinant, 3-antigen, Al(OH)3',
              'cvx': '220',
              'beginAge': '18 years',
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
              'earliestRecInt': '1 month',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
              'endAge': '15 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hep B, adult',
              'cvx': '43',
              'beginAge': '15 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hep B, adult', 'cvx': '43', 'beginAge': '0 days'},
            {'vaccineType': 'Hib-Hep B', 'cvx': '51', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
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
              'vaccineType': 'Hep B, adolescent/high risk infant',
              'cvx': '42',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, dialysis',
              'cvx': '44',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, unspecified formulation',
              'cvx': '45',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'Hep B, adjuvanted',
              'cvx': '189',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'HepB recombinant, 3-antigen, Al(OH)3',
              'cvx': '220',
              'beginAge': '18 years',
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
              'minInt': '4 weeks',
              'earliestRecInt': '4 weeks',
            },
            {
              'fromPrevious': 'N',
              'fromTargetDose': '1',
              'absMinInt': '16 weeks',
              'minInt': '6 months',
              'earliestRecInt': '6 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
              'endAge': '15 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hep B, adult',
              'cvx': '43',
              'beginAge': '15 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hep B, adult', 'cvx': '43', 'beginAge': '0 days'},
            {'vaccineType': 'Hib-Hep B', 'cvx': '51', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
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
              'vaccineType': 'Hep B, adolescent/high risk infant',
              'cvx': '42',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, dialysis',
              'cvx': '44',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, unspecified formulation',
              'cvx': '45',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'Hep B, adjuvanted',
              'cvx': '189',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'HepB recombinant, 3-antigen, Al(OH)3',
              'cvx': '220',
              'beginAge': '18 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO HepB adult 3-dose series (0, 1, 6 months)',
      'targetDisease': 'HepB',
      'vaccineGroup': 'HepB',
      'seriesType': 'Standard',
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'Standard',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '3',
        'minAgeToStart': '15 years',
      },
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '15 years',
              'minAge': '15 years',
              'earliestRecAge': '15 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
              'endAge': '15 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hep B, adult',
              'cvx': '43',
              'beginAge': '15 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hep B, adult', 'cvx': '43', 'beginAge': '0 days'},
            {
              'vaccineType': 'Hep B, unspecified formulation',
              'cvx': '45',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hib-Hep B', 'cvx': '51', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Hep B, adolescent/high risk infant',
              'cvx': '42',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, dialysis',
              'cvx': '44',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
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
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'Hep B, adjuvanted',
              'cvx': '189',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'HepB recombinant, 3-antigen, Al(OH)3',
              'cvx': '220',
              'beginAge': '18 years',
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
              'earliestRecInt': '1 month',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
              'endAge': '15 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hep B, adult',
              'cvx': '43',
              'beginAge': '15 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hep B, adult', 'cvx': '43', 'beginAge': '0 days'},
            {'vaccineType': 'Hib-Hep B', 'cvx': '51', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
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
              'vaccineType': 'Hep B, adolescent/high risk infant',
              'cvx': '42',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, dialysis',
              'cvx': '44',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, unspecified formulation',
              'cvx': '45',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'Hep B, adjuvanted',
              'cvx': '189',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'HepB recombinant, 3-antigen, Al(OH)3',
              'cvx': '220',
              'beginAge': '18 years',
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
              'minInt': '4 weeks',
              'earliestRecInt': '4 weeks',
            },
            {
              'fromPrevious': 'N',
              'fromTargetDose': '1',
              'absMinInt': '16 weeks',
              'minInt': '6 months',
              'earliestRecInt': '6 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
              'endAge': '15 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hep B, adult',
              'cvx': '43',
              'beginAge': '15 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Hep B, adolescent or pediatric',
              'cvx': '08',
              'beginAge': '0 days',
            },
            {'vaccineType': 'Hep B, adult', 'cvx': '43', 'beginAge': '0 days'},
            {'vaccineType': 'Hib-Hep B', 'cvx': '51', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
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
              'vaccineType': 'Hep B, adolescent/high risk infant',
              'cvx': '42',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, dialysis',
              'cvx': '44',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep B, unspecified formulation',
              'cvx': '45',
              'beginAge': '0 days',
            },
            {
              'vaccineType': 'Hep A-Hep B',
              'cvx': '104',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'Hep A-Hep B, pediatric/adolescent',
              'cvx': '193',
              'beginAge': '1 year',
            },
            {
              'vaccineType': 'Hep B, adjuvanted',
              'cvx': '189',
              'beginAge': '18 years',
            },
            {
              'vaccineType': 'HepB recombinant, 3-antigen, Al(OH)3',
              'cvx': '220',
              'beginAge': '18 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
