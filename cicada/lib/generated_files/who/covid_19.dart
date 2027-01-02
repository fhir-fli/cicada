import 'package:cicada/cicada.dart';

final AntigenSupportingData whoCovid19 = AntigenSupportingData.fromJson({
  'targetDisease': 'COVID-19',
  'vaccineGroup': 'COVID-19',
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
              'WER 2026;101(30): an alternative COVID-19 vaccine type may '
              'be given',
        },
        {
          'observationCode': '122',
          'observationTitle':
              'Severe allergic reaction after previous dose of COVID-19',
          'contraindicationText':
              'Do not vaccinate if the patient has had a severe allergic '
              'reaction after a previous dose of COVID-19 vaccine.',
          'contraindicationGuidance':
              'WER 2026;101(30): an alternative COVID-19 vaccine type may '
              'be given',
        },
      ],
    },
    'vaccine': {
      'contraindication': [
        {
          'observationCode': '187',
          'observationTitle': 'Allergic reaction to polysorbate 80',
          'contraindicationText':
              'Do not vaccinate if the patient has had an immediate '
              'allergic reaction of any severity to polysorbate 80.',
          'contraindicationGuidance': 'WER 2026;101(30)',
          'contraindicatedVaccine': [
            {
              'vaccineType':
                  'COVID-19 vaccine, Subunit, rS-nanoparticle+Matrix-M1 '
                  'Adjuvant, PF, 0.5 mL',
              'cvx': '211',
            },
            {
              'vaccineType':
                  'COVID-19, subunit, rS-nanoparticle, adjuvanted, PF, 5 '
                  'mcg/0.5 mL',
              'cvx': '313',
            },
          ],
        },
        {
          'observationCode': '188',
          'observationTitle': 'Known allergy to Polyethylene glycol [PEG]',
          'contraindicationText':
              'Do not vaccinate if the patient has known allergy to '
              'Polyethylene glycol [PEG].',
          'contraindicationGuidance': 'WER 2026;101(30)',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 100 mcg/0.5 mL dose',
              'cvx': '207',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 30 mcg/0.3 mL dose',
              'cvx': '208',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 30 mcg/0.3 mL dose, '
                  'tris-sucrose',
              'cvx': '217',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 10 mcg/0.2 mL dose, '
                  'tris-sucrose',
              'cvx': '218',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 3 mcg/0.2 mL dose, '
                  'tris-sucrose',
              'cvx': '219',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 50 mcg/0.5 mL dose',
              'cvx': '221',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, pediatric 50 mcg/0.5 mL dose',
              'cvx': '227',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, pediatric 25 mcg/0.25 mL dose',
              'cvx': '228',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 50 mcg/0.5 mL or '
                  '25 mcg/0.25 mL dose',
              'cvx': '229',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 10 mcg/0.2 mL',
              'cvx': '230',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 30 mcg/0.3 mL dose',
              'cvx': '300',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 10 mcg/0.2 mL dose',
              'cvx': '301',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 3 mcg/0.2 mL dose',
              'cvx': '302',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 3 mcg/0.3 mL',
              'cvx': '308',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 30 mcg/0.3 mL',
              'cvx': '309',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 10 mcg/0.3 mL',
              'cvx': '310',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 25 mcg/0.25 mL',
              'cvx': '311',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 50 mcg/0.5 mL',
              'cvx': '312',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 10 mcg/0.2 mL',
              'cvx': '334',
            },
            {
              'vaccineType':
                  'COVID-19 mRNA, bivalent, original/Omicron BA.1 Non-US '
                  'Vaccine Product (Spikevax Bivalent), Moderna',
              'cvx': '519',
            },
            {
              'vaccineType':
                  'COVID-19 mRNA, bivalent, original/Omicron BA.1 Non-US '
                  'Vaccine Product (Comirnaty Bivalent), Pfizer-BioNTech',
              'cvx': '520',
            },
          ],
        },
        {
          'observationCode': '287',
          'observationTitle':
              'Severe allergic reaction (e.g., anaphylaxis) after a '
              'previous dose or to a component of an mRNA COVID-19 vaccine',
          'contraindicationText':
              'Do not administer an mRNA COVID-19 vaccine to persons who '
              'experienced a severe allergic reaction (e.g., anaphylaxis) '
              'after a previous dose or to a component of an mRNA COVID-19 '
              'vaccine',
          'contraindicationGuidance': 'WER 2026;101(30)',
          'contraindicatedVaccine': [
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 100 mcg/0.5 mL dose',
              'cvx': '207',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 30 mcg/0.3 mL dose',
              'cvx': '208',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 30 mcg/0.3 mL dose, '
                  'tris-sucrose',
              'cvx': '217',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 10 mcg/0.2 mL dose, '
                  'tris-sucrose',
              'cvx': '218',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 3 mcg/0.2 mL dose, '
                  'tris-sucrose',
              'cvx': '219',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 50 mcg/0.5 mL dose',
              'cvx': '221',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, pediatric 50 mcg/0.5 mL dose',
              'cvx': '227',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, pediatric 25 mcg/0.25 mL dose',
              'cvx': '228',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 50 mcg/0.5 mL or '
                  '25 mcg/0.25 mL dose',
              'cvx': '229',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 10 mcg/0.2 mL',
              'cvx': '230',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 30 mcg/0.3 mL dose',
              'cvx': '300',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 10 mcg/0.2 mL dose',
              'cvx': '301',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 3 mcg/0.2 mL dose',
              'cvx': '302',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 3 mcg/0.3 mL',
              'cvx': '308',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 30 mcg/0.3 mL',
              'cvx': '309',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 10 mcg/0.3 mL',
              'cvx': '310',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 25 mcg/0.25 mL',
              'cvx': '311',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 50 mcg/0.5 mL',
              'cvx': '312',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 10 mcg/0.2 mL',
              'cvx': '334',
            },
            {
              'vaccineType':
                  'COVID-19 mRNA, bivalent, original/Omicron BA.1 Non-US '
                  'Vaccine Product (Spikevax Bivalent), Moderna',
              'cvx': '519',
            },
            {
              'vaccineType':
                  'COVID-19 mRNA, bivalent, original/Omicron BA.1 Non-US '
                  'Vaccine Product (Comirnaty Bivalent), Pfizer-BioNTech',
              'cvx': '520',
            },
          ],
        },
        {
          'observationCode': '288',
          'observationTitle':
              'Severe allergic reaction (e.g., anaphylaxis) after a '
              'previous dose or to a component of a Novavax COVID-19 '
              'vaccine',
          'contraindicationText':
              'Do not administer a Novavax COVID-19 vaccine to persons who '
              'experienced a severe allergic reaction (e.g., anaphylaxis) '
              'after a previous dose or to a component of a Novavax '
              'COVID-19 vaccine',
          'contraindicationGuidance': 'WER 2026;101(30)',
          'contraindicatedVaccine': [
            {
              'vaccineType':
                  'COVID-19 vaccine, Subunit, rS-nanoparticle+Matrix-M1 '
                  'Adjuvant, PF, 0.5 mL',
              'cvx': '211',
            },
            {
              'vaccineType':
                  'COVID-19, subunit, rS-nanoparticle, adjuvanted, PF, 5 '
                  'mcg/0.5 mL',
              'cvx': '313',
            },
          ],
        },
      ],
    },
  },
  'series': [
    {
      'seriesName': 'WHO COVID-19 high-priority 2-dose series',
      'targetDisease': 'COVID-19',
      'vaccineGroup': 'COVID-19',
      'seriesType': 'Risk',
      'selectSeries': {
        'defaultSeries': 'No',
        'productPath': 'No',
        'seriesGroupName': 'High Priority',
        'seriesGroup': '1',
        'seriesPriority': 'A',
        'seriesPreference': '1',
      },
      'indication': [
        {
          'observationCode': {'text': 'Healthcare worker', 'code': '1020'},
        },
        {
          'observationCode': {'text': 'Health care personnel', 'code': '055'},
        },
        {
          'observationCode': {'text': 'Older adult 60+ years', 'code': '1021'},
          'description': 'Patient is an older adult (60 years or older)',
          'beginAge': '60 years',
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
      ],
      'seriesDose': [
        {
          'doseNumber': 'Dose 1',
          'age': [
            {
              'absMinAge': '12 years',
              'minAge': '18 years',
              'earliestRecAge': '18 years',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 30 mcg/0.3 mL dose',
              'cvx': '208',
              'beginAge': '12 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 100 mcg/0.5 mL dose',
              'cvx': '207',
              'beginAge': '12 years',
              'forecastVaccineType': 'N',
            },
            {
              'vaccineType':
                  'COVID-19, subunit, rS-nanoparticle, adjuvanted, PF, 5 '
                  'mcg/0.5 mL',
              'cvx': '313',
              'beginAge': '12 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 30 mcg/0.3 mL dose',
              'cvx': '208',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 100 mcg/0.5 mL dose',
              'cvx': '207',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'SARS-COV-2 (COVID-19) vaccine, vector non-replicating, '
                  'recombinant spike protein-Ad26, preservative free, 0.5 '
                  'mL',
              'cvx': '212',
              'beginAge': '18 years',
            },
            {
              'vaccineType':
                  'COVID-19 vaccine, Subunit, rS-nanoparticle+Matrix-M1 '
                  'Adjuvant, PF, 0.5 mL',
              'cvx': '211',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'SARS-COV-2 (COVID-19), vaccine Unspecified Formulation',
              'cvx': '213',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 30 mcg/0.3 mL dose, '
                  'tris-sucrose',
              'cvx': '217',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 10 mcg/0.2 mL dose, '
                  'tris-sucrose',
              'cvx': '218',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 3 mcg/0.2 mL dose, '
                  'tris-sucrose',
              'cvx': '219',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 50 mcg/0.5 mL dose',
              'cvx': '221',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, pediatric 50 mcg/0.5 mL dose',
              'cvx': '227',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, pediatric 25 mcg/0.25 mL dose',
              'cvx': '228',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 50 mcg/0.5 mL or '
                  '25 mcg/0.25 mL dose',
              'cvx': '229',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 10 mcg/0.2 mL',
              'cvx': '230',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 30 mcg/0.3 mL dose',
              'cvx': '300',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 10 mcg/0.2 mL dose',
              'cvx': '301',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 3 mcg/0.2 mL dose',
              'cvx': '302',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 3 mcg/0.3 mL',
              'cvx': '308',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 30 mcg/0.3 mL',
              'cvx': '309',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 10 mcg/0.3 mL',
              'cvx': '310',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 25 mcg/0.25 mL',
              'cvx': '311',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 50 mcg/0.5 mL',
              'cvx': '312',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, subunit, rS-nanoparticle, adjuvanted, PF, 5 '
                  'mcg/0.5 mL',
              'cvx': '313',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 10 mcg/0.2 mL',
              'cvx': '334',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 Non-US Vaccine, Product Unknown',
              'cvx': '500',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 IV Non-US Vaccine (QAZCOVID-IN)',
              'cvx': '501',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 IV Non-US Vaccine (COVAXIN)',
              'cvx': '502',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 LAV Non-US Vaccine (COVIVAC)',
              'cvx': '503',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 VVnr Non-US Vaccine (Sputnik Light)',
              'cvx': '504',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 VVnr Non-US Vaccine (Sputnik V)',
              'cvx': '505',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 VVnr Non-US Vaccine (CanSino Biological '
                  'Inc./Beijing Institute of Biotechnology)',
              'cvx': '506',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 PS Non-US Vaccine (Anhui Zhifei Longcom '
                  'Biopharmaceutical + Institute of Microbiology Chinese '
                  'academy of Sciences)',
              'cvx': '507',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 PS Non-US Vaccine (Jiangsu Province Centers '
                  'for Disease Control and Prevention)',
              'cvx': '508',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 PS Non-US Vaccine (EpiVacCorona)',
              'cvx': '509',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 IV Non-US Vaccine (BIBP, Sinopharm)',
              'cvx': '510',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 IV Non-US Vaccine (CoronaVac, Sinovac)',
              'cvx': '511',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 VLP Non-US Vaccine (Medicago, Covifenz)',
              'cvx': '512',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 PS Non-US Vaccine (Anhui Zhifei Longcom, '
                  'Zifivax)',
              'cvx': '513',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 DNA Non-US Vaccine (Zydus Cadila, ZyCoV-D)',
              'cvx': '514',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 PS Non-US Vaccine (Medigen, MVC-COV1901)',
              'cvx': '515',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 Inactivated Non-US Vaccine (Minhai '
                  'Biotechnology Co, KCONVAC)',
              'cvx': '516',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 PS Non-US Vaccine (Biological E Limited, '
                  'Corbevax)',
              'cvx': '517',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 Inactivated Non-US Vaccine (VLA2001, Valneva)',
              'cvx': '518',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 mRNA, bivalent, original/Omicron BA.1 Non-US '
                  'Vaccine Product (Spikevax Bivalent), Moderna',
              'cvx': '519',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 mRNA, bivalent, original/Omicron BA.1 Non-US '
                  'Vaccine Product (Comirnaty Bivalent), Pfizer-BioNTech',
              'cvx': '520',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 SP, protein-based, adjuvanted (VidPrevtyn '
                  'Beta), Sanofi-GSK',
              'cvx': '521',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 vaccine, vector-nr, rS-ChAdOx1, PF, 0.5 mL',
              'cvx': '210',
              'beginAge': '12 years',
            },
          ],
          'recurringDose': 'No',
        },
        {
          'doseNumber': 'Dose 2',
          'interval': [
            {
              'fromPrevious': 'Y',
              'absMinInt': '3 weeks',
              'minInt': '4 weeks',
              'earliestRecInt': '4 weeks',
            },
          ],
          'preferableVaccine': [
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 30 mcg/0.3 mL dose',
              'cvx': '208',
              'beginAge': '12 years',
              'forecastVaccineType': 'Y',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 100 mcg/0.5 mL dose',
              'cvx': '207',
              'beginAge': '12 years',
              'forecastVaccineType': 'N',
            },
            {
              'vaccineType':
                  'COVID-19, subunit, rS-nanoparticle, adjuvanted, PF, 5 '
                  'mcg/0.5 mL',
              'cvx': '313',
              'beginAge': '12 years',
              'forecastVaccineType': 'Y',
            },
          ],
          'allowableVaccine': [
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 30 mcg/0.3 mL dose',
              'cvx': '208',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 100 mcg/0.5 mL dose',
              'cvx': '207',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 vaccine, Subunit, rS-nanoparticle+Matrix-M1 '
                  'Adjuvant, PF, 0.5 mL',
              'cvx': '211',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'SARS-COV-2 (COVID-19), vaccine Unspecified Formulation',
              'cvx': '213',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 30 mcg/0.3 mL dose, '
                  'tris-sucrose',
              'cvx': '217',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 10 mcg/0.2 mL dose, '
                  'tris-sucrose',
              'cvx': '218',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, 3 mcg/0.2 mL dose, '
                  'tris-sucrose',
              'cvx': '219',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 50 mcg/0.5 mL dose',
              'cvx': '221',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, pediatric 50 mcg/0.5 mL dose',
              'cvx': '227',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, pediatric 25 mcg/0.25 mL dose',
              'cvx': '228',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 50 mcg/0.5 mL or '
                  '25 mcg/0.25 mL dose',
              'cvx': '229',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 10 mcg/0.2 mL',
              'cvx': '230',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 30 mcg/0.3 mL dose',
              'cvx': '300',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 10 mcg/0.2 mL dose',
              'cvx': '301',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, bivalent, PF, 3 mcg/0.2 mL dose',
              'cvx': '302',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 3 mcg/0.3 mL',
              'cvx': '308',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 30 mcg/0.3 mL',
              'cvx': '309',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, mRNA, LNP-S, PF, tris-sucrose, 10 mcg/0.3 mL',
              'cvx': '310',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 25 mcg/0.25 mL',
              'cvx': '311',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 50 mcg/0.5 mL',
              'cvx': '312',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19, subunit, rS-nanoparticle, adjuvanted, PF, 5 '
                  'mcg/0.5 mL',
              'cvx': '313',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19, mRNA, LNP-S, PF, 10 mcg/0.2 mL',
              'cvx': '334',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 Non-US Vaccine, Product Unknown',
              'cvx': '500',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 IV Non-US Vaccine (QAZCOVID-IN)',
              'cvx': '501',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 IV Non-US Vaccine (COVAXIN)',
              'cvx': '502',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 LAV Non-US Vaccine (COVIVAC)',
              'cvx': '503',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 VVnr Non-US Vaccine (Sputnik Light)',
              'cvx': '504',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 VVnr Non-US Vaccine (Sputnik V)',
              'cvx': '505',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 VVnr Non-US Vaccine (CanSino Biological '
                  'Inc./Beijing Institute of Biotechnology)',
              'cvx': '506',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 PS Non-US Vaccine (Anhui Zhifei Longcom '
                  'Biopharmaceutical + Institute of Microbiology Chinese '
                  'academy of Sciences)',
              'cvx': '507',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 PS Non-US Vaccine (Jiangsu Province Centers '
                  'for Disease Control and Prevention)',
              'cvx': '508',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 PS Non-US Vaccine (EpiVacCorona)',
              'cvx': '509',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 IV Non-US Vaccine (BIBP, Sinopharm)',
              'cvx': '510',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 IV Non-US Vaccine (CoronaVac, Sinovac)',
              'cvx': '511',
              'beginAge': '12 years',
            },
            {
              'vaccineType': 'COVID-19 VLP Non-US Vaccine (Medicago, Covifenz)',
              'cvx': '512',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 PS Non-US Vaccine (Anhui Zhifei Longcom, '
                  'Zifivax)',
              'cvx': '513',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 DNA Non-US Vaccine (Zydus Cadila, ZyCoV-D)',
              'cvx': '514',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 PS Non-US Vaccine (Medigen, MVC-COV1901)',
              'cvx': '515',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 Inactivated Non-US Vaccine (Minhai '
                  'Biotechnology Co, KCONVAC)',
              'cvx': '516',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 PS Non-US Vaccine (Biological E Limited, '
                  'Corbevax)',
              'cvx': '517',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 Inactivated Non-US Vaccine (VLA2001, Valneva)',
              'cvx': '518',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 mRNA, bivalent, original/Omicron BA.1 Non-US '
                  'Vaccine Product (Spikevax Bivalent), Moderna',
              'cvx': '519',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 mRNA, bivalent, original/Omicron BA.1 Non-US '
                  'Vaccine Product (Comirnaty Bivalent), Pfizer-BioNTech',
              'cvx': '520',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 SP, protein-based, adjuvanted (VidPrevtyn '
                  'Beta), Sanofi-GSK',
              'cvx': '521',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'COVID-19 vaccine, vector-nr, rS-ChAdOx1, PF, 0.5 mL',
              'cvx': '210',
              'beginAge': '12 years',
            },
            {
              'vaccineType':
                  'SARS-COV-2 (COVID-19) vaccine, vector non-replicating, '
                  'recombinant spike protein-Ad26, preservative free, 0.5 '
                  'mL',
              'cvx': '212',
              'beginAge': '12 years',
            },
          ],
          'recurringDose': 'No',
        },
      ],
    },
  ],
});
