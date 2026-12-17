#!/usr/bin/env python3
"""Finite matrix-derived horizontal/vertical shear-pass candidates on native RGBA."""
from pathlib import Path
import hashlib
import itertools
import json
import math

HERE = Path(__file__).resolve().parent
HELPER = HERE/'analyze-high-quality-affine-footprints.py'
environment = {'__file__': str(HELPER)}
exec(HELPER.read_text().split('affine=[]')[0], environment)
prepared, weight, quant, nearest, clamp, assoc = [environment[key] for key in ['prepared', 'weight', 'quant', 'nearest', 'clamp', 'assoc']]


def coefficients(coordinate, scale, mode):
    q = quant(coordinate, 8, 'nearest')
    return [quant(weight(q-index, scale, mode, -1), 16, 'nearest') for index in range(8)]


def intermediate(values, mode):
    if mode == 6:
        values = [nearest(value) for value in values]
    values = [clamp(value) for value in values]
    return [min(values[3], value) for value in values[:3]]+[values[3]]


def finish(filtered):
    alpha = clamp(nearest(filtered[3]))
    rgba = [clamp(math.floor(clamp(nearest(value), alpha)*255/alpha)) if alpha else 0 for value in filtered[:3]]+[alpha]
    return assoc(rgba)


records = []
totals = {}
for atlas, pixel, scene, mode in itertools.product(['opaque', 'alpha'], [0, 4], ['affine', 'minify-affine'], [6, 7]):
    name = f'{atlas}-p{pixel}-{scene}-api{mode}'
    geometry, source, mask = prepared(name)
    a, b, c, d, det, tx, ty, sx, sy = [geometry[key] for key in ['a', 'b', 'c', 'd', 'det', 'tx', 'ty', 'sx', 'sy']]
    phase = .5 if pixel == 4 else 0
    candidates = []
    for order in ['uncoupled', 'horizontalCoupled', 'verticalCoupled']:
        if order == 'horizontalCoupled':
            scales = max(1, abs(1/a)), max(1, abs(1/(d-b*c/a)))
        elif order == 'verticalCoupled':
            scales = max(1, abs(1/(a-b*c/d))), max(1, abs(1/d))
        else:
            scales = max(1, math.hypot(d/det, b/det)), max(1, math.hypot(c/det, a/det))
        for phase_policy in ['recordedBoth', 'withoutDeviceHalf', 'withoutSourceHalf', 'withoutBothHalf']:
            label = order+':'+phase_policy
            error = outside = exact = maximum = 0
            examples = []
            for x, y, native in mask:
                device_phase = 0 if phase_policy in ['withoutDeviceHalf', 'withoutBothHalf'] else phase
                source_phase = 0 if phase_policy in ['withoutSourceHalf', 'withoutBothHalf'] else phase
                u = sx+(d*(x+device_phase-tx)-c*(y+device_phase-ty))/det-source_phase
                v = sy+(-b*(x+device_phase-tx)+a*(y+device_phase-ty))/det-source_phase
                if order in ['uncoupled', 'horizontalCoupled']:
                    wy = coefficients(v, scales[1], mode)
                    rows = []
                    for row in range(8):
                        uu = u+c/a*(v-row) if order == 'horizontalCoupled' else u
                        wx = coefficients(uu, scales[0], mode)
                        rows.append(intermediate([sum(wx[col]*source[row*8+col][ch] for col in range(8)) for ch in range(4)], mode))
                    filtered = [sum(wy[row]*rows[row][ch] for row in range(8)) for ch in range(4)]
                else:
                    wx = coefficients(u, scales[0], mode)
                    columns = []
                    for col in range(8):
                        vv = v+b/d*(u-col)
                        wy = coefficients(vv, scales[1], mode)
                        columns.append(intermediate([sum(wy[row]*source[row*8+col][ch] for row in range(8)) for ch in range(4)], mode))
                    filtered = [sum(wx[col]*columns[col][ch] for col in range(8)) for ch in range(4)]
                predicted = finish(filtered)
                native_associated = assoc(native)
                delta = [abs(p-q) for p, q in zip(native_associated, predicted)]
                biggest = max(delta)
                error += sum(delta)
                outside += biggest > 2
                exact += biggest == 0
                maximum = max(maximum, biggest)
                if biggest > 2 and len(examples) < 5:
                    examples.append(dict(x=x, y=y, coordinate=[u, v], native=native_associated, predicted=predicted, delta=delta))
            value = dict(profile=label, scale=list(scales), pixels=len(mask), exact=exact, outsideTwo=outside,
                         absoluteAssociatedError=error, maxAssociatedDelta=maximum, firstOutside=examples)
            candidates.append(value)
            common = totals.setdefault(label, dict(absoluteAssociatedError=0, outsideTwo=0, pixels=0, exact=0, maxAssociatedDelta=0))
            for key in ['absoluteAssociatedError', 'outsideTwo', 'pixels', 'exact']:
                common[key] += value[key]
            common['maxAssociatedDelta'] = max(common['maxAssociatedDelta'], maximum)
        
    ordered = sorted(candidates, key=lambda item: (item['absoluteAssociatedError'], item['outsideTwo']))
    records.append(dict(name=name, geometry=geometry, candidates=ordered))
    print(name, ordered[0]['profile'], 'error', ordered[0]['absoluteAssociatedError'], 'outside', ordered[0]['outsideTwo'], 'max', ordered[0]['maxAssociatedDelta'], flush=True)
report = dict(schema=1, scope='Sixteen native alpha-positive affine HQ6/7 frames. Integrated kernels and source/phase arithmetic are independent mathematical candidates, not product sampling.',
              formula='H-first: horizontal source coordinate at rowj is u+(c/a)*(v-j), scales1/a and1/(d-bc/a). V-first: sourceY at coli is v+(b/d)*(u-i), scales1/(a-bc/d),1/d. Axis zero-shear reduces to the prior pass.',
              cases=records, totals=totals, sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
              helperSHA256=hashlib.sha256(HELPER.read_bytes()).hexdigest(),
              limits=['Existing associated tolerance2 only reported, never changed. No geometric admission proof from the native-painted mask.',
                      'Four phase policies apply by matrix/state, never by case-name rendering exceptions.',
                      'This finite class does not exhaust intermediate raster quantization, row allocation or nonlinear alpha arithmetic.'])
(HERE/'affine-coupled-pass-analysis.json').write_text(json.dumps(report, indent=2)+'\n')
print('Totals:', sorted(totals.items(), key=lambda item: item[1]['absoluteAssociatedError']))
