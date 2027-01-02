import 'package:cicada/cicada.dart';

final AntigenSupportingData whoTetanus = AntigenSupportingData.fromJson({
  'targetDisease': 'Tetanus',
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
              'WHO Immunization in practice (2025), Table 1.19',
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
        },
        {
          'observationCode': '118',
          'observationTitle': 'Severe allergic reaction to tetanus toxoid',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction to tetanus toxoid.',
          'contraindicationGuidance':
              'WHO Immunization in practice (2025), Table 1.19',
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
            {'vaccineType': 'Td (adult), adsorbed', 'cvx': '09'},
            {'vaccineType': 'DTaP', 'cvx': '20'},
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
            {'vaccineType': 'DT (pediatric)', 'cvx': '28'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP, 5 pertussis antigens', 'cvx': '106'},
            {'vaccineType': 'DTaP, unspecified formulation', 'cvx': '107'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'Td (adult) preservative free', 'cvx': '113'},
            {'vaccineType': 'Tdap', 'cvx': '115'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'Td (adult)', 'cvx': '138'},
            {'vaccineType': 'Td(adult) unspecified formulation', 'cvx': '139'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {
              'vaccineType':
                  'Td, adsorbed, preservative free, adult use, Lf '
                  'unspecified',
              'cvx': '196',
            },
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
            {'vaccineType': 'Td (adult), adsorbed', 'cvx': '09'},
            {'vaccineType': 'DTaP', 'cvx': '20'},
            {'vaccineType': 'DTP-Hib', 'cvx': '22'},
            {'vaccineType': 'DT (pediatric)', 'cvx': '28'},
            {'vaccineType': 'DTaP-Hib', 'cvx': '50'},
            {'vaccineType': 'DTP-Hib-Hep B', 'cvx': '102'},
            {'vaccineType': 'DTaP, 5 pertussis antigens', 'cvx': '106'},
            {'vaccineType': 'DTaP, unspecified formulation', 'cvx': '107'},
            {'vaccineType': 'DTaP-Hep B-IPV', 'cvx': '110'},
            {'vaccineType': 'Td (adult) preservative free', 'cvx': '113'},
            {'vaccineType': 'Tdap', 'cvx': '115'},
            {'vaccineType': 'DTaP-Hib-IPV', 'cvx': '120'},
            {'vaccineType': 'DTaP-IPV', 'cvx': '130'},
            {'vaccineType': 'DTaP-IPV-HIB-HEP B, historical', 'cvx': '132'},
            {'vaccineType': 'Td (adult)', 'cvx': '138'},
            {'vaccineType': 'Td(adult) unspecified formulation', 'cvx': '139'},
            {'vaccineType': 'DTaP, IPV, Hib, HepB', 'cvx': '146'},
            {'vaccineType': 'DTAP/IPV/HIB - non-US', 'cvx': '170'},
            {
              'vaccineType':
                  'Td, adsorbed, preservative free, adult use, Lf '
                  'unspecified',
              'cvx': '196',
            },
            {'vaccineType': 'DTP-HepB-Hib Pentavalent Non-US', 'cvx': '198'},
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO Tetanus 6-dose series',
      'targetDisease': 'Tetanus',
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
            {'vaccineType': 'Td (adult)', 'cvx': '138', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'Td (adult), adsorbed',
              'cvx': '09',
              'beginAge': '7 years',
            },
            {'vaccineType': 'Tdap', 'cvx': '115', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'tetanus toxoid, adsorbed',
              'cvx': '35',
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
              'vaccineType': 'Td (adult) preservative free',
              'cvx': '113',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Td(adult) unspecified formulation',
              'cvx': '139',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType':
                  'Td, adsorbed, preservative free, adult use, Lf '
                  'unspecified',
              'cvx': '196',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'tetanus toxoid, unspecified formulation',
              'cvx': '112',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'tetanus toxoid, not adsorbed',
              'cvx': '142',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT (pediatric)',
              'cvx': '28',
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
            {'vaccineType': 'Td (adult)', 'cvx': '138', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'Td (adult), adsorbed',
              'cvx': '09',
              'beginAge': '7 years',
            },
            {'vaccineType': 'Tdap', 'cvx': '115', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'tetanus toxoid, adsorbed',
              'cvx': '35',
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
              'vaccineType': 'Td (adult) preservative free',
              'cvx': '113',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Td(adult) unspecified formulation',
              'cvx': '139',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType':
                  'Td, adsorbed, preservative free, adult use, Lf '
                  'unspecified',
              'cvx': '196',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'tetanus toxoid, unspecified formulation',
              'cvx': '112',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'tetanus toxoid, not adsorbed',
              'cvx': '142',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT (pediatric)',
              'cvx': '28',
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
            {'vaccineType': 'Td (adult)', 'cvx': '138', 'beginAge': '6 weeks'},
            {'vaccineType': 'Tdap', 'cvx': '115', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'tetanus toxoid, adsorbed',
              'cvx': '35',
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
              'vaccineType': 'Td (adult), adsorbed',
              'cvx': '09',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Td (adult) preservative free',
              'cvx': '113',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Td(adult) unspecified formulation',
              'cvx': '139',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType':
                  'Td, adsorbed, preservative free, adult use, Lf '
                  'unspecified',
              'cvx': '196',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'tetanus toxoid, unspecified formulation',
              'cvx': '112',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'tetanus toxoid, not adsorbed',
              'cvx': '142',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT (pediatric)',
              'cvx': '28',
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
          ],
          'allowableVaccine': [
            {'vaccineType': 'DTP', 'cvx': '01', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTaP', 'cvx': '20', 'beginAge': '6 weeks'},
            {'vaccineType': 'Td (adult)', 'cvx': '138', 'beginAge': '6 weeks'},
            {'vaccineType': 'Tdap', 'cvx': '115', 'beginAge': '6 weeks'},
            {
              'vaccineType': 'tetanus toxoid, adsorbed',
              'cvx': '35',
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
            {
              'vaccineType': 'Td (adult), adsorbed',
              'cvx': '09',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Td (adult) preservative free',
              'cvx': '113',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Td(adult) unspecified formulation',
              'cvx': '139',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType':
                  'Td, adsorbed, preservative free, adult use, Lf '
                  'unspecified',
              'cvx': '196',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'tetanus toxoid, unspecified formulation',
              'cvx': '112',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'tetanus toxoid, not adsorbed',
              'cvx': '142',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT (pediatric)',
              'cvx': '28',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 5',
          'age': [
            {
              'absMinAge': '4 years',
              'minAge': '4 years',
              'earliestRecAge': '4 years',
              'latestRecAge': '7 years',
            },
          ],
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '6 months',
              'minInt': '6 months',
              'earliestRecInt': '3 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Td (adult)',
              'cvx': '138',
              'beginAge': '4 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'DTP', 'cvx': '01', 'beginAge': '6 weeks'},
            {'vaccineType': 'DTaP', 'cvx': '20', 'beginAge': '6 weeks'},
            {'vaccineType': 'Td (adult)', 'cvx': '138', 'beginAge': '4 years'},
            {
              'vaccineType': 'Td (adult), adsorbed',
              'cvx': '09',
              'beginAge': '7 years',
            },
            {'vaccineType': 'Tdap', 'cvx': '115', 'beginAge': '4 years'},
            {
              'vaccineType': 'tetanus toxoid, adsorbed',
              'cvx': '35',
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
            {
              'vaccineType': 'Td (adult) preservative free',
              'cvx': '113',
              'beginAge': '4 years',
            },
            {
              'vaccineType': 'Td(adult) unspecified formulation',
              'cvx': '139',
              'beginAge': '4 years',
            },
            {
              'vaccineType':
                  'Td, adsorbed, preservative free, adult use, Lf '
                  'unspecified',
              'cvx': '196',
              'beginAge': '4 years',
            },
            {
              'vaccineType': 'tetanus toxoid, unspecified formulation',
              'cvx': '112',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'tetanus toxoid, not adsorbed',
              'cvx': '142',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'DT (pediatric)',
              'cvx': '28',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 6',
          'age': [
            {
              'absMinAge': '9 years',
              'minAge': '9 years',
              'earliestRecAge': '9 years',
              'latestRecAge': '15 years',
            },
          ],
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '6 months',
              'minInt': '6 months',
              'earliestRecInt': '5 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'Td (adult)',
              'cvx': '138',
              'beginAge': '7 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {'vaccineType': 'Td (adult)', 'cvx': '138', 'beginAge': '7 years'},
            {
              'vaccineType': 'Td (adult), adsorbed',
              'cvx': '09',
              'beginAge': '7 years',
            },
            {'vaccineType': 'Tdap', 'cvx': '115', 'beginAge': '7 years'},
            {
              'vaccineType': 'tetanus toxoid, adsorbed',
              'cvx': '35',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'Td (adult) preservative free',
              'cvx': '113',
              'beginAge': '7 years',
            },
            {
              'vaccineType': 'Td(adult) unspecified formulation',
              'cvx': '139',
              'beginAge': '7 years',
            },
            {
              'vaccineType':
                  'Td, adsorbed, preservative free, adult use, Lf '
                  'unspecified',
              'cvx': '196',
              'beginAge': '7 years',
            },
            {
              'vaccineType': 'tetanus toxoid, unspecified formulation',
              'cvx': '112',
              'beginAge': '6 weeks',
            },
            {
              'vaccineType': 'tetanus toxoid, not adsorbed',
              'cvx': '142',
              'beginAge': '6 weeks',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
