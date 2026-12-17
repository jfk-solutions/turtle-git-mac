#!/usr/bin/env python3
"""Independent additive Windows crop-bound observations and ideal alpha fits.
No TurtleGit implementation/output is executed or used as an expected value.
"""
import hashlib
import json
import math
from pathlib import Path, PureWindowsPath
import struct

HERE = Path(__file__).resolve().parent
CAPTURE = HERE / 'crop-bounds-capture'
OUTPUT = CAPTURE / 'output'
ledger = json.loads((CAPTURE / 'sha256.json').read_text(encoding='utf-8-sig'))
hashes = {PureWindowsPath(item['Path']).name: item['Hash'].lower() for item in ledger}


def read(name):
    value = (OUTPUT / name).read_bytes()
    assert hashlib.sha256(value).hexdigest() == hashes[name], name
    return value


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


def weight(q):
    return integral(q+.5)-integral(q-.5)


def difference(a, b):
    assert len(a) == len(b) == 32*24*4
    positions = [i//4 for i in range(0, len(a), 4) if a[i:i+4] != b[i:i+4]]
    return dict(differentPixels=len(positions), maxChannelDelta=max(abs(x-y) for x, y in zip(a, b)),
                rows={str(y): sum(p//32 == y for p in positions) for y in sorted({p//32 for p in positions})},
                columns={str(x): sum(p % 32 == x for p in positions) for x in sorted({p % 32 for p in positions})})


for file in OUTPUT.iterdir():
    read(file.name)
observations = json.loads(read('crop-observations.json'))
cases = {case['name']: case for case in observations['cases']}
assert len(cases) == observations['requestedCaseCount'] == observations['completedCaseCount'] == 36
summaries = []
models = ['fullImage', 'verticalEnclosingROI', 'absoluteCeilHeight', 'relativeCeilHeight', 'bothAxesEnclosingROI']
for name, case in cases.items():
    if case['kind'] != 'raw' or case['mode'] != 2:
        continue
    api = cases[case['source']]
    raw7 = name[:-1] + '7'
    seed = read(case['source'] + '.emf')
    raw = read(name + '.emf')
    changes = [i for i, (a, b) in enumerate(zip(seed, raw)) if a != b]
    assert len(seed) == len(raw) and len(changes) == 1 and seed[changes[0]] == 7 and raw[changes[0]] == 2
    assert read(raw7 + '.emf') == seed
    records = json.loads(read(name + '-records.json'))
    draws = [record for record in records if record['type'] == 0x401B]
    assert len(draws) == 1
    draw = draws[0]
    body = bytes.fromhex(draw['bodyHex'])
    assert not draw['flags'] & (0x0800 | 0x2000)
    sx, sy, sw, sh = struct.unpack_from('<4f', body, 8)
    x1, y1, x2, y2, x3, y3 = struct.unpack_from('<6h' if draw['flags'] & 0x4000 else '<6f', body, 28)
    assert y2 == y1 and x3 == x1 and 3 < x1 <= 4 and 3 < y1 <= 4 and x2 == y3 == 20
    phase = .5 if api['pixel'] == 4 else 0
    source = api['recordedState']['sourceRGBA']
    assert len(source) == 64
    actual = read(name + '-natural.rgba')
    control = read(raw7 + '-natural.rgba')
    frames = {consumer: difference(read(name + '-' + consumer + '.rgba'), read(raw7 + '-' + consumer + '.rgba'))
              for consumer in ['natural', 'picture']}
    fits = {}
    for model in models:
        lo, hi = (0, 8) if model == 'fullImage' else (math.floor(sy), math.ceil(sy+sh))
        if model == 'absoluteCeilHeight':
            lo, hi = 0, math.ceil(sh)
        if model == 'relativeCeilHeight':
            lo, hi = math.floor(sy), math.floor(sy)+math.ceil(sh)
        xlo, xhi = (math.floor(sx), math.ceil(sx+sw)) if model == 'bothAxesEnclosingROI' else (0, 8)
        errors = []
        for y in range(4, 20):
            v = (y+phase-y1)*sh/(y3-y1)+sy-phase
            for x in range(4, 20):
                u = (x+phase-x1)*sw/(x2-x1)+sx-phase
                value = sum(source[j*8+i][3]*weight(u-i)*weight(v-j)
                            for j in range(max(0, lo), min(8, hi)) for i in range(max(0, xlo), min(8, xhi)))
                predicted = max(0, min(255, math.floor(value+.5)))
                native = actual[(y*32+x)*4+3]
                if predicted != native:
                    errors.append(dict(x=x, y=y, native=native, predicted=predicted, delta=abs(predicted-native)))
        fits[model] = dict(sourceYBounds=[lo, hi], sourceXBounds=[xlo, xhi], exactAlpha=256-len(errors),
                           absoluteError=sum(error['delta'] for error in errors), maxDelta=max((error['delta'] for error in errors), default=0),
                           firstMismatches=errors[:8])
    summaries.append(dict(name=name, apiSourceRect=api['sourceRect'], wireSourceRect=[sx, sy, sw, sh],
                          wireDestinationPoints=[x1, y1, x2, y2, x3, y3],
                          phase=phase, transposeSource=api['transposeSource'], frames=frames, alphaFits=fits,
                          centerColumnAlpha=[dict(y=y, raw2=actual[(y*32+10)*4+3], raw7=control[(y*32+10)*4+3]) for y in range(4, 20)]))

totals = {model: dict(exact=sum(item['alphaFits'][model]['exactAlpha'] for item in summaries),
                          count=256*len(summaries), absoluteError=sum(item['alphaFits'][model]['absoluteError'] for item in summaries),
                          maxDelta=max(item['alphaFits'][model]['maxDelta'] for item in summaries)) for model in models}
result = dict(schema=1, captureCount=36, verifiedOutputFiles=len(list(OUTPUT.iterdir())),
              witnessSourceSHA256=hashes['CropBoundsReference.cpp'], includedSourceSHA256=hashes['HighQualityReference.cpp'],
              environment=json.loads((CAPTURE / 'environment.json').read_text(encoding='utf-8-sig')),
              comparisons=summaries, idealAlphaModelTotals=totals,
              conclusions=[
                  'Raw2 uses a source-Y interval compatible with [floor(recorded sy), ceil(recorded sy+sh)); it is not bounded by ceil(height) at absolute row0.',
                  'Half-offset transposed source sy=.75,height5.5 distinguishes enclosing end7 from floor(sy)+ceil(height)=6. Observed opaque bottom alpha255/255 supports end7; the latter predicts192/108 at x10.',
                  'Moving sourceY by2 preserves opaque raw2 bottom alpha tails; the top differences move with the new source-row boundary.',
                  'Transposing both source bitmap and source rectangle does not transpose the raw2 residual to destination columns. Source-Y temporary-buffer clipping is asymmetric with X.',
                  'Integrated Keys a=-1 with enclosing vertical ROI is an ideal mathematical hypothesis. Every coefficient/phase/alpha mismatch remains in the fit report; no exact full-RGBA implementation claim.',
                  'The original480 capture and its receipts are unchanged. These36 observations contain no effect replay; effect-preparation semantics remain separately unresolved.'],
              sourceSHA256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest())
destination = HERE / 'crop-bounds-analysis.json'
destination.write_text(json.dumps(result, indent=2)+'\n')
print(json.dumps(totals, indent=2))
print('Recorded additive native crop evidence:', destination)
