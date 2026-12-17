#!/usr/bin/env python3
"""Independent analytic filter fits against immutable native calibration bytes.
No TurtleGit code, renderer outputs or tolerance changes are used.
"""
import json,math,hashlib,itertools
from pathlib import Path
HERE=Path(__file__).resolve().parent;OUT=HERE/'windows-capture/output'
def primitive(x,mode,a=-1):
    if x<0:return -primitive(-x,mode,a)
    if mode==6:
        return x-x*x/2 if x<1 else .5
    if x<1:return (a+2)*x**4/4-(a+3)*x**3/3+x
    if x>=2:return .5
    base=(a+2)/4-(a+3)/3+1
    def f(q):return a*q**4/4-5*a*q**3/3+4*a*q*q-4*a*q
    return base+f(x)-f(1)
def weight(distance,scale,mode,a=-1):
    return primitive((distance+.5)/scale,mode,a)-primitive((distance-.5)/scale,mode,a)
def quant(v,bits,rule):
    if not bits:return v
    f=2**bits
    return (math.floor(v*f+.5) if rule=='nearest' else math.floor(v*f))/f
def byte(v,rule):return max(0,min(255,math.floor(v+.5) if rule=='nearest' else math.floor(v+1e-10)))
def geometry(scene):
    dx,dy,dw,dh=3,2,24,20
    if scene=='cal-quarter':dx+=.25;dy+=.25
    if scene=='cal-half':dx+=.5;dy+=.5
    if scene=='cal-shrink':dw=dh=4
    return dx,dy,dw,dh
# Interior opaque green/blue strips isolate individual1-D kernel taps and step sums.
observations=[]
for mode in [6,7]:
 for atlas in ['impulse','step','constant']:
  for scene in ['cal-enlarge','cal-quarter','cal-half','cal-shrink']:
   name=f'{atlas}-p0-{scene}-raw{mode}';data=(OUT/(name+'-natural.rgba')).read_bytes();dx,dy,dw,dh=geometry(scene)
   for y in range(24):
    for x in range(32):
     px=list(data[(y*32+x)*4:(y*32+x)*4+4]);u=(x-dx)*16/dw;v=(y-dy)*16/dh
     sx=max(1,16/dw);sy=max(1,16/dh);radius=(1 if mode==6 else 2)
     if px[3]!=255:continue
     if not (radius*sx+.5<=u<=15-radius*sx-.5 and radius*sy+.5<=v<=15-radius*sy-.5):continue
     for channel,coord,scale,axis in ([(0,u,sx,"x"),(1,v,sy,"y")] if atlas=="step" else [(1,u,sx,"x"),(2,v,sy,"y")]):
      observations.append(dict(name=name,mode=mode,atlas=atlas,scene=scene,x=x,y=y,channel=channel,axis=axis,coordinate=coord,phaseCandidateCoordinate=((x-math.ceil(dx)+(dx-math.floor(dx)))*16/dw if axis=="x" else coord),scale=scale,value=px[channel]))
# Duplicate rows/columns carry multiplicity without repeating identical filter arithmetic.
from collections import Counter
indexed={}
for o in observations:
 key=(o['mode'],o['atlas'],o['coordinate'],o['scale'],o['channel'],o['value'],o['axis'])
 if key not in indexed:indexed[key]=[o,0]
 indexed[key][1]+=1
results=[]
for mode in [6,7]:
 for a in ([-1] if mode==6 else [-.5,-.75,-1]):
  for phaseModel,cbits in itertools.product(["directInverse","horizontalCeilFraction"],[0,6,8,16]):
   for crule in (['nearest'] if cbits==0 else ['nearest','floor']):
    for wbits in [0,8,16]:
     for wrule in (['nearest'] if wbits==0 else ['nearest','floor']):
      for brule in ['nearest','floor']:
       errors=[];same=0;total=0;delta=0
       for o,multiplicity in indexed.values():
        if o['mode']!=mode:continue
        coord=quant(o['coordinate'] if phaseModel=='directInverse' else o['phaseCandidateCoordinate'],cbits,crule)
        vals=[]
        for i in range(16):
         w=quant(weight(coord-i,o['scale'],mode,a),wbits,wrule)
         if o['atlas']=='impulse':s=255 if i==8 else 0
         elif o['atlas']=='step':s=255 if i>=8 else 0
         else:s=139 if o['channel']==1 else 211
         vals.append(s*w)
        value=byte(sum(vals),brule);d=abs(value-o['value']);total+=multiplicity;same+=(d==0)*multiplicity;delta+=d*multiplicity
        if d and len(errors)<12:errors.append(dict(o,predicted=value,delta=d))
       results.append(dict(mode=mode,phaseModel=phaseModel,cubicA=a,coordinateBits=cbits,coordinateRule=crule,weightBits=wbits,weightRule=wrule,byteRule=brule,exact=same,total=total,absoluteError=delta,firstMismatches=errors))
ranked={str(mode):sorted([r for r in results if r['mode']==mode],key=lambda r:(r['absoluteError'],-r['exact']))[:12] for mode in [6,7]}
report={'schema':1,'scope':'Native opaque interior1-D impulse/step/constant strips; not alpha/edges/full-image/affine proof. No tolerance; all differences retained.','formula':'weight(d,s)=F((d+.5)/s)-F((d-.5)/s), s=max(1,source-per-destination); F integrates tent(mode6) or Keys cubic(mode7).','observations':len(observations),'topProfiles':ranked,'calibration':{str(mode):{'centerWeight':weight(0,1,mode),'center255':weight(0,1,mode)*255,'shrinkCenter255':weight(0,4,mode)*255,'shrinkNeighbor255':weight(4,4,mode)*255}for mode in [6,7]},'sourceSHA256':hashlib.sha256(Path(__file__).read_bytes()).hexdigest()}
(HERE/'high-quality-kernel-analysis.json').write_text(json.dumps(report,indent=2)+'\n')
for mode in [6,7]:print(mode,ranked[str(mode)][0])
