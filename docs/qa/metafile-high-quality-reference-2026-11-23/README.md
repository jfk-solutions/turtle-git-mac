# Independent Windows high-quality interpolation observations

This witness uses native Windows GDI+ only. It does not link TurtleGit, execute
its renderer, derive expected pixels from CoreGraphics, or run app tests. The
existing running ARM64 Windows11 Parallels VM was used without VM configuration,
registry, persistent policy, profile, or GUI application changes. Compiler and
witness execution were synchronous in unique guest Temp directories. Guest
scratch was removed only after per-file SHA256 transfer verification. No Windows
executables, object files or DLL binaries are retained in this folder.

`HighQualityReference.cpp` derives its basic recording/readback utilities from
the independent Nov5 witness; that older folder is unchanged. It uses startup
GDI+ version2, a96-DPI32×24 canvas and separate native Metafile natural and
Bitmap/GetRawFormat Picture consumers. Original straight RGBA readback, including
zero-alpha RGB, remains unchanged. Picture's default interpolation/Half offset
and TileFlipXY outer replay are deliberately distinct from natural playback.

The480 successful recordings comprise:

- 384 ordinary cases: opaque and varied-alpha8×8 atlas, pixel-offset0/4,
 API/raw modes2/4/6/7, and12 scenes. The scenes cover enlargement, quarter/three-
 quarter offset, affine, fractional crop,8→3.25×2.75 shrinking, affine shrinking,
 TileFlipXY/clamp, SourceOver, Save/Restore, and actual ColorMatrixEffect image
 placement enlarged/shrunk. Normal enlargement maps source8×8 to16×16 at4,4.
- 96 calibration cases: opaque16×16 impulse (independent RGB point/vertical/
 horizontal basis), step, and constant-color atlas; pixel-offset0; API/raw
 modes2/4/6/7;24×20 enlargement, quarter/half shifts, and16→4 shrinking.

Native API mode2 reports getter7. This is not proof of a raw2 alias. Each raw
case copies its exact native7 recording and changes only its one interpolation
flag low byte. Raw7 controls change zero bytes; raw2/4/6 change exactly one.
Original EMF records, complete source pixel readback, getter state, direct API
RGBA, and separate natural/Picture RGBA remain retained. `analyze-reference.py`
checks every transferred output hash, raw patch byte provenance and original
input identity, then writes full pixel comparisons and calibration scans to
`pixel-observations.json`. It assumes no cubic coefficient, tap support, phase,
or shrinking arithmetic. Those require independent analysis of these bytes.

Observed raw2 versus raw7 is byte-identical in88/120 natural/Picture images;
32 images differ (2826 pixels total). Natural alone differs in16/60 cases,
including affine/crop and effect placement. Raw4 versus7 and raw6 versus7 differ
in every one of120 natural/Picture comparisons. These are this corpus's measured
results, not a universal equivalence/inequality claim.

`ContinueReference.cpp` separately measures four unchanged preexisting synthetic
`refused-mode-2/4/6/7.emf` inputs and four controls changing only their mode low
byte at offset250 to0. Every original and mode0 control fails natural DrawImage
with GDI+ status9 and Picture GetRawFormat with status2. They have no expected
RGBA. The same failures with mode0 show that interpolation alone does not explain
these synthetic files' native failure. Original/control status observations and
changed offsets remain in `output/original-observations.json`; no file is silently
rewritten into a successful Windows fixture.

## Capture history and provenance limitation

`windows-capture-initial-compile-failure` retains the first failed independent
witness compilation: a status wrapper incorrectly treated ReleaseHDC's void
return as a GDI+ Status. This was fixed before any capture executed.

`windows-capture-initial-original-failure` retains all480 successful capture
bytes and the incomplete native report. The next original-mode2 replay failed
with status9 before final runtime/executable hash ledger generation. Its compiler,
source, failure and output receipts remain immutable. Its guest-to-host transfer
was hash-checked, but its final executable/runtime hash receipt is absent.

The approved continuation did **not** rerender any successful480 case. It copied
those bytes, retained the original incomplete report, and appended only JSON
closing delimiters/count to recover the480-entry inventory. Recovery metadata
records the incomplete report hash. It then measured the eight original/control
statuses. `windows-capture` holds the final transfer ledger and the continuation's
compiler/executable/runtime hashes: these are later observations, never backdated
as hashes of the original480 capture executable or historical runtime. Original
source hash equality is independently checkable. The explicit provenance text
is retained alongside the environment/runtime version receipts.

`guest-continuation.log` records verified transfer and scratch removal.
`guest-cleanup-observation.log` separately observes the continuation Temp directory
absent and no owned compiler/witness process remaining. The initial failure
folders/logs preserve the failures; no successful480 case was recaptured.

The `nativeRoles` in the recovered capture describes a pre-observation harness
plan. Its original-mode2 conflict-base selector cannot provide pixels. The
additive fixture importer must explicitly amend that selector to a successful
native API2 case while retaining this original metadata, rather than fabricate
original-mode2 pixels. Importer/Core/native app checks belong to their respective
batch checkpoints; these references alone claim none of those checks passed.
