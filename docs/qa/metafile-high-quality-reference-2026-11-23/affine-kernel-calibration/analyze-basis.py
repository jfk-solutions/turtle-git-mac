#!/usr/bin/env python3
"""Read-only native basis identities and paired impulse/CDF inversion.
No product output, new expected images or parameter grid is used.
"""
from pathlib import Path, PureWindowsPath
import hashlib
import itertools
import json
import math
import statistics
import struct

HERE = Path(__file__).resolve().parent
CAPTURE = HERE/'windows-capture'
OUTPUT = CAPTURE/'output'
hashes = {PureWindowsPath(item['Path']).name: item['Hash'].lower()
          for item in json.loads((CAPTURE/'sha256.json').read_text(encoding='utf-8-sig'))}


def read(name):
    value = (OUTPUT/name).read_bytes()
    assert hashlib.sha256(value).hexdigest() == hashes[name], name
    return value


def primitive(x, mode):
    if x < 0:
        return -primitive(-x, mode)
    if mode == 6:
        return x-x*x/2 if x < 1 else .5
    if x < 1:
        return x**4/4-2*x**3/3+x
    if x >= 2:
        return .5
    def f(q):
        return -q**4/4+5*q**3/3-4*q*q+4*q
    return 1/4-2/3+1+f(x)-f(1)


def weight(distance, scale, mode):
    return primitive((distance+.5)/scale, mode)-primitive((distance-.5)/scale, mode)


def paired(u, scale, mode):
    return sum(weight(u-i, scale, mode) for i in range(8, 16)), weight(u-8, scale, mode)


def invert(cdf, impulse, mode, initial_scale):
    u, scale = 7.5, initial_scale
    for _ in range(35):
        a, b = paired(u, scale, mode)
        ea, eb = a-cdf, b-impulse
        if max(abs(ea), abs(eb)) < 1e-9:
            break
        h = 1e-5
        au, bu = paired(u+h, scale, mode)
        ass, bs = paired(u, scale+h, mode)
        j00, j10, j01, j11 = (au-a)/h, (bu-b)/h, (ass-a)/h, (bs-b)/h
        determinant = j00*j11-j01*j10
        if abs(determinant) < 1e-10:
            return None
        du, ds = (j11*ea-j01*eb)/determinant, (-j10*ea+j00*eb)/determinant
        u -= max(-.5, min(.5, du))
        scale = max(.5, min(8, scale-max(-.25, min(.25, ds))))
    predicted = paired(u, scale, mode)
    error = max(abs(predicted[0]-cdf), abs(predicted[1]-impulse))*255
    if error > .01:
        return None
    return dict(coordinate=u, scale=scale, modelResidualByte=error)


def linear_plane(points):
    if len(points) < 3:
        return None
    rows = [[sum(p[i]*p[j] for p in points) for j in range(3)]+[sum(p[i]*p[3] for p in points)] for i in range(3)]
    for col in range(3):
        pivot = max(range(col, 3), key=lambda row: abs(rows[row][col]))
        rows[col], rows[pivot] = rows[pivot], rows[col]
        if abs(rows[col][col]) < 1e-10:
            return None
        divisor = rows[col][col]
        rows[col] = [value/divisor for value in rows[col]]
        for row in range(3):
            if row != col:
                factor = rows[row][col]
                rows[row] = [value-factor*base for value, base in zip(rows[row], rows[col])]
    coefficients = [row[3] for row in rows]
    residual = [p[3]-sum(a*b for a, b in zip(coefficients, p[:3])) for p in points]
    return dict(coefficients=coefficients, count=len(points), maximumResidual=max(map(abs, residual)), rms=math.sqrt(sum(value*value for value in residual)/len(residual)))


def geometry(name):
    records = json.loads(read(name+'-records.json'))
    draw = next(record for record in records if record['type'] == 0x401B)
    body = bytes.fromhex(draw['bodyHex'])
    sx, sy, sw, sh = struct.unpack_from('<4f', body, 8)
    points = struct.unpack_from('<6h' if draw['flags'] & 0x4000 else '<6f', body, 28)
    world = next((struct.unpack('<6f', bytes.fromhex(record['bodyHex'])) for record in records if record['type'] == 0x402A), (1, 0, 0, 1, 0, 0))
    wa, wb, wc, wd, wt, wu = world
    p = [(wa*points[i]+wc*points[i+1]+wt, wb*points[i]+wd*points[i+1]+wu) for i in [0, 2, 4]]
    tx, ty = p[0]
    a, b, c, d = (p[1][0]-tx)/sw, (p[1][1]-ty)/sw, (p[2][0]-tx)/sh, (p[2][1]-ty)/sh
    return dict(source=[sx, sy, sw, sh], origin=[tx, ty], matrix=[a, b, c, d], determinant=a*d-b*c, world=list(world))


for file in OUTPUT.iterdir():
    read(file.name)
observations = json.loads(read('affine-calibration-observations.json'))
assert observations['completedCaseCount'] == len(observations['cases']) == 64
cases = {case['name']: case for case in observations['cases']}
equivalence = []
for case in observations['cases']:
    if case['kind'] == 'raw':
        raw, seed = read(case['name']+'.emf'), read(case['source']+'.emf')
        changed = [i for i, (a, b) in enumerate(zip(raw, seed)) if a != b]
        assert len(raw) == len(seed) and len(changed) == 1 and seed[changed[0]] == 7 and raw[changed[0]] == case['mode']
    else:
        equivalence.append(dict(name=case['name'], directNatural=read(case['name']+'-direct.rgba') == read(case['name']+'-natural.rgba'),
                                naturalPicture=read(case['name']+'-natural.rgba') == read(case['name']+'-picture.rgba')))
factorizations = []
fits = []
for kind, pixel, mode in itertools.product(['affine', 'minify-affine', 'axis-integer'], [0, 4], [6, 7]):
    name = f'impulse-p{pixel}-{kind}-api{mode}'
    impulse = read(name+'-natural.rgba')
    constant = read(f'constant-p{pixel}-{kind}-api{mode}-natural.rgba')
    g = geometry(name)
    alpha_positions = [i for i in range(0, len(impulse), 4) if impulse[i+3] == 255 and 0 < impulse[i+1] < 255 and 0 < impulse[i+2] < 255]
    errors = [abs(impulse[i]-math.floor(impulse[i+1]*impulse[i+2]/255+.5)) for i in alpha_positions]
    factorizations.append(dict(name=name, positiveInteriorPixels=len(errors), maxProductError=max(errors, default=0),
                               beyondTwo=sum(value > 2 for value in errors), jointNegativeLobeRed=sum(impulse[i] > 0 and impulse[i+1] == 0 and impulse[i+2] == 0 for i in range(0, len(impulse), 4))))
    if kind == 'axis-integer':
        continue
    step = read(f'step-p{pixel}-{kind}-api{mode}-natural.rgba')
    sx, sy, sw, sh = g['source']
    tx, ty = g['origin']
    a, b, c, d = g['matrix']
    det = g['determinant']
    phase = .5 if pixel == 4 else 0
    solved = []
    for y in range(64):
        for x in range(64):
            at = (y*64+x)*4
            if constant[at:at+4] != bytes([67, 139, 211, 255]) or impulse[at+3] != 255 or step[at+3] != 255:
                continue
            inverse_u = sx+(d*(x+phase-tx)-c*(y+phase-ty))/det-phase
            inverse_v = sy+(-b*(x+phase-tx)+a*(y+phase-ty))/det-phase
            for axis, cdf_channel, impulse_channel, initial_scale, inverse in [('x', 0, 1, max(1, sw/cases[name]['recordedState']['destination'][2]), inverse_u),
                                                                            ('y', 1, 2, max(1, sh/cases[name]['recordedState']['destination'][3]), inverse_v)]:
                cdf, pdf = step[at+cdf_channel], impulse[at+impulse_channel]
                if not (12 <= cdf <= 243 and 12 <= pdf <= 243):
                    continue
                result = invert(cdf/255, pdf/255, mode, initial_scale)
                if result is not None:
                    solved.append(dict(x=x, y=y, axis=axis, nativeCDF=cdf, nativeImpulse=pdf, fullInverseCoordinate=inverse, **result))
    by_axis = {}
    for axis in ['x', 'y']:
        values = [point for point in solved if point['axis'] == axis]
        if not values:
            by_axis[axis] = dict(count=0)
            continue
        scales = [point['scale'] for point in values]
        by_axis[axis] = dict(count=len(values), medianScale=statistics.median(scales), scaleRange=[min(scales), max(scales)],
                             coordinatePlane=linear_plane([(point['x'], point['y'], 1, point['coordinate']) for point in values]),
                             medianCoordinateDelta=statistics.median(point['coordinate']-point['fullInverseCoordinate'] for point in values))
    fits.append(dict(name=name, geometry=g, axes=by_axis, solvedPairs=solved))
result = dict(schema=1, observations=64, verifiedOutputFiles=len(list(OUTPUT.iterdir())), equivalence=equivalence,
              factorizations=factorizations, pairedFits=fits,
              sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
              limits=['Positive impulse product identity is a necessary discriminator, not proof of a particular separable implementation.',
                      'Paired Newton inversion assumes the integrated tent/Keys family and per-pixel integer readbacks; fitted width/coordinate pairs are diagnostics, not a rendering dispatch.',
                      'Only exact constant interior pixels are inverted; minified interiors can be sparse. All native references remain unchanged.'])
(HERE/'basis-analysis.json').write_text(json.dumps(result, indent=2)+'\n')
for fit in fits:
    print(fit['name'], json.dumps(fit['axes']))
print('Impulse product:', [(entry['name'], entry['maxProductError'], entry['beyondTwo']) for entry in factorizations])
