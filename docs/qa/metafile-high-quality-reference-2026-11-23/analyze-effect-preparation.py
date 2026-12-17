#!/usr/bin/env python3
"""Fit independent effect-preparation geometry to frozen native Windows RGBA.
No product renderer, sampler, executable or expected-image rewriting is used.
"""
import hashlib
import json
import math
from pathlib import Path, PureWindowsPath
import struct

HERE = Path(__file__).resolve().parent
OUTPUT = HERE / 'windows-capture/output'
ledger = json.loads((HERE / 'windows-capture/sha256.json').read_text(encoding='utf-8-sig'))
hashes = {PureWindowsPath(item['Path']).name: item['Hash'].lower() for item in ledger}


def read(name):
    data = (OUTPUT / name).read_bytes()
    assert hashlib.sha256(data).hexdigest() == hashes[name], name
    return data


def integral(x):
    if x < 0:
        return -integral(-x)
    if x < 1:
        return x**4/4 - 2*x**3/3 + x
    if x >= 2:
        return .5
    def f(q):
        return -q**4/4 + 5*q**3/3 - 4*q*q + 4*q
    return 1/4 - 2/3 + 1 + f(x) - f(1)


def weight(distance, scale, mode=7):
    if mode == 4:
        # Plain bicubic point-kernel candidate, distinct from box integration.
        x = abs(distance)
        return 1.5*x**3-2.5*x*x+1 if x < 1 else -.5*x**3+2.5*x*x-4*x+2 if x < 2 else 0
    if mode == 6:
        def tent(x):
            return -tent(-x) if x < 0 else x-x*x/2 if x < 1 else .5
        return tent((distance+.5)/scale)-tent((distance-.5)/scale)
    return integral((distance+.5)/scale)-integral((distance-.5)/scale)


def rounded(value):
    return math.floor(value+.5)


def byte(value):
    return max(0, min(255, rounded(value)))


def source_effect(source, rule):
    # Captured ColorMatrix: R=.5G+.125, G=B, B=R, A=.75A.
    # Source readbacks and effect body are retained; rounding is a candidate.
    quant = rounded if rule == 'nearest' else math.floor
    return [[max(0, min(255, quant(.5*g+.125*255))), b, r, max(0, min(255, quant(.75*a)))]
            for r, g, b, a in source]


def plane(source, preparation, active):
    if not active or preparation == 'original8':
        return source, 8, 8, 0, 0
    if preparation.startswith('origin'):
        origin = {'originHalf': .5, 'originMinusHalf': -.5, 'originOne': 1}[preparation]
        return source, 8, 8, origin, origin
    values = []
    for y in range(9):
        for x in range(9):
            if preparation == 'expandedDuplicate':
                pixel = source[min(7, y)*8+min(7, x)]
            elif preparation == 'expandedTransparent':
                pixel = source[y*8+x] if x < 8 and y < 8 else [0, 0, 0, 0]
            elif preparation == 'expandedWrap':
                pixel = source[(y % 8)*8+x % 8]
            elif preparation == 'roiTransparent':
                pixel = source[(y-1)*8+x-1] if x > 0 and y > 0 else [0, 0, 0, 0]
            elif preparation in ['bilinearHalfCopy', 'bilinearHalfCopyAligned']:
                # A hypothetical private copy at half-pixel source positions.
                pixel = [sum(source[j*8+i][c]*max(0, 1-abs(x-.5-i))*max(0, 1-abs(y-.5-j))
                             for j in range(max(0, y-1), min(8, y+1))
                             for i in range(max(0, x-1), min(8, x+1))) for c in range(4)]
            else:
                raise AssertionError(preparation)
            values.append(pixel)
    origin = -1 if preparation == 'roiTransparent' else -.5 if preparation == 'bilinearHalfCopyAligned' else 0
    return values, 9, 9, origin, origin


observations = json.loads(read('observations.json'))
cases = {case['name']: case for case in observations['cases']}
assert len(cases) == observations['completedCaseCount'] == 480
cropped = HERE / 'crop-bounds-capture'
crop_hashes = {PureWindowsPath(item['Path']).name: item['Hash'].lower()
               for item in json.loads((cropped / 'sha256.json').read_text(encoding='utf-8-sig'))}
for file in (cropped / 'output').iterdir():
    assert hashlib.sha256(file.read_bytes()).hexdigest() == crop_hashes[file.name], file.name
crop_observations = json.loads((cropped / 'output/crop-observations.json').read_text())
assert crop_observations['completedCaseCount'] == len(crop_observations['cases']) == 36

prepared = ['original8', 'originHalf', 'originMinusHalf', 'originOne',
            'expandedDuplicate', 'expandedTransparent', 'expandedWrap',
            'roiTransparent', 'bilinearHalfCopy', 'bilinearHalfCopyAligned']
results = []
for preparation in prepared:
    for source_rounding in ['nearest', 'floor']:
        for horizontal_phase in ['ordinaryInverse', 'observedFractionalPhase']:
            for quantize in [False, True]:
                by_case = []
                for name, case in cases.items():
                    if case['kind'] != 'raw' or case['mode'] not in [2, 4, 6, 7]:
                        continue
                    original = cases[case['source']]
                    if original['scene'] not in ['effect', 'effect-minify']:
                        continue
                    records = json.loads(read(name + '-records.json'))
                    draw = next(record for record in records if record['type'] == 0x401B)
                    body = bytes.fromhex(draw['bodyHex'])
                    sx, sy, sw, sh = struct.unpack_from('<4f', body, 8)
                    dx, dy, x2, _, _, y3 = struct.unpack_from('<6h' if draw['flags'] & 0x4000 else '<6f', body, 28)
                    a, d = (x2-dx)/sw, (y3-dy)/sh
                    phase = .5 if original['pixel'] == 4 else 0
                    transformed = source_effect(original['recordedState']['sourceRGBA'], source_rounding)
                    pixels, width, height, ox, oy = plane(transformed, preparation, phase == .5)
                    # Source association and the two pass clamps are analytic
                    # candidates; the native quantization remains unresolved.
                    associated = [[rounded(r*alpha/255), rounded(g*alpha/255), rounded(b*alpha/255), alpha]
                                  for r, g, b, alpha in pixels]
                    low, high = (math.floor(sy-oy), math.ceil(sy+sh-oy)) if case['mode'] == 2 else (0, height)
                    native = read(name + '-natural.rgba')
                    errors = []
                    alpha_error = 0
                    exact = 0
                    total = 0
                    for y in range(24):
                        for x in range(32):
                            actual = list(native[(y*32+x)*4:(y*32+x)*4+4])
                            if not (math.ceil(dx-phase) <= x < math.ceil(x2-phase) and math.ceil(dy-phase) <= y < math.ceil(y3-phase)):
                                if actual == [0, 0, 0, 0]:
                                    continue
                                predicted = [0, 0, 0, 0]
                            else:
                                ux = x+phase-dx if horizontal_phase == 'ordinaryInverse' else x+phase-math.ceil(dx)+(dx-math.floor(dx))
                                u = ux/a+sx-phase-ox
                                v = (y+phase-dy)/d+sy-phase-oy
                                if quantize:
                                    u, v = rounded(u*256)/256, rounded(v*256)/256
                                if case['mode'] == 4:
                                    u, v = math.floor(u*64)/64, math.floor(v*64)/64
                                wx = [weight(u-i, max(1, abs(1/a)), case['mode']) for i in range(width)]
                                wy = [weight(v-j, max(1, abs(1/d)), case['mode']) if low <= j < high else 0 for j in range(height)]
                                if case['mode'] == 4:
                                    vertical = [[max(0, min(255, math.floor(sum(wy[j]*associated[j*width+i][c] for j in range(height)))))
                                                 for c in range(4)] for i in range(width)]
                                    for column in vertical:
                                        column[:3] = [min(column[3], value) for value in column[:3]]
                                    filtered = [max(0, min(255, math.floor(sum(wx[i]*vertical[i][c] for i in range(width))))) for c in range(4)]
                                    alpha = filtered[3]
                                    predicted = [min(255, (min(alpha, value)*((255 << 16)//alpha)) >> 16)
                                                 if alpha else 0 for value in filtered[:3]] + [alpha]
                                else:
                                    horizontal = [[sum(wx[i]*associated[j*width+i][c] for i in range(width)) for c in range(4)] for j in range(height)]
                                    for row in horizontal:
                                        row[3] = max(0, min(255, row[3]))
                                        row[:3] = [max(0, min(row[3], value)) for value in row[:3]]
                                    filtered = [sum(wy[j]*horizontal[j][c] for j in range(height)) for c in range(4)]
                                    alpha = byte(filtered[3])
                                    predicted = [max(0, min(255, math.floor(max(0, min(alpha, rounded(value)))*255/alpha)))
                                                 if alpha else 0 for value in filtered[:3]] + [alpha]
                            delta = sum(abs(a-b) for a, b in zip(actual, predicted))
                            total += 1
                            exact += delta == 0
                            alpha_error += abs(actual[3]-predicted[3])
                            if delta:
                                errors.append(dict(x=x, y=y, actual=actual, predicted=predicted, error=delta))
                    by_case.append(dict(name=name, total=total, exact=exact, alphaError=alpha_error,
                                        absoluteChannelError=sum(error['error'] for error in errors),
                                        maxPixelChannelError=max((error['error'] for error in errors), default=0),
                                        firstMismatches=errors[:5], source=sx, sourceY=sy, plane=[width, height, ox, oy],
                                        raw2YBounds=[low, high] if case['mode'] == 2 else None))
                results.append(dict(preparation=preparation, sourceRounding=source_rounding,
                                    horizontalPhase=horizontal_phase, coordinateQuantization=256 if quantize else None,
                                    total=sum(item['total'] for item in by_case), exact=sum(item['exact'] for item in by_case),
                                    alphaError=sum(item['alphaError'] for item in by_case),
                                    absoluteChannelError=sum(item['absoluteChannelError'] for item in by_case), byCase=by_case))

ranked = sorted(results, key=lambda result: (result['absoluteChannelError'], -result['exact']))
best_by_preparation = {preparation: min((result for result in results if result['preparation'] == preparation),
                                      key=lambda result: (result['absoluteChannelError'], -result['exact'])) for preparation in prepared}
effect_names = [name for name, case in cases.items() if case['kind'] == 'raw'
                and cases[case['source']]['scene'] in ['effect', 'effect-minify']]
picture_identity = {name: read(name+'-natural.rgba') == read(name+'-picture.rgba') for name in effect_names}
result = dict(schema=1, scope='Native ColorMatrix effects only; full natural RGBA candidate comparisons, no tolerance; not an exact implementation.',
              sourceCases=480, additiveCropCases=36, bestByPreparation=best_by_preparation, topProfiles=ranked[:8],
              naturalPictureByteEquality=picture_identity,
              kernelModels='Raw4: point Catmull-Rom a=-.5, floor phase1/64, vertical floor/clamp then horizontal floor/clamp, fixed-point unassociation. Raw6: integrated tent. Raw2/7: integrated Keys a=-1. High-quality coefficient/alpha quantization remains unresolved.',
              sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
              sourceMatrix='R=.5G+.125; G=B; B=R; A=.75A; native source readbacks retained.',
              limitations=['Source association, pass quantization, coverage and unassociation are unresolved; geometric ranking is evidence, not a complete Windows filter model.',
                           'Final Picture output has its separate association stage. Natural/Picture byte differences are recorded, not normalized away or claimed covered by the natural-image fit.',
                           'PixelOffsetHalf preparation candidates are generic state/geometry choices, not selected by scene names. Existing records and expected pixels are immutable.'])
destination = HERE / 'effect-preparation-analysis.json'
destination.write_text(json.dumps(result, indent=2)+'\n')
for name, profile in best_by_preparation.items():
    print(name, 'error', profile['absoluteChannelError'], 'alpha', profile['alphaError'], 'exact', profile['exact'], '/', profile['total'])
print('Best:', ranked[0]['preparation'], ranked[0]['horizontalPhase'], ranked[0]['sourceRounding'], ranked[0]['coordinateQuantization'])
