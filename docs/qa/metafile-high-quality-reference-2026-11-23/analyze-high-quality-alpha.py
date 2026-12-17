#!/usr/bin/env python3
"""Independent candidate association/filter/unassociation fits, no renderer imports."""
from pathlib import Path
import json,math,itertools
HERE=Path(__file__).resolve().parent
scope={'__file__':str(HERE/'analyze-high-quality-kernels.py')};exec((HERE/'analyze-high-quality-kernels.py').read_text().split('# Interior opaque')[0],scope)
weight=scope['weight'];out=HERE/'windows-capture/output';j=json.loads((out/'observations.json').read_text());cases={c['name']:c for c in j['cases']};results=[]
def q(v,rule):return v if rule=='float' else math.floor(v+.5)if rule=='nearest'else math.floor(v)
for mode in [6,7]:
 for associate,horizontal,final,unassociate,firstAxis,intermediateClamp,cubicA in itertools.product(['float','floor','nearest'],['float','floor','nearest'],['floor','nearest'],['floor','nearest'],['horizontal','vertical'],[False,True,'alpha'],[-.5,-.75,-1]):
  exact=total=error=0;bad=[];sub={}
  for atlas in ['opaque','alpha']:
   name=f'{atlas}-p0-integer-api{mode}';src=cases[name]['recordedState']['sourceRGBA'];native=(out/(name+'-natural.rgba')).read_bytes();assoc=[[q(r*a/255,associate),q(g*a/255,associate),q(b*a/255,associate),a]for r,g,b,a in src]
   matched=0
   # Interior ordinary 8x8 →16x16: no border/crop/affine/phase claim.
   for y in range(8,16):
    for x in range(8,16):
     u=(x-4)/2;v=(y-4)/2;wx=[weight(u-i,1,mode,cubicA)for i in range(8)];wy=[weight(v-i,1,mode,cubicA)for i in range(8)]
     def middle(values):
      v=[q(value,horizontal)for value in values]
      if intermediateClamp:v=[max(0,min(255,value))for value in v]
      if intermediateClamp=='alpha':v=[min(v[3],value)for value in v[:3]]+[v[3]]
      return v
     if firstAxis=='horizontal':
      intermediate=[middle([sum(wx[col]*assoc[row*8+col][ch]for col in range(8))for ch in range(4)])for row in range(8)]
      filtered=[sum(wy[row]*intermediate[row][ch]for row in range(8))for ch in range(4)]
     else:
      intermediate=[middle([sum(wy[row]*assoc[row*8+col][ch]for row in range(8))for ch in range(4)])for col in range(8)]
      filtered=[sum(wx[col]*intermediate[col][ch]for col in range(8))for ch in range(4)]
     a=max(0,min(255,q(filtered[3],final)));rgb=[max(0,min(255,q(max(0,min(a,q(filtered[ch],final)))*255/a,unassociate)))if a else 0 for ch in range(3)];pred=rgb+[a]
     actual=list(native[(y*32+x)*4:(y*32+x)*4+4]);d=sum(abs(a-b)for a,b in zip(pred,actual));matched+=d==0;total+=1;exact+=d==0;error+=d
     if d and len(bad)<6:bad.append(dict(name=name,x=x,y=y,actual=actual,predicted=pred))
   sub[atlas]=dict(exact=matched,total=64)
  results.append(dict(mode=mode,cubicA=cubicA,firstAxis=firstAxis,intermediateClamp=intermediateClamp,associate=associate,horizontal=horizontal,final=final,unassociate=unassociate,exact=exact,total=total,absoluteChannelError=error,byAtlas=sub,firstMismatches=bad))
ranked={str(mode):sorted([x for x in results if x['mode']==mode],key=lambda x:(x['absoluteChannelError'],-x['exact']))[:8]for mode in [6,7]}
(HERE/'high-quality-alpha-analysis.json').write_text(json.dumps({'schema':1,'scope':'Only interior ordinary opaque/alpha8x8 integer enlargement. Exact bytes, no tolerance. Does not establish general full-image pipeline.','topProfiles':ranked},indent=2)+'\n')
for mode in [6,7]:print(mode,ranked[str(mode)][0])
