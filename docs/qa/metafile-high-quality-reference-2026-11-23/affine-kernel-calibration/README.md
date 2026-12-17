# Independent affine kernel calibration

This additive Windows witness contains 64 original observations on a 64×64
canvas. The opaque source is16×16. Its point impulse at8,8 is accompanied by
independent vertical/horizontal stripe channels, axis/diagonal steps and a
constant-color control. Forty-eight observations cover actual affine and
minified-affine drawing; sixteen provide matching integer axis/edge controls.
Each combination retains native API6/API7 and raw4/raw2 property variants.

The existing Windows11 VM was authoritatively observed running before execution.
`prlctl exec --current-user` ran native ARM64 MSVC and GDI+ startup version2.
`capture-affine-kernel.ps1` used a unique current-user Temp directory, synchronous
compiler/observer processes, and SHA256 verification of every transferred file
before removing that owned guest directory. The sources, compiler/execution
logs, environment/runtime identities and output ledger are retained. EXE/OBJ/DLL
binaries were hashed but not copied. No VM startup or configuration, registry,
credential or unrelated application state was changed.

The capture completed successfully with all64 records and289 output files;
all output hashes were independently verified on the Mac. The complete retained
directory is3,105,128 bytes. Natural and Picture intrinsic dimensions are64×64
for every image. Each API observation retains direct, natural and Picture RGBA;
each raw observation retains its EMF, record JSON and both replay outputs. Each
raw variant changes exactly one interpolation property byte in its API7 seed.
No earlier480-case or36-case capture was rerendered or changed.

`analyze-basis.py` checks hashes, exact property mutation, direct/replay identity,
impulse-product relationships and paired step/impulse fits. Positive impulse
factorization is only a necessary discriminator: a nonlinear transfer or
intermediate clipping can preserve that relation. Fitted widths and coordinate
planes are diagnostics, not a new rendering rule. Individual paired equations
can be underdetermined; their medians must not be treated as an implementation.

The separate [biased continuation](../biased-affine-calibration/README.md) keeps
gray64/peak192 contributions away from black/white clipping and provides the
necessary further discriminator. Both captures remain immutable and distinct.
The earlier failed affine candidate models remain documented; no corrected
product decoder or full native acceptance is claimed here.

`analyze-local-scanline-phase.py` additionally records row/column edge fractions
and six fixed local-phase constructions across the 112 frozen binary/biased
records. Neighbor-row folding explains the selected HQ6 center impulse value,
but does not generalize: on the biased P0 affine HQ6 marginal sample it changes
total error from 837 to 819 while increasing channels outside two from 172 to 193. Other local
endpoint constructions remain worse. The diagnostic therefore does not justify
a scanline phase production rule; the general affine algorithm remains open.
No further VM execution or capture was used for this analysis.
