# Affine high-quality sampling remains unresolved

These independent analyses use immutable Windows source metadata and RGBA.
They run no TurtleGit decoder or application. All sixteen affine/minified
opaque/alpha, PixelOffset0/4 and HQ6/7 frames retain their native alpha-positive
pixel masks. Associated RGBA differences are compared with the existing threshold
of two; no reference, threshold or product assertion was changed. A native mask
does not establish geometric admission or transparency outside that mask.

The finite candidate classes did **not** identify a valid common rendering rule:

- `analyze-affine-phase-decomposition.py`: a source-coordinate grid from −.25
  to +.25 in 1/32 steps, plus device/source/world and scanline phase formulas.
  Per-frame fits still leave 8–224 painted pixels outside the threshold. A
  per-frame optimum is a diagnosis, not a permitted filename-based dispatch.
- `analyze-affine-native-intermediate.py`: actual native axis-HQ output as an
  independent first-pass basis, followed by bilinear world reprojection. On
  opaque P0 enlargement, HQ6 still has 148/246 pixels outside the threshold,
  maximum11; HQ7 has 230/246, maximum21.
- `analyze-affine-intermediate-kernels.py`: nearest, bilinear, Catmull–Rom,
  integrated tent and integrated Keys second-pass filters with finite state and
  world-origin phases. The best HQ7 opaque P0 candidate is Catmull–Rom, but still
  has 118/246 pixels outside, maximum6. HQ6 remains outside as above. Native
  first-pass pixels isolate a hypothesis; they are not product expected pixels.
- `analyze-affine-coupled-passes.py`: horizontal-row coupling
  `u_j=u+(c/a)*(v-j)` and vertical-column coupling
  `v_i=v+(b/d)*(u-i)`, with matrix-derived diagonal scales and four common phase
  policies. Both are generally worse than the uncoupled baseline. The best
  aggregate uncoupled policy still has 1,548/2,028 pixels outside, maximum103.
- `analyze-affine-oriented-kernel.py`: nonseparable normalized device projections,
  determinant Jacobian and optional **complete lattice-support** normalization.
  No finite-image-edge normalization occurs. The best aggregate still has
  1,917/2,028 pixels outside, maximum103. Every individual frame remains outside.

Their JSON companions retain all aggregate counts and bounded mismatch examples.
The failed candidates do not disprove every possible two-pass or nonseparable
Windows implementation; they show that these particular general formulas are
insufficient. Further source evidence is needed before a new affine numerical
rule can be claimed. No more offset grids or speculative kernel substitutions
are authorized by this receipt.

This conclusion is separate from the successful axis-phase discriminator,
source-Y ROI observations and pointwise Half preparation origin. Those do not
establish correct HQ6/7 affine output. API HighQuality2 normalizes to recorded7
in this capture; raw2's observed non-axis fallback to raw4 must not be applied
to actual recorded6/7 as an unverified approximation.
