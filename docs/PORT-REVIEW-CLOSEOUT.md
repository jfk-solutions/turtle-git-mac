# Bounded port review and local delivery — November 28, 2026

This development record reviews source `a4ff95ec32ad8e7d1c618c81db7daee89c754be6`
against pinned TortoiseGit `7338078f8ddd924b8cddee35f512f2286072136d`.
It preserves the distinction between a pending inventory entry, an actual
implementation difference and unverified physical or release behavior. It is
not a complete source/dialog audit or a declaration that the port is finished.

## Pending resource inventory

The separate [bounded resource review](PENDING-RESOURCE-REVIEW.md) records the
pending inventory and the explicit Windows crash-service differences. Its
resource-specific evidence is kept separate from CI and candidate packaging.

## Hosted recovery evidence

Matching-source [run 46069911765](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46069911765)
recorded **SUCCESS** for Rebase source forms/connected workflows, step 201 of
job `140746248409`, from **2026-11-27 22:26:17 to 22:42:18 UTC**.
The [Rebase recovery record](qa/hosted-rebase-add-cohort-recovery-2026-11-27.json)
retains the prior timeout, cumulative-budget diagnosis, unchanged per-process/
wait budgets and complete cohort coverage. The History lane recorded **SUCCESS**
at **2026-11-27 23:14:36 UTC**; the
[Log recovery record](qa/hosted-log-operands-recovery-2026-11-27.json) retains that
separate hosted result alongside earlier focused evidence.

Actual GitHub job metadata records these results for the completed preceding-source
run (completion times below are GitHub `completed_at`, not watcher polling times;
all times UTC):

| Lane / job | Result | Actual completion or status |
| --- | --- | --- |
| Core / `140746248393` | Success | November 27, 23:51:18 |
| Commit/repository / `140746248414` | Success | November 27, 23:53:54 |
| History / `140746248429` | Success | November 27, 23:14:36 |
| Images / `140746248432` | Success, including steps 169/170/426/435/436 | November 28, 00:48:17 |
| Settings/Finder / `140746248379` | Success | November 28, 00:59:36 |
| Replay / `140746248409` | Success | November 28, 00:59:19 |
| Editors / `140746248418` | Cancelled | November 27, 23:14:40 to November 28, 01:16:32 |
| Distribution / `140746248441` | Failure in step 453 | November 28, 03:10:21 |

The SVN runtime producer completed successfully on November 27 at 21:28:50 UTC.

Editors had a step 142 external Unicode/CaseConvert download timeout and the
step 305 creation-picker assertion. Its later Rebase conflict receiver was
interrupted after approximately 141 seconds, below its 300 second budget. Available
metadata does not identify the cancellation initiator; unexecuted or interrupted
steps remain unverified. This must not be reported as a complete hosted pass.

Subsequent local repairs preserve the original behavioral oracles:

- `9a380900e96f80c4645187334e3cce41aff057e4` adds bounded retry to the shared
  Unicode source download. Fifteen helper tests and both full source oracles
  passed; see the [download recovery record](qa/hosted-unicode-source-download-recovery-2026-11-28.json).
- `5b5bfbc0dff196539b0c5ba103e18a78deb49003` changes only the picker fixture's
  native publication admission. Exact ancestry/hash/graph/single-selection
  assertions remain independent. Creation pickers passed with both Git engines
  in 48.174 seconds, and all owned PIDs were independently absent; see the
  [picker/cancellation record](qa/hosted-editor-picker-and-cancellation-2026-11-28.json).

The [bundled Git recovery record](qa/hosted-bundled-git-submodule-recovery-2026-11-28.json)
records the final Distribution outcome and a further test-invocation correction.
The unsigned universal App Store candidate build/audit passed. Complete native
receivers also passed with system Git, Git 2.37.1 and Git 2.39.5. The fourth,
Store-bundled Git receiver failed at `submodule add`: the test resolved the
logical runtime symlink before handing it to the production environment resolver.
The correction retains that logical path, matching the application, and adds
relocation/helper-path checks before the existing submodule semantic assertions.
Its focused validation and signed-helper execution-context limits are retained
in that record.

The preceding run finished with overall conclusion **cancelled** (GitHub
`updated_at` November 28, 03:10:26); its aggregate all-lanes gate failed as expected
from the cancelled Editors lane and failed Distribution lane. These corrections
change neither application source nor control mappings. **Complete hosted
acceptance of the corrected source remains required.** The six successful lanes
and three full native engine passes retain their exact `a4ff95ec` scope.
No physical Finder, VoiceOver or signed UI result is inferred.

### Corrected-source CI checkpoint

[Run 46102350018](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46102350018)
checks source `b47832bef7d4fd83291ebc964185982a34ff482a`. GitHub records complete
successful lanes at these actual November 28 UTC completion times: History
04:56:07, Core 05:29:47, Settings/Finder 06:26:49, Commit/repository 06:38:48,
Replay/transport 07:05:09 and Images/documents 07:12:32. Distribution is still
running at this checkpoint.

Editors completed with one failed case, `history-workflows`, in reference group
6; the other eleven groups passed, including the repaired creation pickers.
The [History reuse recovery record](qa/hosted-history-reuse-admission-recovery-2026-11-28.json)
preserves the exact assertion, source evidence and verification limits. The
fixture treated `!busy` as sufficient for child reuse, although the production
contract also requires independent metadata and other owned work to settle.
The hosted assertion did not record which specific guard prevented reuse.

The correction waits for the exact native publication and reusable owner before
repeat dispatch, preserves the original scope/grant/count/lifecycle oracles and
20-second budget, and verifies the actual presented controller identity. Its
focused cohort passed with system and bundled Git in 90.907 seconds using the
unchanged cached Debug app. Sixteen failure-collector tests, 58 workflow tests
and the exact workflow inventory checker passed. Related CI changes publish a
bounded redacted report immediately after this group and retain native failure
messages buried between passing output. Application/configuration source is
unchanged. These local results do not replace a complete corrected-source CI
pass or signed/physical acceptance.

### November 29 native UI recovery

The preceding `b47832be` run subsequently passed Distribution, including all
four Git-engine recovery receivers. Its only failed validation lane was the
History fixture corrected by `b7ff8cc4`.

[Run 46121029035](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46121029035)
for `b7ff8cc4` passed Core, Settings/Finder, Images/documents and Distribution.
The prior History reuse and creation-picker cases passed. Five other native
cases failed: staging layout, Add/Revert checkbox publication, Blame divider
restore, primary integration command admission and libgit2 export-panel cleanup.
An early artifact upload also timed out after its existing five retries; later
middle/final reports uploaded successfully. That service incident does not
justify weakening the upload or validation gates.

The [native UI recovery record](qa/hosted-native-ui-publication-recovery-2026-11-29.json)
retains the complete failure evidence, implementation and local results. It
includes a product correction: native split controllers now preserve the GUI
staging divider positions across content updates while retaining native dragging
and legitimate resizing. The other four corrections admit actual native state
or retire exact owned panels; their original behavioral assertions and wait
budgets remain.

One universal Debug build and one sequential five-family native cohort passed.
System and bundled Git were used for staging, Add/Revert, Blame and primary
integration; the libgit2 panel check used the failing hosted system-Git invocation.
The cohort took 102.081 seconds, with all listed compiler/receiver processes
reaped and independently absent. Existing localization resources also checked
successfully. Complete corrected-source hosted CI and a matching signed local
candidate remain separate gates. Partially rendered offscreen bitmap captures
are not a visual acceptance result or replacement manual screenshots.

### November 30 GUI table ownership recovery

Corrected-source [run 46318260813](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46318260813)
for `789cb1822597878d857cd331e4b0d54af51007a3` passed the complete
History/References lane and the Core integration-test step. The preceding
Add/Revert, staging geometry, libgit2 panel and grouped reference/Blame repairs
passed their hosted checks. Replay was cancelled during active compilation;
its available terminal log establishes no compiler failure, timeout or
cancellation initiator. GitHub rejected a targeted job retry while the overall
workflow was still active. Neither cancellation nor a local pass establishes
complete hosted acceptance.

A new failure occurred in the accepted status-comparison operand check,
step 294 of the Commit/Repository lane. Two live log fetches returned the same
stale prefix preceding that step, so its exact hosted assertion was initially
unavailable. The final job log subsequently confirmed the identical
`Actual GUI native selection unavailable` error, after seven system-Git cohorts
passed; no other step failed in that lane. One source/module-bound local reproduction failed at the GUI native
selection boundary after seven system-Git cohorts passed; remaining cohorts
were unreached. A subsequent diagnostic-only GUI run established that both
staged and unstaged probes had registered the same empty native table, while
the separate seven-row table was unregistered. Pending Git work and staging
receipt replacement did not explain that captured state. The diagnostic's first
compile failure and subsequent corrected run remain separate evidence.

The repair marks each independent staging hosting pane before native children
mount. Only the GUI list probes opt in: cached, ancestor and geometry discovery
must stay within the nearest marked pane, and zero or ambiguous candidate tables
must defer. Reparenting detaches the old probe's associations without retiring
its mount/layout observers; a retired scoped probe exposes no actionable table.
Native split frames, resizing and divider delegates retain the previous repair.
The existing staging and operand fixtures retain their behavioral assertions
and budgets and additionally require distinct, current native pane ownership.
The staging cohort also checks missing/ambiguous boundaries, replacement,
reparenting and retirement using private native views.

The grouped matching-input Debug/native checkpoint is in progress. Its final
result and scope must be recorded before this repair is committed. No full Core
suite, image development or unrelated UI cohort is part of this repair.

## Signed local candidate 62

Candidate **0.1.0 (62)** remains immutable at source `789cb1822597878d857cd331e4b0d54af51007a3`.
One universal Apple Development-signed build, strict static seal/resource audit,
one fresh signed local-tools phase and a complete copied/extracted ZIP inventory
and seal roundtrip passed. Its app ZIP SHA-256 is
`55516ec9f667bf4283a710d4ae400b7d249c8f1c2ec2d2a3b8b0d811a97c0503`.
The package includes the exact corresponding-source archive and reconstruction
material; it does not imply hosted or physical UI/Finder acceptance.

The newly reproduced GUI table-ownership defect also affects this candidate's
source. Installation is held; a later matching corrected-source candidate is
required. Nothing was installed or published, and the installed owner build 60
and immutable candidate 61 remain unchanged.

The [GUI table ownership recovery record](qa/hosted-gui-table-ownership-recovery-2026-11-30.json)
retains the local failure and diagnostic evidence. Both GUI pane probes had
registered the same empty native table, while the filled staged table had
neither. GUI probes now require the nearest marked hosting pane and exactly
one table within it. Missing, ambiguous, reparented and retired associations
cannot fall back to a sibling pane. Existing split geometry and unmarked list
consumers retain their prior behavior.

One universal Debug build succeeded. Its original wrapper exit 1 is retained:
scoped application unregister requests returned `-10814`; a separate read-only
LaunchServices inventory and PlugInKit observation verified candidate absence
and unchanged installed selection. The native cohort had not started, so only
that unexecuted checkpoint resumed, without another build. The complete
nine-cohort accepted-operand family and GUI staging family then passed with
both Git engines in 102.030 seconds. Original semantic, byte-preservation,
cleanup and geometry assertions remain. Exact Debug dylib/object inputs, not
only the stable launch stub, bind this evidence. No Core suite was repeated.

Signed local candidate 62 was built and packaged from exact `789cb182`, with
successful strict static, local-tools and archive roundtrip checks. It remains
immutable, and its installation is held because this new GUI ownership defect
also affects that product source. Its package checks do not establish complete
workflow acceptance. A corrected signed candidate and complete corrected-source
CI are separate outstanding gates.

### November 30 compiler preparation and conflict readiness

[Run 46332607612](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46332607612)
for exact `48d15521` completed with six successful validation lanes: Core,
History/References, Replay/transport, Editors, Settings/Finder and Images/documents.
The GUI ownership regression passed. Two failures remain precisely recorded in
[the compiler/conflict recovery record](qa/hosted-compiler-and-conflict-readiness-recovery-2026-11-30.json).

The conflict-identity fixture counted its three native editors before SwiftUI
published them. System Git passed; bundled Git failed the exact count assertion,
without recording the observed count. Its existing gutter wait now reacquires
the current owner's native editors before the unchanged independent glyph and
ruler assertions. Per-engine environments are private and default windows/sheets
are hidden/offscreen; the deliberate capture option remains separate.

Distribution's unsigned universal Store build passed. Its final native replay
step failed during the single cold compiler command, before any of the four
Git engines launched. The large source-preserving partitioned fixture now has
an explicit bounded 600-second preparation limit; other compilation/linking
limits and the independent three-hour semantic receiver bound are unchanged.
Complete-output cache publication, all engines and all assertions remain.
Owned compiler timeout samples and workload/timing diagnostics are bounded;
post-SIGKILL drainage must be verified rather than assumed. A later runner
orphan cannot be attributed to that compiler from the available evidence.

One grouped checkpoint passed: 21 receiver contracts, four driver contracts,
the full conflict family with both Git engines and the complete ten-partition
compile-only receiver. The checkpoint took 74.616 seconds. The local native
compiler target is arm64; this does not establish a new hosted Intel pass or
execute the four-engine semantic family. No application build, full Core suite
or unrelated native cohort was repeated. All recorded owned PIDs were absent.

Application/Finder/Core/configuration and runtime reconstruction recipes are
unchanged. Immutable signed candidate 63 remains bound to exact `48d15521`;
these fixture/driver repairs do not require rebuilding or relabeling its app.
Complete corrected-source hosted CI and the owner's local testing remain
separate gates. Nothing was installed or published.

## Signed local candidate 61

The [candidate summary](qa/hosted-signed61-local-candidate-2026-11-28.json) binds
version **0.1.0 (61)** to source `a4ff95ec32ad8e7d1c618c81db7daee89c754be6`,
input `e86798d1768c50841c68c6ac2a4b6b2c3a4ba17660b93c3565c3850469506b62`
and main executable `920576c23e04d1d48c37855917a9c07bb164a885b66860297561c99196c39a6a`.
Candidate 61 remains immutable at exact `a4ff95ec`; it is not relabeled as either later
CI repair commit. The Apple Development-signed universal package is
`build/local-testing/TurtleGit-for-Mac-0.1.0-build61-signed`.

One actual Xcode build succeeded. The original wrapper exit **1** remains recorded:
its candidate-registration cleanup classification was resolved separately in the
immutable `signed61-final-cleanup-resolution-2026-11-27.json` receipt
(SHA-256 `adb6dc438adb81b0d8e9ea300892b33153747083bcdaa5b7fff7a642c20e557d`),
without another build or changing the original receipt. Strict seals/resources,
one fresh **local-tools** phase, complete copied/extracted app inventories and
exact corresponding-source archive verification passed. The app ZIP SHA-256 is
`f5bd68b94616342ea5fb3edd1072119b213c19e6b07241959fb4841fbc3696ef`.

No candidate 61 installation, physical UI/Finder/SSH acceptance, public upload,
notarization or Store submission is claimed. Image build 56 and SSH build 57 evidence
remains historical with its measured component limits; it is not fresh build 61 execution.
The installed owner-testing build 60 and its rollback are separate artifacts.

## Documentation and release boundaries

README, homepage and Getting Started already include real native screenshots;
Getting Started has 16 existing referenced images. The Notes guide already has
light/dark editor captures, and its stale manual-plan note is corrected here.
Other unillustrated guides are illustration opportunities rather than proof of
missing Git functionality. No current screenshot was regenerated by this batch.

Later public distribution still needs owner approval, channel-specific signing/
archive and account details, final listing/screenshots/privacy answers and
license/Store-terms clearance. The saved seller/contact and provisional paid
price are preparation preferences, not authorization to submit or publish.
The original user journeys still require their exact-build owner acceptance;
see the [local checklist](LOCAL-TESTING-CHECKLIST.md). Missing mapping evidence,
Windows platform differences and incomplete physical verification must not be
presented as a newly invented feature backlog or a feature percentage.

## Hosted ownership and status-icon recovery, 30 November

This batch follows `66baadad` with the related changes described below. Run `46366841911`
has three failed steps covering four receiver cases/families: Sync/replay primary
activation (275), optional libgit2 ownership (246), and the grouped Rebase file-menu
and Finder publication cases (305). The verified artifact and actual per-case
outcomes are recorded in
[the recovery receipt](qa/hosted-status-icons-and-owned-cohorts-recovery-2026-11-30.json).
Status recovery previously passed six local processes across both Git engines.
The libgit2 fixture retains real native Cancel and its injected accepted-writer
seam; it does not claim an automated physical Save-panel OK. Finder verification
retains combined publication receipts and their actual ownership.

The original full Rebase menu receiver passed locally in 228.570 seconds, with
the review tail reaching Abort at 92.715 seconds before an independent mutation
repository. Review and full mutations now run as two owned receivers under the
same case ID, each with its original 300-second deadline. All 92 original oracle
lines remain intact, with explicit sheet/window/worker boundary drains. The
second receiver includes flags and both Revert policies; it does not use the old
partial Add/Ignore/Delete shortcut. This structural separation does not prove
the cause of the original hosted timeout.

The user's icon request centers seven standalone status icons while preserving
their original artwork. Legacy ICO decoding uses the actual AND mask, including
the pinned Win10 Added frames: 33, 125 and 245 opaque pixels at 16, 32 and 48 pixels.
Their top-left source bounds are respectively `[1,8,8,15)`, `[1,16,16,31)` and
`[1,26,22,47)`. The independent source-bit/color receipts listed in the recovery
receipt distinguish standalone centering from Finder's raw overlay anchor and
retain source colors and HiDPI representations. No art files, UI labels or
WMF/EMF implementation changed; the old opaque 32-pixel black box is not treated
as correct source imagery.

All six focused icon Core tests passed in 52.553 seconds. The one Debug app
build returned **0** in 396.803 seconds; its original nonzero registration-cleanup
wrapper remains recorded. A targeted sibling Debug cache registration cleanup
resolved that boundary without rebuilding or changing the installed Finder
registration. Native icon capture passed in 33.883 seconds and all three owned
processes were absent. These captures precede the later text-alignment follow-up.

The first partitioned Rebase compilation failed in 9.135 seconds. After the
affected fixture repair, review and full mutations passed under the original
case in **223.109 seconds** with system Git. All three logged compiler/receiver
PIDs were absent; the Core check, app build and icon capture were not repeated.
The earlier four-family local passes and exact twelve-input snapshot retain their
original source scope. The recovery receipt links the original failures,
registration resolution and affected-only successful recheck.

Hosted source `66baadad` is now terminal: **five validation lanes succeeded,
three failed**, the SVN producer succeeded and the aggregate failed. Distribution
step **455 succeeded** with the complete existing receiver for system Git,
Git **2.37.1**, Git **2.39.5** and the unsigned AppStore-bundled Git. The cold
11-input fixture compilation completed in 278.101 seconds within its scoped
600-second preparation budget. Every engine emitted the aggregate Cherry
Pick/replay PASS and its owned receiver reaping receipt. Git 2.37.1 retained its
two advertised-feature skips for unavailable `update-refs`; this is not a claim
that those unsupported-version checks ran. The bounded terminal evidence is
`build/qa/ci-66baadad-distribution-terminal-receipt-2026-11-30.json` (log SHA-256
`4de146586b004fc9cc3c7230328903b51501f3267d908cca6b2a612bde049079`).
This successful source66 lane does not certify the later repair and text-alignment source or
clear the three failed lanes.

The user's additional request to center **text** alongside icons now has its
separate [scoped checkpoint](qa/hosted-status-icons-and-owned-cohorts-recovery-2026-11-30.json).
Nine related native product files use intrinsic label heights and centered row
alignment. The affected universal Debug build returned **0** in **190.882 seconds**;
all three owned app/cache registrations were absent afterward and existing Finder
extension registration lines, including installed build 60, were unchanged.
Native capture passed in **8.104 seconds**; compiler PIDs 65670/65709 and receiver
65825 were reaped and absent.

Four actual ConflictReport captures cover light/dark appearance at default
13-point text with 24-point rows and 18-point text with 25-point rows. Root
visually reviewed all four original captures and found text/icon centering
acceptable. Native geometry assertions place every column drawing rectangle
within **0.5 points** of the row center while retaining intrinsic text height,
original glyphs and the icon/text gap. This is acceptance of the actual captured
report and shared source behavior, not physical verification of all nine affected
screens. The prior icon Core source/test inputs and partitioned Rebase pass remain
unchanged; no Core or other Git semantic cohort was repeated for this AppKit-only
follow-up. The exact source hashes, logs and process/registration receipts are in
`build/qa/status-text-family-checkpoint-2026-11-30.json`.

Final root review/reconciliation and complete matching-source hosted acceptance
remain separate from these scoped local passes. Candidate 63 remains immutable
at `48d15521`, held and not installed; candidate 64 has not been built. Installed
owner build 60 remains untouched. Nothing was published, notarized or submitted
to the Store.


## Native report-cell fixture follow-up, 30 November

Seven native fixture lookups across six cases now obtain the original text field
from its report cell. The existing text, tooltip, font, accessibility, grouping,
sort, selection and operation assertions remain unchanged. Automatic LFS windows
and their sheets are offscreen; explicit compositor captures retain their normal
placement. This is a fixture adaptation, with no production-code change.

One grouped system-Git checkpoint passed all six affected cases: Add, changed-file
Log, Worktree, LFS interaction, Add/Resolve progress and Log file context. Every
logged owned process was absent afterward. The previously built Debug product
was reused; neither the app build nor Core checks were repeated. The exact
fixture inputs, durations and limits are in [the follow-up receipt](qa/hosted-label-cell-fixture-adapters-2026-11-30.json).

Candidate **64** was separately built once from `ab2a333c` with Apple Development
signing, passed its static audit and one signed local-tools phase, and was
packaged with matching source, notices and checksums. It is installed with a
verified build60 rollback. The owner app was already closed: no user session was
quit, and the app was not reopened. Owner acceptance remains pending.

Run `46424159081` was cancelled after the stale fixture lookups were identified.
Its early artifact `15383118245` confirms step110's “Add native source Action cell
missing” and step113's “Header descending sort or selected identity”. Both occurred
with system Git; the corresponding bundled cases were not reached. The repaired
field access supplies the original labels to these unchanged assertions. All eight
validation jobs were cancelled, while SVN succeeded and the aggregate failed.
The new fixture-source run remains the complete hosted-CI acceptance gate. Candidate64 production sources and the corresponding Debug sources match
the frozen `ab2a333c` product inputs exactly; fixture changes do not establish
physical Finder acceptance, complete dialog parity or shipping-binary equivalence.

## Reference ownership and complete font lines, 30 November

Run `46431852994`, source `7b9763bb`, reached two actual History failures.
[The recovery record](qa/hosted-reference-font-recovery-2026-11-30.json) links
verified artifacts and preserves their different diagnoses. Step 262 passed
system-Git filters, then the bundled-Git filters receiver aborted with Swift's
`_ContiguousArrayStorage` deinitialization/retain-count diagnostic. Compilation
passed; this was not a timeout. Its precise deinit source and cause remain
**unproven**. A later private bundled diagnostic passed every original phase
before the ownership correction, so that pass neither reproduces the hosted
failure nor proves a fix. Earlier diagnostic-wrapper and inherited Swift-runtime
setup failures remain recorded separately from product behavior.

The reference fixture's generic cleanup incorrectly treated
`isReleasedWhenClosed == false` as proof of ownership, including a real framework
`TUINSWindow`. Cleanup now closes recognized controllers once, clears the tracked
registry before callbacks, and detaches/hides framework auxiliaries without
sending generic close/endEditing. The original 30-second actual owner, counter,
sheet and visibility drain stays authoritative. A regression probe requires
known controller callbacks exactly once and **zero** generic close calls on an
explicit auxiliary/sheet pair; its creator subsequently retires those probe
windows. Original repository-byte assertions follow that probe. This addresses
a demonstrated cleanup-contract defect, not a proven cause of the hosted abort.

Step 352 trapped at the original Add font/row-height assertion. Independent
Menlo at 22pt metrics show intrinsic label height **25** versus a complete font line
of **25.609375**, while the Add row has height 30. The shared helper now reserves
`ceil(ascender - descender)` while retaining actual drawing-rectangle centering.
The original assertion remains, gains measured diagnostics, and is supplemented
by a drawing-center assertion within 0.5 points. No tolerance or deadline was
loosened.

The grouped local checkpoint **passed its scoped acceptance**. The original
Debug app build passed in **136.847 seconds**. The first Reference fixture
compilation failed because the new auxiliary-sheet probe selected an async
`beginSheet` overload; that failed attempt remains preserved. Adding only an
explicit completion handler selected the existing non-async API without changing
any behavioral assertion or deadline. The affected recheck then passed all
**six Reference cases across both Git engines** in **167.350 seconds**, the
**complete font case across both engines** in **42.860 seconds**, and six actual
font/appearance captures in **5.205 seconds**. All logged owned compiler and
receiver PIDs were absent. The Debug build, Core and unrelated semantic cohorts
were not repeated for that fixture repair.

Captures cover light/dark appearance at default 13pt, 18pt and 22pt. Root visually
reviewed the actual default 13pt and 22pt captures in both appearances: text and
icons are centered, and enlarged text is not cropped vertically. Horizontal
ellipsis for long 22pt status text is expected within its fixed-width column.
This does not certify every shared-label caller or reproduce the hosted ARC
abort. Exact source hashes, original failed attempts, log hashes and cleanup
receipts are retained in the recovery record and
`build/qa/reference-font-family-checkpoint-resume1-2026-11-30.json`.

Installed candidate 64 remains unchanged and does not contain the new font-height
source correction. Complete matching-source hosted CI and owner acceptance
remain separate from these private local checks; no public upload, notarization
or Store submission occurred.


## Submodule command admission and native panel ownership — November 30, 2026

The [bounded recovery record](qa/hosted-command-admission-panel-recovery-2026-11-30.json)
retains two further failures from `7b9763bb`, run `46431852994`: Replay step
274's bundled-Git submodule case and Commit step 246's system-Git libgit2 native
case. Both receivers and their compilers were reaped. Neither failure was an
outer receiver timeout.

The Submodule fixture previously treated `!busy` and completed Finder authority
as sufficient admission for another command. The observed refusal came from the
earlier repository-batch guard, rather than the intended active-Sync guard; it
does not prove a controller replacement. The fixture now settles actual command
ownership before each invocation and before authoring the held duplicate-Sync
state. The original already-running refusal remains required, strengthened by
exact same-controller identity. Git effects, scopes, permissions and original
wait budgets remain intact.

The libgit2 native case reached real Cancel completion and injected backend
assertions, then failed its unchanged final drain because a parentless
`SPRoundedWindow` remained visible. Its exact ownership/cause is unproven. The
fixture now separates real native-panel Cancel from injected backend/accepted
writer workflows into two private, sequential receiver modes with one shared
compilation. Each retains its original 300-second deadline and requires complete
window/sheet/worker drainage before its own PASS. No auxiliary is excluded from
the final oracle.

The scoped local checkpoint **passed**: five driver contracts in **4.105 seconds**,
the Submodule case with both Git engines in **72.030 seconds**, and both native-cancel
and backend-prompts modes with system Git in **18.529 seconds** and bundled Git in
**12.985 seconds**. Every recorded owned PID was absent afterward, and both modes
passed the unchanged all-window/no-sheet/counter drain. A preparation failure
before any check is retained separately: the reusable cache lacked the new owned
contract script. The first libgit2 compilation then failed on an optional-view
diagnostic before any receiver launched. Root corrected only that diagnostic's
nil handling; the contracts and Submodule passes were retained without repetition,
and only failed/unreached libgit2 checks resumed. No global auxiliary-window
exemption was added. These local passes do not prove the original
`SPRoundedWindow` ownership/cause or complete hosted acceptance.

The original `7b9763bb` run's Core step 81 (Full Git integration) completed
successfully at **2026-11-30 16:04:39 UTC**; later step 449 was still active at that
observation. This is neither a complete Core-lane nor full-CI pass.

Candidate 65 targets exact preceding source `06bc47f0`, which includes the product
font-height correction and committed reference/font recovery. Its packaging and
delivery are separate records. This new recovery changes only QA code and
documentation, so it requires no application binary update. Complete matching-source
hosted CI, physical/signed acceptance and owner testing remain separate gates.
Candidate 64 remains immutable; no public upload, notarization or Store submission
follows from this work.
