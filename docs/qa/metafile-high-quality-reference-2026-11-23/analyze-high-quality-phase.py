#!/usr/bin/env python3
"""Independently fit source-coordinate phase to native1-D calibration strips."""
from pathlib import Path
import json,math
HERE=Path(__file__).resolve().parent
s=(HERE/'analyze-high-quality-kernels.py').read_text();env={'__file__':str(HERE/'analyze-high-quality-kernels.py')};exec(s.split('results=[]')[0],env)
w=env['weight'];byte=env['byte'];groups={}
for o,m in env['indexed'].values():
 if o['atlas']=='constant':continue
 groups.setdefault((o['mode'],o['scene'],o['axis']),[]).append((o,m))
results=[]
for (mode,scene,axis),values in groups.items():
 profiles=[]
 for phase64 in range(-64,65):
  phase=phase64/64
  for a in ([-1] if mode==6 else [-.5,-.75,-1]):
   for rounding in ['nearest','floor']:
    error=exact=total=0;bad=[]
    for o,m in values:
     coord=o['coordinate']+phase
     predicted=byte(sum(w(coord-i,o['scale'],mode,a)*255*(i==8 if o['atlas']=='impulse' else i>=8)for i in range(16)),rounding)
     delta=abs(predicted-o['value']);error+=m*delta;exact+=m*(delta==0);total+=m
     if delta and len(bad)<6:bad.append(dict(o,predicted=predicted,delta=delta))
    profiles.append(dict(mode=mode,scene=scene,axis=axis,sourcePhase=phase,cubicA=a,byteRounding=rounding,absoluteError=error,exact=exact,total=total,firstMismatches=bad))
 results.append(sorted(profiles,key=lambda x:(x['absoluteError'],-x['exact']))[:3])
report={'schema':1,'scope':'Empirical sourcephase fits, not an inferred general raster formula. Exact interior opaque strips only.','profiles':results}
(HERE/'high-quality-phase-analysis.json').write_text(json.dumps(report,indent=2)+'\n')
for profiles in results:
 r=profiles[0];print(r['mode'],r['scene'],r['axis'],'sourcephase',r['sourcePhase'],'a',r['cubicA'],r['byteRounding'],'exact',r['exact'],'/',r['total'],'error',r['absoluteError'])
