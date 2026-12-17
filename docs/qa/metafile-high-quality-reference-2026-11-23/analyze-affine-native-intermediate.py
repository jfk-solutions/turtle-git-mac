#!/usr/bin/env python3
"""Reproject independent native axis-HQ frames as a two-pass affine hypothesis.
No product renderer or inferred HQ expected pixels are executed/generated.
"""
from pathlib import Path, PureWindowsPath
import hashlib
import itertools
import json
import math
import struct

HERE = Path(__file__).resolve().parent
OUTPUT = HERE / 'windows-capture/output'
hashes = {PureWindowsPath(item['Path']).name: item['Hash'].lower()
          for item in json.loads((HERE/'windows-capture/sha256.json').read_text(encoding='utf-8-sig'))}


def read(name):
    value = (OUTPUT/name).read_bytes()
    assert hashlib.sha256(value).hexdigest() == hashes[name], name
    return value


def associated(raw):
    return [[(raw[i+c]*raw[i+3]+127)//255 for c in range(3)]+[raw[i+3]] for i in range(0, len(raw), 4)]


def bilinear(source, u, v):
    x, y = math.floor(u), math.floor(v)
    fx, fy = u-x, v-y
    result = [0, 0, 0, 0]
    for dy in range(2):
        for dx in range(2):
            if 0 <= x+dx < 32 and 0 <= y+dy < 24:
                share = (fx if dx else 1-fx)*(fy if dy else 1-fy)
                pixel = source[(y+dy)*32+x+dx]
                for c in range(4):
                    result[c] += share*pixel[c]
    return [max(0, min(255, math.floor(value+.5))) for value in result]


offsets = [index/32 for index in range(-16, 17)]
cases = []
joint = {}
for mode in [6, 7]:
    name = f'opaque-p0-affine-api{mode}'
    source_name = f'opaque-p0-integer-api{mode}'
    source = associated(read(source_name+'-natural.rgba'))
    actual = associated(read(name+'-natural.rgba'))
    records = json.loads(read(name+'-records.json'))
    world = next(struct.unpack('<6f', bytes.fromhex(record['bodyHex'])) for record in records if record['type'] == 0x402A)
    a, b, c, d, tx, ty = world
    determinant = a*d-b*c
    results = []
    for device_phase in [0, .5]:
        pixels = [(x, y, (d*(x+device_phase-tx)-c*(y+device_phase-ty))/determinant,
                   (-b*(x+device_phase-tx)+a*(y+device_phase-ty))/determinant, actual[y*32+x])
                  for y in range(24) for x in range(32) if actual[y*32+x][3] > 0]
        for du, dv in itertools.product(offsets, offsets):
            total = outside = exact = largest = 0
            examples = []
            for x, y, u, v, native in pixels:
                predicted = bilinear(source, u+du, v+dv)
                delta = [abs(a-b) for a, b in zip(native, predicted)]
                maximum = max(delta)
                total += sum(delta)
                outside += maximum > 2
                exact += maximum == 0
                largest = max(largest, maximum)
                if maximum > 2 and len(examples) < 4:
                    examples.append(dict(x=x, y=y, nativeAssociated=native, predictedAssociated=predicted, delta=delta))
            entry = dict(devicePhase=device_phase, sourceDelta=[du, dv], totalAssociatedError=total,
                         outsideTwo=outside, exact=exact, pixels=len(pixels), maxAssociatedDelta=largest, firstOutside=examples)
            results.append(entry)
            key = (device_phase, du, dv)
            aggregate = joint.setdefault(key, dict(totalAssociatedError=0, outsideTwo=0, maxAssociatedDelta=0))
            aggregate['totalAssociatedError'] += total
            aggregate['outsideTwo'] += outside
            aggregate['maxAssociatedDelta'] = max(aggregate['maxAssociatedDelta'], largest)
    ranked = sorted(results, key=lambda value: (value['totalAssociatedError'], value['outsideTwo']))
    cases.append(dict(name=name, sourceNativeFrame=source_name, world=list(world), best=ranked[:12],
                      conventional=[entry for entry in results if entry['sourceDelta'] in [[0, 0], [-.5, -.5]]]))
    print(name, ranked[0], flush=True)
ranking = sorted([dict(devicePhase=key[0], sourceDelta=list(key[1:]), **value) for key, value in joint.items()],
                 key=lambda entry: (entry['totalAssociatedError'], entry['outsideTwo']))
report = dict(schema=1, scope='Opaque P0 raw6/7 equivalent API affine enlargement; native nonzero-alpha mask. Native integer-HQ full frame as an independent first-pass basis, followed by analytic bilinear world reprojection.',
              sourceDeltaGrid='Each axis−.5…+.5 in1/32 steps, device center0/.5. Full associated RGBA, existing2 threshold only reported.',
              cases=cases, jointBest=ranking[:12], sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
              limits=['Using the native first-pass basis isolates world reprojection; it does not supply production expected pixels or prove a generated HQ intermediate matches it.',
                      'The initial two opaque P0 enlargement controls do not establish alpha, Half, shrinking or geometric admission.',
                      'Every aggregate mismatch remains counted; no tolerance or reference byte is modified.'])
(HERE/'affine-native-intermediate-analysis.json').write_text(json.dumps(report, indent=2)+'\n')
print('Joint best:', ranking[0])
