#!/usr/bin/env python3
"""Finite second-pass filters on independent native integer HQ intermediates."""
from pathlib import Path
import hashlib
import json
import math
import struct

HERE = Path(__file__).resolve().parent
base_file = HERE/'analyze-affine-native-intermediate.py'
context = {'__file__': str(base_file)}
exec(base_file.read_text().split('for mode in [6, 7]:')[0], context)
read, associated = context['read'], context['associated']
helper_file = HERE/'analyze-effect-preparation.py'
helpers = {'__file__': str(helper_file)}
exec(helper_file.read_text().split('observations =')[0], helpers)
weight = helpers['weight']


def clip(value, upper=255):
    return max(0, min(upper, value))


def nearest(value):
    return math.floor(value+.5)


def sample(source, u, v, kernel, scale_x=1, scale_y=1):
    if kernel == 'nearest':
        x, y = math.floor(u+.5), math.floor(v+.5)
        return source[y*32+x] if 0 <= x < 32 and 0 <= y < 24 else [0, 0, 0, 0]
    if kernel == 'bilinear':
        u, v = nearest(u*2048)/2048, nearest(v*2048)/2048
        first_x, first_y = math.floor(u), math.floor(v)
        wx = [(first_x+i, 1-abs(u-first_x-i)) for i in range(2)]
        wy = [(first_y+i, 1-abs(v-first_y-i)) for i in range(2)]
    else:
        mode = {'cubic4': 4, 'hq6': 6, 'hq7': 7}[kernel]
        if mode == 4:
            u, v = math.floor(u*64)/64, math.floor(v*64)/64
        else:
            u, v = nearest(u*256)/256, nearest(v*256)/256
        radius = 2 if mode == 4 else (1 if mode == 6 else 2)*max(scale_x, scale_y)+.5
        wx = [(x, weight(u-x, scale_x, mode)) for x in range(math.floor(u-radius), math.ceil(u+radius)+1)]
        wy = [(y, weight(v-y, scale_y, mode)) for y in range(math.floor(v-radius), math.ceil(v+radius)+1)]
        if mode != 4:
            wx = [(x, nearest(value*65536)/65536) for x, value in wx]
            wy = [(y, nearest(value*65536)/65536) for y, value in wy]
    wx = [(x, w) for x, w in wx if 0 <= x < 32 and w]
    wy = [(y, w) for y, w in wy if 0 <= y < 24 and w]
    if kernel == 'cubic4':
        middle = [[clip(math.floor(sum(share*source[y*32+x][c] for y, share in wy))) for c in range(4)] for x, _ in wx]
        for pixel in middle:
            pixel[:3] = [min(value, pixel[3]) for value in pixel[:3]]
        result = [clip(math.floor(sum(wx[i][1]*middle[i][c] for i in range(len(wx))))) for c in range(4)]
    else:
        middle = [[sum(share*source[y*32+x][c] for x, share in wx) for c in range(4)] for y, _ in wy]
        for pixel in middle:
            if kernel == 'hq6':
                pixel[:] = [nearest(value) for value in pixel]
            pixel[3] = clip(pixel[3])
            pixel[:3] = [clip(value, pixel[3]) for value in pixel[:3]]
        result = [clip(nearest(sum(wy[i][1]*middle[i][c] for i in range(len(wy))))) for c in range(4)]
    return [min(value, result[3]) for value in result[:3]]+[result[3]]


records = []
for mode in [6, 7]:
    name = f'opaque-p0-affine-api{mode}'
    source_name = f'opaque-p0-integer-api{mode}'
    source, actual = associated(read(source_name+'-natural.rgba')), associated(read(name+'-natural.rgba'))
    world = next(struct.unpack('<6f', bytes.fromhex(record['bodyHex'])) for record in json.loads(read(name+'-records.json')) if record['type'] == 0x402A)
    a, b, c, d, tx, ty = world
    det = a*d-b*c
    candidates = []
    for kernel in ['nearest', 'bilinear', 'cubic4', 'hq6', 'hq7']:
        footprints = ['unit', 'inverseColumns'] if kernel in ['hq6', 'hq7'] else ['unit']
        for footprint in footprints:
            scales = [max(1, math.hypot(d/det, b/det)), max(1, math.hypot(c/det, a/det))] if footprint == 'inverseColumns' else [1, 1]
            for phase in ['device0-source0', 'deviceHalf-source0', 'device0-sourceHalf', 'deviceHalf-sourceHalf', 'intrinsicWorldHalf', 'oppositeIntrinsicWorldHalf']:
                device_phase = .5 if phase.startswith('deviceHalf') else 0
                source_phase = .5 if phase.endswith('sourceHalf') else 0
                du = dv = 0
                if 'WorldHalf' in phase:
                    # W(.5,.5)-(.5,.5), mapped back into the native local grid.
                    px, py = .5*(a+c)-.5, .5*(b+d)-.5
                    du, dv = (d*px-c*py)/det, (-b*px+a*py)/det
                    if phase.startswith('opposite'):
                        du, dv = -du, -dv
                outside = total = exact = maximum = count = 0
                examples = []
                for y in range(24):
                    for x in range(32):
                        native = actual[y*32+x]
                        if not native[3]:
                            continue
                        u = (d*(x+device_phase-tx)-c*(y+device_phase-ty))/det-source_phase+du
                        v = (-b*(x+device_phase-tx)+a*(y+device_phase-ty))/det-source_phase+dv
                        predicted = sample(source, u, v, kernel, *scales)
                        delta = [abs(a-b) for a, b in zip(native, predicted)]
                        largest = max(delta)
                        outside += largest > 2
                        exact += not largest
                        maximum = max(maximum, largest)
                        total += sum(delta)
                        count += 1
                        if largest > 2 and len(examples) < 4:
                            examples.append(dict(x=x, y=y, native=native, predicted=predicted, delta=delta))
                candidates.append(dict(kernel=kernel, footprint=footprint, phase=phase, scales=scales,
                                       pixels=count, exact=exact, outsideTwo=outside, maxAssociatedDelta=maximum,
                                       totalAssociatedError=total, firstOutside=examples))
    ranked = sorted(candidates, key=lambda item: (item['totalAssociatedError'], item['outsideTwo']))
    records.append(dict(name=name, sourceNativeFrame=source_name, world=list(world), best=ranked[:12], allCandidates=candidates))
    print(name, ranked[0])
report = dict(schema=1, scope='Finite second-pass kernels on actual opaqueP0 native integer-HQ basis. Native alpha-positive mask; no first-pass implementation or geometric admission proof.',
              cases=records, sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
              helperSHA256={str(file.name): hashlib.sha256(file.read_bytes()).hexdigest() for file in [base_file, helper_file]},
              limits=['Five named filters, unit/inverse-column HQ footprints and six geometry/state phases. No per-file phase exception.',
                      'Source intermediates are independent observations; no product output, reference rewriting or tolerance increase.',
                      'Failure of this finite class does not prove no two-pass Windows implementation exists.'])
(HERE/'affine-intermediate-kernel-analysis.json').write_text(json.dumps(report, indent=2)+'\n')
