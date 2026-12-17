#!/usr/bin/env python3
"""Independent finite coefficient/stage fits on ordinary opaque+alpha pixels."""
from pathlib import Path
import json,math,itertools
HERE=Path(__file__).resolve().parent;OUT=HERE/'windows-capture/output'
env={'__file__':str(HERE/'analyze-high-quality-kernels.py')};exec((HERE/'analyze-high-quality-kernels.py').read_text().split('# Interior opaque')[0],env);weight=env['weight'];quant=env['quant']
def q(v,r):return v if r=='float'else math.floor(v+.5)if r=='nearest'else math.floor(v+1e-10)
def clamp(v,limit=255):return max(0,min(limit,v))
obs=json.loads((OUT/'observations.json').read_text());cases={c['name']:c for c in obs['cases']}
source={};actual={}
for atlas in ['opaque','alpha']:
 name=f'{atlas}-p0-integer-api7';source[atlas]=cases[name]['recordedState']['sourceRGBA'];actual[atlas]=(OUT/(name+'-natural.rgba')).read_bytes()
ranked=[]
for bits in [0,14,16]:
 for weightRule in (['nearest']if bits==0 else ['floor','nearest']):
  for normalize in [False,True]:
   tables={}
   for coord in [i/2 for i in range(4,12)]:
    # Full analytic kernel support is represented; no finite-image edge renormalization.
    weights=[quant(weight(coord-i,1,7,-1),bits,weightRule)for i in range(8)]
    if normalize:weights=[w/sum(weights)for w in weights]
    tables[coord]=weights
   for associate,sourceCycles in itertools.product(['nearest'],[0,1,2]):
    associated={atlas:[[q(r*a/255,associate),q(g*a/255,associate),q(b*a/255,associate),a]for r,g,b,a in src]for atlas,src in source.items()}
    for atlas,rows in associated.items():
     for _ in range(sourceCycles):
      for index,pixel in enumerate(rows):
       a=pixel[3];rows[index]=[q(math.floor(v*255/a)*a/255,'nearest')if a else 0 for v in pixel[:3]]+[a]
    for firstAxis,middleRule,middleClamp,middleCycles in itertools.product(['horizontal','vertical'],['floor','nearest'],['byte','alpha'],[0,1,2]):
     samples=[]
     for atlas in ['opaque','alpha']:
      src=associated[atlas]
      for y in range(8,16):
       for x in range(8,16):
        wx=tables[(x-4)/2];wy=tables[(y-4)/2];middle=[]
        for i in range(8):
         if firstAxis=='horizontal':v=[q(sum(wx[j]*src[i*8+j][ch]for j in range(8)),middleRule)for ch in range(4)]
         else:v=[q(sum(wy[j]*src[j*8+i][ch]for j in range(8)),middleRule)for ch in range(4)]
         if middleClamp!='none':v=[clamp(z)for z in v]
         if middleClamp=='alpha':v=[min(v[3],z)for z in v[:3]]+[v[3]]
         for _ in range(middleCycles):
          a=v[3];v=[q(math.floor(z*255/a)*a/255,'nearest')if a else 0 for z in v[:3]]+[a]
         middle.append(v)
        last=wy if firstAxis=='horizontal'else wx;filtered=[sum(last[i]*middle[i][ch]for i in range(8))for ch in range(4)];native=list(actual[atlas][(y*32+x)*4:(y*32+x)*4+4]);samples.append((atlas,x,y,filtered,native))
     for finalRule,unassociate in itertools.product(['floor','nearest'],['floor','nearest']):
      exact=error=0;by={a:dict(exact=0,pixels=64,maxRGB=0,maxAlpha=0,totalRGB=0,totalAlpha=0)for a in ['opaque','alpha']};bad=[]
      for atlas,x,y,f,native in samples:
       a=clamp(q(f[3],finalRule));pred=[clamp(q(clamp(q(f[ch],finalRule),a)*255/a,unassociate))if a else 0 for ch in range(3)]+[a];delta=[abs(a-b)for a,b in zip(pred,native)];d=sum(delta);exact+=d==0;error+=d;r=by[atlas];r['exact']+=d==0;r['maxRGB']=max(r['maxRGB'],*delta[:3]);r['maxAlpha']=max(r['maxAlpha'],delta[3]);r['totalRGB']+=sum(delta[:3]);r['totalAlpha']+=delta[3]
       if d and len(bad)<5:bad.append(dict(atlas=atlas,x=x,y=y,predicted=pred,actual=native))
      ranked.append(dict(sourceCycles=sourceCycles,middleCycles=middleCycles,weightBits=bits,weightRule=weightRule,normalizeFullSupport=normalize,associate=associate,firstAxis=firstAxis,middleRule=middleRule,middleClamp=middleClamp,finalRule=finalRule,unassociate=unassociate,exact=exact,pixels=128,totalError=error,byAtlas=by,firstMismatches=bad))
ranked.sort(key=lambda r:(r['totalError'],-r['exact']));report={'schema':1,'scope':'ordinary integer8→16 interior128pixels only; fixed coefficients andfullsupport normalization not finite-image edge normalization; no tolerance','testedProfiles':len(ranked),'topProfiles':ranked[:20],'bestByMaximumChannel':sorted(ranked,key=lambda r:(max(max(v['maxRGB'],v['maxAlpha'])for v in r['byAtlas'].values()),r['totalError']))[:8]}
(HERE/'high-quality-association-cycle-analysis.json').write_text(json.dumps(report,indent=2)+'\n');print(ranked[0])
