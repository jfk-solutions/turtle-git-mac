# Gray-biased affine continuation

This is one additive 48-record continuation of the
[64-record calibration](../affine-kernel-calibration/README.md). It retains two
original 16×16 atlases: gray64 with point/stripe or step peaks192. Each is drawn
with affine, minified-affine and integer-axis geometry, PixelOffset0/4 and native
API6/API7 plus raw4/raw2 controls. Canvas64×64, source position, world matrices,
and output/readback procedures match the earlier witness. No previous source,
record, RGBA capture or receipt was rewritten or rerendered.

The exact existing Windows11 VM was freshly observed running. Native ARM64
MSVC/GDI+2 execution used `prlctl exec --current-user` and a unique user Temp
directory. Compilation and capture completed successfully. Every transferred
file matched its guest SHA256 before owned scratch removal; source snapshots,
compiler/runtime identities, hashes and raw wire/direct/natural/Picture output
remain in `windows-capture/`. Executables, object files and system DLLs were not
copied. The capture has48 records and217 output files. See `guest-capture.log`
and `vm-state-before.json`; no VM startup/configuration or credential changes
were required.

`analyze-biased-basis.py` performs read-only native-data comparisons. On stable
constant-color interiors, gray impulse factorization remains within two byte
levels, including signed marginal contributions. HQ6's binary-to-gray linear
reconstruction also stays within two. HQ7 and raw cubic controls show larger
binary/gray step differences, consistent with intermediate clipping or another
nonlinear stage; this evidence does not identify that stage by itself.

`analyze-global-paired.py` jointly fits an affine source-coordinate gain/offset
and one integrated-kernel width to all eligible gray step/impulse pairs. This is
a bounded Gauss–Newton inversion, not a parameter grid. AxisHQ6 controls recover
the known unit width and full inverse exactly at both pixel offsets. The affine
data do not establish the same family with one new constant width: HQ6 retains
biased-byte residuals up to3.86; HQ7's best fits still retain residuals. Sparse or
absent minified interior observations are explicitly recorded as such, not
treated as a pass. These fits cannot justify hardcoded per-case parameters or
an unverified padding/gradient formula.

The sources, exact data and all mismatch counts are retained for deriving the
general Windows algorithm. No TurtleGit sampler was executed, no product test
or expected oracle was imported, and no assertion or tolerance was weakened.
Affine high-quality numerical acceptance remains open.
