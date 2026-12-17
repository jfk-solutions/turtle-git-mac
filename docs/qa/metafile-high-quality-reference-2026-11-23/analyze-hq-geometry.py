#!/usr/bin/env python3
"""Independent fixed-origin/PixelOffset phase candidates, no product execution."""
from pathlib import Path
import json
import math
import hashlib
import struct

HERE = Path(__file__).resolve().parent
helpers = HERE / 'analyze-effect-preparation.py'
namespace = {'__file__': str(helpers)}
exec(helpers.read_text().split('observations =')[0], namespace)
read, weight, rounded = (namespace[key] for key in ['read', 'weight', 'rounded'])
source_effect = namespace['source_effect']
data = json.loads(read('observations.json'))
cases = {case['name']: case for case in data['cases']}
assert len(cases) == 480
profiles = ['legacy', 'snapped256Legacy', 'phaseFirst256', 'phaseFirst65536', 'phaseFirstRaw', 'directInverse', 'snapped256Direct']
summaries = []
for name, case in cases.items():
    if case['kind'] != 'raw' or case['mode'] not in [6, 7]:
        continue
    api = cases[case['source']]
    if api['scene'] not in ['integer', 'offset', 'crop', 'minify', 'effect', 'effect-minify', 'state']:
        continue
    records = json.loads(read(name+'-records.json'))
    record = next(record for record in records if record['type'] == 0x401B)
    body = bytes.fromhex(record['bodyHex'])
    sx, sy, sw, sh = struct.unpack_from('<4f', body, 8)
    dx, dy, x2, yy, xx, y3 = struct.unpack_from('<6h' if record['flags'] & 0x4000 else '<6f', body, 28)
    assert yy == dy and xx == dx
    a, d = (x2-dx)/sw, (y3-dy)/sh
    effect = bool(record['flags'] & 0x2000)
    phase = .5 if api['pixel'] == 4 else 0
    origin = phase if effect else 0
    source = api['recordedState']['sourceRGBA']
    if effect:
        source = source_effect(source, 'nearest')
    assert len(source) == 64
    associated = [[rounded(r*alpha/255), rounded(g*alpha/255), rounded(b*alpha/255), alpha] for r, g, b, alpha in source]
    actual = read(name+'-natural.rgba')
    fits = {}
    for profile in profiles:
        errors = []
        exact = 0
        total = 0
        for y in range(24):
            for x in range(32):
                native = list(actual[(y*32+x)*4:(y*32+x)*4+4])
                if not (math.ceil(dx-phase) <= x < math.ceil(x2-phase) and math.ceil(dy-phase) <= y < math.ceil(y3-phase)):
                    if native == [0, 0, 0, 0]:
                        continue
                    predicted = [0, 0, 0, 0]
                else:
                    if profile == 'legacy':
                        initial = x+phase-math.ceil(dx)+(dx-math.floor(dx))
                    elif profile == 'snapped256Legacy':
                        edge = rounded(dx*256)/256
                        initial = x+phase-math.ceil(edge)+(edge-math.floor(edge))
                    elif profile.startswith('phaseFirst'):
                        edge = dx-phase
                        if profile == 'phaseFirst256':
                            edge = rounded(edge*256)/256
                        elif profile == 'phaseFirst65536':
                            edge = rounded(edge*65536)/65536
                        initial = x-math.ceil(edge)+(edge-math.floor(edge))
                    else:
                        edge = rounded(dx*256)/256 if profile == 'snapped256Direct' else dx
                        initial = x+phase-edge
                    u = sx+initial/a-phase-origin
                    v = sy+(y+phase-dy)/d-phase-origin
                    wx = [rounded(weight(u-i, max(1, abs(1/a)), case['mode'])*65536)/65536 for i in range(8)]
                    wy = [rounded(weight(v-j, max(1, abs(1/d)), case['mode'])*65536)/65536 for j in range(8)]
                    rows = [[sum(wx[i]*associated[j*8+i][c] for i in range(8)) for c in range(4)] for j in range(8)]
                    for row in rows:
                        row[3] = max(0, min(255, row[3]))
                        row[:3] = [max(0, min(row[3], value)) for value in row[:3]]
                    filtered = [sum(wy[j]*rows[j][c] for j in range(8)) for c in range(4)]
                    alpha = max(0, min(255, rounded(filtered[3])))
                    predicted = [max(0, min(255, math.floor(max(0, min(alpha, rounded(value)))*255/alpha))) if alpha else 0 for value in filtered[:3]]+[alpha]
                native_associated = [(value*native[3]+127)//255 for value in native[:3]]+[native[3]]
                predicted_associated = [(value*predicted[3]+127)//255 for value in predicted[:3]]+[predicted[3]]
                delta = [abs(a-b) for a, b in zip(native_associated, predicted_associated)]
                total += 1
                exact += not any(delta)
                if any(delta):
                    errors.append(dict(x=x, y=y, native=native, predicted=predicted, associatedDeltas=delta))
        fits[profile] = dict(total=total, exact=exact, absoluteAssociatedError=sum(sum(error['associatedDeltas']) for error in errors),
                             beyondTwo=sum(value > 2 for error in errors for value in error['associatedDeltas']),
                             beyondTwoLocations=[error for error in errors if any(value > 2 for value in error['associatedDeltas'])][:16],
                             maxAssociatedDelta=max((max(error['associatedDeltas']) for error in errors), default=0), firstMismatches=errors[:5])
    summaries.append(dict(name=name, pixelOffset=api['pixel'], source=[sx, sy, sw, sh], destination=[dx, dy, x2, y3], effect=effect, fits=fits))

totals = {profile: {key: sum(item['fits'][profile][key] for item in summaries) for key in ['total', 'exact', 'absoluteAssociatedError', 'beyondTwo']} for profile in profiles}
for profile in profiles:
    totals[profile]['maxAssociatedDelta'] = max(item['fits'][profile]['maxAssociatedDelta'] for item in summaries)
result = dict(schema=1, observations=len(summaries), totals=totals, comparisons=summaries,
              scope='Axis-aligned raw6/7 opaque/alpha natural RGBA; source/pointwise-effect metadata and native wire only. Independent analytic model; not product tests.',
              limits='Coefficient, alpha and coverage arithmetic are not claimed exact; every model difference is retained. Existing tolerance2 is only reported as a discriminator, not altered.',
              sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(), helperSHA256=hashlib.sha256(helpers.read_bytes()).hexdigest())
(HERE/'hq-geometry-analysis.json').write_text(json.dumps(result, indent=2)+'\n')
print(json.dumps(totals, indent=2))
