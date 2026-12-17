# Recorded high-quality bitmap interpolation

This family continues EMF+ image painting for TurtleGit's native comparison,
preview and binary-conflict consumers. It targets valid recorded interpolation
modes HighQuality (2), Bicubic (4), HighQualityBilinear (6) and HighQualityBicubic (7). It is
an implementation batch in progress; no new kernel or consumer pass is claimed.

## Connected playback scope

`patches/metafile-renderer.patch` already captures an immutable interpolation
mode and pixel-offset receipt before preparing each DrawImage or DrawImagePoints
operand. The receipt now retains all four high-quality values at native sampling,
including the final placement of a spatial effect. The effect's source pixels,
logical origin, clip, wrap/clamp attributes and independent geometry coverage
remain distinct from that placement. Existing default/LowQuality/bilinear
spatial-effect placement keeps its earlier measured contract.

`Sources/TurtleGitMetafile/main.swift` maps the raw values to distinct sampler
profiles: `.recordedHigh`, `.bicubic`, `.highQualityBilinear` and
`.highQualityBicubic`. Raw mode 2 is not an alias inferred from an API getter. These
bridge changes connect to the new sampler implementation in
`SpatialImageSampling.swift` and its cubic helper. Numerical and native-consumer
acceptance are still pending. A generic bilinear approximation is not the
high-quality implementation.

## Prepared effect placement and raw mode 2

Actual pointwise-effect results retain their original bitmap dimensions. For
the new high-quality modes at PixelOffsetHalf (raw2/4), a separate prepared
origin of `(0.5,0.5)` shifts sampling, rather than fabricating a ninth pixel row
or column. An internal WeakSet identifies those prepared results; an ordinary
image, ignored effect block, texture or spatial effect cannot acquire this
receipt through that path. Existing modes 0/1/3/5 keep their earlier contracts.
The native bridge accepts the two prepared-origin fields together, requires
exactly positive 0.5 values, and validates both the high-quality interpolation
enum and Half pixel-offset enum. The integer origin of a spatial effect remains
separate. The sampler receives both origins without changing the source image.

Independent ColorMatrix observations distinguish this placement in full RGB,
not just alpha. The raw4 mathematical witness with its measured Catmull–Rom
profile matches all 530 opaque natural-effect pixels exactly across both pixel offsets
and enlargement/shrinking. A duplicate-border ninth row/column and a bilinear
half-pixel private copy fail those comparisons. Varied-alpha RGB normalization,
high-quality rounding, other pointwise operators and arbitrary fractional source
ROIs remain separate numerical limits; these observations do not certify them.

Raw2 retains a distinct dispatch. In the first cohort it equals raw4 on all eight
non-axis-aligned frames, and raw7 on 44 of 60 frames. The remaining axis-aligned
differences involve source-Y buffer bounds. The additive crop witness supports
the enclosing recorded interval `[floor(sy), ceil(sy+sh))`, translated by the
prepared origin when present. Its transposed source controls reject applying
the same clipping to source X, or using source height alone. This is a general
geometry/source-state distinction; the renderer does not dispatch by fixture
names. Exact coefficients, edge coverage and normalization remain subject to
the grouped checkpoint.

Save/Restore and both container forms retain their existing state behavior.
Texture brushes and vector metafile children keep their separate playback
contracts. The final file-backed Picture copy also keeps its own default
interpolation, PixelOffsetHalf and wrap behavior; it must not inherit the last
recorded image mode. Native sampling still returns separate color and coverage
surfaces and uses the existing work, raster and output budgets. This family does
not change original file bytes, conflict-stage selection, helper cancellation
or owned-window retirement.

SetInterpolationMode still requires an empty body and a low-byte value 0–7.
Values 8/255 and malformed record bodies remain conversion failures even after
earlier paint. The former refusal fixtures for valid modes 2/4/6/7 must be classified
separately from invalid records when the complete implementation freezes.

## Independent evidence and pending acceptance

The earlier [interpolation family](METAFILE-IMAGE-INTERPOLATION-PARITY.md) and
[receipt](qa/metafile-interpolation-2026-11-05.json) cover raw modes 0/1/3/5, not these
high-quality profiles. Their original Windows generators and immutable full
natural/Picture RGBA captures are retained in
`qa/metafile-interpolation-reference-2026-11-05/`. They demonstrate why serialized
property behavior and normalized API getters must be measured separately.

The new reference directory,
`qa/metafile-high-quality-reference-2026-11-23/`, retains 480 native API/raw
observations and 36 additive crop-bound observations with original wire records
and complete natural/Picture RGBA. They cover integer/affine placement,
enlargement/shrinking, fractional pixel offsets, opaque/varied alpha, negative
crop/wrap/clamp coordinates, SourceOver/SourceCopy, saved state and ColorMatrix
effects. Earlier failed captures and eight status-only original-input controls
remain recorded separately. The 36-case continuation does not rerender or alter
the original 480 cases. Analysis scripts read immutable Windows bytes and retain
all mismatches; they do not generate expected pixels from TurtleGit.

The existing Windows2022 direct interpolation-identity workflow covers
all API values on selected WMF transfers, but does not establish these serialized
EMF+ kernels or their effects placement.

The Windows capture is complete; product validation remains pending. This
cohort does not independently establish every container sequence, spatial
effect, pointwise operator or arbitrary affine sampling footprint. The grouped
native checkpoint
must connect ordinary and explicit image comparison, Reload/replacement,
historical image handoffs, actual three-stage image conflicts and existing
cancellation/drain behavior with both Git engines. No new build, Core result,
native result, signed distribution result or complete Windows pixel identity is
claimed by this document.

## First product checkpoint and repairs

The November23 first grouped product checkpoint built the universal helper and
ran four focused Core methods. The existing304 complete Windows Picture
references, authored state/affine controls and invalid/malformed-input checks
passed. The new480-case high-quality method failed272 case assertions. This is
an incomplete implementation, not a release acceptance result. The full failure
list and source fingerprints are retained in
[the checkpoint record](qa/metafile-high-quality-first-checkpoint-2026-11-23.json).

The connected repairs retain the same references and associated-RGBA tolerance2:

- Apply pixel offset before splitting the HQ horizontal destination edge into
  integral and fractional parts; snap the derived edge before that split.
  The cohort distinguishes this ordering, but does not distinguish1/256 from
  1/65536 edge precision.
- Form raw Bicubic coordinates from a fresh inverse rounded to Float32 at each
  destination pixel. Do not accumulate the older bilinear downward increments
  before choosing the1/64 cubic phase.
- Preserve the recorded clamp RGB components as associated inputs to the new
  cubic filters. Their alpha cap belongs to the separable filter passes.
- Bound cubic row-cache storage and charge both retained columns and scalar work
  before allocation. Do not require cache hits for affine work accounting.

These repairs have not yet passed the product checkpoint. HQ edge arithmetic,
affine preparation and the grouped native consumer workflows remain open. The
first failure record describes its frozen source, not later repair sources.
