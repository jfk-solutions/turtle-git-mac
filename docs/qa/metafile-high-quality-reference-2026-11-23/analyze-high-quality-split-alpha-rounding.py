#!/usr/bin/env python3
"""Independent separate opacity/RGB stage rounding against both native consumers.
No renderer imports, expectedpixel edits, bias terms or tolerance changes.
"""
from pathlib import Path
import json,math,itertools
from fractions import Fraction
HERE=Path(__file__).resolve().parent;OUT=HERE/'windows-capture/output'
obs=json.loads((OUT/'observations.json').read_text());cases={c['name']:c for c in obs['cases']}
# Exact rational Keys(-1) unit-box integrals for integer/half coordinate positions.
def F(x):
 if x<0:return -F(-x)
 if x<1:return x+x**4/4-2*x**3/3
 if x>=2:return Fraction(1,2)
 return -x**4/4+5*x**3/3-4*x*x+4*x-Fraction(5,6)
def W(x):return F(x+Fraction(1,2))-F(x-Fraction(1,2))
assert F(Fraction(1))==Fraction(7,12) and F(Fraction(2))==Fraction(1,2) and W(Fraction(0))==Fraction(83,96)
def rnd(v,rule):
 # Only arithmeticepsilon at exact integer/half boundaries; no color correction.
 return v if rule=='float'else math.floor(v+(.5 if rule=='nearest'else 0)+1e-9)
def clip(v,top=255):return max(0,min(top,v))
def stage(values,rgbRule,alphaRule,cap):
 if cap=='before':
  a=clip(values[3]);rgb=[clip(v,a)for v in values[:3]]
  return [clip(rnd(v,rgbRule))for v in rgb]+[clip(rnd(a,alphaRule))]
 a=clip(rnd(values[3],alphaRule));return [clip(rnd(v,rgbRule),a)for v in values[:3]]+[a]
def straight(pm,a):return clip((int(pm)*((255<<16)//int(a)))>>16)if a else 0
def associated(p):return [(int(v)*int(p[3])+127)//255 for v in p[:3]]+[int(p[3])]
source={};actual={}
for atlas in ['opaque','alpha']:
 name=f'{atlas}-p0-integer-api7';source[atlas]=[associated(p)for p in cases[name]['recordedState']['sourceRGBA']]
 for consumer in ['natural','picture']:actual[(atlas,consumer)]=(OUT/(name+'-'+consumer+'.rgba')).read_bytes()
results=[]
for bits,weightRule in [(0,'ideal'),(14,'floor'),(14,'nearest'),(16,'floor'),(16,'nearest')]:
 for normalize in [False,True]:
  table={}
  for coord in [Fraction(i,2)for i in range(16)]:
   def coefficient(i):
    w=W(coord-i)
    if bits:
     n=w*(1<<bits);v=n.numerator//n.denominator if weightRule=='floor'else (n+Fraction(1,2)).numerator//(n+Fraction(1,2)).denominator
     w=Fraction(v,1<<bits)
    return w
   full=sum(coefficient(i)for i in range(math.floor(coord)-3,math.floor(coord)+4))
   table[float(coord)]=[float(coefficient(i)/full if normalize else coefficient(i))for i in range(8)]
  for axis,rgbMiddle,alphaMiddle,middleCap in itertools.product(['horizontal','vertical'],['float','floor','nearest'],['float','floor','nearest'],['before','after']):
   samples=[]
   for atlas in ['opaque','alpha']:
    data=source[atlas]
    for y in range(4,20):
     for x in range(4,20):
      wx=table[(x-4)/2];wy=table[(y-4)/2];middle=[]
      for i in range(8):
       if axis=='horizontal':v=[sum(wx[j]*data[i*8+j][ch]for j in range(8))for ch in range(4)]
       else:v=[sum(wy[j]*data[j*8+i][ch]for j in range(8))for ch in range(4)]
       middle.append(stage(v,rgbMiddle,alphaMiddle,middleCap))
      weights=wy if axis=='horizontal'else wx;f=[sum(weights[i]*middle[i][ch]for i in range(8))for ch in range(4)];samples.append((atlas,x,y,f))
   for rgbFinal,alphaFinal,finalCap in itertools.product(['floor','nearest'],['floor','nearest'],['before','after']):
    by={a+'-'+c:dict(pixels=256,exact=0,maxRGB=0,maxAlpha=0,outside2=0,totalError=0)for a,c in itertools.product(['opaque','alpha'],['natural','picture'])};outliers=[];edge={}
    for atlas,x,y,f in samples:
     pm=stage(f,rgbFinal,alphaFinal,finalCap);a=int(pm[3]);pred=[straight(v,a)for v in pm[:3]]+[a];pa=associated(pred);picture=[straight(v,a)for v in pa[:3]]+[a]
     for consumer,p in [('natural',pred),('picture',picture)]:
      native=list(actual[(atlas,consumer)][(y*32+x)*4:(y*32+x)*4+4]);na=associated(native);pp=associated(p);d=[abs(a-b)for a,b in zip(na,pp)];r=by[atlas+'-'+consumer];r['exact']+=not any(d);r['maxRGB']=max(r['maxRGB'],*d[:3]);r['maxAlpha']=max(r['maxAlpha'],d[3]);r['outside2']+=max(d)>2;r['totalError']+=sum(d)
      if x==4 and y==4:edge[atlas+'-'+consumer]=dict(predicted=p,native=native,associatedDelta=d)
      if max(d)>2 and len(outliers)<6:outliers.append(dict(atlas=atlas,consumer=consumer,x=x,y=y,predicted=p,native=native,associatedDelta=d))
    maximum=max(max(r['maxRGB'],r['maxAlpha'])for r in by.values());outside=sum(r['outside2']for r in by.values());error=sum(r['totalError']for r in by.values());results.append(dict(weightBits=bits,weightRule=weightRule,fullSupportNormalization=normalize,axis=axis,rgbMiddle=rgbMiddle,alphaMiddle=alphaMiddle,middleCap=middleCap,rgbFinal=rgbFinal,alphaFinal=alphaFinal,finalCap=finalCap,maxAssociated=maximum,outsideExisting2=outside,totalAssociatedError=error,byConsumer=by,edge44=edge,firstOutside=outliers))
ranked=sorted(results,key=lambda r:(r['maxAssociated'],r['outsideExisting2'],r['totalAssociatedError']));report={'schema':1,'scope':'All512 integerpaintedpixels plus fixedidentityPicturecopy (1024consumerpixels), existingassociatedbound2. Idealweights derivedexactFractions, floor/nearest ties epsilon1e-9 only. No appimports or alteredoracle.','testedProfiles':len(results),'bestByMaximum':ranked[:20],'bestByTotal':sorted(results,key=lambda r:r['totalAssociatedError'])[:10]}
(HERE/'high-quality-split-alpha-rounding-analysis.json').write_text(json.dumps(report,indent=2)+'\n');print(ranked[0])
