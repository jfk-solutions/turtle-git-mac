#!/usr/bin/env python3
"""Independent source-offset/scanline phase fits on sixteen native affine frames.
Imports only original mathematical analysis helpers, never TurtleGit code.
"""
from pathlib import Path, PureWindowsPath
import hashlib
import itertools
import json
import math
import struct

HERE = Path(__file__).resolve().parent
HELPER = HERE / 'analyze-high-quality-affine-footprints.py'
environment = {'__file__': str(HELPER)}
exec(HELPER.read_text().split('affine=[]')[0], environment)
weight, quant, prepared, clamp, nearest, assoc = [environment[key] for key in ['weight', 'quant', 'prepared', 'clamp', 'nearest', 'assoc']]
OUTPUT = HERE / 'windows-capture/output'
ledger = json.loads((HERE / 'windows-capture/sha256.json').read_text(encoding='utf-8-sig'))
hashes = {PureWindowsPath(item['Path']).name: item['Hash'].lower() for item in ledger}
assert hashlib.sha256((OUTPUT/'observations.json').read_bytes()).hexdigest() == hashes['observations.json']
offsets = [index/32 for index in range(-8, 9)]
summaries = []
common = {(x, y): dict(absoluteError=0, outsideTwo=0, maxDelta=0) for x, y in itertools.product(offsets, offsets)}


def middle(source, u, mode, scale):
    wx = [quant(weight(quant(u, 8, 'nearest')-i, scale, mode, -1), 16, 'nearest') for i in range(8)]
    result = []
    for row in range(8):
        value = [sum(wx[col]*source[row*8+col][channel] for col in range(8)) for channel in range(4)]
        if mode == 6:
            value = [nearest(z) for z in value]
        value = [clamp(z) for z in value]
        result.append([min(value[3], z) for z in value[:3]]+[value[3]])
    return result


def finish(horizontal, wy):
    filtered = [sum(wy[row]*horizontal[row][channel] for row in range(8)) for channel in range(4)]
    alpha = clamp(nearest(filtered[3]))
    return assoc([clamp(math.floor(clamp(nearest(filtered[channel]), alpha)*255/alpha)) if alpha else 0 for channel in range(3)]+[alpha])


def score(records):
    total = outside = exact = 0
    maximum = 0
    examples = []
    for x, y, native, predicted in records:
        deltas = [abs(a-b) for a, b in zip(native, predicted)]
        largest = max(deltas)
        total += sum(deltas)
        outside += largest > 2
        exact += not largest
        maximum = max(maximum, largest)
        if largest > 2 and len(examples) < 5:
            examples.append(dict(x=x, y=y, nativeAssociated=native, predictedAssociated=predicted, delta=deltas))
    return dict(absoluteError=total, outsideTwo=outside, exact=exact, maxDelta=maximum, firstOutside=examples)


for atlas, pixel, scene, mode in itertools.product(['opaque', 'alpha'], [0, 4], ['affine', 'minify-affine'], [6, 7]):
    name = f'{atlas}-p{pixel}-{scene}-api{mode}'
    for suffix in ['.emf', '-records.json', '-natural.rgba']:
        filename = name+suffix
        assert hashlib.sha256((OUTPUT/filename).read_bytes()).hexdigest() == hashes[filename], filename
    g, source, mask = prepared(name)
    a, b, c, d, det = [g[key] for key in ['a', 'b', 'c', 'd', 'det']]
    scaleX, scaleY = max(1, math.hypot(d/det, b/det)), max(1, math.hypot(c/det, a/det))
    phase = .5 if pixel == 4 else 0
    points = []
    for x, y, native in mask:
        u = g['sx']+(d*(x+phase-g['tx'])-c*(y+phase-g['ty']))/det-phase
        v = g['sy']+(-b*(x+phase-g['tx'])+a*(y+phase-g['ty']))/det-phase
        horizontals = [middle(source, u+offset, mode, scaleX) for offset in offsets]
        verticals = [[quant(weight(quant(v+offset, 8, 'nearest')-row, scaleY, mode, -1), 16, 'nearest') for row in range(8)] for offset in offsets]
        points.append((x, y, assoc(native), u, v, horizontals, verticals))
    grid = []
    for ix, dx in enumerate(offsets):
        for iy, dy in enumerate(offsets):
            fitted = score((x, y, native, finish(horizontals[ix], verticals[iy])) for x, y, native, _, _, horizontals, verticals in points)
            grid.append(dict(sourceDelta=[dx, dy], **fitted))
            shared = common[(dx, dy)]
            shared['absoluteError'] += fitted['absoluteError']
            shared['outsideTwo'] += fitted['outsideTwo']
            shared['maxDelta'] = max(shared['maxDelta'], fitted['maxDelta'])
    record_values = json.loads((OUTPUT/(name+'-records.json')).read_text())
    world = next((struct.unpack('<6f', bytes.fromhex(record['bodyHex'])) for record in record_values if record['type'] == 0x402A), (1, 0, 0, 1, 0, 0))
    wa, wb, wc, wd, _, _ = world
    formulas = ['unchanged', 'withoutSourceHalf', 'withoutDeviceHalf', 'withoutBothHalf', 'worldDeviceHalf',
                'rowEdgePhaseBoth', 'rowEdgePhaseUOnly', 'rowEdgeOppositePhaseBoth', 'wholeBoundsPhaseBoth']
    formula_results = []
    corners = [(g['tx'], g['ty']), (g['tx']+a*g['sw'], g['ty']+b*g['sw']),
               (g['tx']+a*g['sw']+c*g['sh'], g['ty']+b*g['sw']+d*g['sh']), (g['tx']+c*g['sh'], g['ty']+d*g['sh'])]
    def displaced(formula):
        for x, y, native, u, v, _, _ in points:
            du = dv = 0
            if formula == 'withoutSourceHalf':
                du = dv = phase
            elif formula in ['withoutDeviceHalf', 'withoutBothHalf']:
                du, dv = -(d-c)*phase/det, (b-a)*phase/det
                if formula == 'withoutBothHalf':
                    du += phase
                    dv += phase
            elif formula == 'worldDeviceHalf':
                deviceX, deviceY = (wa+wc-1)*phase, (wb+wd-1)*phase
                du, dv = (d*deviceX-c*deviceY)/det, (-b*deviceX+a*deviceY)/det
            elif 'Phase' in formula:
                if formula == 'wholeBoundsPhaseBoth':
                    edge = min(point[0] for point in corners)
                else:
                    intersections = []
                    for index in range(4):
                        first, second = corners[index], corners[(index+1) % 4]
                        yy = y+phase
                        if first[1] != second[1] and min(first[1], second[1]) <= yy < max(first[1], second[1]):
                            intersections.append(first[0]+(second[0]-first[0])*(yy-first[1])/(second[1]-first[1]))
                    edge = min(intersections) if intersections else min(point[0] for point in corners)
                fixed = nearest((edge-phase)*256)/256
                delta = fixed-math.ceil(fixed)+(fixed-math.floor(fixed))
                if formula == 'rowEdgeOppositePhaseBoth':
                    delta = -delta
                du, dv = d*delta/det, -b*delta/det
                if formula == 'rowEdgePhaseUOnly':
                    dv = 0
            horizontal = middle(source, u+du, mode, scaleX)
            wy = [quant(weight(quant(v+dv, 8, 'nearest')-row, scaleY, mode, -1), 16, 'nearest') for row in range(8)]
            yield x, y, native, finish(horizontal, wy)
    for formula in formulas:
        formula_results.append(dict(formula=formula, **score(displaced(formula))))
    ordered = sorted(grid, key=lambda item: (item['absoluteError'], item['outsideTwo']))
    summaries.append(dict(name=name, geometry=g, inverseColumnScale=[scaleX, scaleY], nativePaintedPixels=len(mask),
                          zeroOffset=next(item for item in grid if item['sourceDelta'] == [0, 0]), bestOffsets=ordered[:8],
                          formulas=sorted(formula_results, key=lambda item: (item['absoluteError'], item['outsideTwo']))))
    print(name, 'best', ordered[0]['sourceDelta'], 'error', ordered[0]['absoluteError'], 'outside2', ordered[0]['outsideTwo'], 'max', ordered[0]['maxDelta'], flush=True)

global_offsets = sorted([dict(sourceDelta=list(key), **value) for key, value in common.items()], key=lambda item: (item['absoluteError'], item['outsideTwo']))
result = dict(schema=1, scope='All16 opaque/alpha × P0/P4 × affine/minify × raw6/7 equivalent API frames. Only native alpha-positive pixels; no admission/coverage claim.',
              helperSHA256=hashlib.sha256(HELPER.read_bytes()).hexdigest(), sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
              profiles='Inverse-column footprint, integrated tent/Keys−1; nearest coordinate256/weights65536, nearest source association; HQ6 horizontal nearest/HQ7 float clamp toalpha; finalnearest/floorunassociate. Existingassociated2 unchanged.',
              sourceGrid='Eachaxis−.25…+.25 in1/32 increments; exactzero baseline; geometry-derived phase candidates also retained.',
              commonOffsets=global_offsets[:12], cases=summaries,
              limitations=['A per-frame best offset is a diagnostic fit, not a rendering dispatch or proof of a shared phase rule.',
                           'Native alpha-positive mask deliberately excludes geometric admission and edge-only transparent RGB.',
                           'Unresolved arithmetic remains visible; no reference images or tolerance were changed.'])
(HERE/'affine-phase-decomposition-analysis.json').write_text(json.dumps(result, indent=2)+'\n')
print('Best shared offset:', global_offsets[0])
