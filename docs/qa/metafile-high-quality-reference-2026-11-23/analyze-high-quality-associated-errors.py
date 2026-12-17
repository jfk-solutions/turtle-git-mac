#!/usr/bin/env python3
"""Compare candidate/native in existing associated-RGBA contract, unchanged2 bound."""
from pathlib import Path
import json,math
HERE=Path(__file__).resolve().parent;OUT=HERE/'windows-capture/output'
env={'__file__':str(HERE/'analyze-high-quality-kernels.py')};exec((HERE/'analyze-high-quality-kernels.py').read_text().split('# Interior opaque')[0],env);weight=env['weight'];quant=env['quant']
obs=json.loads((OUT/'observations.json').read_text());cases={c['name']:c for c in obs['cases']}
def q(v,r):return v if r=='float'else math.floor(v+.5)if r=='nearest'else math.floor(v+1e-10)
def clamp(v,limit=255):return max(0,min(limit,v))
def associated(p):return [(v*p[3]+127)//255 for v in p[:3]]+[p[3]]
profiles=[dict(name='analyticFloatAlphaIntermediate',weightBits=0,weightRule='nearest',normalizeFullSupport=False,associate='nearest',firstAxis='horizontal',middleRule='float',middleClamp='alpha',finalRule='nearest',unassociate='floor'),dict(json.loads((HERE/'high-quality-fixed-pipeline-analysis.json').read_text())['topProfiles'][0],name='bestFixedByTotalStraightError'),dict(name='productionRequested16NearestFloatAlpha',weightBits=16,weightRule='nearest',normalizeFullSupport=False,associate='nearest',firstAxis='horizontal',middleRule='float',middleClamp='alpha',finalRule='nearest',unassociate='floor')]
reports=[]
for p in profiles:
 by={}
 for atlas in ['opaque','alpha']:
  name=f'{atlas}-p0-integer-api7';src=cases[name]['recordedState']['sourceRGBA'];actual=(OUT/(name+'-natural.rgba')).read_bytes();data=[[q(r*a/255,p['associate']),q(g*a/255,p['associate']),q(b*a/255,p['associate']),a]for r,g,b,a in src];errors=[]
  for y in range(8,16):
   for x in range(8,16):
    wx=[quant(weight((x-4)/2-i,1,7,-1),p['weightBits'],p['weightRule'])for i in range(8)];wy=[quant(weight((y-4)/2-i,1,7,-1),p['weightBits'],p['weightRule'])for i in range(8)]
    if p['normalizeFullSupport']:wx=[w/sum(wx)for w in wx];wy=[w/sum(wy)for w in wy]
    middle=[]
    for i in range(8):
     if p['firstAxis']=='horizontal':v=[q(sum(wx[j]*data[i*8+j][ch]for j in range(8)),p['middleRule'])for ch in range(4)]
     else:v=[q(sum(wy[j]*data[j*8+i][ch]for j in range(8)),p['middleRule'])for ch in range(4)]
     if p['middleClamp']!='none':v=[clamp(z)for z in v]
     if p['middleClamp']=='alpha':v=[min(v[3],z)for z in v[:3]]+[v[3]]
     middle.append(v)
    last=wy if p['firstAxis']=='horizontal'else wx;f=[sum(last[i]*middle[i][ch]for i in range(8))for ch in range(4)];a=clamp(q(f[3],p['finalRule']));pred=[clamp(q(clamp(q(f[ch],p['finalRule']),a)*255/a,p['unassociate']))if a else 0 for ch in range(3)]+[a];native=list(actual[(y*32+x)*4:(y*32+x)*4+4]);pa=associated(pred);na=associated(native);d=[abs(a-b)for a,b in zip(pa,na)]
    errors.append(dict(x=x,y=y,nativeStraight=native,predictedStraight=pred,nativeAssociated=na,predictedAssociated=pa,associatedDelta=d))
  maxima=[max(x['associatedDelta'][i]for x in errors)for i in range(4)];by[atlas]=dict(pixels=64,maxByChannel=maxima,maxChannel=max(maxima),outsideExistingTolerance2=sum(max(x['associatedDelta'])>2 for x in errors),exact=sum(not any(x['associatedDelta'])for x in errors),totalAssociatedError=sum(sum(x['associatedDelta'])for x in errors),worst=sorted(errors,key=lambda x:max(x['associatedDelta']),reverse=True)[:5])
 reports.append(dict(profile=p,byAtlas=by))
(HERE/'high-quality-associated-error-analysis.json').write_text(json.dumps({'schema':1,'scope':'Same128ordinaryinterior; associatedRGBA=(straightRGB*A+127)//255 and directA; unchangedexisting tolerance2 evaluated factually, not proof of full480','profiles':reports},indent=2)+'\n')
for r in reports:print(r['profile']['name'],{k:{x:y for x,y in v.items()if x!='worst'}for k,v in r['byAtlas'].items()})
