# Additive raw HighQuality source-bound observation

`CropBoundsReference.cpp` ran once in the existing Windows 11 VM with native
ARM64 MSVC and GDI+ startup version 2. Its isolated guest Temp directory was
removed after every transferred file matched its guest SHA256. The capture
contains 36 records: three source rectangles, PixelOffset 0/4, opaque/varied-alpha
atlases, and native API7 plus raw2/raw7 variants. No original 480-case input or
capture was rerendered or changed. No TurtleGit renderer or application ran.

The rectangles are `(1.25,.25,5.5,4.25)`, `(1.25,2.25,5.5,4.25)` and the
transpose of the first. The transposed control also transposes the bitmap.
Every destination is the same requested square `(4,4,16,16)`. Actual serialized
destination coordinates include values such as `3.9999990463256836`; the captures
and analysis retain those floats rather than normalizing them to four.

`crop-bounds-capture/` retains source snapshots, compiler/execution logs,
environment/runtime identity, hashes, original EMFs, record JSON and complete
direct/natural/Picture RGBA. Executables, object files and Windows DLLs were not
copied. The transfer contains 165 files and 439,110 bytes. The compiler and
capture both completed successfully. `guest-crop-bounds.log` records verified
transfer and owned guest scratch removal.

## Source-row boundary discriminator

The observations support raw2's vertical filter using the enclosing **recorded**
source-Y interval `[floor(sy), ceil(sy+sh))`. They contradict both an absolute
`ceil(height)` bound and `floor(sy)+ceil(height)` as a general upper bound.

Moving the source rectangle down by two preserves opaque raw2 bottom alpha:
at destination x10, y18/y19 are 243/193 for PixelOffset0 and 221/162 for
PixelOffset4. Raw7 stays 255/255. The high source rectangle also introduces
top-row differences, consistent with a source-row buffer having both bounds.

The decisive transposed/Half wire has sy=.75 and sh=5.5. The enclosing upper
bound is seven; `floor(sy)+ceil(sh)` is six. Opaque raw2 remains 255/255 at the
bottom, consistent with seven. The ideal integrated cubic model with six rows
predicts approximately 192/108 instead. These are distinct native observations,
not an API getter or a named-scene dispatch rule.

The transposed source/rectangle still produces source-Y/destination-row boundary
differences, rather than transposing the low-Y residual into columns. Applying
the same enclosing clipping to source X is contradicted by the captures.

## Numerical limits

`analyze-crop-bounds.py` verifies transferred output hashes and exact 0/1-byte
raw variants before comparing complete native frames. It derives source bounds
and destination placement from the wire. `crop-bounds-analysis.json` retains
every model's mismatch counts and examples. The ideal integrated Keys a=-1
alpha calculation is a discriminator, not an exact Windows implementation.

Across 3,072 painted alpha samples, the enclosing vertical ROI has total
absolute error 1,435, compared with 18,041 for the full bitmap, 90,479 for an
absolute ceil-height bound, 6,092 for relative ceil-height and 16,485 for enclosing
both axes. The best model still differs at 1,065 samples, with maximum alpha
error 19; edge coverage, coefficient quantization and association arithmetic
remain unresolved. No reference tolerance or expected pixels were changed.

This additive cohort contains no effect draw. The original raw2/effect-Half
tail remains a separate preparation-boundary question. The current pointwise
effect adapter keeps the original bitmap dimensions, whereas native Windows
may prepare an enclosing source ROI. Neither that preparation nor exact
arbitrary-geometry raw2 rendering is established by the crop witness alone.
