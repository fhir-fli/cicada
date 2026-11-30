#!/usr/bin/env python3
"""Claude's proposals for SNOMED-SUBTYPE-REVIEW.tsv, one rule list per observation.

WHY. Every row on the sheet is a SNOMED concept that reaches a CDSi observation
only through a CDC code broader than the observation. Each is proposed here
by applying OpenEvidence's rulings on the same observation's ICD-10-CM rows
(CROSSWALK-REVIEW.tsv 'decided by'), named in the reason. A concept those
rulings do not settle is marked unsure. Written 2026-11-29 after reading every
row; the rules are the record of that reading.

Rules are tried in order and the first match wins. Every observation on the
sheet needs a rule list, and the last rule of each list is the one the
remaining rows were read against. A row whose proposal is already filled is
left alone, so a proposal changed by hand survives a rerun. The decision
column is never written: every row goes to OpenEvidence
(write_oe_code_questions.py) and asserts nothing until it is decided.

Usage: propose_snomed_subtypes.py <SNOMED-SUBTYPE-REVIEW.tsv>
"""
import csv
import re
import sys

OE19 = 'OpenEvidence 2026-10-19'
OE21 = 'OpenEvidence 2026-10-21'

# (pattern, proposal, unsure, reason). Patterns are case-insensitive.
# The ruling each reason applies, cited by date; the clause after it is this row's part.
HEART = f'{OE21} on this condition'
VASC = f'{OE21} on this condition'
BLOOD = f'{OE21} on this condition'
MALIGN = (f'{OE21}: hematologic and other malignancy, and myeloproliferative, myelodysplastic and '
          'lymphoproliferative neoplasms, are immunocompromising conditions, not this one')
LUNG = f'{OE21}: the lower respiratory tract only'
TRANSPLANT = f'{OE21} on this condition'
VACCINE = f'{OE21}: a severe allergic reaction, not an adverse effect'
DRUG = f'{OE19}: illicit drug use as CDC defines it (2012)'
RADIO = ('radiotherapy; OpenEvidence 2026-11-29: counts while current or within about 3 months, as '
         "ACIP's radiation rules require")

RULES = {
    '016': [
        (r'malignant neoplasm|metastatic', 'no', '', 'a malignant neoplasm, which belongs to Cancer'),
        (r'neoplasm', 'no', 'unsure', 'a cardiac neoplasm; chronic structural disease only if it leaves one'),
        (r'takotsubo', 'no', '', f'{OE19}: Takotsubo syndrome is not chronic heart disease'),
        (r'coronary artery spasm|following acute myocardial infarction|due to and following acute|vegetation',
         'no', '', f'{OE19}: an arrhythmia complicating an acute event'),
        (r'acute microvascular|acute coronary microvascular', 'no', '',
         f'{OE21}: acute coronary microvascular dysfunction is no'),
        (r'tuberculosis of myocardium', 'no', '', f'{OE19}: an infection of the heart'),
        (r'demand ischemia|non-obstructive coronary', 'no', 'unsure',
         f'{OE21}: type 2 myocardial infarction does not establish coronary disease'),
        (r'(post|intra)operative.*infarction|infarction during procedure|ischemia during surgery', 'no', 'unsure',
         'a perioperative infarction; coronary disease is not stated'),
        (r'microvascular dysfunction', 'yes', 'unsure',
         f'{OE21}: chronic coronary microvascular dysfunction is yes, acute is no; this code does not say'),
        (r'infarct|infarction|angina|coronary arteriosclerosis|hibernating|silent myocardial ischemia'
         r'|ischemic myocardial dysfunction|ischemic congestive|due to coronary',
         'yes', '', f'{HEART}; a myocardial infarction or chronic ischemia shows coronary disease'),
        (r'transient|neonatal|fetal|newborn|stunned', 'no', '', f'{HEART}; transient, fetal or neonatal'),
        (r'myocardial ischemia|subendocardial ischemia', 'yes', 'unsure', f'{HEART}; ischemia, chronic or acute not stated'),
        (r'sepsis|necrosis|abscess|cardiotoxicity', 'no', 'unsure', f'{HEART}; an acute injury'),
        (r'acute.*(myocarditis|myoendocarditis|myopericarditis)|myopericarditis|myoendocarditis',
         'no', '', f'{HEART}; acute carditis'),
        (r'senile myocarditis|fibroid myocarditis|chronic interstitial', 'yes', 'unsure',
         f'{HEART}; a chronic myocarditis'),
        (r'rheumatic myocarditis|rheumatoid myocarditis', 'yes', 'unsure',
         f'{OE19}: rheumatic myocarditis (chronic) is yes; acute rheumatic myocarditis is no'),
        (r'myocarditis', 'no', '', f'{OE19}: myocarditis, infective, isolated or unspecified, is no'),
        (r'cardiomyopathy|cardiomyovasculopathy|noncompaction|non compaction|endomyocardial|'
         r'cardiac glycogenosis|danon|prkag2|vici syndrome|sarcoid heart|keshan|uhl|'
         r'arrhythmogenic|naxos|amyloid',
         'yes', '', f'{HEART}; a cardiomyopathy'),
        (r'rejection of cardiac transplant|pacemaker electrode', 'yes', '',
         f'{OE19}: a heart transplant or implanted cardiac device implies underlying heart disease'),
        (r'papillary muscle rupture|rupture of (tricuspid valve )?papillary|rupture of papillary',
         'yes', '', f'{OE21}: papillary muscle rupture leaves chronic structural valve disease'),
        (r'systolic dysfunction|diastolic dysfunction|ventricular dysfunction|cardiac dysfunction|'
         r'myocardial dysfunction|dysfunction of right cardiac ventricle|degeneration|fetal heart failure',
         'yes', 'unsure', f'{HEART}; ventricular dysfunction, chronic not stated'),
        (r'hemochromatosis|oxidative phosphorylation|glycogen synthase|polyglucosan|gouty tophus|'
         r'sickle cell|beriberi|myocardial lesion|myocardial disease',
         'yes', 'unsure', f'{HEART}; heart involvement, chronic disease not established'),
        (r'papillary|muscle band|trabecul|parachute|myocardial bridge|anomaly of myocardium|'
         r'subvalvar|hypoplasia of trabecular|structural abnormality',
         'no', 'unsure', f'{HEART}; a structural variant, often of no consequence'),
        # Arrhythmia.
        (r'arrest|\basystole|pulseless|agonal|circulatory|cardiorespiratory|cardiopulmonary',
         'no', '', f'{OE19}: cardiac arrest is an event, not chronic heart disease'),
        (r'pregnancy|childbirth|abortion|miscarriage|labor|fetal|neonatal|newborn|prematurity|'
         r'during surgery|postoperative|during procedure|anesthesia',
         'no', '', f'{HEART}; perioperative, obstetric, fetal or neonatal'),
        (r'atrial fibrillation|atrial flutter|cavotricuspid|macro re-?entr|sick sinus|sinus node dysfunction|'
         r'tachycardia-bradycardia',
         'yes', '', f'{OE21}: atrial fibrillation, atrial flutter and sick sinus syndrome are chronic arrhythmia'),
        (r'asymptomatic sinoatrial', 'no', 'unsure', f'{HEART}; asymptomatic, isolated finding'),
        (r'drug|acquired long qt|acquired brugada|withdrawal', 'no', '', f'{HEART}; drug-induced or acquired, reversible'),
        (r'ventricular fibrillation|ventricular flutter', 'no', '', f'{OE19}: ventricular fibrillation is no'),
        (r'long qt|romano-ward|jervell|timothy|andersen|brugada|short qt|channelopathy|catecholaminergic|'
         r'calcium release|ankyrin', 'yes', 'unsure',
         f'{HEART}; an inherited channelopathy, a lifelong arrhythmia risk'),
        (r'congenital (complete )?(atrioventricular )?heart block|congenital complete|congenital incomplete|'
         r'congenital conduction|progressive familial heart block',
         'yes', 'unsure', f'{OE21}: congenital heart block is yes'),
        (r'complete atrioventricular block|acquired complete|lev.s syndrome|ablation',
         'no', 'unsure', f'{HEART}; complete heart block, often paced; chronic disease not stated'),
        (r'block|conduction|fascicular|hemiblock', 'no', '', f'{OE19}: an isolated conduction finding'),
        (r'premature|ectopic beat|ectopics|bigeminy|trigeminy|quadrigeminy|escape|parasystole|fusion|'
         r'aberrant|interpolated|extrasystole|purkinje|ectopic atrial beats|slow ventricular response',
         'no', '', f'{OE19}: benign ectopy'),
        (r'bradycardia|bradyarrhythmia|sinus arrhythmia|sinus arrest|sinoatrial block|sinoatrial arrest|'
         r'atrial standstill',
         'no', '', f'{HEART}; bradycardia or a sinus pause, not chronic heart disease'),
        (r'inappropriate sinus|paroxysmal tachycardia|stable tachyarrhythmia|^tachyarrhythmia|irregular|'
         r'regular wide|tic-tac|fibrillation$|coronary artery spasm|following acute myocardial|vegetation|'
         r'endocarditis',
         'no', '', f'{OE19}: a nonspecific or acute rhythm, not chronic heart disease'),
        (r'junctional rhythm|nodal rhythm|dissociation|idioventricular|ectopic rhythm|accelerated',
         'no', '', f'{HEART}; a rhythm finding'),
        (r'twiddler', 'yes', 'unsure', f'{OE19}: an implanted cardiac device implies underlying heart disease'),
        (r'ventricular tachy|ventricular arrhythmia|re-entry ventricular|bundle branch reentrant',
         'yes', 'unsure', f'{OE21}: ventricular tachycardia (other) is yes, re-entry ventricular arrhythmia is no'),
        (r'syndrome|holt-oram|disability|microceph|brachydactyly|arrhythmia associated with genetic',
         'no', 'unsure', f'{HEART}; a genetic syndrome; heart disease only where it is present'),
        (r'.', 'no', 'unsure', f'{HEART}; a supraventricular tachycardia, whose chronicity the code does not state'),
    ],
    '017': [
        (r'asthmatic bronchitis', 'yes', 'unsure', f'{LUNG}; chronic asthmatic bronchitis is chronic bronchitis'),
        (r'asthma', 'no', '',
         f'{OE19}: asthma has its own CDSi condition; CDC lists it for pneumococcal only from age 19'),
        (r'bronchiectasis|kartagener|chronic obstructive pulmonary|emphysematous|chronic bronchitis|'
         r'chronic obstructive bronchitis|chronic lung disease|chronic respiratory insufficiency|'
         r'chronic tracheobronchitis|mucopurulent chronic|simple chronic|chronic allergic bronchitis|'
         r'fetid chronic|perinatal period',
         'yes', '', f'{LUNG}; chronic disease of the bronchi or lungs'),
        (r'occupational bronchitis|protracted bronchitis|chemical respiratory|fumes|vapor|chronic tracheitis',
         'yes', 'unsure', f'{LUNG}; lower airway, chronic damage not established'),
        (r'pneumothorax|diaphragmatic', 'no', '', f'{LUNG}; pleural or diaphragmatic'),
        (r'asphyxia', 'no', '', f'{LUNG}; acute neonatal'),
        (r'cough|hiccup', 'no', '', f'{LUNG}; a symptom, not a lung disease'),
        (r'myopathy|dystrophy|neuropathy|diarrhea|siegler', 'no', '', 'not a lung disease'),
        (r'.', 'no', '', f'{LUNG}; nose, sinuses, pharynx, larynx, tonsils or adenoids'),
    ],
    '040': [
        (r'never|denies|abstinent|previously|ex-|in past|cessation|reduced', 'no', '',
         f'{OE19}: not current use (in remission or past)'),
        (r'medication|prescription|analgesic|antidepressant|benzodiazepine|barbiturate|methadone|solvent',
         'no', '', f'{OE21}: medication or other psychoactive substance misuse does not establish an illegal drug'),
        (r'withdrawal|naloxone', 'no', '', f'{OE19}: opioid use with withdrawal could be prescribed therapy'),
        (r'dealing|selling|buying|possession|offending|access to', 'no', '',
         'a behaviour that does not establish drug use'),
        (r'inject|intravenous|groin|frontloading|needle|syringe|drug equipment|heroin|cocaine',
         'yes', '', f'{DRUG}; injection drug use, or heroin or cocaine'),
        (r'illicit|recreational', 'yes', '', DRUG),
        (r'drug seeking', 'no', 'unsure', 'drug seeking concerns prescribed drugs; an illegal drug is not established'),
        (r'.', 'yes', 'unsure', f'{DRUG}; the drug is not named, so an illegal drug is not established'),
    ],
    '080': [
        (r'anaphylaxis', 'yes', '', f'{VACCINE}; anaphylaxis is a severe allergic reaction'),
        (r'allergic reaction', 'yes', 'unsure', f'{VACCINE}; an allergic reaction, severity not stated'),
        (r'thrombo', 'no', '', f'{OE19}: anti-PF4 disorders are not an allergy to a vaccine component'),
        (r'.', 'no', '', f'{VACCINE}; an adverse reaction or effect, not stated to be a severe allergy'),
    ],
}
for obs in ('086', '087', '088'):
    RULES[obs] = [
        (r'encephalitis', 'no', '',
         f'{VACCINE}; an encephalopathy after the vaccine is a separate contraindication, not an allergy'),
        (r'.', 'no', '', f'{OE21}: an adverse effect is not documented as a severe allergic reaction (Liang 2018)'),
    ]
RULES['159'] = [
    (r'hyperthyroid|thyrotox|gland ablation|radioactive iodine therapy|iodine 131 therapy|'
     r'radionuclide iodine 131 therapy to thyroid|radioiodine',
     'no', 'unsure', 'radioactive iodine, usually for hyperthyroidism; not the immunosuppressive radiotherapy ACIP means'),
    (r'synovium|intra-articular|beta radiation|corneal|pterygium|intracoronary|intravascular|'
     r'inflammation|analgesia|arteriovenous|vascular|venous malformation|cavernous angioma|acoustic neuroma|'
     r'ovarian ablation|radioimmunoguided',
     'no', 'unsure', 'local radiation for a non-malignant condition, or a surgical technique; not the '
     'immunosuppressive radiotherapy ACIP means'),
    (r'.', 'yes', '', RADIO),
]
RULES['254'] = [
    (r'pregnancy|childbirth|obstetric', 'no', 'unsure', f'{VASC}; hypertension or tachycardia in pregnancy'),
    (r'hypertensive heart', 'yes', '', f'{OE19}: hypertensive heart disease is cardiac involvement beyond isolated hypertension'),
    (r'hypertension', 'no', '', f'{OE19}: isolated hypertension is excluded'),
    (r'vein|venous|vena cava|pelvic congestion|congestion of liver', 'no', '', f'{OE19}: venous disease is not the chronic cardiovascular disease ACIP lists'),
    (r'cerebral|cerebro|migraine|headache|hemicrania|leukoencephal|amyloid|spinal cord|retinal vasculopathy',
     'no', '', f'{OE19}: cerebrovascular disease has its own CDSi condition'),
    (r'purpura|purpuric|lichen|schamberg|parapsoriasis|erythromelalgia|erythrocyanosis|acroparesthesia|'
     r'capillary|hemostatic|telangiectasia|hemangiomata',
     'no', '', f'{VASC}; a skin or small-vessel condition'),
    (r'ulcer|gastritis|nephritic|dense deposit|cardiorenal|renocardiac|larsen|dystrophy$',
     'no', 'unsure', f'{OE19}: renal or other organ, not cardiac'),
    (r'hypotension|autonomic failure|parkinson', 'no', '', f'{VASC}; low blood pressure, not heart or arterial disease'),
    (r'schnitzler|concato|cruveilhier|kartagener', 'no', '', f'{VASC}; not heart or arterial disease'),
    (r'cogan', 'no', 'unsure', f'{VASC}; aortitis occurs in a minority'),
    (r'acute occlusion|acute mesenteric|embol', 'no', 'unsure',
     f'{VASC}; an acute arterial occlusion; chronic arterial disease is not stated'),
    (r'pericard', 'no', 'unsure', f'{OE19}: pericardial, not established as chronic heart disease'),
    (r'heart failure|rheumatic|ischemic heart|angina|myocardial ischemia|coronary|heart disease|'
     r'cor pulmonale|valv|endocarditis|carditis|mitral|aortic valve|cardiac transplant|cardiomyopathy|'
     r'systolic dysfunction|ischemia of myocardium|chagas|maccallum|myocarditis|myocardial disorder|atrial flutter|atrial fibrillation',
     'yes', '', f'{VASC}; heart disease'),
    (r'atrial tachycardia|dysrhythmia|tachycardia|outflow tract', 'yes', 'unsure', f'{VASC}; heart, chronicity not stated'),
    (r'atheroscler|arteriosclerosis|aorta|aortic|angiopathy|peripheral arterial|chronic total occlusion|'
     r'chronic occlusion|arterial occlusive|rest pain|pain at rest|peripheral vascular disease with',
     'yes', '', f'{OE21}: atherosclerotic or chronic arterial and aortic disease counts'),
    (r'.', 'yes', 'unsure', f'{OE21}: chronic structural arterial disease, usually atherosclerotic, counts; '
     'this code does not say the narrowing is chronic or structural'),
]
RULES['258'] = [
    (r'benign|uncertain behavior|thymoma|neuroendocrine', 'no', '', f'{BLOOD}; a neoplasm of lymph node, spleen, tonsil or thymus'),
    (r'hemophagocytic|macrophage activation', 'no', '', f'{OE19}: transient or another CDSi condition'),
    (r'autoimmune lymphoproliferative|aplasia and myelodysplasia|congenital neutropenia|'
     r'thrombocythemia with distal', 'no', 'unsure',
     f'{BLOOD}; an inherited marrow or immune disorder that is partly neoplastic'),
    (r'malignan|lymphoma|leuk|myeloma|hodgkin|carcinoma|sarcoma|blastoma|metasta|mycosis fungoides|s[eé]zary|'
     r'plasmacytoma|waldenstr|histiocytosis|neoplasm|tumou?r|myelodysplas|myeloproliferative|'
     r'polycythemia vera|thrombocythemia|myelofibrosis|mastocyt|macroglobulin|panmyelosis|'
     r'reticuloendotheliosis|chloroma|richter|myeloid metaplasia|castleman|rosai|monosomy 7|'
     r'refractory thrombocytopenia|transient abnormal myelopoiesis|mast cell',
     'no', '', MALIGN),
    (r'thym', 'no', '', f'{BLOOD}; a thymic disorder with immunodeficiency, not a blood disorder'),
    (r'aplasia of spleen', 'no', '', f'{BLOOD}; asplenia has its own CDSi condition'),
    (r'b cell lymphocyte|lymphocytic hypoplasia', 'no', '', f'{BLOOD}; an immunodeficiency, not a blood disorder'),
    (r'transient|acute pure red cell|parvoviral|hyperbaric|hemolytic uremic|radiation syndrome|subsyndrome',
     'no', '', f'{OE19}: transient'),
    (r'asplenia|hyposplenism', 'no', '', f'{BLOOD}; asplenia has its own CDSi condition'),
    (r'aids|human immunodeficiency', 'no', 'unsure', f'{BLOOD}; with HIV, which has its own CDSi condition'),
    (r'pregnancy|antineoplastic|caused by drug|drug-induced|due to drugs|toxic cause|ionizing radiation|'
     r'myelophthisic|due to infection', 'yes', 'unsure',
     f'{BLOOD}; marrow failure, but from a cause that may resolve'),
    (r'aplastic|aplasia|hypoplastic anemia|fanconi|estren|aase|marrow failure|pancytopenia|'
     r'red cell aplasia|chronic benign neutropenia|chronic idiopathic immunoneutropenia|'
     r'chronic hypoplastic neutropenia|revesz|amed syndrome|bone marrow hypoplasia|wt limb|'
     r'hypoplasia of bone marrow|hematopoietic aplasia|aplastic bone marrow|bone marrow depression|'
     r'erythropoiesis',
     'yes', '', f'{BLOOD}; marrow failure or a chronic cytopenia'),
    (r'benign granulocytopenia|doan|felty|nocarh|pf-3|thrombocytopathy|albinism|periodontitis|'
     r'familial polycythemia|congenital anomaly of the hematopoietic|bone marrow disorder|'
     r'disorder of bone marrow', 'no', 'unsure', f'{BLOOD}; a blood finding whose chronicity or severity is not stated'),
    (r'polycythemia|erythrocytosis', 'no', '', f'{OE19}: secondary or correctable'),
    (r'transplant|rejection|relapse', 'no', 'unsure', f'{BLOOD}; a marrow transplant complication, which belongs to transplantation'),
    (r'.', 'no', '', f'{BLOOD}; lymph node, spleen, tonsil, thymus or bone, an infection, an injury or a finding'),
]
RULES['269'] = [
    (r'cornea|kerat|conjunctiva|eye|eyelid|orbit|vitreous|extraocular|tendon|meniscus|tooth|salivary|'
     r'skin|pterygium|fecal microbiota|fallopian', 'no', '', f'{OE19}: corneal or tissue graft; no systemic immunosuppression'),
    (r'autologous (bone marrow|peripheral blood stem|hematopoietic|progenitor)|autologous bone',
     'yes', '', f'{OE21}: a hematopoietic transplant is HSCT and Transplantation; revaccination covers autologous'),
    (r'auto|autogenous', 'no', '', f'{TRANSPLANT}; an autograft needs no immunosuppression'),
    (r'syngeneic|isogeneic', 'no', 'unsure', f'{TRANSPLANT}; a graft from an identical twin needs little or no immunosuppression'),
    (r'bone marrow|stem cell|hematopoietic|hemopoietic|cord blood|progenitor', 'yes', '',
     f'{OE21}: a hematopoietic (bone marrow or stem cell) transplant is HSCT and Transplantation'),
    (r'liver|kidney|\brenal|heart|lung|pancrea|islet|intestin|ileum|multivisceral|solid organ|uterus|'
     r'penis|composite', 'yes', '', f'{OE21}: a named solid-organ or other immunosuppressed transplant'),
    (r'larynx|bladder|hepatocyte|spleen|ureter|thymus|fetal cells|ovary|testis|thyroid|parathyroid|'
     r'adrenal|pituitary|pineal|carotid|endocrine', 'yes', 'unsure',
     f'{TRANSPLANT}; an allograft of this tissue, whose immunosuppression is not established'),
    (r'.', 'yes', 'unsure', f'{OE21}: an unspecified transplant is Transplantation only'),
]


def main(sheet):
    with open(sheet, encoding='utf-8') as f:
        rows = list(csv.DictReader(f, delimiter='\t'))
        header = rows[0].keys() if rows else []
    missing = sorted({r['observation'] for r in rows} - set(RULES))
    if missing:
        raise SystemExit(f'no rules for observations {missing}')
    compiled = {o: [(re.compile(p, re.I), *rest) for p, *rest in rules] for o, rules in RULES.items()}
    filled = 0
    for r in rows:
        if r['proposed (Claude)'].strip():
            continue
        for pat, proposal, unsure, reason in compiled[r['observation']]:
            if pat.search(r['snomed name']):
                r['proposed (Claude)'], r['unsure'], r['why proposed'] = proposal, unsure, reason
                filled += 1
                break
    with open(sheet, 'w', encoding='utf-8', newline='') as f:
        w = csv.DictWriter(f, fieldnames=list(header), delimiter='\t')
        w.writeheader()
        w.writerows(rows)
    print(f'{filled} proposals written -> {sheet}', flush=True)


if __name__ == '__main__':
    main(sys.argv[1])
