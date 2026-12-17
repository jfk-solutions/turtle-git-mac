# Independent analytic candidates (not renderer parity)

The `analyze-high-quality-*` scripts read only the frozen native Windows
bytes and source-pixel readbacks. They import no TurtleGit sampler/runtime and
write no expected fixture images. They retain exact mismatch counts/values;
none of these analyses applies a pixel tolerance. Run them with Python3 from any
working directory. JSON files beside the scripts contain the reproducible fits.

`analyze-high-quality-kernels.py` analytically integrates either a tent or Keys
cubic over a unit source-pixel box. Its candidate tap is
`F((distance + 0.5)/scale) - F((distance - 0.5)/scale)`, where `F` is the kernel's
signed primitive and `scale=max(1, source-pixels/destination-pixel)`. It searches
Keys parameters−0.5/−0.75/−1, coordinate/weight quantization, and floor/nearest
byte conversion against interior opaque impulse/step/constant strips. Impulse
channels isolate individual X/Y taps; step uses red for X and green for Y.
Unclipped source tap sums are retained, including cubic negative outer tails.

The unit-scale center weights are0.75 for tent and0.8645833333 for Keys−1:
these produce191.25 and220.46875 before byte conversion. The tent16→4 center
predicts59.765625 and its neighbor1.9921875, matching the observed60/2 shape.
A center value alone does not determine general quantization or tap allocation.

The tested horizontal initial-coordinate candidate is
`(x - ceil(destinationX) + fractionalPart(destinationX)) * sourcePerDestination`;
vertical coordinates continue to use the ordinary inverse. This is a candidate
scanline phase rule, not a scene-name exception. It explains the large horizontal
quarter-translation discrepancy that direct inverse sampling leaves, and direct
API/native playback agree on the recorded discrepancy. `analyze-high-quality-
phase.py` separately fits per-axis source phase without treating that fit as a
general raster rule. Fractional source crop, pixel-offset4, effects and arbitrary
affine footprints are not established by those interior calibration fits.

The best retained calibration candidates are:

- HQ6 integrated tent with that horizontal phase, nearest coordinate1/256 and
  nearest final byte:4497/4866 exact channel observations; total absolute error387.
- HQ7 integrated Keys−1 with that phase, nearest coordinate1/256, nearest
  weight1/65536 and nearest final byte:3258/3402 exact channel observations.
  All144 remaining errors are exactly1; they remain failures of this exact model.

Those quantization choices rank best among the tested candidates; they do not
prove Windows uses those exact fixed-point widths. Multiple profiles can tie.
Opaque interiors omit alpha-edge behavior and cannot identify every stage.

`analyze-high-quality-alpha.py` uses the ordinary8×8 varied/opaque source metadata
for integer8→16 placement. It evaluates every source tap (all8 rows/columns),
including integrated cubic support out to2.5. It separately enumerates source
association rounding, horizontal/vertical first pass, intermediate rounding and
0…255 clipping, final rounding/clamp to alpha, and unassociation rounding.

HQ6's best tested candidate matches121/128 exact interior pixels (opaque64/64,
varied-alpha57/64), with8 total channel error. HQ7 remains unresolved: after additionally clamping intermediate RGB to
intermediate alpha, the best tested pipeline matches20/128 pixels with302 total
channel error. Opaque maximum RGB error is2 (alpha0); varied-alpha maximum RGB
error is6 (alpha2). Source-association precision remains relevant. Keys−1 ranks best among the tested cubic parameters. Neither swapped pass
order nor intermediate byte clipping alone resolves that pipeline. These are
explicit model mismatches, not evidence for widening tolerances.

No candidate is claimed exact for full ordinary images, shrinking borders,
affine footprint selection, effects, compositing, or variable-alpha edges.
The frozen corpus permits further independent fits without another VM capture.

`analyze-high-quality-alpha-outliers.py` replays the actual best profile and
records every signed RGBA error. It independently decodes the compressed PNG
inside both ordinary EMF image objects (plain Python/zlib, no renderer); all64
opaque and64 varied-alpha PNG pixels equal recorded GetPixel source metadata.
The current ordinary fit uses full analytic coefficients with no fixed-weight
quantization or normalization. Source premultiplication precedes weighted passes.
Kernel-strip quantization searches are separate from this ordinary pipeline.
The worst current opaque sample is(9,10), green132 predicted vs130 observed.
The worst alpha sample is(15,10), predicted(105,150,120,68) versus observed
(110,156,121,67). These remaining errors are retained without tolerance changes.

## Associated-RGBA contract clarification

Straight-RGBA exact-fit counts above describe the mathematical model, not the
existing Core comparison contract. That contract compares associated RGB
`(straightRGB * A + 127) // 255`, plus direct alpha, with its existing bound2.
`analyze-high-quality-associated-errors.py` records both spaces explicitly.

The production-requested candidate (integrated Keys−1, nearest16-bit weights,
no normalization, nearest source association, horizontal float intermediate
clamped to intermediate alpha, nearest final byte, floor unassociation) stays
within the unchanged associated bound2 for all128 tested ordinary interior
pixels. Opaque maxima areRGBA(2,1,1,0), alpha maxima(2,2,2,2). The unquantized
candidate and the best straight-error14-bit-floor candidate also stay within2.
This establishes only these128 interiors, not full-image or all480 conformance.
The larger straight-space residual6 is amplified by unassociation at low alpha.

`analyze-high-quality-fixed-pipeline.py` additionally tests4752 finite coefficient
and stage profiles, including8/10/12/14/16-bit rounding and full-support sum
normalization. The best straight-error profile improves20→25 exact pixels and
302→284 total channel error but does not establish a unique Windows fixed-point
width. Additional source/intermediate association cycles did not improve the
best retained profile. They remain explicit candidate fits, not fixture pixels.

Constant-color controls preserve(67,139,211) on HQ6's opaque samples. HQ7's
interiors preserve that value, but edge pixels with alpha255 can brighten to
(78,161,244), and16→4 shrinking includes(78,162,245). Renormalizing only finite
in-bounds source taps would erase this observed edge behavior and is therefore
unsupported. Full-support coefficient quantization normalization is a separate
candidate operation and does not resolve general image geometry.

## Full integer-edge and Picture follow-up

`analyze-high-quality-integer-edges.py` expands to all256 painted pixels of each
ordinary opaque/alpha integer case (512 total). A normalized full-support16-bit
nearest candidate remains within associated2 against natural playback. This is
not normalization of only finite in-bounds source taps.

`analyze-high-quality-integer-picture.py` separately applies the frozen last
Picture consumer: independent IEEE binary32-down position arithmetic verifies
that its32×24 positions quantize to identity on the2048 phase grid. It therefore
retains association and fixed16-bit reciprocal unassociation even when geometric
sampling is identity. Natural unassociation is independently tested as fixed,
mathematical floor, or nearest. Across all1024 consumer/pixel combinations, the
best tested model still reaches associated3 in Picture, despite natural2.
Intermediate/final floor does not repair that globally. This remains a real
model mismatch under the unchanged bound2, not a reason to alter the bound.

`analyze-high-quality-distance-lut-{calibration,picture}.py` tests generic tap
absolute-distance lookup alternatives (floor, ceil, nearest, bin midpoint;
bins16/32/64/128/256), including full-support normalization. Calibration also
separates raw source distance from distance normalized by shrinking scale.
None improves the best analytic profile across calibration or repairs the full
integer Picture residual. Endpoint quantization cannot change integer8→16 tap
distances because those distances are already multiples of0.5; midpoint lookup
was tested as a separate generic candidate and was not selected.

## Geometry isolation follow-up

`analyze-affine-mode-equality.py` confirms raw2 equals raw4 across every affine
and minify-affine atlas/pixel-offset/consumer pair; HQ6 andHQ7 differ from both
and from each other in all these pairs. They cannot be aliased to bicubic from
these native bytes.

`analyze-high-quality-affine-footprints.py` decodes actual DrawImagePoints and
world transforms. It deliberately uses only the native nonzero-alpha painted
mask for arithmetic isolation, without proving geometry admission. Candidate
inverse-row, inverse-column, reciprocal-axis, reciprocal-diagonal, determinant
and unit footprints all fail affine HQ6/7. The separate unclamped analysis finds
allowing norms below1 makes enlargement worse. Scalar footprint selection alone
does not explain the native affine behavior.

Fractional crop source-origin fitting keeps raw sx/sy as its best choice for all
eight opaque/alpha ×pixel0/4 ×HQ6/7 inputs. HQ6 stays within associated1 (opaque
p0 is exact), HQ7 within2 except one alpha/p0 sample at3. No source-origin
floor/ceil/snap correction is supported. This isolated model uses ordinary
inverse mapping; production's rounded horizontal start-phase handling must still
respect the original destination origin and serialized fractional source rect.

## Separate opacity/RGB rounding follow-up

`analyze-high-quality-split-alpha-rounding.py` derives the ideal Keys−1 tap
integrals as exact Fractions, with continuity/center assertions. It tests2880
profiles: ideal/14/16-bit coefficients, normalization, both pass orders,
independent middle RGB/alpha float/floor/nearest rules, independent final
RGB/alpha floor/nearest rules, and separate middle/final cap-before/after
quantization. Fixed unassociation and the known Picture copy remain unchanged.
Only1e−9 numerical epsilon at exact floor/half ties is used; no color bias is
introduced. Every profile compares all1024 natural/Picture ordinary integer
samples in the existing associated-RGBA space.

No profile stays within2 globally. The best maximum/outside-count candidate uses
horizontal RGB-float/alpha-floor middle, cap before quantization, nearest final
RGB/alpha with cap before quantization, and normalized14-bit-floor weights.
It reaches natural maximum2 throughout but Picture maximum3 in12 samples
(8 opaque,4 alpha). Its corner alpha221 is closer to observed220 than the
float-alpha candidate's222, without establishing the actual complete pipeline.
The JSON preserves all bounds, channel splits, corner readbacks and outliers.
