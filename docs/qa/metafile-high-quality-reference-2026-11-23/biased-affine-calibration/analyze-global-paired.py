#!/usr/bin/env python3
"""Joint analytic paired-CDF/impulse fits; no parameter grid or product code."""
from pathlib import Path
import hashlib
import itertools
import json
import math

HERE = Path(__file__).resolve().parent
HELPER = HERE/'analyze-biased-basis.py'
environment = {'__file__': str(HELPER)}
exec(HELPER.read_text().split('\nfor file in OUTPUT.iterdir():')[0], environment)
read, geometry, binary_read = [environment[key] for key in ['read', 'geometry', 'binary_read']]
paired = environment['environment']['paired']
cases = {case['name']: case for case in json.loads(read('biased-calibration-observations.json'))['cases']}


def solve(matrix, vector):
    rows = [row[:]+[value] for row, value in zip(matrix, vector)]
    n = len(rows)
    for col in range(n):
        pivot = max(range(col, n), key=lambda row: abs(rows[row][col]))
        rows[col], rows[pivot] = rows[pivot], rows[col]
        if abs(rows[col][col]) < 1e-12:
            return None
        scale = rows[col][col]
        rows[col] = [value/scale for value in rows[col]]
        for row in range(n):
            if row != col:
                share = rows[row][col]
                rows[row] = [a-share*b for a, b in zip(rows[row], rows[col])]
    return [row[n] for row in rows]


def model(parameters, coordinate, mode):
    gain, offset, width = parameters
    return paired(gain*coordinate+offset, width, mode)


def objective(parameters, points, mode):
    return sum((p-t)**2 for point in points for p, t in zip(model(parameters, point['inverse'], mode), point['target']))


records = []
for kind, pixel, mode in itertools.product(['affine', 'minify-affine', 'axis-integer'], [0, 4], [6, 7]):
    name = f'biased-impulse-p{pixel}-{kind}-api{mode}'
    impulse = read(name+'-natural.rgba')
    step = read(f'biased-step-p{pixel}-{kind}-api{mode}-natural.rgba')
    constant = binary_read(f'constant-p{pixel}-{kind}-api{mode}-natural.rgba')
    g = geometry(name)
    sx, sy, sw, sh = g['source']
    tx, ty = g['origin']
    a, b, c, d = g['matrix']
    determinant = g['determinant']
    phase = .5 if pixel == 4 else 0
    dimensions = cases[name]['recordedState']['destination'][2:]
    axes = {}
    for axis, cdf_channel, impulse_channel in [('x', 0, 1), ('y', 1, 2)]:
        points = []
        for y in range(64):
            for x in range(64):
                at = (y*64+x)*4
                if constant[at:at+4] != bytes([67, 139, 211, 255]) or impulse[at+3] != 255 or step[at+3] != 255:
                    continue
                u = sx+(d*(x+phase-tx)-c*(y+phase-ty))/determinant-phase
                v = sy+(-b*(x+phase-tx)+a*(y+phase-ty))/determinant-phase
                coordinate = u if axis == 'x' else v
                cdf, pdf = (step[at+cdf_channel]-64)/128, (impulse[at+impulse_channel]-64)/128
                if .02 < cdf < .98 and -.25 < pdf < .99 and 3 < coordinate < 12:
                    points.append(dict(x=x, y=y, inverse=coordinate, target=[cdf, pdf]))
        width = max(1, (sw if axis == 'x' else sh)/dimensions[0 if axis == 'x' else 1])
        parameters = [1, 0, width]
        history = []
        for iteration in range(35):
            previous = objective(parameters, points, mode)
            normal = [[0]*3 for _ in range(3)]
            vector = [0]*3
            for point in points:
                prediction = model(parameters, point['inverse'], mode)
                derivatives = []
                for component in range(3):
                    modified = parameters[:]
                    modified[component] += 1e-5
                    changed = model(modified, point['inverse'], mode)
                    derivatives.append([(a-b)/1e-5 for a, b in zip(changed, prediction)])
                for i in range(3):
                    vector[i] += sum(derivatives[i][k]*(prediction[k]-point['target'][k]) for k in range(2))
                    for j in range(3):
                        normal[i][j] += sum(derivatives[i][k]*derivatives[j][k] for k in range(2))
            update = solve(normal, vector)
            if update is None:
                break
            accepted = False
            for share in [1, .5, .25, .125, .0625]:
                candidate = [parameters[i]-share*update[i] for i in range(3)]
                if not (.1 < candidate[0] < 4 and -16 < candidate[1] < 16 and .5 < candidate[2] < 8):
                    continue
                current = objective(candidate, points, mode)
                if current < previous:
                    parameters = candidate
                    history.append(dict(iteration=iteration, objective=current, parameters=parameters[:]))
                    accepted = True
                    break
            if not accepted or previous-history[-1]['objective'] < 1e-14:
                break
        errors = []
        for point in points:
            predicted = model(parameters, point['inverse'], mode)
            for component in range(2):
                error = abs(predicted[component]-point['target'][component])*128
                errors.append(dict(x=point['x'], y=point['y'], component='cdf' if component == 0 else 'impulse',
                                   nativeByte=64+128*point['target'][component], predictedByte=64+128*predicted[component], error=error))
        axes[axis] = dict(status='diagnosticFit' if points else 'noEligibleInteriorData',
                          parameters=dict(coordinateGain=parameters[0], coordinateOffset=parameters[1], kernelWidth=parameters[2]),
                          points=len(points), rmsByteError=math.sqrt(sum(error['error']**2 for error in errors)/max(1, len(errors))),
                          maxByteError=max((error['error'] for error in errors), default=0), beyondTwo=sum(error['error'] > 2 for error in errors),
                          worst=sorted(errors, key=lambda error: -error['error'])[:8], history=history)
    records.append(dict(name=name, geometry=g, axes=axes))
    print(name, {axis: {key: value for key, value in info.items() if key in ['parameters', 'points', 'rmsByteError', 'maxByteError', 'beyondTwo']} for axis, info in axes.items()})
result = dict(schema=1, scope='One global coordinate gain/offset and integrated-kernel width per source axis, jointly fitted to every stable biased step/impulse pair. No per-pixel fit used as a rendering rule.',
              cases=records, sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(), helperSHA256=hashlib.sha256(HELPER.read_bytes()).hexdigest(),
              limits=['Gauss–Newton is a diagnostic inverse problem, not a source-backed Windows algorithm.',
                      'Sparse/degenerate phase samples may not identify all parameters. Residuals and iteration history remain visible.',
                      'No product source/runtime/test/expected image or existing capture is changed.'])
(HERE/'global-paired-analysis.json').write_text(json.dumps(result, indent=2)+'\n')
