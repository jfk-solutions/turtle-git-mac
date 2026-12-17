#!/usr/bin/env python3
"""Exact outliers for the best retained HQ7 ordinary candidate and PNG inputs."""
from pathlib import Path
import json,math,struct,zlib
HERE=Path(__file__).resolve().parent;OUT=HERE/'windows-capture/output'
env={'__file__':str(HERE/'analyze-high-quality-kernels.py')};exec((HERE/'analyze-high-quality-kernels.py').read_text().split('# Interior opaque')[0],env);weight=env['weight']
observations=json.loads((OUT/'observations.json').read_text());cases={x['name']:x for x in observations['cases']}
def rgba_png(data):
 assert data[:8]==b'\x89PNG\r\n\x1a\n';p=8;compressed=b'';width=height=kind=depth=None
 while p<len(data):
  n=struct.unpack_from('>I',data,p)[0];t=data[p+4:p+8];payload=data[p+8:p+8+n];p+=n+12
  if t==b'IHDR':width,height,depth,kind,compression,filtering,interlace=struct.unpack('>IIBBBBB',payload);assert depth==8 and kind in [2,6] and compression==filtering==interlace==0
  if t==b'IDAT':compressed+=payload
  if t==b'IEND':break
 raw=zlib.decompress(compressed);bpp=4 if kind==6 else 3;stride=width*bpp;prior=[0]*stride;pixels=[];p=0
 def paeth(a,b,c):
  q=a+b-c;ds=[abs(q-a),abs(q-b),abs(q-c)];return [a,b,c][ds.index(min(ds))]
 for y in range(height):
  f=raw[p];p+=1;row=list(raw[p:p+stride]);p+=stride
  for i in range(stride):
   a=row[i-bpp]if i>=bpp else 0;b=prior[i];c=prior[i-bpp]if i>=bpp else 0
   pred=[0,a,b,(a+b)//2,paeth(a,b,c)][f];row[i]=(row[i]+pred)&255
  for x in range(width):pixels.append(row[x*bpp:x*bpp+bpp]+([]if bpp==4 else[255]))
  prior=row
 return width,height,pixels
report={'schema':1,'candidate':json.loads((HERE/'high-quality-alpha-analysis.json').read_text())['topProfiles']['7'][0],'scope':'Same128 interior ordinary pixels only; no tolerance and no renderer imports.','sourcePNG':{},'byAtlas':{}}
profile=report['candidate']
def q(value,rule):return value if rule=='float' else math.floor(value+.5) if rule=='nearest' else math.floor(value+1e-10)
for atlas in ['opaque','alpha']:
 name=f'{atlas}-p0-integer-api7';src=cases[name]['recordedState']['sourceRGBA'];records=json.loads((OUT/(name+'-records.json')).read_text());body=next(bytes.fromhex(x['bodyHex'])for x in records if x['type']==0x4008 and x['flags']&0x7f00==0x500);index=body.index(b'\x89PNG\r\n\x1a\n');w,h,png=rgba_png(body[index:]);assert (w,h)==(8,8)
 differences=[dict(pixel=i,readback=a,PNG=b)for i,(a,b)in enumerate(zip(src,png))if a!=b]
 report['sourcePNG'][atlas]=dict(width=w,height=h,pixels=len(src),differentPixels=len(differences),maxChannelDelta=max(abs(a-b)for x,y in zip(src,png)for a,b in zip(x,y)),differences=differences)
 native=(OUT/(name+'-natural.rgba')).read_bytes();associated=[[q(r*a/255,profile["associate"]),q(g*a/255,profile["associate"]),q(b*a/255,profile["associate"]),a]for r,g,b,a in src];outliers=[]
 for y in range(8,16):
  for x in range(8,16):
   u=(x-4)/2;v=(y-4)/2;wx=[weight(u-i,1,7,-1)for i in range(8)];wy=[weight(v-i,1,7,-1)for i in range(8)]
   def middle(values):
    value=[q(v,profile['horizontal'])for v in values]
    if profile['intermediateClamp']:value=[max(0,min(255,v))for v in value]
    if profile['intermediateClamp']=='alpha':value=[min(value[3],v)for v in value[:3]]+[value[3]]
    return value
   if profile['firstAxis']=='horizontal':
    mid=[middle([sum(wx[col]*associated[row*8+col][ch]for col in range(8))for ch in range(4)])for row in range(8)]
    filtered=[sum(wy[row]*mid[row][ch]for row in range(8))for ch in range(4)]
   else:
    mid=[middle([sum(wy[row]*associated[row*8+col][ch]for row in range(8))for ch in range(4)])for col in range(8)]
    filtered=[sum(wx[col]*mid[col][ch]for col in range(8))for ch in range(4)]
   a=max(0,min(255,q(filtered[3],profile['final'])));pred=[max(0,min(255,q(max(0,min(a,q(filtered[ch],profile['final'])))*255/a,profile['unassociate'])))if a else 0 for ch in range(3)]+[a]
   actual=list(native[(y*32+x)*4:(y*32+x)*4+4]);delta=[p-a for p,a in zip(pred,actual)]
   if any(delta):outliers.append(dict(x=x,y=y,actual=actual,predicted=pred,signedChannelDelta=delta))
 maxima=[max([abs(o['signedChannelDelta'][i])for o in outliers]or[0])for i in range(4)]
 report['byAtlas'][atlas]=dict(pixels=64,exact=64-len(outliers),maxChannelDelta=max(maxima),maxRGBDelta=max(maxima[:3]),maxAlphaDelta=maxima[3],maxByChannel=maxima,totalAbsoluteRGBError=sum(abs(v)for o in outliers for v in o['signedChannelDelta'][:3]),totalAbsoluteAlphaError=sum(abs(o['signedChannelDelta'][3])for o in outliers),outliers=outliers)
(HERE/'high-quality-alpha-outlier-analysis.json').write_text(json.dumps(report,indent=2)+'\n')
for atlas,r in report['byAtlas'].items():print(atlas,{k:v for k,v in r.items()if k!='outliers'});print('PNG',report['sourcePNG'][atlas])
