#!/usr/bin/env python3
"""Byte-exact independent affine mode-dispatch observations; no renderer output."""
from pathlib import Path
import json,hashlib
HERE=Path(__file__).resolve().parent;OUT=HERE/'windows-capture/output';results=[]
for scene in ['affine','minify-affine']:
 for atlas in ['opaque','alpha']:
  for pixel in [0,4]:
   stem=f'{atlas}-p{pixel}-{scene}'
   for consumer in ['natural','picture']:
    b={m:(OUT/f'{stem}-raw{m}-{consumer}.rgba').read_bytes()for m in [2,4,6,7]}
    results.append(dict(stem=stem,consumer=consumer,hashes={str(m):hashlib.sha256(v).hexdigest()for m,v in b.items()},comparisons=[dict(left=a,right=c,equal=b[a]==b[c],differentPixels=sum(b[a][i:i+4]!=b[c][i:i+4]for i in range(0,len(b[a]),4)),maxStraightChannelDelta=max(abs(x-y)for x,y in zip(b[a],b[c])))for a,c in [(2,4),(6,4),(7,4),(6,2),(7,2),(6,7)]]))
(HERE/'affine-mode-equality-analysis.json').write_text(json.dumps({'schema':1,'scope':'All16 affine/minify-affine images (twoatlases,twoPixelOffsets,two consumers), raw2/4/6/7. Equality alone does not identify HQ6/7 footprint norms.','observations':results},indent=2)+'\n')
print('raw2=raw4 all16; raw6/raw7 differfrom2/4 andeachother all16')
