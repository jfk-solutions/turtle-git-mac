#!/usr/bin/env python3
"""Independent inverse-footprint and crop-origin fits; native painted mask only."""
from pathlib import Path
import json,math,struct,itertools
HERE=Path(__file__).resolve().parent;OUT=HERE/'windows-capture/output'
env={'__file__':str(HERE/'analyze-high-quality-kernels.py')};exec((HERE/'analyze-high-quality-kernels.py').read_text().split('# Interior opaque')[0],env);weight=env['weight'];quant=env['quant']
obs=json.loads((OUT/'observations.json').read_text());cases={c['name']:c for c in obs['cases']}
def clamp(v,top=255):return max(0,min(top,v))
def nearest(v):return math.floor(v+.5)
def assoc(p):return [(c*p[3]+127)//255 for c in p[:3]]+[p[3]]
def decode(name):
 records=json.loads((OUT/(name+'-records.json')).read_text());r=next(r for r in records if r['type']==0x401b);body=bytes.fromhex(r['bodyHex']);sx,sy,sw,sh=struct.unpack_from('<4f',body,8);assert struct.unpack_from('<I',body,24)[0]==3
 pts=struct.unpack_from('<6h'if r['flags']&0x4000 else'<6f',body,28);world=next((struct.unpack('<6f',bytes.fromhex(r['bodyHex']))for r in records if r['type']==0x402a),(1,0,0,1,0,0));wa,wb,wc,wd,wt,wu=world
 p=[(wa*pts[i]+wc*pts[i+1]+wt,wb*pts[i]+wd*pts[i+1]+wu)for i in [0,2,4]];tx,ty=p[0];a=(p[1][0]-tx)/sw;b=(p[1][1]-ty)/sw;c=(p[2][0]-tx)/sh;d=(p[2][1]-ty)/sh;det=a*d-b*c
 return dict(sx=sx,sy=sy,sw=sw,sh=sh,a=a,b=b,c=c,d=d,det=det,tx=tx,ty=ty)
def prepared(name):
 case=cases[name];src=case['recordedState']['sourceRGBA'];src=[[nearest(r*a/255),nearest(g*a/255),nearest(b*a/255),a]for r,g,b,a in src];raw=(OUT/(name+'-natural.rgba')).read_bytes();mask=[(x,y,list(raw[(y*32+x)*4:(y*32+x)*4+4]))for y in range(24)for x in range(32)if raw[(y*32+x)*4+3]]
 return decode(name),src,mask
# Cache all local tap sums so a footprint/source-origin candidate remains finite.
def fit(name,source,mask,geometry,scaleX,scaleY,deltaX=0,deltaY=0):
 g=geometry;mode=cases[name]['mode'];pixel=cases[name]['pixel'];phase=.5 if pixel==4 else 0;errors=[];maxima=[0]*4;total=outside=exact=0
 for x,y,native in mask:
  u=g['sx']+(g['d']*(x+phase-g['tx'])-g['c']*(y+phase-g['ty']))/g['det']-phase+deltaX
  v=g['sy']+(-g['b']*(x+phase-g['tx'])+g['a']*(y+phase-g['ty']))/g['det']-phase+deltaY
  u=quant(u,8,'nearest');v=quant(v,8,'nearest');wx=[quant(weight(u-i,scaleX,mode,-1),16,'nearest')for i in range(8)];wy=[quant(weight(v-i,scaleY,mode,-1),16,'nearest')for i in range(8)];middle=[]
  for row in range(8):
   value=[sum(wx[col]*source[row*8+col][ch]for col in range(8))for ch in range(4)]
   if mode==6:value=[nearest(z)for z in value]
   value=[clamp(z)for z in value];value=[min(value[3],z)for z in value[:3]]+[value[3]];middle.append(value)
  filtered=[sum(wy[row]*middle[row][ch]for row in range(8))for ch in range(4)];alpha=clamp(nearest(filtered[3]));pred=[clamp(math.floor(clamp(nearest(filtered[ch]),alpha)*255/alpha))if alpha else 0 for ch in range(3)]+[alpha];na=assoc(native);pa=assoc(pred);ds=[abs(a-b)for a,b in zip(na,pa)];total+=sum(ds);exact+=not any(ds);outside+=max(ds)>2;maxima=[max(a,b)for a,b in zip(maxima,ds)]
  if max(ds)>2 and len(errors)<5:errors.append(dict(x=x,y=y,sourceCoordinate=[u,v],native=native,predicted=pred,associatedDelta=ds))
 return dict(pixels=len(mask),exact=exact,outsideExistingAssociatedTolerance2=outside,maxAssociated=max(maxima),maxByChannel=maxima,totalAssociatedError=total,firstOutside=errors)
affine=[]
for atlas,pixel,scene,mode in itertools.product(['opaque','alpha'],[0,4],['affine','minify-affine'],[6,7]):
 name=f'{atlas}-p{pixel}-{scene}-api{mode}';g,src,mask=prepared(name);a,b,c,d,det=[g[k]for k in ['a','b','c','d','det']]
 options={'inverseRows':(math.hypot(d/det,c/det),math.hypot(b/det,a/det)),'inverseColumns':(math.hypot(d/det,b/det),math.hypot(c/det,a/det)),'reciprocalAxisLength':(1/math.hypot(a,b),1/math.hypot(c,d)),'reciprocalDiagonal':(1/abs(a),1/abs(d)),'determinantIsotropic':(1/math.sqrt(abs(det)),)*2,'unit':(1,1)}
 results=[]
 for label,(sx,sy)in options.items():sx=max(1,sx);sy=max(1,sy);results.append(dict(footprint=label,scale=[sx,sy],**fit(name,src,mask,g,sx,sy)))
 affine.append(dict(name=name,geometry=g,profiles=sorted(results,key=lambda x:(x['totalAssociatedError'],x['outsideExistingAssociatedTolerance2']))))
# Prioritize actual fractional crop origins; all candidate offsets are source-space.
crops=[]
for atlas,pixel,mode in itertools.product(['opaque','alpha'],[0,4],[6,7]):
 name=f'{atlas}-p{pixel}-crop-api{mode}';g,src,mask=prepared(name);results=[]
 # Include exact removal of device/source Half sampling as a candidate, plus
 # literal raw/floor/ceil source-origin alternatives; never select by fixture name.
 xs=sorted(set([-.5,-.25,0,.25,.5,.75,.5*(1-1/g['a']),-.5*(1-1/g['a'])]))
 ys=sorted(set([-.75,-.5,-.25,0,.25,.5,.75,.5*(1-1/g['d']),-.5*(1-1/g['d'])]))
 for dx,dy in itertools.product(xs,ys):results.append(dict(sourceDelta=[dx,dy],**fit(name,src,mask,g,1,1,dx,dy)))
 crops.append(dict(name=name,geometry=g,profiles=sorted(results,key=lambda x:(x['totalAssociatedError'],x['outsideExistingAssociatedTolerance2']))[:10]))
report={'schema':1,'scope':'Native natural nonzero-alpha painted mask, no geometry admission proof. HQ6/7 integratedkernel nearest256coord/nearest65536weights, nearest sourceassociation, horizontalnearest/float for6/7 withalpha clamp, finalnearest/floorunassoc. Existingassociated2 unchanged.','affine':affine,'cropOriginFits':crops}
(HERE/'high-quality-affine-footprint-analysis.json').write_text(json.dumps(report,indent=2)+'\n')
for r in affine:print(r['name'],r['profiles'][0]['footprint'],r['profiles'][0]['maxAssociated'],r['profiles'][0]['outsideExistingAssociatedTolerance2'])
for r in crops:print(r['name'],'bestsourceDelta',r['profiles'][0]['sourceDelta'],'max',r['profiles'][0]['maxAssociated'],'outside2',r['profiles'][0]['outsideExistingAssociatedTolerance2'])
