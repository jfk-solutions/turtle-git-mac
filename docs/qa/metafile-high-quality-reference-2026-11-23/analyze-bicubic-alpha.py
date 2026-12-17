#!/usr/bin/env python3
"""Independent Catmull-Rom candidate fit to captured Windows pixels only.

No TurtleGit sampler, render output or production implementation is imported.
This is arithmetic calibration evidence, not app/Core/native validation.
"""
import json,math,struct,itertools
from collections import defaultdict
from pathlib import Path
HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[2]
BASE=ROOT/'Tests/TurtleGitCoreTests/Fixtures/Metafile/Interpolation/HighQuality'
manifest=json.loads((BASE/'manifest.json').read_text());cases={x['name']:x for x in manifest['cases']}
RECORDS=HERE/'windows-capture/output'
def kernel(t):
 t=abs(t)
 if t<1:return 1-2.5*t*t+1.5*t*t*t
 if t<2:return 2-4*t+2.5*t*t-.5*t*t*t
 return 0.
def bounded(value,high=255):return max(0,min(high,value))
def integer(value,rule):
 return math.floor(value+1e-8+(0.5 if rule=='nearest' else 0))
def source_component(value,alpha,rule):
 if rule=='float':return value*alpha/255
 if rule=='256':return (value*(alpha+1))//256
 return integer(value*alpha/255,rule)
samples=[]
for name,row in cases.items():
 if row.get('kind')!='raw' or row['mode']!=4:continue
 origin=cases[row['source']]
 if origin['scene'] not in ['integer','offset','crop','affine','wrap','cal-enlarge','cal-quarter','cal-half','cal-shrink']:continue
 records=json.loads((RECORDS/(name+'-records.json')).read_text())
 draw=next(x for x in records if x['type']==0x401b);body=bytes.fromhex(draw['bodyHex'])
 sx,sy,sw,sh=struct.unpack_from('<4f',body,8)
 points=list(struct.unpack_from('<6h' if draw['flags']&0x4000 else '<6f',body,28))
 transform=next((x for x in records if x['type']==0x402a),None)
 if transform:
  m=struct.unpack('<6f',bytes.fromhex(transform['bodyHex']))
  points=[v for x,y in zip(points[::2],points[1::2]) for v in (m[0]*x+m[2]*y+m[4],m[1]*x+m[3]*y+m[5])]
 x0,y0,x1,y1,x2,y2=points;ax,ay,bx,by=x1-x0,y1-y0,x2-x0,y2-y0;det=ax*by-ay*bx
 if not det:continue
 src=origin['recordedState']['sourceRGBA'];n=math.isqrt(len(src));assert n*n==len(src)
 wrap=None
 for record in records:
  if record['type']==0x4008 and (record['flags']>>8)&0x7f==8:
   wrap=struct.unpack_from('<I',bytes.fromhex(record['bodyHex']),8)[0]
 rgba=(BASE/row['expectedNatural']).read_bytes();width=row['width'];height=row['height']
 phase=.5 if origin['pixel']==4 else 0.
 for y in range(height):
  for x in range(width):
   px,py=x+phase-x0,y+phase-y0
   a=(px*by-py*bx)/det;b=(py*ax-px*ay)/det
   if not (0<=a<1 and 0<=b<1):continue
   u=math.floor((sx+a*sw-phase)*64)/64;v=math.floor((sy+b*sh-phase)*64)/64
   ix,iy=math.floor(u),math.floor(v)
   wx=[kernel(u-(ix+i)) for i in [-1,0,1,2]];wy=[kernel(v-(iy+j)) for j in [-1,0,1,2]]
   off=(y*width+x)*4;actual=tuple(rgba[off:off+4]);premul=tuple((actual[c]*actual[3]+127)//255 if c<3 else actual[3] for c in range(4))
   interior=1<=u<n-2 and 1<=v<n-2
   taps=[]
   for j in [-1,0,1,2]:
    for i in [-1,0,1,2]:taps.append((ix+i,iy+j))
   samples.append(dict(name=name,scene=origin['scene'],alpha=origin.get('alpha',False),interior=interior,source=src,n=n,taps=taps,wx=wx,wy=wy,wrap=wrap,actual=actual,premul=premul,xy=[x,y],uv=[u,v]))

def lookup(sample,x,y,border):
 n=sample['n']
 if 0<=x<n and 0<=y<n:return sample['source'][y*n+x]
 wrap=sample['wrap']
 if wrap==3 or border=='flip':
  def flip(q):q%=2*n;return q if q<n else 2*n-q-1
  return sample['source'][flip(y)*n+flip(x)]
 if border=='clamp':return sample['source'][bounded(y,n-1)*n+bounded(x,n-1)]
 if border=='tile':return sample['source'][(y%n)*n+x%n]
 return [0,0,0,0]

def predict(sample,association,inter_round,alpha_clamp,border):
 wx,wy=sample['wx'],sample['wy'];columns=[]
 for i in range(4):
  column=[0.,0.,0.,0.]
  for j in range(4):
   x,y=sample['taps'][j*4+i];rgba=lookup(sample,x,y,border)
   for c in range(4):column[c]+=(rgba[3] if c==3 else source_component(rgba[c],rgba[3],association))*wy[j]
  column=[bounded(integer(v,inter_round)) for v in column]
  if alpha_clamp in [True,"both","vertical"]:column[:3]=[min(v,column[3]) for v in column[:3]]
  columns.append(column)
 result=[bounded(integer(sum(columns[i][c]*wx[i] for i in range(4)),'floor')) for c in range(4)]
 if alpha_clamp in [True,"both","final"]:result[:3]=[min(v,result[3]) for v in result[:3]]
 return result

def aggregate(rows,association,inter_round,alpha_clamp,border):
 total=0;different=0;maximum=0;outlier=None
 for sample in rows:
  predicted=predict(sample,association,inter_round,alpha_clamp,border)
  deltas=[abs(a-b) for a,b in zip(predicted,sample['premul'])]
  delta=max(deltas);total+=sum(deltas);different+=any(deltas)
  if delta>maximum:maximum=delta;outlier=dict(name=sample['name'],xy=sample['xy'],uv=sample['uv'],expectedPremul=sample['premul'],predicted=predicted,expectedStraight=sample['actual'])
 return dict(samples=len(rows),differentPixels=different,absoluteError=total,maxPremultipliedError=maximum,outlier=outlier)

# Fit source association and the proposed alpha clamp using interior pixels only;
# edge/address and affine coverage observations remain separate diagnostics.
interior=[s for s in samples if s['alpha'] and s['interior'] and s['scene'] in ['integer','offset','crop']]
fits=[]
for association,rounding,clamp in itertools.product(['float','floor','nearest','256'],['floor','nearest'],[False,True]):
 result=aggregate(interior,association,rounding,clamp,'zero')
 fits.append(dict(association=association,intermediateRounding=rounding,clampRGBToAlpha=clamp,**result))
fits.sort(key=lambda x:(x['absoluteError'],x['differentPixels']))
best=fits[0]
scopes={}
for label,rows in [('opaque-interior',[s for s in samples if not s['alpha'] and s['interior']]),('alpha-interior',interior),('axis-all-covered',[s for s in samples if s['scene'] in ['integer','offset','crop']]),('affine-covered',[s for s in samples if s['scene']=='affine']),('affine-interior',[s for s in samples if s['scene']=='affine' and s['interior']]),('affine-nonzero-reference',[s for s in samples if s['scene']=='affine' and s['actual'][3]>0]),('wrap-covered',[s for s in samples if s['scene']=='wrap']),('calibration-covered',[s for s in samples if s['scene'].startswith('cal-')])]:
 scopes[label]={border:aggregate(rows,best['association'],best['intermediateRounding'],best['clampRGBToAlpha'],border) for border in ['zero','clamp','flip','tile']}
isolation={policy:aggregate([s for s in samples if s['alpha'] and s['scene'] in ['integer','offset','crop']],best['association'],best['intermediateRounding'],policy,'zero') for policy in ['none','vertical','final','both']}
output=dict(alphaClampStageIsolation=isolation,scope='Independent mathematical raw4 Catmull-Rom -.5, phase-floor1/64, vertical-first byte stages; no TurtleGit renderer. Natural Windows RGBA is compared after standard association only. Destination inclusion is geometric, not a calibrated GDI scanline mask.',manifest=str(BASE/'manifest.json'),samples=len(samples),alphaInteriorFits=fits,scopes=scopes)
(HERE/'bicubic-alpha-analysis.json').write_text(json.dumps(output,indent=2)+'\n')
print(json.dumps(dict(samples=len(samples),best=best,scopes={name:{border:{key:value for key,value in stats.items() if key!='outlier'} for border,stats in values.items()} for name,values in scopes.items()}),indent=2))
