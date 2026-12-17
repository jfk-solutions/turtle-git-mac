#!/usr/bin/env python3
"""Compare inverse-coordinate profiles against raw Windows cubic pixels.

Only recorded wire geometry, recorded sourceRGBA, and Windows natural buffers
are used. No TurtleGit rendered pixel or production sampler is loaded.
"""
import json,math,struct,hashlib
from pathlib import Path
HERE=Path(__file__).resolve().parent
# Reuse only the independent witness/model definitions, before their fitting
# loop or result writes. This does not load application or helper source.
independent=HERE/'analyze-bicubic-alpha.py'
namespace={"__file__":str(independent)}
model_source=independent.read_text().split('# Fit source association')[0]
model_source=model_source.replace("'crop','affine','wrap','cal-enlarge'","'crop','affine','wrap','clamp','minify','minify-affine','cal-enlarge'")
exec(model_source,namespace)
samples=namespace['samples'];predict=namespace['predict'];cases=namespace['cases'];RECORDS=namespace['RECORDS']
# The extra clamp scenes carry their actual recorded ARGB edge color. Keep
# that source observation separate from default transparent-black addressing.
old_lookup=namespace['lookup']
class AssociatedClamp(int):pass
old_source_component=namespace['source_component']
def recorded_component(value,alpha,rule):
 return int(value) if isinstance(value,AssociatedClamp) else old_source_component(value,alpha,rule)
namespace['source_component']=recorded_component
def recorded_lookup(sample,x,y,border):
 if sample.get('wrap')==4 and not (0<=x<sample['n'] and 0<=y<sample['n']) and 'clampColor' in sample:
  color=sample['clampColor'];return [AssociatedClamp((color>>16)&255),AssociatedClamp((color>>8)&255),AssociatedClamp(color&255),(color>>24)&255]
 return old_lookup(sample,x,y,border)
namespace['lookup']=recorded_lookup
for sample in samples:
 if sample['scene']!='clamp':continue
 records=json.loads((RECORDS/(sample['name']+'-records.json')).read_text())
 attrs=next(x for x in records if x['type']==0x4008 and (x['flags']>>8)&0x7f==8)
 sample['clampColor']=struct.unpack_from('<I',bytes.fromhex(attrs['bodyHex']),12)[0]
def nearest(value):return struct.unpack('<f',struct.pack('<f',value))[0]
def down(value):
 q=nearest(value)
 if q>value:
  bits=struct.unpack('<I',struct.pack('<f',q))[0]
  bits+=1 if math.copysign(1,q)<0 else -1
  q=struct.unpack('<f',struct.pack('<I',bits))[0]
 return q
geometry={}
for sample in samples:
 name=sample['name']
 if name in geometry:continue
 row=cases[name];origin=cases[row['source']]
 records=json.loads((RECORDS/(name+'-records.json')).read_text())
 draw=next(r for r in records if r['type']==0x401b);body=bytes.fromhex(draw['bodyHex'])
 sx,sy,sw,sh=struct.unpack_from('<4f',body,8)
 p=list(struct.unpack_from('<6h' if draw['flags']&0x4000 else '<6f',body,28))
 transform=next((r for r in records if r['type']==0x402a),None)
 if transform:
  m=struct.unpack('<6f',bytes.fromhex(transform['bodyHex']))
  p=[q for x,y in zip(p[::2],p[1::2]) for q in (m[0]*x+m[2]*y+m[4],m[1]*x+m[3]*y+m[5])]
 x0,y0,x1,y1,x2,y2=p
 a,b,c,d=(x1-x0)/sw,(y1-y0)/sw,(x2-x0)/sh,(y2-y0)/sh
 tx,ty=x0-a*sx-c*sy,y0-b*sx-d*sy;det=a*d-b*c
 corners=[(x0,y0),(x1,y1),(x1+x2-x0,y1+y2-y0),(x2,y2)]
 geometry[name]=dict(matrix=[a,b,c,d,tx,ty],det=det,phase=.5 if origin['pixel']==4 else 0,source=[sx,sy,sw,sh],corners=corners,width=row['width'])

def row_start(g,y):
 py=y+g['phase'];hits=[]
 for p,q in zip(g['corners'],g['corners'][1:]+g['corners'][:1]):
  if p[1]==q[1] or py<min(p[1],q[1]) or py>=max(p[1],q[1]):continue
  hits.append(p[0]+(q[0]-p[0])*(py-p[1])/(q[1]-p[1]))
 return max(0,min(g['width'],math.ceil(min(hits)-g['phase']))) if hits else 0

def coordinate(g,x,y,profile):
 a,b,c,d,tx,ty=g['matrix'];det=g['det'];phase=g['phase']
 def direct(px):return ((d*(px+phase-tx)-c*(y+phase-ty))/det,(-b*(px+phase-tx)+a*(y+phase-ty))/det)
 if profile=='double-direct':u,v=direct(x)
 elif profile.endswith('-direct'):
  rounding=nearest if profile.startswith('nearest') else down
  u,v=map(rounding,direct(x))
 else:
  rounding=(lambda v:v) if profile=='double-accumulate' else nearest if profile=='nearest-accumulate' else down
  start=row_start(g,y);u,v=map(rounding,direct(start))
  du,dv=rounding(d/det),rounding(-b/det)
  for _ in range(x-start):u,v=rounding(u+du),rounding(v+dv)
 return (u-phase,v-phase)

def bins(uv):return tuple(math.floor(value*64) for value in uv)
profiles=['double-direct','double-accumulate','nearest-direct','nearest-accumulate','down-direct','down-accumulate']
results={p:{'all':dict(samples=0,differentPixels=0,absoluteError=0,maxPremulError=0,differentPhaseBins=0),'affine':dict(samples=0,differentPixels=0,absoluteError=0,maxPremulError=0,differentPhaseBins=0),'outliers':[]} for p in profiles}
focus=[]
for sample in samples:
 # Native-painted points isolate arithmetic from the known separate GDI
 # scanline mask. Retain all represented edge/wrap/affine/calibration pixels.
 if sample['actual'][3]==0:continue
 g=geometry[sample['name']];x,y=sample['xy'];baseline=bins(coordinate(g,x,y,'double-direct'))
 for profile in profiles:
  uv=coordinate(g,x,y,profile);sampled=dict(sample);sampled['uv']=list(uv)
  iu,iv=math.floor(uv[0]*64)/64,math.floor(uv[1]*64)/64;ix,iy=math.floor(iu),math.floor(iv)
  sampled['taps']=[(ix+i,iy+j) for j in [-1,0,1,2] for i in [-1,0,1,2]]
  sampled['wx']=[namespace['kernel'](iu-(ix+i)) for i in [-1,0,1,2]];sampled['wy']=[namespace['kernel'](iv-(iy+j)) for j in [-1,0,1,2]]
  predicted=predict(sampled,'nearest','floor','both','zero');deltas=[abs(a-b) for a,b in zip(predicted,sample['premul'])];maximum=max(deltas)
  for scope in ['all']+(['affine'] if sample['scene'] in ['affine','minify-affine'] else []):
   stats=results[profile][scope];stats['samples']+=1;stats['differentPixels']+=any(deltas);stats['absoluteError']+=sum(deltas);stats['differentPhaseBins']+=bins(uv)!=baseline;stats['maxPremulError']=max(stats['maxPremulError'],maximum)
  if maximum>1 and len(results[profile]['outliers'])<25:results[profile]['outliers'].append(dict(name=sample['name'],xy=[x,y],uv=uv,bins=bins(uv),doubleBins=baseline,predicted=predicted,expected=sample['premul'],maxError=maximum))
  if sample['name']=='opaque-p0-affine-raw4' and [x,y]==[13,10]:focus.append(dict(profile=profile,matrix=g['matrix'],rowStart=row_start(g,y),uv=uv,bins=bins(uv),predicted=predicted,expected=sample['premul']))
output=dict(scope='Independent raw4 captured natural pixels with unchanged recorded sourceRGBA, for integer/offset/crop/affine/wrap/clamp/minify/minify-affine and calibration scenes. Prepared effect/matrix/state and SourceOver scenes are not modeled. Only nonzero-alpha Windows painted points are included; no GDI scanline mask claim.',clampCandidate='Recorded ImageAttributes outside RGB enters the separable filter as associated bytes, without a second multiplication by its stored alpha. It still receives both per-pass RGB<=alpha caps.',independentModelSHA256=hashlib.sha256(independent.read_bytes()).hexdigest(),focus=focus,profiles=results)
(HERE/'bicubic-geometry-analysis.json').write_text(json.dumps(output,indent=2)+'\n')
print(json.dumps(dict(focus=focus,profiles={p:{k:v for k,v in r.items() if k!='outliers'} for p,r in results.items()}),indent=2))
