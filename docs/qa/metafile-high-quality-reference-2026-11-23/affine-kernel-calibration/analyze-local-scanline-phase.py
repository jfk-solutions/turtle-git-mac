#!/usr/bin/env python3
"""Finite local-edge phase diagnostics on the112 frozen native basis records.
No capture, parameter grid, product execution or expected-image mutation.
"""
from pathlib import Path, PureWindowsPath
import hashlib
import itertools
import json
import math

HERE = Path(__file__).resolve().parent
HELPER = HERE/'analyze-basis.py'
environment = {'__file__': str(HELPER)}
exec(HELPER.read_text().split('\nfor file in OUTPUT.iterdir():')[0], environment)
geometry = environment['geometry']
primitive = environment['primitive']


def weight(distance, scale, mode):
    return primitive((distance+.5)/scale, mode)-primitive((distance-.5)/scale, mode)


def reader(capture):
    hashes = {PureWindowsPath(item['Path']).name: item['Hash'].lower()
              for item in json.loads((capture/'sha256.json').read_text(encoding='utf-8-sig'))}
    def read(name):
        value = (capture/'output'/name).read_bytes()
        assert hashlib.sha256(value).hexdigest() == hashes[name], name
        return value
    for file in (capture/'output').iterdir():
        read(file.name)
    return read


def edge(corners, position, horizontal):
    intersections = []
    for index in range(4):
        p, q = corners[index], corners[(index+1) % 4]
        if not horizontal:
            p, q = p[::-1], q[::-1]
        if p[1] != q[1] and min(p[1], q[1]) <= position < max(p[1], q[1]):
            intersections.append(p[0]+(q[0]-p[0])*(position-p[1])/(q[1]-p[1]))
    return min(intersections) if intersections else None


def fold(position, phase):
    fixed = math.floor((position-phase)*256+.5)/256
    return fixed-math.ceil(fixed)+(fixed-math.floor(fixed))


def phase_fraction(position, phase):
    fixed = math.floor((position-phase)*256+.5)/256
    return fixed-math.floor(fixed)


models = ['fullInverse', 'centerRowColumn', 'endpointRawRowColumn', 'endpointRelativeRowColumn',
          'endpointRawSharedRow', 'endpointRelativeSharedRow']
binary_read = reader(HERE/'windows-capture')
cohorts = [('binary', binary_read, '', 0, 255, 'affine-calibration-observations.json'),
           ('biased', reader(HERE.parent/'biased-affine-calibration/windows-capture'), 'biased-', 64, 128, 'biased-calibration-observations.json')]
records = []
totals = {}
source_records = 0
for cohort, read, prefix, level, amplitude, report in cohorts:
    inventory = json.loads(read(report))
    assert inventory['completedCaseCount'] == len(inventory['cases']) == (64 if cohort == 'binary' else 48)
    source_records += inventory['completedCaseCount']
    environment['read'] = read
    for kind, pixel, mode in itertools.product(['affine', 'minify-affine', 'axis-integer'], [0, 4], [6, 7]):
        impulse_name = f'{prefix}impulse-p{pixel}-{kind}-api{mode}'
        step_name = f'{prefix}step-p{pixel}-{kind}-api{mode}'
        try:
            step = read(step_name+'-natural.rgba')
        except FileNotFoundError:
            assert cohort == 'binary' and kind == 'axis-integer'
            continue
        impulse = read(impulse_name+'-natural.rgba')
        constant = binary_read(f'constant-p{pixel}-{kind}-api{mode}-natural.rgba')
        g = geometry(impulse_name)
        a, b, c, d = g['matrix']
        sx, sy, sw, sh = g['source']
        tx, ty = g['origin']
        determinant = g['determinant']
        phase = .5 if pixel == 4 else 0
        scales = [max(1, math.hypot(d/determinant, b/determinant)), max(1, math.hypot(c/determinant, a/determinant))]
        corners = [(tx, ty), (tx+a*sw, ty+b*sw), (tx+a*sw+c*sh, ty+b*sw+d*sh), (tx+c*sh, ty+d*sh)]
        samples = []
        for y in range(64):
            for x in range(64):
                at = (y*64+x)*4
                if constant[at:at+4] != bytes([67, 139, 211, 255]) or impulse[at+3] != 255 or step[at+3] != 255:
                    continue
                u = sx+(d*(x+phase-tx)-c*(y+phase-ty))/determinant-phase
                v = sy+(-b*(x+phase-tx)+a*(y+phase-ty))/determinant-phase
                row_positions = [edge(corners, y+phase+delta, True) for delta in [-abs(d)/2, 0, abs(d)/2]]
                col_positions = [edge(corners, x+phase+delta, False) for delta in [-abs(a)/2, 0, abs(a)/2]]
                if any(value is None for value in row_positions+col_positions):
                    continue
                row_folds = [fold(value, phase) for value in row_positions]
                col_folds = [fold(value, phase) for value in col_positions]
                for axis, coordinate, other_coordinate, cdf_channel, pdf_channel, scale in [('x', u, v, 0, 1, scales[0]), ('y', v, u, 1, 2, scales[1])]:
                    if not (5 < coordinate < 11 and 3 < other_coordinate < 12):
                        continue
                    cdf_native, pdf_native = step[at+cdf_channel], impulse[at+pdf_channel]
                    if abs(cdf_native-level) < 2 and abs(pdf_native-level) < 2:
                        continue
                    predictions = {}
                    for model in models:
                        if model == 'fullInverse':
                            shifts = [0]
                        elif model == 'centerRowColumn':
                            shifts = [row_folds[1]/a] if axis == 'x' else [col_folds[1]/d]
                        else:
                            phase_values = row_folds if axis == 'x' or 'SharedRow' in model else col_folds
                            divisor = a if axis == 'x' else d
                            shifts = [(phase_values[index]-(phase_values[1] if 'Relative' in model else 0))/divisor for index in [0, 2]]
                        pdf = sum(weight(coordinate+shift-8, scale, mode) for shift in shifts)/len(shifts)
                        cdf = sum(sum(weight(coordinate+shift-i, scale, mode) for i in range(8, 16)) for shift in shifts)/len(shifts)
                        predictions[model] = [max(0, min(255, level+amplitude*cdf)), max(0, min(255, level+amplitude*pdf))]
                    samples.append(dict(x=x, y=y, axis=axis, coordinate=coordinate, rowEdge=row_positions[1], columnEdge=col_positions[1],
                                        rowFraction=phase_fraction(row_positions[1], phase), columnFraction=phase_fraction(col_positions[1], phase),
                                        rowFolds=row_folds, columnFolds=col_folds, native=[cdf_native, pdf_native], predictions=predictions))
        fits = {}
        for model in models:
            errors = [abs(actual-predicted) for sample in samples for actual, predicted in zip(sample['native'], sample['predictions'][model])]
            fit = dict(status='diagnosticComparison' if errors else 'noEligibleInteriorData',
                       channels=len(errors), absoluteError=sum(errors), beyondTwo=sum(value > 2 for value in errors), maximum=max(errors, default=0))
            fits[model] = fit
            aggregate = totals.setdefault(cohort+':'+model, dict(channels=0, absoluteError=0, beyondTwo=0, maximum=0))
            for key in ['channels', 'absoluteError', 'beyondTwo']:
                aggregate[key] += fit[key]
            aggregate['maximum'] = max(aggregate['maximum'], fit['maximum'])
        groups = {}
        for sample in samples:
            fraction = sample['rowFraction'] if sample['axis'] == 'x' else sample['columnFraction']
            key = sample['axis']+':'+str(round(fraction*16)/16)
            group = groups.setdefault(key, dict(count=0, cdfSignedError=0, impulseSignedError=0))
            group['count'] += 1
            group['cdfSignedError'] += sample['native'][0]-sample['predictions']['fullInverse'][0]
            group['impulseSignedError'] += sample['native'][1]-sample['predictions']['fullInverse'][1]
        for group in groups.values():
            group['cdfMeanSignedError'] = group['cdfSignedError']/group['count']
            group['impulseMeanSignedError'] = group['impulseSignedError']/group['count']
        records.append(dict(name=impulse_name, cohort=cohort, geometry=g, fits=fits, edgeFractionGroups=groups, samples=samples))
        best = min(fits.items(), key=lambda item: item[1]['absoluteError'])
        print(impulse_name, best[0], best[1], flush=True)
result = dict(schema=1, sourceRecords=source_records, scope='Local row/column edge folding and endpoint phase diagnostics on immutable binary/biased native basis. No parameter grid or product execution.',
              formula='fold(edge)=r-ceil(r)+frac(r), r=round256(edge-PixelOffsetPhase). Neighbors at±halfSourceRow/Column projected todevice; endpoint folds eitherraw orrelative tocenter. Shared-row candidate usesrowfolds forbothkernelmarginals.',
              totals=totals, cases=records, sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(), helperSHA256=hashlib.sha256(HELPER.read_bytes()).hexdigest(),
              limits=['Residual/phase correlation is not a rendering rule. Native sampling coordinates and arithmetic remain an open inverse problem.',
                      'Binary cubic values can include clipping; biased cohort is primary for unclipped marginal behavior.',
                      'All input captures remain unchanged; no source-size, filename or per-pixel rendering exception is implemented.'])
(HERE/'local-scanline-phase-analysis.json').write_text(json.dumps(result, indent=2)+'\n')
print('Totals:', json.dumps(totals))
