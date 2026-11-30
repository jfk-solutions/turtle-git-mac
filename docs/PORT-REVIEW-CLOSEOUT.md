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
