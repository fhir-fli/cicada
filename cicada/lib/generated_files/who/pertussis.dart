import 'package:cicada/cicada.dart';

final AntigenSupportingData whoPertussis = AntigenSupportingData.fromJson({
  'targetDisease': 'Pertussis',
  'vaccineGroup': 'DTP',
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
              'WHO Immunization in practice (2025), Table 1.13; give DT or '
              'Td: diphtheria and tetanus doses are still needed',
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
            {'vaccineType': 'DTP', 'cvx': '01'},
            {'vaccineType': 'DTaP', 'cvx': '20'},
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP, 5 pertussis antigens', 'cvx': '106'},
            {'vaccineType': 'DTaP, unspecified formulation', 'cvx': '107'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'Tdap', 'cvx': '115'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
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
            {'vaccineType': 'DTP', 'cvx': '01'},
            {'vaccineType': 'DTaP', 'cvx': '20'},
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP, 5 pertussis antigens', 'cvx': '106'},
            {'vaccineType': 'DTaP, unspecified formulation', 'cvx': '107'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'Tdap', 'cvx': '115'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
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
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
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
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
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
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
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
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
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
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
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
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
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
              'WHO Immunization in practice (2025), Table 1.2',
          'contraindicatedVaccine': [
            {'vaccineType': 'DTP', 'cvx': '01'},
            {'vaccineType': 'DTaP', 'cvx': '20'},
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP, 5 pertussis antigens', 'cvx': '106'},
            {'vaccineType': 'DTaP, unspecified formulation', 'cvx': '107'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'Tdap', 'cvx': '115'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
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
              'WHO Immunization in practice (2025), Table 1.19',
          'contraindicatedVaccine': [
            {'vaccineType': 'DTP', 'cvx': '01'},
            {'vaccineType': 'DTaP', 'cvx': '20'},
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP, 5 pertussis antigens', 'cvx': '106'},
            {'vaccineType': 'DTaP, unspecified formulation', 'cvx': '107'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'Tdap', 'cvx': '115'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Pertussis 4-dose series (3p+1)',
      'targetDisease': 'Pertussis',
      'vaccineGroup': 'DTP',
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
              'vaccineType': 'DTP',
              'cvx': '01',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'DTP', 'cvx': '01', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTaP', 'cvx': '20', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
            },
            {'vaccineType': 'DTP-Hib', 'cvx': '22', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, 5 pertussis antigens',
              'cvx': '106',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, unspecified formulation',
              'cvx': '107',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hep B-IPV',
              'cvx': '110',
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
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'DTP',
              'cvx': '01',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'DTP', 'cvx': '01', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTaP', 'cvx': '20', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
            },
            {'vaccineType': 'DTP-Hib', 'cvx': '22', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, 5 pertussis antigens',
              'cvx': '106',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, unspecified formulation',
              'cvx': '107',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hep B-IPV',
              'cvx': '110',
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
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'DTP',
              'cvx': '01',
              'beginAge': '6 weeks',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'DTP', 'cvx': '01', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTaP', 'cvx': '20', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hib-IPV',
              'cvx': '120',
              'beginAge': '6 weeks',
            },
            {'vaccineType': 'DTP-Hib', 'cvx': '22', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, 5 pertussis antigens',
              'cvx': '106',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, unspecified formulation',
              'cvx': '107',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP-Hep B-IPV',
              'cvx': '110',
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
              'latestRecAge': '23 months',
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
              'vaccineType': 'DTP',
              'cvx': '01',
              'beginAge': '12 months',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'DTaP',
              'cvx': '20',
              'beginAge': '12 months',
              'forecastVaccineType': 'N',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'DTP', 'cvx': '01', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTaP', 'cvx': '20', 'beginAge': '6 weeks'},
            {'vaccineType': 'Tdap', 'cvx': '115', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTP-Hib', 'cvx': '22', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'DTP-Hib-Hep B',
              'cvx': '102',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, 5 pertussis antigens',
              'cvx': '106',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DTaP, unspecified formulation',
              'cvx': '107',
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
              'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US',
              'cvx': '198',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
