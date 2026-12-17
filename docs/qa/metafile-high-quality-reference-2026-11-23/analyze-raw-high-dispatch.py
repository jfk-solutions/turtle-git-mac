#!/usr/bin/env python3
"""Analyze raw HighQuality2 dispatch using only immutable Windows wire/RGBA.

This is a mathematical witness analysis, not a TurtleGit decoder/model test.
Full-frame comparisons are exact. Kernel-tail fits are explicitly hypotheses.
"""
import hashlib
import json
import math
from pathlib import Path, PureWindowsPath
import struct

HERE = Path(__file__).resolve().parent
CAPTURE = HERE / 'windows-capture'
OUTPUT = CAPTURE / 'output'
ledger = json.loads((CAPTURE / 'sha256.json').read_text(encoding='utf-8-sig'))
hashes = {PureWindowsPath(item['Path']).name: item['Hash'].lower() for item in ledger}


def read(name):
    data = (OUTPUT / name).read_bytes()
    assert hashlib.sha256(data).hexdigest() == hashes[name], name
    return data


def multiply(a, b):
    return [a[0]*b[0]+a[2]*b[1], a[1]*b[0]+a[3]*b[1],
            a[0]*b[2]+a[2]*b[3], a[1]*b[2]+a[3]*b[3],
            a[0]*b[4]+a[2]*b[5]+a[4], a[1]*b[4]+a[3]*b[5]+a[5]]


def wire(name):
    records = json.loads(read(name + '-records.json'))
    world = [1, 0, 0, 1, 0, 0]
    saves = {}
    offset = 0
    composition = 0
    draws = []
    for record in records:
        kind, flags = record['type'], record['flags']
        data = bytes.fromhex(record['bodyHex'])
        if kind == 0x402A:
            world = list(struct.unpack('<6f', data))
        elif kind == 0x402B:
            world = [1, 0, 0, 1, 0, 0]
        elif kind == 0x402D:
            x, y = struct.unpack('<2f', data)
            translated = [1, 0, 0, 1, x, y]
            world = multiply(world, translated) if flags & 0x2000 else multiply(translated, world)
        elif kind == 0x4025:
            saves[struct.unpack('<I', data)[0]] = (world[:], offset, composition)
        elif kind == 0x4026:
            world, offset, composition = saves[struct.unpack('<I', data)[0]]
        elif kind == 0x4022:
            offset = flags & 255
        elif kind == 0x4023:
            composition = flags & 255
        elif kind == 0x401B:
            assert not flags & 0x0800, 'Relative-point decoder required for new witness'
            attr, unit = struct.unpack_from('<2I', data)
            source = list(struct.unpack_from('<4f', data, 8))
            assert unit == 2 and struct.unpack_from('<I', data, 24)[0] == 3
            points = list(struct.unpack_from('<6h' if flags & 0x4000 else '<6f', data, 28))
            sx, sy, sw, sh = source
            x1, y1, x2, y2, x3, y3 = points
            a, b, c, d = (x2-x1)/sw, (y2-y1)/sw, (x3-x1)/sh, (y3-y1)/sh
            matrix = multiply(world, [a, b, c, d, x1-a*sx-c*sy, y1-b*sx-d*sy])
            draws.append(dict(source=source, points=points, matrix=matrix,
                              axisAligned=matrix[1] == 0 and matrix[2] == 0,
                              effect=bool(flags & 0x2000), pixelOffset=offset,
                              composition=composition, attributes=attr,
                              compressedPoints=bool(flags & 0x4000)))
    assert len(draws) == 1, name
    return draws[0]


def compare(left, right, width):
    assert len(left) == len(right)
    pixels = [i//4 for i in range(0, len(left), 4) if left[i:i+4] != right[i:i+4]]
    return dict(equal=not pixels, differentPixels=len(pixels),
                maxChannelDelta=max(abs(x-y) for x, y in zip(left, right)),
                differentAlphaPixels=sum(left[i+3] != right[i+3] for i in range(0, len(left), 4)),
                differingColumns=sorted({p % width for p in pixels}),
                rows={str(y): sum(p//width == y for p in pixels) for y in sorted({p//width for p in pixels})},
                bounds=None if not pixels else [min(p % width for p in pixels), min(p//width for p in pixels),
                                               max(p % width for p in pixels), max(p//width for p in pixels)])


def primitive(x):
    """Integral of Keys cubic a=-1, a hypothesis independent of product code."""
    if x < 0:
        return -primitive(-x)
    if x < 1:
        return x**4/4 - 2*x**3/3 + x
    if x >= 2:
        return .5
    def f(q):
        return -q**4/4 + 5*q**3/3 - 4*q*q + 4*q
    return 1/4 - 2/3 + 1 + f(x) - f(1)


def weight(distance, scale):
    return primitive((distance+.5)/scale)-primitive((distance-.5)/scale)


observations = json.loads(read('observations.json'))
cases = {case['name']: case for case in observations['cases']}
assert len(cases) == observations['completedCaseCount'] == 480
width, height = observations['width'], observations['height']
comparisons = []
tail_examples = []
for name, case in cases.items():
    if case['kind'] != 'raw' or case['mode'] != 2:
        continue
    stem = name.rsplit('-raw', 1)[0]
    geometry = wire(name)
    source_case = cases[case['source']]
    source_pixels = source_case['recordedState']['sourceRGBA']
    source_side = math.isqrt(len(source_pixels))
    assert source_side*source_side == len(source_pixels)
    entry = dict(name=name, geometry=geometry, sourceDimensions=[source_side, source_side],
                 api2RecordedGetter=cases[stem + '-api2']['recordedState']['interpolation'], consumers={})
    for consumer in ['natural', 'picture']:
        actual = read(name + '-' + consumer + '.rgba')
        entry['consumers'][consumer] = {
            str(mode): compare(actual, read(stem + '-raw' + str(mode) + '-' + consumer + '.rgba'), width)
            for mode in [4, 6, 7]}
        comparator = read(stem + '-raw7-' + consumer + '.rgba')
        fourth = read(stem + '-raw4-' + consumer + '.rgba')
        entry['consumers'][consumer]['neither4Nor7Pixels'] = sum(
            actual[i:i+4] != comparator[i:i+4] and actual[i:i+4] != fourth[i:i+4]
            for i in range(0, len(actual), 4))
    comparisons.append(entry)
    # Only opaque, axis-aligned, effect-free SourceCopy paints can isolate a
    # source-row alpha tail without solving effect preparation or color math.
    if (not geometry['axisAligned'] or geometry['effect'] or geometry['composition'] != 1
            or any(pixel[3] != 255 for pixel in source_pixels)):
        continue
    natural = read(name + '-natural.rgba')
    seven = read(stem + '-raw7-natural.rgba')
    a, _, _, d, tx, ty = geometry['matrix']
    sx, sy, sw, sh = geometry['source']
    phase = .5 if geometry['pixelOffset'] in [2, 4] else 0
    support = [i//4 for i in range(0, len(natural), 4) if natural[i+3] or seven[i+3]]
    if not support:
        continue
    x = (min(p % width for p in support)+max(p % width for p in support))//2
    for y in sorted({p//width for p in support}):
        u, v = (x+phase-tx)/a-phase, (y+phase-ty)/d-phase
        scale_x, scale_y = max(1, abs(1/a)), max(1, abs(1/d))
        wx = sum(weight(u-i, scale_x) for i in range(source_side))
        if abs(wx-1) > 1e-9:
            continue
        limits = dict(fullImage=source_side, ceilSourceHeight=math.ceil(sh),
                      ceilSourceBottom=math.ceil(sy+sh), floorSourceBottom=math.floor(sy+sh))
        candidates = {key: max(0, min(255, round(255*sum(weight(v-i, scale_y) for i in range(max(0, limit))))))
                      for key, limit in limits.items()}
        i = (y*width+x)*4
        if natural[i+3] != seven[i+3] or len(set(candidates.values())) > 1:
            tail_examples.append(dict(name=name, x=x, y=y, sourceY=v, source=geometry['source'],
                                      native2Alpha=natural[i+3], native7Alpha=seven[i+3],
                                      rowLimits=limits, idealIntegralAlpha=candidates))

counts = {consumer: {str(mode): sum(row['consumers'][consumer][str(mode)]['equal'] for row in comparisons)
                    for mode in [4, 6, 7]} for consumer in ['natural', 'picture']}
non_axis = [row for row in comparisons if not row['geometry']['axisAligned']]
axis_residual = [row for row in comparisons if row['geometry']['axisAligned'] and not row['consumers']['natural']['7']['equal']]
result = dict(schema=1, cases=len(comparisons), fullImageEqualityCounts=counts,
              nonAxisCases=len(non_axis), nonAxisRaw4Exact=sum(row['consumers']['natural']['4']['equal'] for row in non_axis),
              axisResidualCases=len(axis_residual), comparisons=comparisons, tailHypotheses=tail_examples,
              conclusions=[
                  'Non-axis-aligned raw2 matches raw4 exactly across all captured opaque/alpha and minified/enlarged frames.',
                  'The remaining raw2/raw7 differences occupy lower destination rows; residual pixels are not a per-pixel raw4/raw7 selection.',
                  'A reduced vertical source-row boundary explains the opaque crop alpha tail approximately under integrated Keys a=-1. It is not an exact implementation model.',
                  'Source-height rounding, adjusted source-bottom clipping, temporary-buffer bounds, pixel-offset preparation, fixed-point coefficients and alpha normalization are not independently distinguished by this cohort.',
                  'Do not alias raw2 to raw7 or dispatch by scene names. The exact general source-row/phase policy remains unresolved.'],
              sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest())
destination = HERE / 'raw-high-dispatch-analysis.json'
destination.write_text(json.dumps(result, indent=2)+'\n')
print(json.dumps({key: result[key] for key in ['cases', 'fullImageEqualityCounts', 'nonAxisCases', 'nonAxisRaw4Exact', 'axisResidualCases']}))
print('Recorded exact comparisons and explicitly unresolved mathematical tail hypotheses:', destination)
