#!/usr/bin/env python3
"""Last finite nonseparable affine-filter class, independent native observations."""
from pathlib import Path
import hashlib
import itertools
import json
import math

HERE = Path(__file__).resolve().parent
HELPER = HERE/'analyze-high-quality-affine-footprints.py'
environment = {'__file__': str(HELPER)}
exec(HELPER.read_text().split('affine=[]')[0], environment)
prepared, weight, nearest, clamp, assoc = [environment[key] for key in ['prepared', 'weight', 'nearest', 'clamp', 'assoc']]
records = []
totals = {}
for atlas, pixel, scene, mode in itertools.product(['opaque', 'alpha'], [0, 4], ['affine', 'minify-affine'], [6, 7]):
    name = f'{atlas}-p{pixel}-{scene}-api{mode}'
    g, source, native_mask = prepared(name)
    a, b, c, d, det, tx, ty, sx, sy = [g[key] for key in ['a', 'b', 'c', 'd', 'det', 'tx', 'ty', 'sx', 'sy']]
    phase = .5 if pixel == 4 else 0
    candidates = []
    for projection, normalization, sampling_phase in itertools.product(['axisNorm', 'diagonal'], ['rawJacobian', 'fullSupportMass'], ['current', 'withoutDeviceHalf', 'preparedHalf']):
        nx, ny = (math.hypot(a, b), math.hypot(c, d)) if projection == 'axisNorm' else (abs(a), abs(d))
        ba, bc, bb, bd = a/nx, c/nx, b/ny, d/ny
        jacobian = abs(det/(nx*ny))
        scale_x, scale_y = max(1, 1/nx), max(1, 1/ny)
        radius = 1 if mode == 6 else 2
        rx, ry = radius*scale_x+.5, radius*scale_y+.5
        extent_x = (abs(bd)*rx+abs(bc)*ry)/jacobian
        extent_y = (abs(bb)*rx+abs(ba)*ry)/jacobian
        exact = outside = total = maximum = 0
        examples = []
        mass_min, mass_max = math.inf, -math.inf
        for x, y, native in native_mask:
            device_phase = 0 if sampling_phase == 'withoutDeviceHalf' else phase
            u = sx+(d*(x+device_phase-tx)-c*(y+device_phase-ty))/det-phase
            v = sy+(-b*(x+device_phase-tx)+a*(y+device_phase-ty))/det-phase
            if sampling_phase == 'preparedHalf':
                u -= phase
                v -= phase
            filtered = [0, 0, 0, 0]
            mass = 0
            for j in range(math.floor(v-extent_y), math.ceil(v+extent_y)+1):
                for i in range(math.floor(u-extent_x), math.ceil(u+extent_x)+1):
                    dx, dy = u-i, v-j
                    qx, qy = ba*dx+bc*dy, bb*dx+bd*dy
                    share = jacobian*weight(qx, scale_x, mode, -1)*weight(qy, scale_y, mode, -1)
                    mass += share
                    if 0 <= i < 8 and 0 <= j < 8:
                        pixel_value = source[j*8+i]
                        for channel in range(4):
                            filtered[channel] += share*pixel_value[channel]
            mass_min, mass_max = min(mass_min, mass), max(mass_max, mass)
            if normalization == 'fullSupportMass':
                assert mass > 0
                filtered = [value/mass for value in filtered]
            alpha = clamp(nearest(filtered[3]))
            predicted = assoc([clamp(math.floor(clamp(nearest(value), alpha)*255/alpha)) if alpha else 0 for value in filtered[:3]]+[alpha])
            actual = assoc(native)
            delta = [abs(a-b) for a, b in zip(actual, predicted)]
            largest = max(delta)
            exact += largest == 0
            outside += largest > 2
            total += sum(delta)
            maximum = max(maximum, largest)
            if largest > 2 and len(examples) < 4:
                examples.append(dict(x=x, y=y, sourceCoordinate=[u, v], native=actual, predicted=predicted, delta=delta))
        profile = projection+':'+normalization+':'+sampling_phase
        candidate = dict(profile=profile, jacobian=jacobian, kernelScale=[scale_x, scale_y], fullMassRange=[mass_min, mass_max],
                         pixels=len(native_mask), exact=exact, outsideTwo=outside, absoluteAssociatedError=total,
                         maxAssociatedDelta=maximum, firstOutside=examples)
        candidates.append(candidate)
        aggregate = totals.setdefault(profile, dict(pixels=0, exact=0, outsideTwo=0, absoluteAssociatedError=0, maxAssociatedDelta=0))
        for key in ['pixels', 'exact', 'outsideTwo', 'absoluteAssociatedError']:
            aggregate[key] += candidate[key]
        aggregate['maxAssociatedDelta'] = max(aggregate['maxAssociatedDelta'], maximum)
    ordered = sorted(candidates, key=lambda entry: (entry['absoluteAssociatedError'], entry['outsideTwo']))
    records.append(dict(name=name, geometry=g, candidates=ordered))
    print(name, ordered[0]['profile'], ordered[0]['outsideTwo'], ordered[0]['maxAssociatedDelta'], flush=True)
report = dict(schema=1, scope='All16 affine/minified opaque/alpha P0/P4 HQ6/7 independent native frames; native alpha-positive mask, no product execution.',
              formula='qx=(a*dx+c*dy)/nx; qy=(b*dx+d*dy)/ny, nx/ny=axis norms or|a|/|d|. Integrated tent/Keys−1 product, Jacobian|det/(nx*ny)|, nearest source association, joint final clamp. Widths max(1,1/nx),max(1,1/ny).',
              normalization='Optional complete lattice-support sum normalization, including all outside-image taps. No finite-image/edge renormalization.',
              cases=records, totals=totals, sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
              helperSHA256=hashlib.sha256(HELPER.read_bytes()).hexdigest(),
              limits=['Finite analytic class only; failed candidates do not prove an exact Windows affine algorithm.',
                      'Coefficient/pass staging and admission remain separate. Existingassociated2 is reported without changing references or assertions.'])
(HERE/'affine-oriented-kernel-analysis.json').write_text(json.dumps(report, indent=2)+'\n')
print('Best aggregate:', min(totals.items(), key=lambda entry: entry[1]['absoluteAssociatedError']))
