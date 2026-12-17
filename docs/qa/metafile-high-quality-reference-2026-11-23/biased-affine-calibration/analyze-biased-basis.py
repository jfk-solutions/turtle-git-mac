#!/usr/bin/env python3
"""Independent gray-biased basis identities and paired CDF/impulse inversion."""
from pathlib import Path, PureWindowsPath
import hashlib
import itertools
import json
import math
import statistics

HERE = Path(__file__).resolve().parent
HELPER = HERE.parent/'affine-kernel-calibration/analyze-basis.py'
environment = {'__file__': str(Path(__file__).resolve())}
exec(HELPER.read_text().split('for file in OUTPUT.iterdir():')[0], environment)
read, invert, linear_plane, geometry = [environment[key] for key in ['read', 'invert', 'linear_plane', 'geometry']]
OUTPUT = HERE/'windows-capture/output'
BINARY = HERE.parent/'affine-kernel-calibration/windows-capture'
binary_hashes = {PureWindowsPath(item['Path']).name: item['Hash'].lower()
                 for item in json.loads((BINARY/'sha256.json').read_text(encoding='utf-8-sig'))}


def binary_read(name):
    value = (BINARY/'output'/name).read_bytes()
    assert hashlib.sha256(value).hexdigest() == binary_hashes[name], name
    return value


for file in OUTPUT.iterdir():
    read(file.name)
observations = json.loads(read('biased-calibration-observations.json'))
assert observations['completedCaseCount'] == len(observations['cases']) == 48
cases = {case['name']: case for case in observations['cases']}
linear = []
for case in observations['cases']:
    name = case['name']
    if case['kind'] == 'raw':
        raw, seed = read(name+'.emf'), read(case['source']+'.emf')
        differences = [i for i, (a, b) in enumerate(zip(raw, seed)) if a != b]
        assert len(raw) == len(seed) and len(differences) == 1 and seed[differences[0]] == 7 and raw[differences[0]] == case['mode']
    old_name = name.removeprefix('biased-')
    if old_name+'-natural.rgba' not in binary_hashes:
        continue
    old = binary_read(old_name+'-natural.rgba')
    new = read(name+'-natural.rgba')
    constant_name = old_name.replace('impulse-', 'constant-', 1).replace('step-', 'constant-', 1)
    constant = binary_read(constant_name+'-natural.rgba')
    errors = []
    for i in range(0, len(new), 4):
        if constant[i:i+4] != bytes([67, 139, 211, 255]) or new[i+3] != 255:
            continue
        for channel in range(3):
            if not (0 < old[i+channel] < 255):
                continue
            predicted = math.floor(64+128*old[i+channel]/255+.5)
            actual = new[i+channel]
            errors.append(dict(x=i//4 % 64, y=i//256, channel=channel, binary=old[i+channel], biased=actual,
                               linearPrediction=predicted, delta=abs(predicted-actual)))
    linear.append(dict(name=name, interiorUnsaturatedChannels=len(errors), maxDelta=max((item['delta'] for item in errors), default=0),
                       beyondTwo=sum(item['delta'] > 2 for item in errors), totalError=sum(item['delta'] for item in errors),
                       firstBeyondTwo=[item for item in errors if item['delta'] > 2][:8]))
factorizations = []
fits = []
for kind, pixel, mode in itertools.product(['affine', 'minify-affine', 'axis-integer'], [0, 4], [6, 7]):
    name = f'biased-impulse-p{pixel}-{kind}-api{mode}'
    impulse = read(name+'-natural.rgba')
    step = read(f'biased-step-p{pixel}-{kind}-api{mode}-natural.rgba')
    constant = binary_read(f'constant-p{pixel}-{kind}-api{mode}-natural.rgba')
    g = geometry(name)
    indices = [i for i in range(0, len(impulse), 4) if impulse[i+3] == 255 and constant[i:i+4] == bytes([67, 139, 211, 255])]
    errors = []
    for i in indices:
        predicted = math.floor(64+(impulse[i+1]-64)*(impulse[i+2]-64)/128+.5)
        errors.append(dict(x=i//4 % 64, y=i//256, rgba=list(impulse[i:i+4]), predictedR=predicted, delta=abs(impulse[i]-predicted)))
    factorizations.append(dict(name=name, stableInteriorPixels=len(errors), maxProductError=max((item['delta'] for item in errors), default=0),
                               beyondTwo=sum(item['delta'] > 2 for item in errors), firstBeyondTwo=[item for item in errors if item['delta'] > 2][:8]))
    sx, sy, sw, sh = g['source']
    tx, ty = g['origin']
    a, b, c, d = g['matrix']
    determinant = g['determinant']
    phase = .5 if pixel == 4 else 0
    solved = []
    for i in indices:
        if step[i+3] != 255:
            continue
        x, y = i//4 % 64, i//256
        inverse_u = sx+(d*(x+phase-tx)-c*(y+phase-ty))/determinant-phase
        inverse_v = sy+(-b*(x+phase-tx)+a*(y+phase-ty))/determinant-phase
        source_state = cases[name]['recordedState']
        for axis, cdf_channel, impulse_channel, inverse, initial_scale in [('x', 0, 1, inverse_u, max(1, sw/source_state['destination'][2])),
                                                                        ('y', 1, 2, inverse_v, max(1, sh/source_state['destination'][3]))]:
            cdf, pdf = (step[i+cdf_channel]-64)/128, (impulse[i+impulse_channel]-64)/128
            if not (.05 <= cdf <= .95 and .05 <= pdf <= .95):
                continue
            value = invert(cdf, pdf, mode, initial_scale)
            if value is not None:
                solved.append(dict(x=x, y=y, axis=axis, nativeBiasedCDF=step[i+cdf_channel], nativeBiasedImpulse=impulse[i+impulse_channel],
                                   fullInverseCoordinate=inverse, **value))
    axes = {}
    for axis in ['x', 'y']:
        values = [point for point in solved if point['axis'] == axis]
        scales = [point['scale'] for point in values]
        axes[axis] = dict(count=len(values))
        if values:
            axes[axis].update(medianScale=statistics.median(scales), scaleRange=[min(scales), max(scales)],
                              coordinatePlane=linear_plane([(point['x'], point['y'], 1, point['coordinate']) for point in values]),
                              medianCoordinateDelta=statistics.median(point['coordinate']-point['fullInverseCoordinate'] for point in values))
    fits.append(dict(name=name, geometry=g, axes=axes, solvedPairs=solved))
result = dict(schema=1, observations=48, verifiedOutputFiles=len(list(OUTPUT.iterdir())),
              sourceLevels=[64, 192], linearReconstruction=linear, factorizations=factorizations, pairedFits=fits,
              sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(), helperSHA256=hashlib.sha256(HELPER.read_bytes()).hexdigest(),
              limits=['Exact constant interior only. Biased/binary relations distinguish clipping or transfer effects, not independently every allocation/phase stage.',
                      'Newton inversion assumes integrated tent/Keys family; per-pixel widths and coordinate fits remain diagnostics with integer-readback uncertainty.',
                      'No product sampler, runtime, test or oracle is imported or modified.'])
(HERE/'biased-basis-analysis.json').write_text(json.dumps(result, indent=2)+'\n')
for fit in fits:
    print(fit['name'], json.dumps(fit['axes']))
print('Biased impulse factorization:', [(entry['name'], entry['maxProductError'], entry['beyondTwo']) for entry in factorizations])
print('Linear reconstruction beyond2:', [(entry['name'], entry['beyondTwo'], entry['maxDelta']) for entry in linear if entry['beyondTwo']])
