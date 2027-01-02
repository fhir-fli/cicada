"""WHO data, safety corrections of 2027-01-01 (WHO-DATA-AUDIT.md, rows 1-7, 9, 10, 20).

One-time edit of the WHO model, kept as the record of what changed and from
which source. It reads lib/generated_files/who/*.json as they were at commit
a5e5997a and rewrites them; run again on its own output it is not meant to
work. Afterwards:

    dart run lib/write_who_workbooks.dart --from-json   # JSON -> workbooks
    dart lib/main.dart --who                            # workbooks -> JSON, Dart

The workbooks are the source of truth: later edits go there.
"""
import json,re,copy
import os
B=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','lib','generated_files','')
W=B+'who/'
L=lambda p: json.load(open(p))
cdc=L(B+'schedule_supporting_data.json'); who=L(W+'schedule_supporting_data.json')
COBS={o['observationCode']:o for o in cdc['observations']['observation']}
ags={a['antigen'] for m in who['cvxToAntigenMap']['cvxMap'] for a in m['association']}
data={a:L(W+a+'.json') for a in ags}
_defs=L(os.path.join(B,'..','crosswalk','who_observation_codes.json'))
TITLE={c:_defs[c]['title'] for c in('1072','1073','1074','1075','1076')}
OLD={o['observationCode']:o for o in who['observations']['observation']}
for c in('1020','1022','1023','1024','1070','1071'): TITLE[c]=OLD[c]['observationTitle']
# every preferable vaccine keeps its flag; one added here is 'Y'
FLAG={}
for a,d in data.items():
    for q in d['series']:
        for i,x in enumerate(q['seriesDose']):
            for v in x['preferableVaccine']: FLAG[(a,i,v['cvx'].zfill(2))]=v.get('forecastVaccineType')
            for v in x['preferableVaccine']: FLAG.setdefault((a,v['cvx'].zfill(2)),v.get('forecastVaccineType'))
# ---------- vaccine codes: CDC's own map, for the WHO diseases, plus BCG
def z(c): return c.zfill(2)
cmap={}
for m in cdc['cvxToAntigenMap']['cvxMap']:
    a=[x for x in m['association'] if x['antigen'] in ags]
    if a: cmap[z(m['cvx'])]={'cvx':z(m['cvx']),'shortDescription':m['shortDescription'],'association':a}
cmap['19']={'cvx':'19','shortDescription':'BCG','association':[{'antigen':'Tuberculosis'}]}
who['cvxToAntigenMap']['cvxMap']=[cmap[k] for k in sorted(cmap,key=int)]
has=lambda c:{x['antigen'] for x in cmap[c]['association']}
V=lambda c,b=None,e=None:{k:v for k,v in (('vaccineType',cmap[c]['shortDescription']),('cvx',c),('beginAge',b),('endAge',e)) if v}
# ---------- live vaccine conflicts
# "any live vaccine may be given either simultaneously or at an interval of 4
# weeks" (Table 3). CDC's list of live vaccines, which leaves out the oral ones;
# WHO exempts oral polio vaccine by name.
CLIVE={}
for x in cdc['liveVirusConflicts']['liveVirusConflict']:
    for k in('previous','current'): CLIVE[z(x[k]['cvx'])]=x[k]['vaccineType']
CLIVE['19']='BCG'
live=sorted(c for c in CLIVE if c in cmap)
def lv(p,c): return {'previous':{'vaccineType':CLIVE[p],'cvx':p},'current':{'vaccineType':CLIVE[c],'cvx':c},
  'conflictBeginInterval':'1 day','minConflictEndInterval':'4 weeks','conflictEndInterval':'4 weeks'}
who['liveVirusConflicts']['liveVirusConflict']=[lv(p,c) for p in sorted(CLIVE) for c in live]
# ---------- allowable vaccines: every code of the same kind as one allowed now
KIND=[
 (['20'],['22','50','102','106','107','110','120','130','132','146','170','198']),
 (['09','138'],['09','113','138','139','196']),
 (['35'],['112','142']),
 (['48'],['46','47','49','22','50','102','120','132','146','148','170','198']),
 (['10'],['324','110','120','130','132','146','170','195']),
 (['178'],['182']),
 (['08'],['42','44']),
 (['198'],['102','110','132','146']),
 (['83'],['31','84','85','193']),
 (['165'],['137']),
 (['190'],['91','41','53']),
 (['18'],['175','176']),
 (['37'],['183','184']),
 (['150'],['88','15','16','135','140','141','144','153','155','158','161','166','168','171','185','186','194','197','200','201','202','205','231','320','331','337','338']),
 (['149'],['111','151','333']),
 (['133'],['177','215','216']),
 (['108'],['147','203','316','328']),
 (['208'],['207','211','213','217','218','219','221','227','228','229','230','300','301','302','308','309','310','311','312','313','334']+[str(i) for i in range(500,522)]+['210','212']),
]
for a,d in data.items():
    for s in d['series']:
        for x in s['seriesDose']:
            al=x['allowableVaccine']
            # a code of another disease, or the same code twice, is no entry
            out=[];seen=set()
            def put(c,b,e):
                if c in cmap and a in has(c) and c not in seen: seen.add(c); out.append(V(c,b,e))
            for v in al: put(z(v['cvx']),v.get('beginAge'),v.get('endAge'))
            for v in al:
                for k,more in KIND:
                    if z(v['cvx']) in k:
                        for c in more: put(c,v.get('beginAge'),v.get('endAge'))
            # rubella/mumps vaccine 38 and DT 28 are of no kind above
            if a=='Rubella' or a=='Mumps': put('38',out[0].get('beginAge'),None)
            if a in('Diphtheria','Tetanus') and '20' in seen: put('28',[v for v in out if v['cvx']=='20'][0].get('beginAge'),None)
            x['allowableVaccine']=out
            x['preferableVaccine']=[V(z(v['cvx']),v.get('beginAge'),v.get('endAge')) for v in x['preferableVaccine'] if z(v['cvx']) in cmap and a in has(z(v['cvx']))]
S={a:data[a]['series'] for a in data}
for s in S['Pneumococcal']:
    for x in s['seriesDose']: x['preferableVaccine']=[V(c,'6 weeks') for c in('133','177','215')]
for s in S['Meningococcal']:
    s['seriesName']='WHO Meningococcal conjugate 1-dose series'
    for x in s['seriesDose']: x['preferableVaccine']=[V(c,'9 months') for c in('136','203')]
for s in S['Cholera']:
    for x in s['seriesDose']:
        x['preferableVaccine']=[V('173','1 year')]
        x['allowableVaccine']=[V('173','1 year'),V('26','1 year'),V('172','6 years')]
for s in S['Rabies']:
    for x in s['seriesDose']: x['preferableVaccine']=[V(c) for c in('175','176','40')]
for s in S['HepA']:
    for x in s['seriesDose']:
        if len(s['seriesDose'])==1: x['allowableVaccine'].append(V('169','18 months'))
# JE: no CVX code names a live JE vaccine, so the live series cannot be recorded
je=[s for s in S['Japanese Encephalitis'] if 'inactivated' in s['seriesName']]
assert len(je)==1; je=je[0]; je['selectSeries']['seriesPreference']='1'
je['seriesDose'][0]['age']=[{'absMinAge':'6 months','minAge':'6 months','earliestRecAge':'6 months'}]
je['seriesDose'][1]['interval']=[{'fromPrevious':'Y','absMinInt':'4 weeks','minInt':'4 weeks','earliestRecInt':'4 weeks'}]
for x in je['seriesDose']:
    x['preferableVaccine']=[V('134','6 months')]; x['allowableVaccine']=[V(c,'6 months') for c in('134','39','129')]
data['Japanese Encephalitis']['series']=S['Japanese Encephalitis']=[je]
# ---------- measles and rubella: a dose under 9 months is MCV0
for a in('Measles','Rubella'):
    for s in S[a]: s['seriesDose'][0]['age'][0]['absMinAge']='9 months'
# ---------- polio: who must not have OPV gets IPV alone
NOOPV=['004','013','145','146','147','148','149','150','151','152','153','154','156','157','158','159','168','190','216','246','1072','1073','1074','1075','1076']
p1=S['Polio'][0]; p1['equivalentSeriesGroups']='2'
ipv=copy.deepcopy(p1); ipv['seriesName']='WHO Polio IPV-only 3-dose series (OPV contraindicated)'; ipv['seriesType']='Risk'; ipv.pop('equivalentSeriesGroups')
ipv['selectSeries'].update(defaultSeries='No',seriesGroupName='Increased Risk',seriesGroup='2')
ipv['seriesDose']=ipv['seriesDose'][:3]
ipv['seriesDose'][2]['interval']=copy.deepcopy(ipv['seriesDose'][1]['interval'])
INJ=['10','324','110','120','130','132','146','170','195']
for x in ipv['seriesDose']:
    x['preferableVaccine']=[V('10','6 weeks')]
    x['allowableVaccine']=[V(c,'6 weeks') for c in INJ]
# Dosed from the last dose that counts, so an oral dose given the same day or
# since (which does not count) moves nothing.
for i,x in enumerate(ipv['seriesDose'][1:],1):
    x['interval'][0].update(fromPrevious='N',fromTargetDose=str(i))
# No equivalent group: a complete routine series of oral doses does not answer
# for a child who must have injected ones.
ipv.pop('equivalentSeriesGroups',None)
ipv['indication']=[{'observationCode':{'text':TITLE.get(c) or COBS[c]['observationTitle'],'code':c}} for c in NOOPV+['1022']]
data['Polio']['series']=S['Polio']=[p1,ipv]
for a,c in(('Diphtheria','01'),('Tetanus','01'),('Pertussis','01'),('Hib','48'),('HepB','08')):
    for q in S[a]:
        for i,x in enumerate(q['seriesDose']):
            pv=x['preferableVaccine']
            if any(v['cvx']=='198' for v in pv):
                FLAG[(a,i,c)]='Y'
                if not any(v['cvx']==c for v in pv): pv.append(V(c,'6 weeks'))
# and the single product left when a component of the usual one is ruled out:
# mumps alone (measles or rubella part), PRP-OMP (tetanus toxoid carrier),
# CVX 118 (yeast), the protein vaccine (PEG, in the mRNA ones)
for a,c,begin in(('Mumps','07',None),('Hib','49','6 weeks'),('HPV','118','9 years'),('COVID-19','313','12 years')):
    for q in S[a]:
        for i,x in enumerate(q['seriesDose']):
            pv=x['preferableVaccine']
            FLAG[(a,i,c)]='Y'
            if not any(v['cvx']==c for v in pv): pv.append(V(c,begin or pv[0]['beginAge']))
# ---------- hepatitis B
hb=S['HepB'][0]
d1,d2,d3=hb['seriesDose']
d3['preferableVaccine']=d2['preferableVaccine']
d3['age']=[{'absMinAge':'8 weeks','minAge':'8 weeks','earliestRecAge':'14 weeks'}]
d3['interval']=[{'fromPrevious':'Y','absMinInt':'4 weeks','minInt':'4 weeks','earliestRecInt':'4 weeks'}]
d2['interval']=[{'fromPrevious':'Y','absMinInt':'4 weeks','minInt':'4 weeks','earliestRecInt':'4 weeks'}]
for x in(d2,d3):
    if not any(v['cvx']=='45' for v in x['allowableVaccine']): x['allowableVaccine'].append(V('45','0 days'))
for x in hb['seriesDose']:
    for c,b in(('104','18 years'),('193','1 year'),('189','18 years'),('220','18 years')): x['allowableVaccine'].append(V(c,b))
hb['selectSeries']['maxAgeToStart']='12 months'; hb['selectSeries']['defaultSeries']='No'
# from 7 years no infant combination: the series ages out and the other answers
for x in(d2,d3): x['age'][0]['maxAge']='7 years'
# and it cannot be started from 12 months, so an unvaccinated older person is
# answered by the late series
d1['age'][0]['maxAge']='12 months'
late=copy.deepcopy(hb); late['seriesName']='WHO HepB 3-dose series (0, 1, 6 months)'
late['selectSeries'].update(defaultSeries='No',seriesPreference='2',minAgeToStart='12 months'); late['selectSeries'].pop('maxAgeToStart')
l1,l2,l3=late['seriesDose']
l1['age']=[{'absMinAge':'0 days','minAge':'12 months','earliestRecAge':'12 months'}]
l1['preferableVaccine']=l2['preferableVaccine']=l3['preferableVaccine']=[dict(V('08','0 days'),endAge='15 years'),V('43','15 years')] # Table 3: the child dose is for under 15 years
l2['interval'][0]['earliestRecInt']='1 month'
# "the third dose 6 months after the first dose"; after an interruption "the
# second and third doses separated by a minimum interval of at least 4 weeks".
# 16 weeks from dose 1 is the absolute minimum our data already had (CDC's).
l3['interval'].append({'fromPrevious':'N','fromTargetDose':'1','absMinInt':'16 weeks','minInt':'6 months','earliestRecInt':'6 months'})
for x in(l2,l3): x.pop('age',None)
hb['seriesName']='WHO HepB 3-dose series'
# Table 3: "the dose for infants and children (aged < 15 years) is half the
# recommended adult dose". A forecast names vaccines by age on its own dates
# (FORECASTRECVAC-1), so a first dose from 15 years needs its own series.
adult=copy.deepcopy(late); adult['seriesName']='WHO HepB adult 3-dose series (0, 1, 6 months)'
adult['selectSeries'].update(seriesPreference='3',minAgeToStart='15 years')
adult['seriesDose'][0]['age']=[{'absMinAge':'15 years','minAge':'15 years','earliestRecAge':'15 years'}]
late['selectSeries']['maxAgeToStart']='15 years'; l1['age'][0]['maxAge']='15 years'
data['HepB']['series']=[hb,late,adult]
# ---------- influenza
f=S['Influenza'][0]; a1,a2=f['seriesDose']
a2['recurringDose']='No'
a2['conditionalSkip']=[{'context':'Both','setLogic':'n/a','set':[{'setID':'1','setDescription':'A single dose is appropriate for those 9 years or older (WHO 2022 position paper)','condition':[{'conditionID':'1','conditionType':'Age','beginAge':'9 years'}]}]}]
a3=copy.deepcopy(a1); a3['doseNumber']='Dose 3'; a3.pop('age'); a3['recurringDose']='Yes'
a3['interval']=[{'fromPrevious':'Y','absMinInt':'4 weeks','minInt':'1 year','earliestRecInt':'1 year'}]
f['seriesDose']=[a1,a2,a3]
# ---------- indications that had no chart code
def ind(codes,desc=None): return [{'observationCode':{'text':TITLE.get(c) or COBS[c]['observationTitle'],'code':c}} for c in codes]
IMM=['003','013','145','147','148','150','153','154','156','157','158','159','168','190','246']
HIV=['154','155','186']
CHRONIC=['014','015','016','017','027','066','076','161','204','206','279']
def swap(s,old,new):
    out=[];seen=set()
    for i in s['indication']:
        if i['observationCode']['code'] in old: new_i=ind(new[i['observationCode']['code']])
        else: new_i=[i]
        for n in new_i:
            if n['observationCode']['code'] not in seen: seen.add(n['observationCode']['code']); out.append(n)
    s['indication']=out
NEW={'1020':['1020','055'],'1022':['1022']+IMM+[h for h in HIV if h not in IMM]+['004','216','1072','1073','1074','1076'],'1023':['1023','007'],'1024':['1024']+CHRONIC}
for a in('Influenza','COVID-19','HPV'):
    for s in S[a]:
        if s.get('indication'): swap(s,NEW,NEW)
S['Rabies'][0]['indication']+=ind(['053','060','061','062','217','218','219','221'])
for s in S['HPV']:
    if s['seriesType']!='Risk': s['equivalentSeriesGroups']='3'
# ---------- immunity
for a in('HepB','Measles'): data[a]['immunity']['clinicalHistory'].append(copy.deepcopy(data[a]['immunity']['clinicalHistory'][0]))
data['HepB']['immunity']['clinicalHistory'][0].update(guidelineCode='019',guidelineTitle=COBS['019']['observationTitle'])
data['Measles']['immunity']['clinicalHistory'][0].update(guidelineCode='020',guidelineTitle=COBS['020']['observationTitle'])
# ---------- contraindications
IIP='WHO Immunization in practice (2025), Table 1.'
TXT={**{c:f'Do not vaccinate if the patient has: {TITLE[c]}.' for c in('1072','1073','1074','1075','1076','1022','1023')},
 # WHO: "recent haematopoietic stem cell transplantation", no number. 24 months is ACIP's (General Best Practice Guidelines, Altered Immunocompetence).
 '004':'Do not vaccinate if the patient received a hematopoietic stem cell transplant in the previous 24 months.',
'013':'Do not vaccinate if the patient has severe combined immunodeficiency.',
 '253':'Do not vaccinate with live attenuated influenza vaccine if the patient has severe asthma.'}
GIG=[str(i) for i in range(125,142)]
def text(c):
    if c in TXT: return TXT[c]
    t=COBS[c].get('contraindicationText')
    if c in GIG: return re.sub(r'previous \d+ months','previous 3 months',t)
    return t or f"Do not vaccinate if the patient has: {COBS[c]['observationTitle']}."
SEV=['004','013','145','147','148','150','153','154','156','157','158','159','168','190','216','246','1072','1073','1074']
PID=['145','146','147','148','149','150','151','152','153']
MMR=['007','080','102','107']+SEV
G={ # antigen: [(codes, source)]
 'Measles':[(MMR+['091'],IIP+'10')],
 'Mumps':[(MMR+['092'],IIP+'12')],
 'Rubella':[(MMR+['093'],IIP+'17'),(['031']+GIG,'WHO position paper, WER 2020;95(27)')],
 'Tuberculosis':[(['080'],IIP+'20'),(['007'],'WHO position paper, WER 2018;93(8)'),
   (['013']+PID+['004','154','155','186','1072','1073','1074','1076','156','198','189','190','157','158','159','168','216','246'],IIP+'20; vaccinate if HIV infected, on antiretroviral therapy, clinically well and immunologically stable')],
 'Rotavirus':[(['080','083','028']+[c for c in SEV if c not in('145','150','153','158')],IIP+'16 and Table 5.1')],
 'Yellow Fever':[(['080','099','101','102','105','146','149','151','152','1075','1076']+SEV,IIP+'22 and Table 5.1; WER 2013;88(27)')],
 'HPV':[(['080','090'],IIP+'5'),(['007'],'WHO position paper, WER 2022;97(50)')],
 'HepB':[(['080','097','110'],IIP+'4')],
 'Hib':[(['080','098'],IIP+'3')],
 'Diphtheria':[(['080','087','117'],IIP+'2')],
 'Tetanus':[(['080','088','118'],IIP+'19')],
 'Pertussis':[(['080','086'],IIP+'13; give DT or Td: diphtheria and tetanus doses are still needed')],
 'Pneumococcal':[(['080','094'],IIP+'14')],
 'Polio':[(['080','081','107','108','109'],IIP+'15; WER 2022;97(25)')],
 'Meningococcal':[(['080','095'],IIP+'11')],
 'Typhoid':[(['080','084'],IIP+'21')],
 'Cholera':[(['080','119'],IIP+'1')],
 'Rabies':[(['080','113'],'WER 2018;93(16): give an alternative rabies vaccine product; no contraindication after an exposure')],
 'HepA':[(['096'],'WHO position paper, WER 2022;97(40)'),(['080'],'WHO Immunization in practice (2025), Module 5 section 3.2')],
 'Japanese Encephalitis':[(['080','082'],IIP+'6')],
 'Influenza':[(['080','085'],IIP+'18')],
 'COVID-19':[(['080','122'],'WER 2026;101(30): an alternative COVID-19 vaccine type may be given')],
}
used=lambda a:{v['cvx'] for s in data[a]['series'] for x in s['seriesDose'] for k in('preferableVaccine','allowableVaccine') for v in x[k]}
LAIV=['111','149','151','333']; OPV=['02','178','179','182']; IPV=['10','324','110','120','130','132','146','170','195']
MRNA=['207','208','217','218','219','221','227','228','229','230','300','301','302','308','309','310','311','312','334','519','520']
VAC={ # antigen: [(codes, vaccines, source)]
 'Polio':[(NOOPV,OPV,IIP+'15; WER 2022;97(25)'),(['111'],IPV,IIP+'15')],
 'Influenza':[(['007','003','155','186','253']+SEV+CHRONIC,LAIV,IIP+'18')],
 'Typhoid':[(['117','118'],['190'],'WHO position paper, WER 2026;101(32): carrier is tetanus toxoid, diphtheria toxoid or CRM197 by product, and CVX 190 does not say which: give a product with another carrier'),(['003','007','035','146','149','151','152','1076']+SEV,['25'],'WER 2026;101(32)')],
 'HepA':[(['007']+SEV,['169'],'WER 2022;97(40)')],
 'Japanese Encephalitis':[(['115'],['134','39','129'],IIP+'6')],
 'HPV':[(['110'],['62','165'],IIP.replace('Table 1.','Module 5 section 3.2')+' (any ingredient); yeast-made products as in CDSi, CVX 118 is not')],
 'Pneumococcal':[(['117'],['100','133','177','215','216'],'WHO position paper, WER 2025;100(39): CRM197 or diphtheria toxoid carrier'),(['118'],['177'],'WHO position paper, WER 2025;100(39): one PCV10 has a tetanus toxoid carrier')],
 'Hib':[(['117'],['46','47'],'WHO position paper, WER 2013;88(39): diphtheria toxoid or CRM197 carrier'),(['118'],['48','50','102','120','132','146','148','170','198'],'WHO position paper, WER 2013;88(39): tetanus toxoid carrier')],
 'Meningococcal':[(['117'],['103','114','136','328'],IIP+'11'),(['118'],['103','148','203','316'],IIP+'11')],
 'COVID-19':[(['188','287'],MRNA,'WER 2026;101(30)'),(['187','288'],['211','313'],'WER 2026;101(30)')],
}
UNSPEC={'Polio':['89'],'Hib':['17'],'Pneumococcal':['109','152'],'Typhoid':['91'],'Meningococcal':['108','147','167'],'HPV':['137'],'Influenza':[]}
for a,l in VAC.items(): VAC[a]=[(cs,vs+UNSPEC.get(a,[]),src) for cs,vs,src in l]
ALIAS={'007':'1023','1074':'1022'}
for T in(G,VAC):
    for a,l in T.items(): T[a]=[(cs+[ALIAS[c] for c in cs if c in ALIAS],*r) for cs,*r in l]
title=lambda c: TITLE.get(c) or COBS[c]['observationTitle']
group={a:{c:src for cs,src in G[a] for c in cs} for a in data}
vacc={a:{} for a in data}
for a,l in VAC.items():
    for cs,vs,src in l:
        for c in cs:
            if c in group[a]: continue
            e=vacc[a].setdefault(c,({},src)); [e[0].setdefault(v) for v in vs if v in used(a)]
own={a:{c:(dict(v[0]),v[1]) for c,v in vacc[a].items()} for a in data}
# a combined vaccine is ruled out by what rules out any of its parts
for a in data:
    for v in sorted(used(a),key=int):
        for b in sorted(has(v)-{a}):
            for c,src in list(group[b].items())+[(c,s) for c,(vs,s) in own[b].items() if v in vs]:
                if c in group[a]: continue
                vacc[a].setdefault(c,({},src))[0].setdefault(v)
for a,d in data.items():
    for q in d['series']:
        new=q['seriesName'] in('WHO Polio IPV-only 3-dose series (OPV contraindicated)','WHO HepB 3-dose series (0, 1, 6 months)')
        for i,x in enumerate(q['seriesDose']):
            for v in x['preferableVaccine']: v['forecastVaccineType']='Y' if new else FLAG.get((a,i,v['cvx'])) or FLAG.get((a,v['cvx'])) or 'Y'
obs_used=set()
for a,d in data.items():
    g=[{'observationCode':c,'observationTitle':title(c),'contraindicationText':text(c),'contraindicationGuidance':src} for c,src in group[a].items()]
    vv=[{'observationCode':c,'observationTitle':title(c),'contraindicationText':text(c),'contraindicationGuidance':src,'contraindicatedVaccine':[{'vaccineType':cmap[v]['shortDescription'],'cvx':v} for v in vs]} for c,(vs,src) in sorted(vacc[a].items()) if vs]
    ci={'vaccineGroup':{'contraindication':g}}
    if vv: ci['vaccine']={'contraindication':vv}
    d['contraindications']=ci
    obs_used|=set(group[a])|{x['observationCode'] for x in vv}
    for s in d['series']: obs_used|={i['observationCode']['code'] for i in s.get('indication') or []}
    for c in(d.get('immunity')or{}).get('clinicalHistory',[]): obs_used.add(c['guidelineCode'])
# ---------- observations
oo=[]
for o in who['observations']['observation']:
    c=o['observationCode']
    o.pop('codedValues',None)
    oo.append(o)
for c in('1072','1073','1074','1075','1076'): oo.append({'observationCode':c,'observationTitle':TITLE[c],'contraindicationText':TXT[c]})
oo=[o for o in oo if o['observationCode'].startswith('1') and len(o['observationCode'])==4]
have={o['observationCode'] for o in oo}
for c in sorted(obs_used-have):
    o={k:v for k,v in COBS[c].items() if k!='codedValues'}   # the reviewed map supplies the codes
    if c in TXT or c in GIG or 'contraindicationText' in o: o['contraindicationText']=text(c)
    oo.append(o)
who['observations']['observation']=oo
for a,d in data.items(): json.dump(d,open(W+a+'.json','w'),indent=4,ensure_ascii=False)
json.dump(who,open(W+'schedule_supporting_data.json','w'),indent=4,ensure_ascii=False)
print('observations',len(oo),'cvx',len(cmap),'conflicts',len(live)*len(CLIVE))
for a in sorted(data): print(a,'group',len(group[a]),'vaccine',len([1 for v in vacc[a].values() if v[0]]))
