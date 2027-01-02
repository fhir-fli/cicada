import 'package:cicada/cicada.dart';

final AntigenSupportingData whoHib = AntigenSupportingData.fromJson({
  'targetDisease': 'Hib',
  'vaccineGroup': 'Hib',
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
              'WHO Immunization in practice (2025), Table 1.3',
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
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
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
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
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
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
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
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
          ],
        },
        {
          'observationCode': '095',
          'observationTitle':
              'Severe allergic reaction after previous dose of Meningococcal',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of Meningococcal vaccine.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.11',
          'contraindicatedVaccine': [
            {'vaccineType': 'Meningococcal C/Y-HIB PRP', 'cvx': '148'},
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
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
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
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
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
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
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
            {'vaccineType': 'Hib-Hep B', 'cvx': '51'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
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
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
          ],
        },
        {
          'observationCode': '117',
          'observationTitle': 'Severe allergic reaction to diphtheria toxoid',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to diphtheria toxoid.',
          'contraindicationGuidance':
              'WHO position paper, WER 2013;88(39): diphtheria toxoid or '
              'CRM197 carrier',
          'contraindicatedVaccine': [
            {'vaccineType': 'Hib (PRP-D)', 'cvx': '46'},
            {'vaccineType': 'Hib (HbOC)', 'cvx': '47'},
            {'vaccineType': 'Hib, unspecified formulation', 'cvx': '17'},
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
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
            {'vaccineType': 'Hib (PRP-T)', 'cvx': '48'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'Meningococcal C/Y-HIB PRP', 'cvx': '148'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
            {'vaccineType': 'Hib, unspecified formulation', 'cvx': '17'},
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Hib 3-dose series',
      'targetDisease': 'Hib',
      'vaccineGroup': 'Hib',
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
              'absMinAge': '6 weeks',
              'minAge': '6 weeks',
              'earliestRecAge': '6 weeks',
              'maxAge': '5 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'endAge': '5 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib, unspecified formulation',
              'cvx': '17',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib-Hep B',
              'cvx': '51',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-D)',
              'cvx': '46',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (HbOC)',
              'cvx': '47',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib',
              'cvx': '22',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib',
              'cvx': '50',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Meningococcal C/Y-HIB PRP',
              'cvx': '148',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
              'endAge': '5 years',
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
              'maxAge': '5 years',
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
              'endAge': '5 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib, unspecified formulation',
              'cvx': '17',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib-Hep B',
              'cvx': '51',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-D)',
              'cvx': '46',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (HbOC)',
              'cvx': '47',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib',
              'cvx': '22',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib',
              'cvx': '50',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Meningococcal C/Y-HIB PRP',
              'cvx': '148',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
              'endAge': '5 years',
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
              'maxAge': '5 years',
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
              'endAge': '5 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib, unspecified formulation',
              'cvx': '17',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib-Hep B',
              'cvx': '51',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-D)',
              'cvx': '46',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (HbOC)',
              'cvx': '47',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib',
              'cvx': '22',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib',
              'cvx': '50',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Meningococcal C/Y-HIB PRP',
              'cvx': '148',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
    {
      'seriesName': 'WHO Hib 4-dose series (3p+1)',
      'targetDisease': 'Hib',
      'vaccineGroup': 'Hib',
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
              'absMinAge': '6 weeks',
              'minAge': '6 weeks',
              'earliestRecAge': '6 weeks',
              'maxAge': '5 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'endAge': '5 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib, unspecified formulation',
              'cvx': '17',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib-Hep B',
              'cvx': '51',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-D)',
              'cvx': '46',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (HbOC)',
              'cvx': '47',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib',
              'cvx': '22',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib',
              'cvx': '50',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Meningococcal C/Y-HIB PRP',
              'cvx': '148',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
              'endAge': '5 years',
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
              'maxAge': '5 years',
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
              'endAge': '5 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib, unspecified formulation',
              'cvx': '17',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib-Hep B',
              'cvx': '51',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-D)',
              'cvx': '46',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (HbOC)',
              'cvx': '47',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib',
              'cvx': '22',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib',
              'cvx': '50',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Meningococcal C/Y-HIB PRP',
              'cvx': '148',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
              'endAge': '5 years',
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
              'maxAge': '5 years',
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
              'endAge': '5 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib, unspecified formulation',
              'cvx': '17',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib-Hep B',
              'cvx': '51',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-D)',
              'cvx': '46',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (HbOC)',
              'cvx': '47',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib',
              'cvx': '22',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib',
              'cvx': '50',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Meningococcal C/Y-HIB PRP',
              'cvx': '148',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 4',
          'age': [
            {
              'absMinAge': '12 months',
              'minAge': '12 months',
              'earliestRecAge': '12 months',
              'latestRecAge': '15 months',
              'maxAge': '5 years',
            },
          ],
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '8 weeks',
              'minInt': '8 weeks',
              'earliestRecInt': '8 months',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'endAge': '5 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'Hib (PRP-T)',
              'cvx': '48',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib, unspecified formulation',
              'cvx': '17',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib-Hep B',
              'cvx': '51',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-D)',
              'cvx': '46',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (HbOC)',
              'cvx': '47',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Hib (PRP-OMP)',
              'cvx': '49',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib',
              'cvx': '22',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib',
              'cvx': '50',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP-IPV-HIB-HEP B, historical',
              'cvx': '132',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTaP, IPV, Hib, HepB',
              'cvx': '146',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'Meningococcal C/Y-HIB PRP',
              'cvx': '148',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
            {
              'vaccineType': 'DTAP/IPV/HIB - non-US',
              'cvx': '170',
              'beginAge': '6 weeks',
              'endAge': '5 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
