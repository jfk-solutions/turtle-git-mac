#!/usr/bin/env python3
"""Summarize independent Windows pixels; imports no TurtleGit renderer/model."""
import hashlib,json,struct
from pathlib import Path,PureWindowsPath
HERE=Path(__file__).resolve().parent
capture=HERE/'windows-capture';output=capture/'output'
report=json.loads((output/'observations.json').read_text(encoding='utf-8-sig'))
ledger=json.loads((capture/'sha256.json').read_text(encoding='utf-8-sig'))
hashes={PureWindowsPath(x['Path']).name:x['Hash'].lower() for x in ledger}
def read(name):
    b=(output/name).read_bytes()
    assert hashlib.sha256(b).hexdigest()==hashes[name],name
    return b
for path in output.iterdir():read(path.name)
assert report['completedCaseCount']==len(report['cases'])==480
cases={c['name']:c for c in report['cases']}
original_report=json.loads((output/'original-observations.json').read_text(encoding='utf-8-sig'))
original_cases={c['name']:c for c in original_report['cases']}
assert original_report['completedCaseCount']==len(original_cases)==8
for mode in [2,4,6,7]:
    c=original_cases[f'original-mode{mode}'];original=HERE.parents[2]/c['originalFixture']
    assert original.read_bytes()==read(c['name']+'.emf')
comparisons=[]
def compare(a,b,consumer):
    lhs=read(a+'-'+consumer+'.rgba');rhs=read(b+'-'+consumer+'.rgba');assert len(lhs)==len(rhs)
    different=[i for i in range(0,len(lhs),4) if lhs[i:i+4]!=rhs[i:i+4]]
    return {'left':a,'right':b,'consumer':consumer,'differentPixels':len(different),'maxChannelDelta':max(abs(x-y) for x,y in zip(lhs,rhs)),'firstDifference':None if not different else {'pixel':different[0]//4,'left':list(lhs[different[0]:different[0]+4]),'right':list(rhs[different[0]:different[0]+4])}}
for name,c in cases.items():
    if c['kind']!='raw':continue
    b=read(name+'.emf');seed=read(c['source']+'.emf');changed=[i for i,(x,y) in enumerate(zip(b,seed)) if x!=y]
    assert len(b)==len(seed) and len(changed)==(0 if c['mode']==7 else 1)
    if changed:assert seed[changed[0]]==7 and b[changed[0]]==c['mode']
    for consumer in ['natural','picture']:
        comparisons.append(compare(name,c['source'],consumer))
        comparisons.append(compare(name,name.rsplit('-raw',1)[0]+'-api'+str(c['mode']),consumer))
calibration=[]
for name,c in cases.items():
    if not name.startswith(('impulse-','step-','constant-')):continue
    w,h=32,24;b=read(name+'-natural.rgba')
    # Central horizontal/vertical scans expose channels of impulse and step basis.
    rows={str(y):[list(b[(y*w+x)*4:(y*w+x)*4+4]) for x in range(w)] for y in [3,5,11,12,13]}
    cols={str(x):[list(b[(y*w+x)*4:(y*w+x)*4+4]) for y in range(h)] for x in [4,5,14,15,16]}
    calibration.append({'name':name,'rows':rows,'columns':cols})
summary={'schema':1,'source':'Windows native GDI+ byte observations only; no assumed sampler/kernel coefficients','count':len(cases),'verifiedOutputFiles':len(list(output.iterdir())),'apiGetters':{name:c['recordedState']['interpolation'] for name,c in cases.items() if c['kind']=='api'},'comparisons':comparisons,'calibrationScans':calibration,'originalInputs':json.loads((output/'original-observations.json').read_text(encoding='utf-8-sig')),'provenance':(capture/'continuation-provenance.txt').read_text(encoding='utf-8-sig')}
(HERE/'pixel-observations.json').write_text(json.dumps(summary,indent=2)+'\n')
for a,b in [(2,7),(4,7),(6,7),(2,4),(2,6)]:
    records=[compare(name,name.rsplit('-raw',1)[0]+'-raw'+str(b),consumer) for name,c in cases.items() if c['kind']=='raw' and c['mode']==a for consumer in ['natural','picture']]
    print(f'raw{a} vs raw{b}: {sum(x["differentPixels"]==0 for x in records)}/{len(records)} images equal; {sum(x["differentPixels"] for x in records)} different pixels')
print('Verified480 successful cases plus8 original/control status observations and all transferred output hashes; old fixture bytes retained.')
