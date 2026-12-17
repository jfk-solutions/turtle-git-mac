#!/usr/bin/env python3
"""Independent finite coefficient/stage fits on ordinary opaque+alpha pixels."""
from pathlib import Path
import json,math,itertools
HERE=Path(__file__).resolve().parent;OUT=HERE/'windows-capture/output'
env={'__file__':str(HERE/'analyze-high-quality-kernels.py')};exec((HERE/'analyze-high-quality-kernels.py').read_text().split('# Interior opaque')[0],env);weight=env['weight'];quant=env['quant']
def q(v,r):return v if r=='float'else math.floor(v+.5)if r=='nearest'else math.floor(v+1e-10)
def clamp(v,limit=255):return max(0,min(limit,v))
obs=json.loads((OUT/'observations.json').read_text());cases={c['name']:c for c in obs['cases']}
source={};actual={};pictureActual={}
for atlas in ['opaque','alpha']:
 name=f'{atlas}-p0-integer-api7';source[atlas]=cases[name]['recordedState']['sourceRGBA'];actual[atlas]=(OUT/(name+'-natural.rgba')).read_bytes();pictureActual[atlas]=(OUT/(name+'-picture.rgba')).read_bytes()
import struct
def floatDown(value):
 b=struct.pack('<f',value);v=struct.unpack('<f',b)[0]
 if v>value:
  bits=struct.unpack('<I',b)[0];bits=bits-1 if v>0 else bits+1;v=struct.unpack('<f',struct.pack('<I',bits))[0]
 return v
for length in [32,24]:
 step=floatDown(length*floatDown(1/length));position=floatDown(.5*step)
 for index in range(length):
  coordinate=position-.5;whole=math.floor(coordinate);fraction=math.floor((coordinate-whole)*2048+.5)
  assert whole*2048+fraction==index*2048, 'Picture coordinate is not identity'
  position=floatDown(position+step)
originalWeight=weight
def lookupWeight(distance,scale,mode,a=-1):
 d=abs(distance)
 if distanceBins:
  if distanceRule=='floor':d=math.floor(d*distanceBins)/distanceBins
  elif distanceRule=='ceil':d=math.ceil(d*distanceBins)/distanceBins
  elif distanceRule=='nearest':d=math.floor(d*distanceBins+.5)/distanceBins
  elif distanceRule=='midpoint':d=(math.floor(d*distanceBins)+.5)/distanceBins
 return originalWeight(d,scale,mode,a)
weight=lookupWeight
ranked=[]
for distanceBins,distanceRule in [(0,'exact')]+list(itertools.product([16,32,64,128,256],['floor','ceil','nearest','midpoint'])):
 bits=16
 for weightRule in ['nearest']:
  for normalize in [False,True]:
   tables={}
   for coord in [i/2 for i in range(16)]:
    # Full analytic kernel support is represented; no finite-image edge renormalization.
    weights=[quant(weight(coord-i,1,7,-1),bits,weightRule)for i in range(8)]
    if normalize:
     full=sum(quant(weight(coord-i,1,7,-1),bits,weightRule)for i in range(math.floor(coord)-3,math.floor(coord)+4))
     weights=[w/full for w in weights]
    tables[coord]=weights
   for associate in ['nearest']:
    associated={atlas:[[q(r*a/255,associate),q(g*a/255,associate),q(b*a/255,associate),a]for r,g,b,a in src]for atlas,src in source.items()}
    for firstAxis,middleRule,middleClamp in itertools.product(['horizontal','vertical'],['float','floor','nearest'],['alpha']):
     samples=[]
     for atlas in ['opaque','alpha']:
      src=associated[atlas]
      for y in range(4,20):
       for x in range(4,20):
        wx=tables[(x-4)/2];wy=tables[(y-4)/2];middle=[]
        for i in range(8):
         if firstAxis=='horizontal':v=[q(sum(wx[j]*src[i*8+j][ch]for j in range(8)),middleRule)for ch in range(4)]
         else:v=[q(sum(wy[j]*src[j*8+i][ch]for j in range(8)),middleRule)for ch in range(4)]
         if middleClamp!='none':v=[clamp(z)for z in v]
         if middleClamp=='alpha':v=[min(v[3],z)for z in v[:3]]+[v[3]]
         middle.append(v)
        last=wy if firstAxis=='horizontal'else wx;filtered=[sum(last[i]*middle[i][ch]for i in range(8))for ch in range(4)];native=list(actual[atlas][(y*32+x)*4:(y*32+x)*4+4]);pictureNative=list(pictureActual[atlas][(y*32+x)*4:(y*32+x)*4+4]);samples.append((atlas,x,y,filtered,native,pictureNative))
     for finalRule,unassociate in itertools.product(['floor','nearest'],['fixed']):
      exact=error=0;by={a:dict(exact=0,pixels=256,maxRGB=0,maxAlpha=0,totalRGB=0,totalAlpha=0)for a in ['opaque-natural','alpha-natural','opaque-picture','alpha-picture']};bad=[]
      for atlas,x,y,f,native,pictureNative in samples:
       a=clamp(q(f[3],finalRule));pred=[clamp((clamp(q(f[ch],finalRule),a)*((255<<16)//a))>>16)if a and unassociate=='fixed' else clamp(q(clamp(q(f[ch],finalRule),a)*255/a,unassociate))if a else 0 for ch in range(3)]+[a]
       # At32x24 the frozen Picture copy quantizes to identity coordinates;
       # its remaining operation is association followed by fixed unassociation.
       associatedPred=[(v*a+127)//255 for v in pred[:3]]
       picturePred=[clamp((v*((255<<16)//a))>>16)if a else 0 for v in associatedPred]+[a]
       for consumer,predicted,observed in [('natural',pred,native),('picture',picturePred,pictureNative)]:
        predAssoc=[(v*predicted[3]+127)//255 for v in predicted[:3]]+[predicted[3]];nativeAssoc=[(v*observed[3]+127)//255 for v in observed[:3]]+[observed[3]];delta=[abs(a-b)for a,b in zip(predAssoc,nativeAssoc)];d=sum(delta);exact+=d==0;error+=d;r=by[atlas+'-'+consumer];r['exact']+=d==0;r['maxRGB']=max(r['maxRGB'],*delta[:3]);r['maxAlpha']=max(r['maxAlpha'],delta[3]);r['totalRGB']+=sum(delta[:3]);r['totalAlpha']+=delta[3]
        if d and len(bad)<5:bad.append(dict(atlas=atlas,consumer=consumer,x=x,y=y,predicted=predicted,actual=observed))
      ranked.append(dict(distanceBins=distanceBins,distanceRule=distanceRule,weightBits=bits,weightRule=weightRule,normalizeFullSupport=normalize,associate=associate,firstAxis=firstAxis,middleRule=middleRule,middleClamp=middleClamp,finalRule=finalRule,unassociate=unassociate,exact=exact,pixels=1024,totalError=error,byAtlas=by,firstMismatches=bad))
ranked.sort(key=lambda r:(r['totalError'],-r['exact']));report={'schema':1,'scope':'ordinary integer8→16 full256paintedpixels peratlas+natural/Picture (1024total), ASSOCIATEDRGBA. Pictureappliesfrozenfixedidentity-coordinatecopy+unassociation. Fixedcoefficient fullsupport normalization not finite-source-edge normalization. No tolerance','testedProfiles':len(ranked),'topProfiles':ranked[:20],'bestByMaximumChannel':sorted(ranked,key=lambda r:(max(max(v['maxRGB'],v['maxAlpha'])for v in r['byAtlas'].values()),r['totalError']))[:8]}
(HERE/'high-quality-distance-lut-picture-analysis.json').write_text(json.dumps(report,indent=2)+'\n');print(ranked[0]);print('bestmax',sorted(ranked,key=lambda r:(max(max(v['maxRGB'],v['maxAlpha'])for v in r['byAtlas'].values()),r['totalError']))[0])
