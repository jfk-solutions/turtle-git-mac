#!/usr/bin/env python3
"""Generic absolute-distance lookup fits against captured1-D calibration strips."""
from pathlib import Path
import json,math,itertools
HERE=Path(__file__).resolve().parent
scope={'__file__':str(HERE/'analyze-high-quality-kernels.py')};exec((HERE/'analyze-high-quality-kernels.py').read_text().split('results=[]')[0],scope)
original=scope['weight'];quant=scope['quant'];observations=list(scope['indexed'].values());ranked=[]
for mode in [6,7]:
 for bins,rule in [(0,'exact')]+list(itertools.product([16,32,64,128,256],['floor','ceil','nearest','midpoint'])):
  for normalizedDistance,normalizeFullSupport in itertools.product([False,True],[False,True]):
   def w(distance,scale):
    d=abs(distance);factor=scale if normalizedDistance else 1
    if bins:
     t=d/factor*bins
     t=math.floor(t)if rule=='floor'else math.ceil(t)if rule=='ceil'else math.floor(t+.5)if rule=='nearest'else math.floor(t)+.5
     d=t/bins*factor
    return quant(original(d,scale,mode,-1),16,'nearest')
   exact=total=error=maxError=0;bad=[]
   for o,multiplicity in observations:
    if o['mode']!=mode:continue
    coordinate=quant(o['phaseCandidateCoordinate'],8,'nearest');scale=o['scale'];weights=[w(coordinate-i,scale)for i in range(16)]
    if normalizeFullSupport:
     radius=math.ceil((1.5 if mode==6 else 2.5)*scale)+2;full=sum(w(coordinate-i,scale)for i in range(math.floor(coordinate)-radius,math.floor(coordinate)+radius+1));weights=[v/full for v in weights]
    value=sum(weights[i]*(255*(i==8)if o['atlas']=='impulse'else 255*(i>=8)if o['atlas']=='step'else 139 if o['channel']==1 else 211)for i in range(16));pred=max(0,min(255,math.floor(value+.5)));delta=abs(pred-o['value']);total+=multiplicity;exact+=multiplicity*(delta==0);error+=multiplicity*delta;maxError=max(maxError,delta)
    if delta and len(bad)<5:bad.append(dict(o,predicted=pred,delta=delta))
   ranked.append(dict(mode=mode,distanceBins=bins,distanceRule=rule,normalizedDistance=normalizedDistance,normalizeFullSupport=normalizeFullSupport,exact=exact,total=total,totalError=error,maxError=maxError,firstMismatches=bad))
top={str(mode):sorted([r for r in ranked if r['mode']==mode],key=lambda r:(r['totalError'],-r['exact']))[:20]for mode in [6,7]}
(HERE/'high-quality-distance-lut-calibration-analysis.json').write_text(json.dumps({'schema':1,'scope':'Opaqueinterior1-Dcalibration; exactchannelerrors,no tolerance. GenericabsdistanceLUT withseparatenormalizeddistance/fullkernelnorm candidates.','topProfiles':top},indent=2)+'\n')
for mode in [6,7]:print(mode,top[str(mode)][0])
