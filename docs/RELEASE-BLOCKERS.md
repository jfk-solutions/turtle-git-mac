# Local testing and release gates

## Build 75 local candidate — December 2, 2026

Build 75 contains the Build 74 authentication changes and the Finder badge
refresh fix. The Finder extension updates items that it has been asked to badge,
including items seen while the cache is loading. Badge projection can abandon
superseded cache work.

The signed universal build, the unsigned local installer's round-trip and
the corresponding 14,967-file source archive passed verification. The signed
sandbox local-tools probe passed. The focused Finder batch passed 35 Core
tests and a native extension build. The matching source snapshot
`e828b86005fafafd4d533f19712032db8c7930e9` is local. The Build 74 GitHub run
covers the published authentication changes.

The installer checksum is
`9ae5da07539f975eff57cd7967c688b424d67ed3e871f13508a9b081db207c55`.
The matching source archive checksum is
`a0dc2ad8ab8153433ba3bcc5a5d54646c684b5ece5d846334e3a09b6fdd1ccb8`.

The test Mac still runs Build 73. The
[local acceptance checklist](LOCAL-TESTING-CHECKLIST.md) covers the outstanding
signed Clone authentication and physical Finder checks.

## Build 74 installer — December 2, 2026

Build 74 packages commit `8a1081450b3980efa74525637b853fea79dd0025`. The
native Git authentication helper adds standard editing commands for the
username and password fields. It brings a pending prompt forward when
TurtleGit is reactivated during a Git operation. Both field editors accepted
input from a private test pasteboard. The grouped Clone and SVN checks passed
with system and bundled Git. The window order during a real signed Clone
remains to be verified.

The local installer contains the universal Apple Development-signed app and
its Finder and cache components. Package round-trip inventory and signature
verification passed. The bundled Git authentication helper, signed sandbox
local-tools probe and matching 14,967-file source archive passed their checks.
The installer ends with Finder setup instructions in English and German.

Installer SHA-256 `42194a8da7fd93e982b2b37d0bc1cf27978ee284b7353c314650a670f7283fca`.
Matching source archive SHA-256 `f4d72957e6df5b2a93d165c3314618d2e53a188d6bcc469d9c8fdb4b60eba9b2`.

Build 73 remains installed on the test Mac. The
[matching-source GitHub run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46857148066)
passed its SVN runtime producer and the unsigned universal App Store build and
bundle audit. The audited artifact identifies the same source commit. The
remaining GitHub checks and distribution signing are still open.

## Build 73 installer — December 1, 2026

The local test installer `TurtleGit-for-Mac-0.1.0-build73.pkg` contains source
`0580cf7ed6f11043185c7bc830538260b05121f4`. Classic and Git GUI Commit now group Git
reads for ordinary disjoint multi-path selections. The
[Commit performance record](COMMIT-REFRESH-PERFORMANCE.md#multiple-selected-files-and-directories)
records 42 focused Core tests and both native layouts with 24 selected paths.
The source also contains the Sync Stash fixture handoff correction verified
locally with Apple and bundled Git.

The app, Finder extension and cache service are Apple Development-signed and
universal. The unsigned installer targets Applications on macOS 13 or later.
Its final screen shows Finder setup in English and German. Installer recognized
the package, the expanded app matched the signed app's complete inventory, and
its strict signatures verified. The signed sandbox local-tools probe passed.
The attached source archive matches 14,967 tracked blobs.

Installer SHA-256 `b3dce5131999c0f24c2807bf6e4f02f1ece4a556dc40caca5c85f236b873fbdf`.
Matching source archive SHA-256 `a7dd9cf692b6f8d07fdec87927ea5c4a74364a71c8bef4dfc56bfe5a73e4d886`.

Build 73 is installed and was reopened with owner approval. Build 65 is
preserved for rollback. The installed Finder extension preselected the private
test repository in the access panel, enabled the Git command menu after approval
and opened Commit with the expected changed and untracked files. The unchanged
badge appeared after reopening the folder. The modified and untracked badges
were not observed, and Commit from a closed app remains to be verified.
The [local acceptance checklist](LOCAL-TESTING-CHECKLIST.md) covers the owner test.

The [matching-source GitHub run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46738727240)
was retried after GitHub reported that no hosted macOS runner took its first job.
The first attempt did not execute the macOS tests.
The [older Build 70 run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46692867571)
passed the Core, distribution, settings/Finder, history/references, image/document,
and SVN jobs. Its replay fixture and editor compilation failures have focused local
fixes in Build 73 that still require hosted confirmation. The remaining Commit/repository
job on Build 70 was cancelled to admit the Build 73 run, which retains the same tests.

## Build 72 installer — December 1, 2026

The local test installer `TurtleGit-for-Mac-0.1.0-build72.pkg` contains source
`04a0724e4bd5a1a10c071def4fa24a7848c9466f`. This build replaces Build 71 for
local testing. In Build 71, the new transfer gutter could paint over parts of the
comparison window. The fixed version keeps both source panes, the bottom editor
and transfer arrows visible in light and dark appearance.

The grouped native two- and three-way comparison check passed. The new
[manual captures](https://jfk-solutions.github.io/turtle-git-mac/manual/MERGE-TOOL.html)
match the light and dark assets deployed by GitHub Pages. The selected dark
capture is also verified inside the packaged offline help.

The app, Finder extension and cache service are Apple Development-signed
and universal. The unsigned installer targets Applications on macOS 13 or later
and shows Finder setup instructions in English and German after installation.
macOS Installer recognized the package. The expanded app passed strict signature
and complete inventory verification. The signed sandbox local-tools probe
passed using the packaged Core and Git. The source archive was verified against
all 14,967 tracked files.

A follow-up ran the signed App Group, History and Unified Diff probes against
the same Core binary. A private App Group snapshot could be read by the
entitled peer and was denied to the peer without entitlement. History checked
literal references, pinned Browser objects and empty Notes. Unified Diff
checked byte-exact editing and sandboxed save and reload. All six probe
processes and four observed Git/libgit2 helpers exited. The probes did not
register the Finder extension or background service.

Installer SHA-256 `3c56aecc804cab5e4e68a7756bcfbaa9907db1e09b0896841134740db5590e68`.
Matching source archive SHA-256 `4e5f31425c76be1728efe88d72feabbaff76766a8d08af307c5db6dc1fec759b`.

Build 65 remains installed. The [local acceptance checklist](LOCAL-TESTING-CHECKLIST.md)
covers the owner test. The [first hosted run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46727493341)
was superseded while queued. The [corrected macOS run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46732917933)
keeps the Build 72 app, project, runtime configuration and patches at the same
source contents and checks the updated workflow. The packaged source archive
continues to identify the exact Build 72 commit.

## Build 71 installer — December 1, 2026

The local candidate `TurtleGit-for-Mac-0.1.0-build71.pkg` contains the exact
source `20516d7e4ec75cf9e946df739b01194bb2684ac0`. It includes the shared
Changelist menu and name sheet in Commit and Working Tree, and block-transfer
buttons in the lower P4Merge-style comparison editor.

The Apple Development-signed app, Finder extension and cache service are
universal. The unsigned installer targets Applications on macOS 13 or later
and shows Finder setup in English and German on its final screen. macOS
Installer recognized the package. Its expanded app matched the signed app's
complete file inventory and passed strict signature verification. The
signed sandbox local-tools probe passed in a disposable copy using the
packaged Core and Git. The source companion matches all 14,967 tracked blobs.

The installer checksum is
`46988cb087cfc9f74ae9786533ad4638a0bd456725b7e578b603239c0695603f`.
The matching source archive checksum is
`f24e25509f74bb330e783d2ca7510480faddbb72e9562de1901d2f9cae875173`.
Build 72 supersedes this package for local testing. The
[preceding Changelist run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46720023554)
uses an earlier source commit.

## Build 70 installer — December 1, 2026

The local test package was `TurtleGit-for-Mac-0.1.0-build70.pkg`. It
adds the conflict-resolution cancellation fix to Build 69. The app, Finder
extension and cache service use the exact source
`119f584e663c767a46fcdc102004e85d5b6873f3`.

The package targets Applications on macOS 13 or later and includes German and
English Finder setup steps on its final screen. macOS Installer recognized the
unsigned local package, and the extracted Apple Development-signed app passed
strict signature and complete inventory checks. The matching source archive
was verified against all 14,967 tracked files. The package checksum is
`717ad1a8a49c85aadef728752a0bb221798be10ab4816f065c99c1c9f2a70d59`.

Build 65 remains installed. The [local acceptance checklist](LOCAL-TESTING-CHECKLIST.md)
covers the installer, app and Finder acceptance for Build 70. Its
[matching-source GitHub run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46692867571)
passed the SVN runtime producer and the [distribution job](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46692867571/job/142809409019).
The distribution job passed its unsigned universal build and audit, both older
Git runtime builds, and Cherry Pick and Rebase recovery across four Git
executables. The editor job reached the compiler time limit before launching the
fourth reference group. The follow-up gives the hosted compiler smaller
fixture groups and reports compilation and cleanup failures separately.
It preserves all 124 runtime cases and all 134 fixture compile checks.
All 12 cases from the affected group passed locally with Apple Git and
Xcode 27.2 in two groups. Hosted confirmation remains pending.

## Build 69 installer — December 1, 2026

The local `TurtleGit-for-Mac-0.1.0-build69.pkg` contains the Apple
Development-signed universal app from `835a540ca4df7aea38bad470a688b0c7f59e3625`.
The installer itself is unsigned. It targets Applications on macOS 13 or later
and includes German and English Finder setup instructions on its final screen.
The macOS Installer recognized the package, its extracted app passed a strict
signature and complete inventory check, and the matching source archive was
verified. Physical installation and Finder acceptance remain open.

The local full Build 68 Core run executed 3,544 tests, with 3 skipped and 2
failed assertions in one cancelled conflict-resolution test. The follow-up
checks the exact staged path and working result before accepting a cancelled
Git process's zero exit status. All 19 focused conflict tests passed after the
change. The native Save Anyway, cancellation and fresh retry group passed with
Apple Git and bundled Git. This source fix follows the Build 69 package.

## Local candidate — December 1, 2026

Build 68 is packaged for local testing. Its exact source is
`d85622eaee3cf273df1b67e3dff7349f89744abd`. It includes the first-launch
Finder guide, full-width sidebar actions, and the faster Commit read and
initial file preview in both layouts.

| Release item | Verified evidence and what remains |
| --- | --- |
| Local package | The Apple Development-signed app and its Finder and cache peers report version 0.1.0, build 68. The app code occupies both Apple Silicon and Intel slices. The focused signed runtime check, strict signature checks and ZIP extraction/inventory comparison passed. The archive includes first-launch instructions, license and notices. |
| Installed app | Build 65 remains installed. The existing Finder extension selection was observed after packaging. Build 68 still needs installation and the physical [local acceptance check](LOCAL-TESTING-CHECKLIST.md). |
| macOS CI | The [Build 68 source run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46609786784) has started. The [preceding run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46564952911) passed all eight validation lanes, the SVN producer and the aggregate check. Its [unsigned universal distribution audit](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46564952911/artifacts/15472979542) records both architecture slices for all eight code components at source `9f7e4289`. |
| App Store | The [submission draft](APP-STORE-SUBMISSION-DRAFT.md) records the remaining account and signing setup, listing, privacy, and licensing review. A signed Store export and submission follow owner acceptance. |

The local ZIP and its manifest are in
`build/local-testing/TurtleGit-for-Mac-0.1.0-build68-signed`.
The archive SHA-256 is
`61ace85d62717df7b232e1e1c0eb8510f4d7bf83266685eb6c8d43e32dfbf850`.
The matching offline source archive is verified against all 14,967 tracked
files and has SHA-256
`93a19428cc679e72d116fdf1bff8b29ba478a286b572b6f5430aaabd0595ec0c`.
The [Commit measurements](COMMIT-REFRESH-PERFORMANCE.md#initial-load-and-repeated-row-projection)
cover a private Ladybird checkout, and the [Finder setup guide](GETTING-STARTED.md#enable-finder-after-installation)
is live in the public manual.

In the Build 68 source run, GitHub cancelled Core during its integration suite.
The [Settings/Finder job](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46609786784/job/142611846411)
also stopped before its native checks when the Swift 16.4 toolchain crashed
type-checking LFS progress rows. The follow-up simplifies diagnostic line
splitting and keeps filenames intact. The Debug build and native LFS progress
checks passed with both Apple Git and bundled Git on the local Mac. The hosted
compiler and Settings/Finder checks still need the follow-up run.

## Release checkpoint — November 30, 2026

**Build65 is packaged and installed for owner testing, and was left closed.**
Its universal build, static audit, bounded signed local-tools phase and complete
app ZIP and source-archive verification passed. It remains frozen at exact source
`06bc47f020cf0c4cb62eb6d37317ecdab0c2443b`, input
`33d1a81fbf82ef4c3b8fd632f5a5fa5f2efb55b260f8c50774fd8501b9030d4d`,
and includes the product font-height correction. The actual local build/static/
local-tools records remain separate from later package and installation records.

The installation receipt, `build/qa/signed65-installation-2026-11-30.json`
(SHA-256 `89507f4a980c076178edf62f42baf4569073bf972b02a10604cb3d99016de298`),
records atomic exchange, exact installed inventory, strict seals and verified
build64 rollback at
`build/local-testing/TurtleGit-build64-before65-2026-11-30.app`.
The installed `CFBundleVersion` is 65. No app was quit or launched by the installer;
the immutable candidate and package remained unchanged. Owner feedback and
physical acceptance of this exact build remain pending.

The package is
`build/local-testing/TurtleGit-for-Mac-0.1.0-build65-signed`.
Its package receipt SHA-256 is
`946c3a77990a13804088b5cb01d6ab1a781eadf3307b40880639a2c53f5cc7bc`,
and its manifest SHA-256 is
`3f8dbe2cf47d24cc47b2e7c53d34607006fdda42a6ba1620dfa9e3f4087805f4`.
The app ZIP SHA-256 is
`e410f35aeef823d710abd6138e401395e328d7fa6873c8abde95e70230c74436`;
the corresponding exact-source archive SHA-256 is
`0810775d87a3f7b54181bccd574762a96b788aae512d29d67b869a6a1f6a5f1b`.
These are local testing artifacts, not a public binary release or Store submission.

| Release item | Current evidence and next step |
| --- | --- |
| Local test package | Build65 contains the centered original status artwork, centered native file-list text and complete font-line height correction. Its build, static seal/resource checks, one signed local-tools phase and final app/source archive acceptance passed; exact source, notices and checksums accompany the package. Installation is verified, with build64 preserved for rollback. |
| Hosted integration | [macOS run46458326845](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46458326845) targets `22b009af`. Its last verified state was queued; an empty jobs response does not establish a later state. Pages build/deploy for `22b009af` passed separately. Complete matching-source macOS acceptance is not yet established. |
| Preceding hosted failures | Source `7b9763bb`, run `46431852994`, has a successful Core job. History steps 262/352 and Commit/Replay steps 246/274 failed; their bounded local recoveries passed, with original failures retained. Those local passes do not turn the old run green or establish the new hosted result. |
| Owner acceptance | Build65 is installed and left closed. Use the [local checklist](LOCAL-TESTING-CHECKLIST.md) for Commit/staging, Log selection, Finder cold launch, registration, permissions and the corrected rows. Owner feedback and physical acceptance of this exact candidate remain open. |
| Public binary channel | The candidate uses Apple Development signing for local testing. After owner acceptance, prepare the chosen public distribution signing/export channel and its final accepted artifacts. Source and the documentation site are already public; a public binary release has not been published. |
| Later App Store submission | The [submission draft](APP-STORE-SUBMISSION-DRAFT.md) retains the account/profile, listing, privacy, final export/upload and existing GPL/Store-terms gates. The owner requested local testing before Store work. |

The [Reference/font recovery](qa/hosted-reference-font-recovery-2026-11-30.json)
records the typed-controller cleanup correction, unchanged behavioral oracles,
product font-line fix and affected local checks. The
[command-admission/panel recovery](qa/hosted-command-admission-panel-recovery-2026-11-30.json)
retains the later Submodule command-admission and two-mode native-panel checks,
including failed preparation/compiler attempts and exact cleanup scope. Neither
the hosted ARC abort nor the parentless native auxiliary's original ownership
was reproduced/proven merely by these local passes.

The local `build/qa/signed65-qa22-source-binding-2026-11-30.json` compares candidate
source `06bc47f0` with hosted source `22b009af`: all six changed paths are QA code
or documentation, and the 1025 reviewed product components retain exact Git
blobs/modes. Candidate65 remains exact `06bc47f0`; this is not a claim of complete
V3 input-fingerprint equality, because that fingerprint includes all scripts.
The QA-only follow-up does not require another application binary.

The dated history below preserves earlier results and limits. An old “pending”
statement is superseded only by later evidence of the same scope. The [dialog ledger](DIALOG-COVERAGE.md)
remains a coverage record, rather than a feature percentage or whole-port
completion certificate. Broader platform, accessibility, provider and unusual
repository/path limits remain explicit in the remaining-gates table.

## Historical hosted snapshot — November 27, 2026

[Run 45995227210](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/45995227210)
validates app/runtime source `da754caa` and is still running. Pages and SVN passed;
app/Finder compilation and SwiftPM preparation passed in the four initially
active lanes. Commit/repository failed before tests because GitHub's artifact
listing timed out. The single-job retry must wait for the active workflow to
finish; passing lanes will be retained. No full current hosted pass is claimed.

[Build60](qa/signed-consolidation-build60-2026-11-27.json) includes the later
native/editor/Log source repairs and is [installed](qa/signed-consolidation-build60-installation-2026-11-27.json)
for owner testing. Its universal signed build, static/resource checks, bounded
signed local-tools check and complete app ZIP and source-archive verification pass. Build59
is preserved for rollback. No user session was closed, and the app was not
launched during installation. Current owner/physical acceptance and full CI
remain open. No Store submission or public binary publication has occurred.

The dated sections below preserve checkpoint history, including statements
about what earlier builds did not yet include. They are superseded by build60
only for its explicitly included source changes and measured acceptance scope.

## Compare selection and localized lists — November 25, 2026

The [Compare repair](qa/compare-native-selection-recovery-2026-11-25.json) fixes
caret movement to EOF in the direct native presentation path. Both presentation
entries now preserve source selections with current owner/document/generation
guards, while explicit history and navigation retain precedence. One incremental
Debug build and seven affected native cases pass; unchanged runtime kits and
unrelated passing cohorts were retained. This later fix is not in signed59 or
installed59. The separate [F5/external Reload family](MERGE-RELOAD-POSITION-PARITY.md)
is implemented in the later batch; its grouped checks and remaining acceptance
are recorded separately.

[Localized file-list recovery](qa/localized-file-lists-recovery-2026-11-25.json)
passes six German/French/English file/history processes. Each selection command
uses the current localized menu epoch, with original icon/dispatch/count and
semantic placement assertions plus stale-item refusal. The three previously
passing language Settings processes were retained. Full current hosted and
physical acceptance remain separate.

## Handoff, transport and selected-file recovery — November 25, 2026

The [connected native checkpoint](qa/command-handoff-status-merge-recovery-2026-11-25.json)
passes 34 distinct case/engine runs cumulatively across repository handoffs,
transport pickers, Commit/Working Tree/Revert/Add/Resolve activation, comparison
operands and Merge block/navigation/whitespace/one-pane workflows. It repairs
compiler-heavy diagnostics, stale native/menu receipts, obsolete legacy-callback
oracles and serialized/display coordinate assumptions. Typed explicit Compare
plans now go through actual Root delivery; Resolve's separate ancestor aggregate
oracle, all byte/cancellation/ownership assertions and strict stale refusals remain.

One initial group and only affected/unreached repairs were run; passing cohorts
were retained. Cached production objects/frameworks stayed unchanged, with no
app/Core/renderer rebuild or Core suite run. All owned helpers are reaped. Original
failures and limits remain recorded. The later language file-list and Merge General
fixture failures are a separate pending batch, not a full hosted or physical pass.

## Consolidated signed candidate59 — November 25, 2026

[Build59](qa/signed-consolidation-build59-2026-11-25.json) packages frozen
`1ad1d98f`, including the Rebase draft-preservation and Browser root-authority
fixes below. Its single universal signed build, strict static checks, fresh
sandboxed local-tools phase and complete app/source archive round trips pass.
The package is `build/local-testing/TurtleGit-for-Mac-0.1.0-build59-signed`.
The [owner-approved installation](qa/signed59-installed-2026-11-25.json) has
completed: build59 is reopened and build58 is preserved for rollback. No public
publication occurred.

Current `1ad1d98f` Pages deployment passed. Full corrected-source hosted macOS CI
is pending; the older run's Core lane passed but does not include the Browser
correction. The connected native fixture recovery above now passes its recorded
scope; later language and Merge General checks remain underway.
Owner testing, physical Finder/permission acceptance and distribution clearance
remain separate. Historical image56 and SSH57 evidence retains its stated scope;
no new renderer capability, image matrix or permission run was added.

## Browser root authority and General ownership — November 25, 2026

The [connected checkpoint](qa/browser-root-general-recovery-2026-11-25.json)
fixes a real Browser delivery failure when an actor created before its directory
and a later captured actor use different file-URL directory hints for the same
root. Browser actions, exports, providers and promises now share a byte-exact
lexical root check that preserves authority, entry/tree/backend and grant guards.
Different roots, Unicode/case spellings and symlink aliases remain refused.

One Debug build, all20 Browser Core methods and three grouped native cases pass,
including both URL hint orientations and exact filtered outputs/repository bytes.
General's native fixture now gives a fresh window its own model and retains the
old model's permanent-retirement assertions. No full local suite was repeated.
Build59 now includes this correction in the frozen signed package above;
installed58 and renderer kits are unchanged. Full current hosted CI and
physical/signed acceptance remain separate.

## Native Sync drag contract recovery — November 25, 2026

The [Sync drag checkpoint](qa/sync-drag-native-contract-recovery-2026-11-25.json)
passes the six affected or previously unreached case/engine runs. Conflict drags
now exercise the actual native report/pasteboard writer with sorted selection,
exact URL/provider contents, busy/Quit/sheet/tab/close refusals and delivery after
owner close. Historical and independent-grant ownership assertions remain intact.
The hosted timeout waited for a retired SwiftUI probe; no production change or
app/Core rebuild was needed. Earlier passing system incoming/outgoing and Rebase
cohorts were retained. Owned private windows/helpers are closed and drained.
Full hosted and physical Finder acceptance remain separate; no renderer work or
installed58 change was performed.

## History review acceptance recovery — November 25, 2026

The [history checkpoint](qa/history-review-ci-recovery-2026-11-25.json) passes
Log rollup and shared Changed Files comparison with both Git engines. The checks
now follow the pinned exclusion of Graph from the header menu, retain persisted
Graph/Follow behavior, and exercise a real Email header command for icons and
one-use receipts. Finder file-pair checks observe the actual presentation callback
and retained owner, including tool choice, exact repository bytes and close drain.
Nested test windows/sheets stay hidden; private process data sits outside the
repository. An initial cleanup counter-name compile error and only its affected
recheck remain recorded. No app/Core rebuild or installed58 change was needed.

The earlier hosted mixed-Log diagnostic upload failed at GitHub's artifact service
after its native check passed. This infrastructure failure and the native fixture
repairs do not constitute a current complete hosted CI pass or physical Finder/
visual acceptance. No renderer capability or quality matrix was added.

## Post-handoff Rebase and command recovery — November 25, 2026

The [focused recovery checkpoint](qa/rebase-command-ci-recovery-2026-11-25.json)
fixes loss of an unsaved Rebase draft when Stash or identity repair is declined
before Start. It preserves the accepted editor only while session, plan, HEAD
and ownership remain unchanged, before hooks/replay or stash mutation. Both Git
engines pass the native draft/repository-state assertions after one Debug build.

Blame focus, bare-command refusal, Rebase Add and Sync/replay selected activation
have focused local passes. Native checks now observe actual authority/responder
completion, use private valid file operands and drain Sync workers before private
cleanup. Original failures and affected-only repairs remain recorded. The hosted
Add/Sync timeout causes are still unproven; later hosted Log/Changed Files failures
remain under investigation. A complete hosted pass is outstanding. This later
source fix does not change installed58, and no new renderer work or binary release
was performed.

## Current local handoff — November 25, 2026

[Signed build58](qa/signed-consolidation-build58-2026-11-25.json) is packaged from
frozen `98d35b8b`, including the progress-font and Statistics implementation
batches. Its one universal build, static sealed-bundle checks, fresh signed
local-tools phase and complete ZIP/source round trips pass their recorded scopes.
The app, exact source, notices and evidence are in
`build/local-testing/TurtleGit-for-Mac-0.1.0-build58-signed`.

With owner approval, [build58 is now installed and reopened](qa/signed58-installed-2026-11-25.json).
The initial workspace was observed ready; no repository was selected or changed.
Build52 is preserved as a verified rollback copy. Owner testing through the
[acceptance checklist](LOCAL-TESTING-CHECKLIST.md) is next. Existing build56 image
and build57 real SSH permission evidence retain their original component scope;
no new WMF/EMF feature or image-quality matrix was added.

For exact `98d35b8b`, [Pages45661147758](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/45661147758)
succeeded. [macOS45661147733](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/45661147733)
failed without executing app validation: the required SVN producer was reported
as abandoned and the validation matrix was skipped. The cause of abandonment is
not established. A current complete hosted pass, owner/physical Finder acceptance,
broader platform/accessibility acceptance and the later license/distribution
clearance remain open. No binary upload or App Store submission was performed.

The newer documentation revision `36305169` reached the hosted runners, but all eight
validation lanes failed the workflow admission checker before app tests.
The [CI admission repair](qa/ssh-ci-admission-repair-2026-11-25.json) now explicitly
maps the existing SSH configuration step, preserving the workflow and immutable
baseline. All 52 focused checker tests and the baseline check pass. This CI-only
change does not rebuild or alter installed58; a complete hosted pass is pending.

The dated checkpoints below preserve their original outcomes; their older pending
statements are superseded only by later evidence of the same scope. Resource and
control counts are not a feature-completion percentage.

## Statistics and signed SSH acceptance — November 25, 2026

The [Statistics family checkpoint](qa/statistics-source-family-2026-11-25.json)
passes 23 unique Core methods cumulatively, three native case/engine runs and
one Debug build. It adds source-style total/added/removed summaries, captured
system/application-language date captions, release-only author-cutoff redraw and
source style-button maximum reset. Large selectable summary values were reviewed
in light/dark appearance. The actual SwiftUI AX slider action is exercised after
enabling supported per-process accessibility; physical mouse dragging and full
VoiceOver acceptance remain separate. Initial preference/receiver assumptions
and only their affected rechecks remain recorded. The updated guide and all 104
embedded Help files match; no new renderer feature or quality matrix was added.

[Signed57 SSH permission acceptance](qa/signed57-ssh-permission-acceptance-2026-11-25.json)
now passes the real Powerbox grant, saved bookmark across fresh processes, actual
Core/bundled-Git inherited config read and adjacent known-host rewrite, then
Forget/new-process denial. LaunchServices made the private application available
to desktop control; the cause of the earlier canceled direct-launch attempt is
not retrospectively established. All observed owned processes and the three
disposable roots are absent. This uses synthetic local SSH files, not a server,
real SSH key/agent or installed application. It is exact signed57/component
evidence, not a signed58/physical Finder/full-Store acceptance claim.

The [platform resource review](DIALOG-PLATFORM-REVIEW.md) distinguishes existing
native replacements, Windows infrastructure and dormant/test resources from
actual missing Git workflows. Login now has explicit partial native mappings;
no control count is a completion percentage. Exact `0c0dd344` Pages deployment
passed; current-source full macOS CI and a consolidated local candidate including
these Statistics/progress changes remain open. The installed app has not been
changed and no binary has been published or submitted.

## Native progress and command-entry recovery — November 25, 2026

The [progress and command-entry checkpoint](qa/native-progress-entry-recovery-2026-11-25.json)
passes seven unique native case/engine runs after one Debug build. Open progress
views now adopt live font/style changes while preserving output, selection and
viewport, and retire their native observers with the owner. Bisect waits for
actual picker close and cancellation-error acknowledgment; conflict-list Space
requires table focus; Submodule checks use private creation clipboard input,
standardized repository preference keys and completed authority resolution.
Original failed attempts and the exact fixture repairs remain recorded.

The [Statistics checkpoint](qa/statistics-owned-errors-acceptance-2026-11-25.json)
adds five unique native passes cumulatively. Writer and Graph error sheets use
the actual owned native default button. The reported Author export check now
distinguishes exact 960×500 chart bounds from the independently established
961×501 file-backed Bitmap allocation, preserving vector, author and color
assertions without changing the renderer, file headers or runtime kits. No new
WMF/EMF feature or quality matrix was added.

These twelve focused passes are not a complete hosted CI or physical/signed
acceptance result. Build57 remains frozen at `ce9223db` and does not contain the
new progress-font production fix. No installed app was changed. Latest observed
`4e592b21` website checks passed; its deployment creation failed with GitHub
HTTP500. Its macOS workflow was still pending; the older d38 Core pass is not a
current-source full-suite pass. Signed SSH folder permissions and owner testing
remain open as recorded below.

## Signed local candidate57 — November 25, 2026

[Build57](qa/signed-consolidation-build57-2026-11-25.json) packages frozen
`ce9223db` with the explicit SSH configuration access manager, current creation
authority and native ownership fixes, matching source and notices. Its single
universal signed build, strict static audit, fresh signed local-tools/Core/Git
phase and complete ZIP/source integrity checks pass. The existing build56 signed
image phase remains explicitly historical, bound to the unchanged copied runtime;
it is not a new build57 image matrix.

The local package is
`build/local-testing/TurtleGit-for-Mac-0.1.0-build57-signed`. It has not been
installed, launched as the shipping app or published. The
[SSH permission check](qa/signed57-ssh-permission-incomplete-2026-11-25.json)
remains incomplete: the exact generated folder was preselected, but the actual
Powerbox returned Cancel before a grant was accepted, and desktop control could
not acquire that private app. Both owned probes and their synthetic files and
containers were removed. This does not establish a bookmark or transport defect.
Current hosted CI, physical Finder/permission and owner acceptance remain open.
The newly identified live progress-font correction is a later source batch and
is not included in this frozen package.

## Native path, credential and Statistics acceptance — November 25, 2026

The [focused checkpoint](qa/path-credentials-statistics-acceptance-2026-11-25.json)
records six passing native case/engine runs. Path entry settles each actual
accepted contextual edit before the next native insertion; credential editing
waits its replacement native control; Statistics acknowledges its real owned
error button. Exact text, stale callbacks, exports, repository bytes and work
drainage remain asserted. The initial Path failure and its affected-only recheck
are retained. No application or Core implementation changed, and no app build or
Core suite was repeated. Signed57 remains the frozen `ce9223db` application;
these acceptance-fixture corrections do not alter its payload. Full hosted,
physical/accessibility and signed acceptance remain distinct.

## Reported SourceCopy oracle acceptance — November 25, 2026

The [bounded SourceCopy record](qa/sourcecopy-reported-oracle-acceptance-2026-11-25.json)
records four passing consumer/conflict case/engine runs against an isolated copy
of the accepted runtime. Expected ordinary-image samples follow the authored
texels and committed bilinear policy, with unchanged tolerance and original wire
inputs. This corrects a stale native oracle; it adds no renderer capability.
The signed57-derived kit and cached app inputs remained unchanged, and private
scratch/helper cleanup passed. The log's sandbox-extension warnings remain
explicit. No runtime rebuild, interpolation/WMF matrix, installation or signed
Powerbox/image acceptance is implied; protected renderer work stays separate.

## Revert, colors and three-pane acceptance — November 25, 2026

The [bounded checkpoint](qa/native-acceptance-recovery-2026-11-25.json) passes
four native case/engine runs plus the independently compiled pinned C++ color
oracle. Revert preserves the natural cached rename origin; color Settings wait
for all six actual native swatches; three-pane checks distinguish ordinary Save
from Mark resolved, which completes once and closes its owner. The initial
terminal-save readiness failure and exact correction are retained. No production
source changed, no app/Core rebuild was needed and earlier passes remain valid.
Signed57 uses frozen `ce9223db`; these subsequent acceptance-fixture corrections
do not change its application code. Full hosted, signed permission/Finder and
owner acceptance remain separate gates.

## Merge and progress CI recovery — November 25, 2026

All five remaining cohorts from the older final editor receipt now have focused
current passes with both Git versions: Word ownership, local command progress,
Merge cleanup, Abort Merge and retained Format Patch progress. The
[checkpoint](qa/merge-progress-ci-recovery-2026-11-25.json) preserves ten native
runs, the failed attempts and source-backed fixture repairs. Real command gates,
native Dock owners, PID admission and stdout file receipts remain strict.
The historical Word SIGSEGV has no stack proving its cause. No production source,
Core suite, app build, protected reference driver or WMF/EMF work changed. Earlier
passes are retained; complete hosted, signed/physical and owner acceptance remain
open. Signed56 and the installed app are unchanged.

## Native registration and editor CI recovery — November 25, 2026

The [focused checkpoint](qa/ci-authority-editor-recovery-2026-11-25.json) records
six native runs over verified Clone/Init handoff, startup and authorization,
one-pane Paste and optional-backend prompts. Fixtures now exercise actual
registration/readiness barriers, preserve closed/suspended owner behavior and
drain their owned dialogs. No production source changed, so the preceding SSH
Core and native passes are retained without another app build or full Core run.
Initial failed assumptions and the exact repairs remain recorded. The five other
failures from the old d38 final editor receipt subsequently received the focused
Merge/progress passes recorded above; this is not a complete hosted result.
Signed56 and the installed app were unchanged by this checkpoint.

## SSH file access and focused release recovery — November 25, 2026

Settings → Network → Configuration Access… now saves explicit permissions for SSH
configuration, known hosts and signing files. Git operations retain those scopes
through child termination, including cancellation and recursive transports. The
manager supports explicit file/folder selection, snapshot-safe Renew/Forget and
actual sheet retirement without changing SSH client or agent precedence.

The [checkpoint](qa/ssh-configuration-release-recovery-2026-11-25.json) records
23 unique Core passes cumulatively and eight native case/engine runs. It preserves
the initial compiler/classification/fixture failures and their repairs. Add's
closed presentation remains frozen while its captured parent result is delivered;
explicit replay Compare preserves Added/null and unmerged/HEAD operands. No full
Core repeat, signed Powerbox inheritance, real SSH server or full hosted pass is
implied. Verified handoff/startup and remaining prompt/editor CI recovery are a
separate open cohort. Signed56 and the installed app remain unchanged.

## Shared native receiver retirement — November 25, 2026

The [lifetime checkpoint](qa/native-receiver-lifetime-2026-11-25.json) migrates all
46 identified generic-cleanup drivers (70 calls) to one receiver-only policy.
AppKit-managed release-on-close auxiliary windows are detached and hidden, while
ARC-owned windows preserve explicit controller, content and response handling.
Original feature cancellation, work counters and actual drainage assertions remain.
This completes the identified driver cleanup batch noted in the prior history
checkpoint; it does not certify every family or locate every historical crash.

Ten process/cache contracts and five selected native runs pass cumulatively.
The new helper fixture initially failed to compile because of a duplicate class;
only that fixture was repeated after repair. All ten logged compiler/receiver
PIDs are absent. No production source, Core suite or app build changed. Build56,
installed52 and earlier packages remain unchanged; full hosted and physical/visual
acceptance remain separate gates. See [receiver lifetime guidance](TESTING.md#native-receiver-window-lifetime).


## History invocation recovery — November 25, 2026

The [checkpoint](qa/history-invocation-recovery-2026-11-25.json) retains four
native workflow/Git passes: actual Shift+Return in Log contexts, and replay
identity repair with its unresolved autostash kept intact. A fresh invocation
verifies repeated Settings rereads, failed-hook arguments and exact unchanged
HEAD/index/worktree. The earlier Browser/Blame and primary-Log passes are retained,
not repeated. No production source, app build or Core suite changed.

Log's failure cleanup also preserves AppKit-managed auxiliary-window lifetime;
its updated generated receiver was compiled separately after the workflow passes.
That compilation is not counted as another native run. Seven logged owned PIDs
are absent. The cleanup inventory identifies more generic receiver sites for a
related lifecycle batch; those remain open. Candidate56, installed52 and earlier
packages are unchanged; full hosted and physical/visual acceptance remain open.


## Signed local candidate56 — November 25, 2026

[Build56](qa/signed-consolidation-build56-2026-11-25.json) packages exact `b3db4ca7`
with matching source and notices. Its one universal Apple Development build,
strict static audit, signed helper checks and ZIP/source integrity checks pass.
The signed Clone consumer was updated separately at `4e78380b` to match bounded
verification after accepted cancellation; the original failed attempt remains
recorded. All 47 observed build/helper processes exited. Installed52 and earlier
packages remain unchanged. [Deployed documentation checks](qa/local-delivery-site-2026-11-25.json)
returned HTTP200 for the homepage, Getting Started and Privacy, with all seventeen
unique referenced image assets matching local bytes; browser rendering is not
certified by those reads. This is a local testing delivery, with
[owner acceptance](LOCAL-TESTING-CHECKLIST.md), full hosted CI, shipping/physical
Finder and later licensing/Store gates still open; no public binary was published.


## Local delivery regressions — November 25, 2026

The [affected checkpoint](qa/delivery-regressions-2026-11-25.json) records twelve
native runs over Log primary activation, working/historical operands, owner
retirement and reference filtering, using both Git versions. The Log fixture now
sends actual Shift+Return rather than a TaskLocal override. Reference receiver
cleanup preserves AppKit-managed window lifetime while retaining exact drain
assertions. No production source, Core suite or app build was changed for these
repairs; the current `b3db4ca7` app objects were reused. The historical reference
SIGSEGV has no stack proving its location, so these passes do not establish its
cause or a complete hosted result. All fifteen logged owned PIDs are absent.

The [local acceptance checklist](LOCAL-TESTING-CHECKLIST.md) groups the original
reported journeys for the exact candidate supplied to the owner. Current physical
Finder, cold-start timing, Dock branding and full visual acceptance remain separate
from local receiver checks. No installed app or public binary was changed.


## Editor, patch and reference recovery — November 25, 2026

Import's enabled Add command now works during read-only preview loading and keeps
its picker, parent and accepted paths until the native sheet actually detaches.
Encoding likewise delivers its selected format only after both sheet links drain.
Toolbar overflow menus retain source icons, native submenu behavior and guarded
leaf actions through preference/display changes and owner retirement.

The [checkpoint](qa/editor-patch-reference-recovery-2026-11-25.json) records the
native build and grouped workflow checks, preserving failed attempts and their
causes. Readiness fixes in fixtures use actual native tables, prepared Merge
identity and captured repository actors; they do not bypass product guards.
Full hosted CI, broader source/layout acceptance and signed/physical acceptance
remain open. Installed52 and signed55 are unchanged; this batch adds no WMF/EMF
scope and does not publish or install a release.


## Log and Settings ownership — November 25, 2026

The [native checkpoint](qa/log-settings-2026-11-25.json) covers source-correct
Graph header menus, full-width reports, permanent Settings owner retirement and
color menus bound to their current window. It also fixes retained native text
clipping after column resize. Twenty-four native runs and the independent color
oracle pass cumulatively; initial failures remain recorded. No Core code changed.
Full hosted, signed and physical acceptance remain open. Installed52 and signed55
are unchanged.


## Picker and embedded conflict recovery — November 25, 2026

The [current checkpoint](qa/picker-conflict-recovery-2026-11-25.json) restores
reference-catalog refresh on Cancel and preserves unchanged custom options.
A refused stale read cannot notify its parent as an accepted selection. Embedded
patch conflicts now begin loading after their parent's work finishes, rather than
cancelling their own initialization. Replacement and retirement revoke pending
loads. Eight focused Core methods and 32 native cohort/Git checks pass. Eight
previous transport-family results are retained, not rerun. Shift+Return now
captures its event before preparation. The record keeps failed attempts and the
AppKit auxiliary cleanup repair separate from the ordinary final passes. This is not complete
hosted, signed or physical acceptance. Installed52 and signed55 are unchanged.


## Native editor command ownership — November 23, 2026

The [editor command checkpoint](qa/editor-command-family-2026-11-23.json) fixes a
text toolbar's stale installed receipt after IDiff takes over its window. Six
native cohort/Git passes cover toolbar replacement, clipboard editing and Merge
pickers cumulatively. Outdated fixture assumptions and a diagnostic compile
repair remain recorded separately. The [targeted comparison/replay receipt](qa/accepted-comparison-diagnostics-2026-11-23.json)
also records two local passes without inferring a new product defect from old
hosted compound assertions. Full hosted, signed/physical and owner acceptance
remain open; signed55 and installed52 are unchanged.


## Status report fixture alignment — November 23, 2026

The [source-aligned checkpoint](qa/status-report-fixture-alignment-2026-11-23.json)
records eleven clipboard Core methods and sixteen native cohort/engine passes.
Contradictory statistics no longer determine expected row actions; independent
Add file queries retain Added/null-side behavior rather than an impossible paired
Rename. Strict whole-repository Rename, selected action/Shift and byte/index/HEAD
assertions remain. Initial failures and affected rechecks are explicit. No product
query was broadened, and no installed or signed candidate was changed.


## Compare document history — November 23, 2026

[Compare history](EDITOR-SAVE-HISTORY-READINESS-PARITY.md#compare-pane-replacement-continuation--november-23-2026)
now survives temporary pane detachment while native commands retain current
presentation ownership. The [checkpoint](qa/compare-document-history-2026-11-23.json)
records eight cumulative native case/engine passes and the repaired temporary
sheet lifetime crash. No Core change required a Core rerun. Full hosted and
signed/physical acceptance remain open; signed55 and installed52 are unchanged.


The goal remains the full native macOS port of TortoiseGit. Implemented screens,
resource mappings and focused checks do not establish complete application parity.
This page identifies current gates; dated implementation detail is in
[the port tracker](PORTING.md) and the linked family records.

## Clone and native history repair — November 23, 2026

The [Clone checkpoint](qa/clone-accepted-cancellation-2026-11-23.json) fixes lost
verification after successful-command cancellation: seventeen focused Core tests,
the Debug build and both native Clone engines pass. The
[history checkpoint](qa/hosted-history-readiness-2026-11-23.json) fixes duplicate
Log opening during loading and adds guarded Blame focus readiness, retaining
eighteen distinct native case/Git passes cumulatively and actual failed attempts.
Related fixture and Graph compilation repairs preserve assertions and cleanup.
All 51 logged owned compiler/receiver processes are absent.

Signed55 and installed52 are unchanged and exclude these repairs. Exact current
hosted CI, shipping signed GUI/Finder, broader layout/accessibility and owner
acceptance remain open; this is not whole-port or Store acceptance.

## Local candidate55 — November 23, 2026

[Signed55](qa/signed-consolidation-build55-2026-11-23.json) is packaged from exact
`a5e53664` with matching source, licenses and runtime reconstruction material.
The universal build, static signature/resource audit, two signed-helper phases
and ZIP/source round trips pass their recorded scopes. Installed52 and immutable54
are unchanged. No shipping GUI/Finder acceptance or full hosted pass is implied.
Older12fb CI has native failures with only step exit codes available; their actual
assertions still require accessible diagnostics. No Store submission is authorized.

The [hosted diagnostic batch](qa/hosted-ci-step-failure-text-2026-11-23.json)
adds per-step exit/stream capture and bounded redacted reports without changing
existing validation commands or consumer guards. Fourteen distinct helper checks
pass cumulatively after the recorded Bash 3.2 startup and fixture repairs;
50 workflow checks pass. This improves failure evidence, not application parity
or hosted acceptance. The available Statistics ownership artifact identifies a
native error-sheet acknowledgement stall; its cause is still under diagnosis.

## Classic EMF path batch — November 23, 2026

The [classic path family](METAFILE-CLASSIC-PATH-PARITY.md) implements typed
16/32-bit PolyDraw cubics, captured path/current-position lifecycle, copied saved
paths and real FlattenPath/WidenPath replacement. Later fill/stroke/clip consumers
use the accepted geometry and selected pen/brush, with bounded work and complete
malformed-image refusal. The [checkpoint](qa/metafile-classic-paths-2026-11-23.json)
records universal helper and Debug-app builds, 15 distinct focused Core methods
cumulatively, and native consumer/ownership checks with both Git engines. It
retains fixture/control repairs and the independent analytic Flatten reference.
No installed app, signed candidate or Windows pixel certification is implied.
This finishes the already-started path batch; no new WMF/EMF family is being
started under the owner's current direction. Separate HQ sampler WIP remains
uncommitted and is excluded from this validated source selection.

## Working Tree acquisition and accepted actions — November 23, 2026

The [Changed/Working Tree family](CHANGED-SCOPED-STATUS-PARITY.md) now passes
original literal paths and Show Staged into discovery before Git reads. Whole
Project explicitly restores the global view. Source Added/Rename operands,
outside staged rows, exact metadata and whole/cached statistics stay consistent
through native comparison and owned Revert Retry. Cached statistics retain the
source default similarity threshold under custom whole-working detection.
The [checkpoint](qa/changed-scoped-status-2026-11-23.json) records 67 distinct
focused Core passes cumulatively, six native cohort/Git passes, the final Debug
build and 47 distinct workflow-contract passes, retaining failures and focused
repairs. No installed-app update or full hosted/signed/whole-port pass is claimed.

## Folder-scoped reads and hosted compiler repair — November 23, 2026

The [scoped working-read family](SCOPED-WORKING-READS-PARITY.md) now bounds Commit,
Add and Revert discovery before Git reads. Commit retains outside staged and
partially staged files without scanning unrelated untracked trees; Whole Project
explicitly restores the global view. Revert retains its literal invocation through
acceptance, progress and Retry. Accepted gitlink metadata is bounded too. The
[checkpoint](qa/scoped-working-reads-2026-11-23.json) records 95 distinct focused
Core cases across retained/repair scopes, eight scoped native case/Git passes,
two retained Sync/Git passes and 46 workflow-contract checks. These query-boundary
receipts establish behavior, not a wall-clock performance promise.

Small [hosted compiler artifacts](qa/hosted-ci-6a0a5e69-compile-2026-11-23.json)
identified Xcode16.4/Swift6.1.2 inferring Sync's comparison-model array as AnyObject.
An explicit model-array type preserves the existing ownership checks and builds
locally. Complete hosted success against the repaired commit is still pending.
No installed-app update, signing, notarization or store submission was performed.

At this earlier checkpoint, WMF/EMF path work and HQ affine arithmetic were still
open. The newer classic path checkpoint above finishes the agreed path batch;
separate HQ WIP is deferred under the owner's direction. Remaining release gates
include source/layout acceptance, full hosted CI, signed/platform/physical Finder
checks and owner acceptance before publication.

## Working-status action checkpoint — November 23, 2026

The [working-status family](WORKING-STATUS-PROJECTION-PARITY.md) now carries the
pinned cached/whole action rules through Commit, Changes, Add, Log, comparisons,
Revert and related menus. Its [checkpoint](qa/working-status-projection-2026-11-23.json)
records 71 focused Core passes, ten native cohort/Git passes and a Debug app build.
It preserves actual staging facts, rename old-name merging, recreated local
files and source checkbox-index semantics; copied bytes are not falsely labelled
as a naturally detected working Copy under the pinned command order.

The exact hosted baseline `1be5574a` passed workflow admission but several lanes
failed during application compilation. Compiler details were unavailable through
the connected API, so future failed builds now retain small compiler/toolchain
text artifacts. The updated admission suite passes 45 checks locally; this does
not establish hosted application success. Installed52 and signed54 are unchanged.

At this earlier checkpoint, scoped Add/Revert reads and WMF/EMF path/rendering
parity remained open; see the newer scope checkpoint above for completed reads.
Remaining source/layout acceptance is tracked separately. Full hosted, signed/platform, physical Finder and
owner acceptance remain separate gates. No publication or App Store submission
is authorized by these local passes.

## Historical mixed Log activation and CI admission — November 23, 2026

The [primary activation family](LOG-PRIMARY-ACTIVATION-PARITY.md) routes each
selected row to its conflict editor or comparison under one owned warning and
captured repository/settings. Conflict preparation retains cancellation and
actual sheet drainage; native edits refresh the affected repository views.
The [checkpoint](qa/log-primary-activation-family-2026-11-23.json) records one
Debug build, eight native case/Git passes, a preserved fixture compile failure,
and all thirteen logged native PIDs absent. Installed52 and signed54 are unchanged.

Committed2ba's Pages run passed, but every macOS validation lane stopped at the
workflow contract gate. The exact old source locally reproduces its unreviewed
step rejection. Explicit mappings now preserve all original steps and admit
only the owned context/primary consumers and bounded diagnostic artifacts;
38 targeted contract checks pass. Matching hosted success, broader working-status
semantics and physical/signed/platform/full-port acceptance remain open.

## Historical committed-source hosted results — November 22, 2026

The [exact9741751 diagnostic](qa/hosted-ci-9741751-diagnostic-2026-11-22.json)
records terminal Pages success and macOS failure. Its small Statistics artifact
proves a timeout during actual native error-alert OK dispatch; it does not
establish the underlying cause. The other lane failures have step summaries
but no accessible raw logs or diagnostic artifacts. No complete hosted pass
is established. The newer Browser/Log/Blame work remains a separate uncommitted
batch; its local results must not be attributed to this hosted source.

## Historical file menus and child handoffs — November 22, 2026

The [Browser/Log/Blame family](HISTORY-BROWSER-CONTEXT-PARITY.md) connects native
context entry, stable Log changed-file columns, immutable historical navigation
and owned toolbar management. The [checkpoint](qa/history-file-context-family-2026-11-22.json)
records Debug build success and 22 distinct native case/Git passes cumulatively,
with compiler/fixture failures, the isolated divider repair and focused rechecks
retained. All 43 logged native PIDs are absent. Installed52 and signed54 are
unchanged. A separate source review identifies mixed-conflict Return dispatch
and captured conflict-child preferences/backend as actual remaining behavior;
physical, signed/platform, full hosted and whole-port acceptance remain open.

## Latest committed hosted checkpoint — November 22, 2026

The [exact-source diagnostic record](qa/hosted-ci-9741751-diagnostic-2026-11-22.json)
shows Pages passed and macOS failed for source9741751. The available Statistics
artifact records a 300-second timeout at actual error-alert OK dispatch; it does
not establish whether the cause is the native control interaction or application
completion. Other lane step failures are recorded without inferred causes because
their raw logs were unavailable. Newer Browser/Log/Blame working changes do not
constitute a matching hosted repair or pass.

## Resolve/Sync conflict reports — November 22, 2026

The [report family](RESOLVE-CONFLICT-REPORT-PARITY.md) implements source-default
and optional persisted columns, typed sorting, native clipboard and keyboard/
accessibility routes, plus refresh/reset/drag ownership. Its
[checkpoint](qa/conflict-report-family-2026-11-22.json) records one app build and
twelve native case/Git passes cumulatively, retaining the fixture failures and
focused repairs. All 21 logged native PIDs are absent. This newer source is
excluded from54. Physical/visual, real LFS/gitlink, signed Finder/platform and
full hosted/whole-port acceptance remain open.

## Local candidate54

[Signed build54](qa/signed-candidate54-2026-11-22.json) is packaged from exact
source75557ca8, with its matching source archive, licenses and evidence. The
universal build, sealed-bundle audit, two signed helper phases and ZIP/source
round-trip checks pass their recorded scopes. Installed52 remains unchanged;
54 shipping-UI/physical Finder and supported-platform execution are unverified.
The later Resolve/Sync report changes are excluded from54. At the package
checkpoint, its exact-source Pages run had passed and the macOS run was pending.
Workflow configuration and live jobs
indicate serialization behind the earlier run; its failed step summaries do not
establish their causes. No complete corrected-source hosted pass or whole-port
completion is claimed.

## History operation presentation — November 22, 2026

The [connected family](HISTORY-OPERATION-PRESENTATION-PARITY.md) passes eight
native case/engine combinations cumulatively after recorded driver/oracle and
actual ownership repairs. It stabilizes Log feedback and owns Sync Resolve/Reset
through confirmation, Git work and native release. The
[checkpoint](qa/history-operation-presentation-2026-11-22.json) retains the
parallel binding-build failure, corrected dependency preparation/promotion,
three affected app build invocations and all native attempts. Prepared54 runtime
kits are current and originals preserved; signed54 application construction and
local testing remain next. Installed52 and signed53 are unchanged.

The later observed 03344 [macOS run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/44998460700)
has a successful SVN producer and running/queued app validation lanes. That run
predates this family's UI and serial binding recipe changes; it cannot prove
matching-source acceptance for them. Full CI, signed/physical Finder/platform and
whole-port acceptance remain open.

## Runtime source recovery — November 22, 2026

The [source recovery](qa/runtime-source-recovery-2026-11-22.json) retains the
later 369beb01 producer's HTTP 404 trace and moves four Apache source/checksum
locations to official historical archives with unchanged versions/digests.
All eight remote inputs and the actual fetch-only receipt verify. Downloader,
reconstruction-entry and cache tests pass their recorded scope; this is not a
native runtime rebuild or matching-source hosted acceptance. App validation,
signed/platform and whole-port gates remain open.

## Native contextual entry — November 22, 2026

The [file/history family](HISTORY-CONTEXT-ENTRY-PARITY.md) adds missing keyboard
and accessibility context-menu routes and repairs native Sync file selection
clearing during presentation refresh. Its
[record](qa/history-context-entry-2026-11-22.json) retains six distinct native
case/engine passes and all earlier failures. Owned helpers are absent;
installed52 and signed53 remain unchanged. Conflict-list accessibility,
physical/visual, signed/platform and full hosted acceptance remain open.

## Editor and Clone continuation — November 22, 2026

The [connected family](EDITOR-SAVE-HISTORY-READINESS-PARITY.md) adds document-owned
Merge history across layouts, atomic Compare format history, synchronous current
native editing readiness, and initial clipboard/history Clone child suggestions.
Its [checkpoint](qa/editor-clone-save-history-2026-11-22.json) passes three focused
Core methods, the Debug build and fourteen native case/engine pairs cumulatively
after retained fixture repairs. The earlier ordinary Merge Save/Undo failure is
covered by the strict immediate-completion native receiver; this does not certify
all editor states or the full hosted suite. Installed52 and the frozen signed53
package remain separate and unchanged.

## Local candidate53

[Signed build53](qa/signed-candidate53-2026-11-07.json) is packaged separately
from installed52. Its recorded static/signed checks and private shipping-app
Commit, staging, Log, local Push and local Clone walkthrough passed their stated
scopes. Normal Quit visibly waited on a large Finder warm-cache merge; this
performance issue remains open. All owned windows/processes and private saved
state were cleaned. Candidate53 Finder badges, older-platform coverage, complete
hosted CI and full source/dialog parity remain open; there was no installation
or publication.

## Later source recovery checkpoint

[The cache/image batch](qa/cache-metafile-recovery-2026-11-07.json) passes
98 distinct focused Core methods and fourteen native case/engine pairs
cumulatively after recorded repairs. It removes repeated cold-map rebuilding from
unchanged Finder retirement, preserves independent nested entries and makes
excessive unconditional Metafile playback refuse before expensive painting.
The signed build53 package above retains its original source and observed Quit
delay; these later changes are not silently installed. Complete corrected-source
hosted, signed/physical and whole-dialog acceptance remain open. The History
continuation below records its own later source and validation scope.

## History, Browser and Export continuation

The [connected recovery](HISTORY-BROWSER-RECOVERY.md) repairs Browser delivery and
physical ownership, containing-reference routes and Log graph visibility, and
ordinary Export destination publication. Its
[checkpoint](qa/history-browser-recovery-2026-11-08.json) retains the original
hosted diagnostics and distinguishes source repairs from stale receiver behavior.
The later editor continuation above covers the separate Merge Save/history
boundary with its own focused evidence. These newer source changes have not replaced installed52 or signed53.

## Current acceptance queue

The later [f2c4f9dc macOS run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/44996371236)
stopped at the pinned universal Perl/Subversion runtime producer. Application
validation was skipped and the aggregate failed; Pages passed. The
[job summary](qa/hosted-f2c4-producer-summary-2026-11-22.json) records that boundary
without inferring the producer's underlying cause. This completed run does not establish application test results; the later 03344
running observation above is separate.

The later [d368022a macOS run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/42425593387)
is terminal failure. Its [step summary](qa/hosted-d368-terminal-summary-2026-11-22.json)
records successful SVN production, failed validation lanes and failed aggregate;
the commit/repository lane stopped at runtime restoration. Raw-log access failed
through the connector and was blocked by browser policy, so step labels are not
application defect diagnoses. This newer local editor/Clone batch still requires
matching-source hosted acceptance.

The earlier November 7 observations retain the
[9a1 job snapshot](qa/hosted-9a1-terminal-diagnosis-2026-11-07.json),
[actual Core errors](qa/hosted-9a1-core-errors-2026-11-07.json) and
[History errors](qa/hosted-9a1-history-errors-2026-11-07.json). They describe the
source and time recorded there. The later cache/image, History/Browser and editor
checkpoints preserve their original failures and scoped source/consumer repairs;
they do not make the currently unread d368 Core failure the same defect.
The earlier [tracked-picker evidence](qa/hosted-9a1-tracked-branch-2026-11-07.json)
and [repair](qa/reference-tracking-consolidation-2026-11-07.json) retain their own
exact Cancel/detachment scope. Old pending-run observations are historical;
the completed d368 snapshot above is the later observed hosted state. No complete
corrected-source hosted pass is claimed.

The [Stash/Submodule checkpoint](qa/stash-submodule-recovery-2026-11-07.json)
passes 40 focused Core cases and 34 native case/engine pairs cumulatively. The
[Push/Clone checkpoint](qa/push-clone-recovery-2026-11-07.json) passes 56 focused
Core methods and 28 native case/engine pairs cumulatively. Both preserve initial
failures and focused repairs, verify owned helper/window drainage, and leave
installed build 52 unchanged. These source batches improve real recovery,
registration and dialog handoffs; they do not establish whole-port, hosted or
signed/platform acceptance.

The [November 7 child-delivery checkpoint](qa/reference-child-delivery-2026-11-07.json)
passes fourteen native case/engine combinations cumulatively. Real Browser and
RefLog acceptance, Cancel and forced closure detach before ordered exactly-once
callbacks. Connected Rebase/Switch, Finder comparison, Resolve and child-submodule
Log consumers retain their captured roots, backends and exact names. Initial
fixture/API/backend/readiness failures remain recorded. All 34 owned native
processes are independently absent; the existing hosted Browser entry point now
includes the sheet regression. These focused passes establish no complete hosted,
physical visual or signed/platform acceptance.

The [November 7 Synchronization source checkpoint](qa/sync-source-receipts-2026-11-07.json)
passes two affected Core methods, one Debug app build and 22 native case/engine
combinations cumulatively. Fetch now hands its exact accepted producer and backend
to Fast-forward progress. Recovery belongs to an announced failed merge command,
not rejected metadata/receipt validation, and progress completion waits for native
sheet/question and worker detachment. Same-field history callbacks retain their
own read continuity while cross-field, stale-catalog, modal and retired requests
remain refused. [Native form coverage](qa/sync-owned-form-family-2026-11-07.json)
retains the initial fixture cleanup, helper-role, private-root key and readiness
failures, with only affected cases rechecked. [Fetch ownership coverage](qa/sync-fetch-producer-ownership-2026-11-07.json)
passes six combinations on its first checkpoint; metadata bypasses artificial
transfer holds and actual accepted ref/refspec results survive retirement. All
reported owned processes are independently absent. Installed build 52 is unchanged;
complete hosted, Intel/older-SDK, signed/physical and full-port acceptance remain
open. No binary publication or App Store submission occurred.

The [November 7 Settings return checkpoint](qa/remote-settings-return-2026-11-07.json)
passes ten native case/engine combinations for captured remote-manager return,
Git configuration source controls, executable process ownership and SSH Apply.
An already accepted SSH-only Apply now finishes its captured validated write after
page retirement without reactivating that page; failed validation still preserves
the saved client. The [ordinary SourceOver checkpoint](qa/metafile-ordinary-sourceover-2026-11-07.json)
passes eleven quality Core methods and four native case/engine combinations,
retaining independent Windows pixel controls. Corrected Intel hosted rendering,
complete source parity and signed/platform acceptance remain open.

The [November 7 Commit readiness checkpoint](qa/commit-encoding-readiness-2026-11-07.json)
passes 11 focused Core methods and ten native case/engine combinations cumulatively.
Unsupported encoding is now refused before index preparation or branch creation;
all selection engines consume the same accepted message bytes. Delayed branch
focus remains bound to its presented owner. Initial native failures and the
subsequent source/consumer repairs are retained; unaffected selection/geometry
passes were not repeated. All 18 owned native processes are independently absent.
Installed52 remains unchanged. This is a source checkpoint, not complete hosted,
physical stability, minimum-platform or whole-dialog acceptance.

The [actual f90 hosted logs](qa/hosted-f90-failures-2026-11-07.json) identify 12 failed
Core methods (128 assertions across 3,439 tests), 16 Commit/Repository failed steps
and 26 Replay/Transport failed steps. These are distinct rendering, command,
owned-child delivery, Settings and native-consumer diagnostics. Several are
addressed by the linked local source batches; a complete corrected-source hosted
pass is still required. Earlier-phase focused passes cannot stand in for later
failed phases. The [Read/Revert cancellation checkpoint](qa/read-revert-cancellation-2026-11-05.json)
retains production signal statuses and verifies both owned process drains instead
of requiring every cancellation to exit 130.

The later `f90bffd9` [macOS run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/42008244039)
has passed the earlier inventory/preparation boundary. SVN and the separate Pages
deployment pass. Core, Replay/Transport, History/References and Commit/Repository
and Settings/Finder have terminal failures; the other three validation lanes were still running at
the latest job-level observation. The available metafile artifact proves one
stale negative fixture: the bounded texture sampler now supports its historical
tile-budget input. That consumer correction and its three focused Core methods
and four native case/engine checks are recorded in the
[texture checkpoint](qa/metafile-texture-budget-2026-11-05.json).

The [connected Revert and Reference/RefLog checkpoint](qa/reference-revert-command-checkpoint-2026-11-05.json)
then passes six affected system-Git native cases. It repairs authored command gates
and child-close/refresh sequencing without changing application behavior. Other
hosted failures remain unclassified: local scoped passes are not evidence that
the hosted run passed. Full corrected-source CI remains a release gate.

The [installed52 Finder observation](qa/installed-finder52-2026-11-05.json)
now records actual folder-consent preselection, successful private-repository
registration, repository context menus and cold Finder Commit. Settled Commit
geometry and staging/unstaging were observed without changing HEAD or the final
staged state. Badges, complete frame-by-frame stability and precise cold latency
are not established. The owned app processes are stopped and the changed
preferences restored. After the user unlocked the Mac, the owned Finder window,
saved permission, watch, registered root and cached subtree were removed through
the native UI. The cleanup app quit normally, preferences exactly match the
baseline, and the private fixture was removed after verifying unchanged Git
state. No new build has been installed.

The [November 5 delivery-guide continuation](qa/delivery-guide-2026-11-05.json)
updates the local-testing/distribution guide to installed52, preserves historical
section links, clarifies Finder/Commit/Log instructions and refreshes online and
offline guidance. The hosted [4f8b6879 observation](qa/hosted-4f8b6879-2026-11-05.json)
is terminal failure before application validation: all eight lanes stop at the
workflow inventory guard, and Pages stops at stale generated image-effects Help.
The exact Revert addition now has strict guard coverage (34 focused checks and
immutable-baseline verification pass); regenerated Help, static site links/search
and visual homepage review pass locally. This establishes no app, AX or full
hosted acceptance. Installed52 is unchanged; corrected-source CI is required.

The [November 5 document-command acceptance continuation](qa/document-command-acceptance-2026-11-05.json)
corrects image Reload readiness after physical sheet detachment, keeps public AX
self-queries on MainActor, and updates the integrated Log consumer to refuse a
moved preferred reference before accepting a freshly refreshed target. Production
command gates and target precedence remain intact. Its focused native results
and initial environment failures are recorded separately from complete hosted
acceptance. Image and Log combinations pass locally, but the AX positive control
still fails local window discovery; its candidate requires independent hosted
confirmation. Installed52 is unchanged.

The [November 5 exact-name operation batch](qa/operation-identity-retry-2026-11-05.json)
repairs scoped Revert/Retry spelling, physical unversioned-file ownership, native
Push chooser receipts and late Stash diagnostics/result-log retention. It passes
39 distinct Core methods cumulatively and twelve native case/engine combinations;
the affected two Revert combinations also pass against the rebuilt final Core.
The filesystem guard refuses shared directory-entry aliases while retaining
distinct hardlinks and mixed-selection recovery. Initial failures and fixture
backend corrections remain recorded. Installed52 is unchanged. These source
checks do not replace a new complete hosted or signed/physical checkpoint.

The [November 5 ordinary metafile quality batch](qa/metafile-quality-2026-11-05.json)
has a successful independent 53-case Windows capture and a reconstructed universal
Mac helper. Connected coverage, brush, fixed-point geometry and thin-line repairs
pass 31 distinct Core methods cumulatively and eight native case/engine checks.
Initial failures and texture-fixture repairs remain recorded; independent Windows
pixels remain unchanged controls. The native checks verify current helper identity.
This source batch is not installed52 and establishes no signed/hosted release
acceptance. Its explicit remaining rendering profiles are in
[ordinary paint quality](METAFILE-QUALITY-PARITY.md).

The subsequent [hosted source `57cd45de` observation](qa/hosted-ci-57cd45de-2026-11-05.json)
is terminal failure: SVN and Pages pass; all eight validation lanes stop. Core
now reaches 3,418 tests with one unexpected Revert/Retry decomposed-name failure;
History separately loses native Push NFD selection. Other stops concern injected
image reload, system accessibility, a preparation gate, progress failure display,
action-log line expectations and a moved-tag merge fixture. These are distinct
diagnostics awaiting source-versus-consumer repairs. The preceding `490d99bf` macOS
run was cancelled after the newer push; it is no longer pending. Neither local
image-quality checks nor the independent Windows oracle replace hosted acceptance.

The [signed build52 checkpoint](qa/signed-consolidation-build52-2026-11-03.json)
is built, installed and locally packaged, including the connected cache/readiness
repair. Build51 is preserved for rollback. Strict signatures, universal components,
resources, source archive and the candidate-specific signed-parent Git probe pass.
The guarded installation uses its own source/static/runtime manifest; ZIP
compression/round-trip checks follow bounded physical acceptance. No binary
publication or App Store submission occurred.

The earlier [build51 check](qa/signed-consolidation-build51-2026-11-03.json) retains a startup failure: the workspace's changed rows
appear while commands still wait for shared Finder cache publication. A worker
sample identifies full snapshot JSON key sorting and queued publication writers
against a roughly 78 MB live cache. The first ready observation was 76 seconds after Open;
this is an observation bound, not a precise load time. Classic Commit subsequently
showed the two expected rows within the first successful five-second observation, and its
visible headers remained stable through selection and message typing. The owned
app quit normally. The [connected source batch](qa/finder-readiness-publication-2026-11-03.json)
addresses cache encoding and foreground readiness together. Its 69 focused Core,
Debug build and eight native case/engine checks pass, including a held real cache
writer and actual retirement drainage. Installed build52 now verifies usable workspace
commands at the first 1.225s observation against the same private 34,304-path fixture
and a 106.6 MB warm cache; publication continues independently and later completes.
Commit shows the two correct rows at the first successful 5.569s observation.
Those observations include tool overhead and do not establish cold filesystem,
every-repository or cold Finder command latency.
Physical Finder command/grant/badge acceptance remains open. A later bounded Add
attempt invokes the nested-folder menu, but capture/Space/reopen behavior prevents
visual access-picker or completed-registration proof. No permission was accepted;
the owned app/window are closed and private saved/watch/registered records absent.

The older hosted `3a6f425c` run is terminal: Core and SVN pass, seven native lanes
fail. Its later Settings Alternative Editor and image Reload failures match the
already retained repairs. The later replay failure is an unmounted Log fixture;
the [label/history projection continuation](qa/log-history-projection-native-2026-11-03.json)
now passes with both engines, preserving the full default assertion sequence.
These bounded passes do not establish a complete corrected-source hosted pass.

The later completed `ff4b6085` run ([41560015333](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/41560015333))
collects independent failures across all validation lanes; SVN passes. Core runs
3,409 tests with three skipped and two failed assertions in one supplementary
Commit-read test: its clean-repository fixture still expects an index query that
the candidate-only reader intentionally skips. The repair must retain a second,
changed-candidate case and exact query framing, rather than remove that coverage.
Native failures include a Commit command fixture's `Native None` assertion and
a report-row geometry timeout. These are distinct diagnostics; their common cause
and remaining failures are not yet established. This run predates the connected
readiness and Log-projection continuations above. Current-source hosted success
remains a release gate; local passes cannot replace it.

The current `839406e5` run ([41649018044](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/41649018044))
is also terminal failure; Pages and SVN pass, all eight validation lanes fail.
Core now runs 3,413 tests with the same two supplementary-read assertions.
Distribution advances past the repaired Log labels and reaches a later fixture
that reuses a permanently invalidated Log model. Other verified stops concern
Commit menu invocation readiness, a heterogeneous snapshot fixture compile error,
optional LFS warning ownership, regex child ownership, a zero-sized editor
viewport, an AppKit accessibility timeout, bookmark creation, About reopen and
a later Switch tracking choice. These distinct diagnostics do not establish one
shared cause or demonstrate every affected product workflow is broken. Their
source-versus-fixture/platform distinctions remain explicit work; a complete
corrected-source hosted pass is still required.

The subsequent [direct Revert batch](qa/revert-direct-selection-2026-11-03.json)
connects source-style list invocation, confirmation, complete mixed selections,
Retry, captured recovery policy and actual cancellation/retirement drainage.
It also repairs the identified supplementary-read, Commit invocation and retired
Log fixtures without weakening their behavior checks. Its 43 distinct Core
methods, bundled subset, Debug build and eight native case/engine combinations
pass cumulatively after documented targeted repairs. This source continuation
is not installed52 and has no complete hosted or signed physical acceptance yet.

The [November 4–5 read-feedback/file-action batch](qa/commit-file-actions-feedback-2026-11-04.json)
retains accepted optional warnings in Commit's fixed feedback area, retires their
specific ownership through hide/reset/retry, and makes regex list/editor sizing
explicit. One Debug build and nine native cases/engine combinations pass; Core
code is unchanged and its suite was not repeated. Current `f7a0a97f` CI run
[41927023904](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/41927023904)
has seven completed lanes stopped at the app build, where the older compiler
rejects a discarded function-valued result; distribution was still running at
the observation. This batch fixes the call with an explicit discard. A new
complete hosted pass is still required; the earlier consumer failures remain
separate from this compile failure.

The [November 5 Compare/Merge checkpoint](qa/compare-document-owners-2026-11-05.json)
passes complete document-history scenarios with both Git engines and six
pane-header Compare/Merge/ownership cases. Replacement hosts now match production
native sizing; zero-viewport caret deferral remains explicitly checked. A focused
AX diagnostic initially returned an immediate root-children failure rather than
a timeout. Public array paging and bounded root-publication diagnosis preserve
the complete system AX oracle; passing local cases do not explain the earlier
hosted stall. The exact failed consumer now retains bounded diagnostics in CI.
No product/Core source or installed build changes belong to this checkpoint.
The latest source's macOS run41931678755 was queued at observation; Pages
run41931678672 passed. A complete corrected-source hosted pass remains required.

The [November 5 Switch/Finder checkpoint](qa/finder-switch-owners-2026-11-05.json)
fixes the real Switch tracking reset on unchanged native name write-back. One
Debug build and fourteen native case-and-engine combinations pass, retaining
complete source-form, picker, checkout/progress, cold/warm launch and cache
Settings/lifecycle/root assertions. Finder fixtures now discover their private
Settings owner, await captured asynchronous Service Open, retain window close
ownership and use consistent temporary-root spelling. Foundation app-scoped
bookmarks run in a private identified ad-hoc app host without weakening scope
options. Initial failures and AppKit/sandbox-extension output remain explicit;
these local checks do not establish hosted or signed physical acceptance.
Installed build52 remains unchanged; no public binary distribution occurred.

The [November 5 Reference filter checkpoint](qa/reference-filter-publication-2026-11-05.json)
connects source-timed input, accepted/native projection caching, live selection,
captured menus and real cancellation/Quit drainage. One Debug build and eight
native case-and-engine combinations pass cumulatively after a range-picker
fixture awaited its actual release; its original-pair/once-only assertion stays.
The completed filter cases were not repeated after that fixture-only repair.
AppKit split-view warnings remain in passing output. No Core suite, installed
app or signed/public distribution changed. At the final observation, preceding
source490d99bf's macOS run41934758431 remains pending and Pages run41934758395
passes; neither establishes hosted acceptance of this subsequent source family.

The [November 3 Finder registration batch](qa/finder-root-grants-2026-11-03.json)
adds directory-only menu admission and an owned containing-root grant recovery
for nested folder selection. Core permission, Debug build and actual menu/context
checks pass. The [registration/retirement runtime checkpoint](qa/finder-root-grants-runtime-2026-11-03.json)
now passes with both Git engines. Signed deployment and physical Finder
acceptance remain pending.

The [November 3 Commit index-read batch](COMMIT-STARTUP-READS.md) removes
full clean-index output from Commit refresh and fallback flags, skips auxiliary
index reads for wholly untracked lists, and reuses the identical unborn-branch
diff. Focused Core checks pass, including exact filenames, conflicts, gitlinks,
embedded repositories and unchanged index bytes. This is a source improvement;
representative large-repository timing and installed signed acceptance remain
open. Installed build52 contains this continuation. The subsequent
[native scale checkpoint](qa/commit-native-scale-2026-11-03.json) measures the
34,303-path private checkout: first load10.56s, other initial loads2.23–2.39s,
refresh1.65–1.77s. The slow first settings/change-read phase is not isolated;
first-load and full cold/signed acceptance remain open.

The [November 3 Settings/Compare ownership batch](qa/settings-compare-owners-2026-11-03.json)
protects General-page controls from stale edits and retains regex-editor sessions
through native sheet detachment. Related image, Switch and standalone-reference
receivers preserve production focus/ownership rules. The subsequent
[native recovery checkpoint](qa/native-pending-recovery-2026-11-03.json) passes
the scoped families below, fixes Alternative Editor presentation ownership and
strengthens pane-header custom-action checks. Complete corrected-source hosted
and signed/physical acceptance remain pending.

The preceding `aaca482a` hosted run passed Core, SVN and Pages. It also passed the
Unified Diff command families, native release-download/App Store workflows,
grouped LFS/Send Mail and RefLog workflows that had stopped earlier. Retain those
bounded passes. Six lanes stopped later; distribution was still in progress at
the recorded observation. This does not establish complete hosted success.

| Family | Current bounded evidence and remaining scope |
| --- | --- |
| General / Alternative Editor Settings | General source and navigation pass with system Git, including real native edit, cached Apply/Cancel and Alternative presentation receipts; wider SDK/signed/physical acceptance remains |
| Regex filter editors | Source/comparison/INI native families pass, including sheet/session drainage; full hosted and signed acceptance remains |
| Image commands | Conflict/routing and complete standalone selection pass with both engines, preserving bytes/pixels/leases and stale-event refusal; other unexecuted metafile/conflict variants remain scoped separately |
| Switch/reference ownership | Picker and standalone-reference checks pass with both engines, including real F5 and exactly-once closure; physical/signed acceptance remains |
| Compare/Merge pane headers | Compare/Merge/ownership pass with both engines and strengthened nonempty menu-derived AX action checks; earlier hosted timeout cause is unproven, current hosted acceptance remains |
| History feedback languages / remote catalog | German/French history and remote metadata/lifetime checks [pass with both engines](qa/history-remote-acceptance-2026-11-03.json); broader translation, signed/physical and complete hosted acceptance remain |
| Later unexecuted cases | Retain engine/case boundaries from failed grouped commands; a prior case pass does not establish unexecuted later cases |

The [November 2 repairs](qa/native-workflow-continuation-2026-11-02.json) and
[earlier recovery](qa/hosted-native-continuation-2026-11-01.json) retain original
failures and source evidence. A matching later pass supersedes only its scoped
pending entry. The first November 3 source checkpoint deferred native receivers
after the earlier exact external Quit interruption. The subsequent Finder and
pending-family runtime checkpoints completed without external interruption. This
does not establish that the external application's closing preference changed.
Independent hosted validation can continue. Installed build52 now includes these
source continuations; the bounded physical observation above retains the newly
identified shared-cache readiness failure and its bounded installed correction.

## Finish line for the first locally accepted release

This is the current release checklist. Historical checkpoints below are evidence,
not additional implementation milestones. A new batch must address a concrete
missing source behavior, reported defect or failing check.

- [x] Finish and validate the [Clone/Init/Submodule Add/Switch/Reset batch](qa/repository-setup-transitions-2026-10-29.json).
- [x] Verify the reported installed Commit selection/typing/staging, Log inspection,
  Remote list and Settings OK/Cancel paths in a private repository. The
  [build41 checkpoint](qa/signed-consolidation-build41-2026-10-30.json) records
  the actual gestures, exact bytes and cleanup, including bounded startup
  observations rather than a general latency claim.
- [ ] Complete current first-use Finder grants/registration/badges/cold commands
  and representative large-repository latency acceptance. The owner
  [accepted build38 Finder registration, badges and cold Commit](qa/owner-acceptance-build38-2026-10-30.json);
  that feedback remains scoped to its tested version/repository. Build41 carries
  the later permission-picker targeting and cache improvements; its private
  workspace check does not establish every Finder/grant combination.
- [ ] Obtain a complete hosted macOS CI pass on the release source and repair
  concrete failures without repeatedly running unrelated local suites.
- [x] Implement and locally validate the [text-editor Open transaction](qa/text-open-transaction-2026-10-31.json): Save question, Open, nested Browse and replacement retain ownership through actual sheet/worker drainage. Installed build48 contains this family; physical and signed UI acceptance remain separate.
- [ ] Close the explicit source/layout gaps in the family records and establish
  the remaining dialog states, keyboard and accessibility acceptance. Resource
  counts alone do not complete this requirement.
- [x] Verify the build49 documentation/source package and public screenshot delivery.
  The [signed package record](qa/signed-consolidation-build49-2026-11-01.json)
  binds its Help, notices and complete source archive; the
  [published guide check](qa/hosted-published-manual-2026-11-01.json) confirms the
  updated guide and four current Commit screenshots are reachable and exact.
  The source review found author/support/Impressum placement consistent.
- [ ] Complete owner acceptance of bundled Help and screenshots against the
  remaining native dialog states and accessibility behavior.
- [x] Deliver and install the [signed local testing build52](qa/signed-consolidation-build52-2026-11-03.json).
  Build51 is preserved for rollback. Build52 adds the connected cache/readiness
  repair and retains the prior consumer, translation and guide fixes. Universal
  signing, compiled resources, source/install inventories, its own signed Git
  probe and post-acceptance ZIP round trip pass. The bounded large-cache workspace
  and Commit checks are recorded above. The app is left closed; physical Finder,
  complete hosted CI, broader platform/parity and later publication remain separate.

The [installed build39 attempt](qa/installed39-startup-commit-2026-10-30.json)
found the large-cache startup delay and native Commit column-set transition.
The [ordering and column-ownership checkpoint](qa/commit-columns-cache-scale-2026-10-30.json)
records the repair and retained failures. Installed build41 now verifies stable
initial/selected/edited columns and staging lists in the private workflow. Its
first ready workspace observation was about 9.3 seconds including automation
overhead; representative large-repository timing remains an explicit gate.

The [hosted compatibility repair batch](qa/ci-host-compatibility-2026-10-30.json)
records the SSH bookmark host identity, Settings color-control lifecycle and
pinned Unicode source-loader failures together. Its focused local checks do not
replace the required complete hosted macOS pass. These verification-source repairs are included in the build41 source checkpoint;
the required current hosted macOS pass remains open.

The [current first-use Finder observation](qa/installed37-finder-first-use-2026-10-29.json)
verified the intended unregistered-folder menu and reduced Services entry. The
computer-control connection rejected invocation. Later build38 owner acceptance
covers cold Commit, registration and badges on the tested repository; broader
Finder command and grant acceptance remains scoped separately. The [pending-control source review](qa/pending-control-source-review-2026-10-29.json)
found no additional missing workflow family among the85 pending occurrences;
Windows-only or dormant controls must not be counted as missing Mac dialogs.
This is static evidence, not full dialog or release certification.

The hosted run later failed on Commit checkbox admission, completed-Revert popup
availability and an older standalone Open fixture. The [grouped native correction](qa/native-file-interactions-2026-10-29.json)
passes eighteen relevant native cases/engine pairs, including First Start SSH
authority and a PowerPoint fixture compiler repair. Build37 predates the production
corrections. The terminal hosted run passed Core and SVN but failed seven native
lanes; all seven now have local repairs and focused passes in the continuation
below. A complete corrected-source pass is still required.

## Current hosted recovery batch — November 1, 2026

The [connected repair record](qa/hosted-native-recovery-2026-11-01.json) covers
four production defects: same-content Unified Diff Undo admission, selected
historical-folder transfer names, unavailable child-commit Log pins and account
home root aliases. Three additional hosted failures concern native receiver
capture/readiness. The grouped checkpoint passes the focused Core methods, app
build, historical transfer, Unified Diff, image question and targeted metafile
workflows. Log/Changed Files also pass with both Git engines after the retirement
wait was corrected to observe actual workers. Finder provider passes; effects
were interrupted by an explicit Quit AppleEvent from Vorssaint, and ownership
was not reached. Only those pending Finder cases remain for this checkpoint;
passed families will not be repeated. This does not establish complete hosted CI
or update installed build48.

## Source workflow continuation after build41

The [file activation and Sync options batch](qa/file-activation-sync-options-2026-10-30.json)
adds clicked-row conflict/comparison behavior across four status-list dialogs,
Browser activation and stable footer geometry, and borrowed private SSH identity
ownership through full options and active/retired remote pickers. Its sixteen
native case/engine pairs pass; no Core suite was repeated for app-only changes.
Installed build42 includes this source continuation; its physical acceptance
remains separate from the earlier build41 gestures.

Hosted run877 first reported two failures: the long HEAD radio-control check awaited
model readiness before the native update (repaired locally with unchanged exact
assertions), and WMF `textout-odd` differed from its Unicode EMF raster. The
[later background checkpoint](qa/metafile-wmf-text-background-2026-10-30.json)
proves identical text and a 159-pixel transparent/white edge difference, preserves
production alpha and original wires, and passes the matched-background checks
locally. Hosted confirmation remains open. Neither local batch establishes a
full hosted or installed pass.

## Log refresh and comparison ownership continuation

The [connected Log batch](qa/log-refresh-ownership-2026-10-31.json) fixes dropped
refresh intents, overlapping comparison/history busy settlement and close-through-
comparison cancellation. Same-selection detail completion no longer discards a
captured whole-revision comparison. The old shared CI wait also tried to reuse a
retired model; the fixture preserves retirement and uses a fresh successor.

The Debug build and grouped Log comparison/routing/deferred-refresh checks pass
with system and bundled Git after a fixture-only visibility correction. Default
full assertions remain, with cached compilation and private receiver state.
Build43 predates this source change; full hosted, signed/physical and remaining
source/layout acceptance remain separate.

## Hosted fixture and current manual continuation

The [October 31 grouped repair](qa/ci-native-ownership-background-2026-10-31.json)
passes the affected Branch/Tag handoff and positioned-text native cases with
both Git engines, Merge encoding and one focused full-canvas Core method. The
repairs preserve actual dialog ownership and original wire semantics; they do
not establish a complete hosted macOS pass. Four current [Commit screenshots](qa/manual-commit-captures-2026-10-31.json)
now illustrate the website/manual and bundled Help. Installed build43 is unchanged.

## Utility and local-tool startup continuation

The [utility readiness checkpoint](qa/utility-startup-2026-10-31.json) covers
repository-independent About/Help/global Settings and local Merge admission,
with an isolated selected-Git version probe. Context Settings and real repository
commands retain their permission barrier and FIFO order. Two focused Core tests
and four native case/engine pairs pass after the retained initial failure and
repair. Installed build43 now includes this source continuation; physical and full
hosted acceptance remain separate.

A planned screenshot refresh failed to obtain native computer-control state;
the owned preview was terminated and independently absent. No replacement images
or physical acceptance are claimed. The existing screenshots remain published.
The old hosted Core failure identified at this checkpoint matches the previously
repaired WMF background fixture; full corrected-source CI remains required.

## Current startup/document readiness continuation

The [connected source batch](qa/startup-document-delivery-2026-10-31.json)
opens standalone/local patch documents without unrelated Git configuration or
saved-repository initialization. Git-first FIFO and repository Services retain
actual readiness, authority and cancellation. The shared classifier rejects
encoded NUL paths while keeping literal percent filenames valid.

The older hosted first-use workflow and Statistics export failures exposed
stale synchronous-startup and metafile-canvas expectations. Their fixtures now
retain real readiness, source viewport/vector records and exact saved bytes.
Eleven distinct native case/engine pairs pass cumulatively after the documented
NUL and explicit-CLI held-process repairs. The manual and bundled Help describe
the actual single Open Service. Installed build43 includes this continuation;
physical/signed acceptance and a complete corrected-source hosted pass remain open.

## Installed local testing build39

[Signed build39](qa/signed-consolidation-build39-2026-10-30.json), `0.1.0 (39)`,
is installed from source `fa5f05fe`. The first-use permission picker targets the
clicked folder, and Classic Commit message edits leave the native report header
stable. Real file, selection, checkbox, column, font and appearance changes remain
live. The folder-access guide and bundled Help describe the permission flow.

One signed universal build succeeded with zero contradictory compiler diagnostics.
Strict seals, frozen source inputs, eight owned arm64/x86_64 components, the
scoped public Core/packaged Git sandbox probe, bundled Help, ZIP round trip and
all 6,381 installed inventory members pass. The app remains closed; build38 is
preserved for rollback. No user app was terminated and Finder/Dock were not
restarted. The pre-install registration helper retains its exact PID assertion
failure: the managed extension PID changed while metadata restoration succeeded
and Finder remained running. This does not replace physical integration checks.

The full hosted run on this source has reported failures while other lanes are
still running. Current signed picker
and typing acceptance, the broader source/layout gates and later public/store
distribution remain separate. This local development signature is not an App
Store submission, notarization or complete-port certification.

## Finder permission and Classic Commit presentation continuation

The subsequent hosted run
[41085850782](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/41085850782)
found an obsolete Help index-generation timeout and a Quit fixture admission
race. The [Help and Quit repair checkpoint](qa/help-quit-ci-repairs-2026-10-30.json)
records the modern CoreSpotlight index, actual private index inspections, native
Help routing and both-Git Quit checks. Those changes are committed after build39
and are not installed yet. The subsequent
[native fixture continuation](qa/native-ci-readiness-continuation-2026-10-30.json)
records focused local passes for Merge Patch settings, real SSH bookmark
creation/resolution and Finder delivery refusal ownership. The SSH fixture's
canonical-path repair still needs hosted macOS 15.7 verification; the original
Foundation refusal is not proven resolved there. No current complete hosted pass
or additional installed build is implied.

The [October 30 focused batch](qa/commit-finder-presentation-2026-10-30.json)
targets the clicked repository directly in the first-use permission picker and
isolates the Classic Commit file table from message-only updates. Actual native
column-visibility observations now detect transient changes during typing; both
Git engines pass the report/column/typing family while real selection, checkbox,
status, font, appearance and saved column changes remain active. The picker,
Help, Services, Settings ownership, image blink, Merge Patch and affected Log
checks have scoped passes. Installed build39 includes these changes; physical
acceptance remains separate.

Hosted run [41001587894](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/41001587894)
passed Core, SVN, the unsigned universal candidate audit, graph framework and
bundled SSH checks, but failed seven native groups. The batch records their
specific fixture lifecycle/publication repairs and focused results. A complete
corrected-source hosted pass remains required; the local Debug driver also
reported contradictory exit-zero diagnostics, preserved in the record rather
than described as a clean build.

## Installed local testing build38

[Signed build38](qa/signed-consolidation-build38-2026-10-30.json), `0.1.0 (38)`,
is installed from source `da767b69`. It consolidates Commit/progress admission,
First Start SSH authority and working-file Log Blame validation with the preceding
Finder/setup corrections. One clean signed universal build, strict seals, frozen
inputs, public Core/packaged Git sandbox probe, bundled Help and ZIP round trip
pass. All 6,381 installed inventory members match; build37 rollback copies remain.
The app was left closed, without Finder/Dock restarts or login/service changes.

The pre-install registration helper reported an all-PID preservation difference:
macOS replaced the managed extension process during re-registration. The record
retains that failure and its review; metadata restoration succeeded, Finder stayed
running, and no app was signalled or deliberately launched. This is not physical
Finder badge/cold-command acceptance by automation. The owner later replied
“yeah works good” to the specific registration/badges and cold Finder Commit
question; [the recorded report](qa/owner-acceptance-build38-2026-10-30.json)
retains that scope without inferring numeric latency or every Finder action.

The published homepage and Getting Started guide display their current screenshots;
source/offline Help image references and unobtrusive credits/imprint links agree.
This is bounded desktop/source evidence. The corrected-source hosted CI run is
active, and owner Finder feedback remains pending. No public binary upload,
notarization or Store submission occurred.

## Working-file Blame and native startup/recovery continuation

The [grouped continuation](qa/startup-bisect-blame-2026-10-30.json) fixes a real
working-row Log Blame regression: a deleted leaf could still dispatch HEAD Blame.
Log and the document opener now share the existing no-follow regular-file/symlink
validation. The owned off-main preflight retains cancellation, selection and
retirement guards; dangling links and explicit historical revisions remain valid.

The last two hosted failures also exposed obsolete fixture timing assumptions.
Startup now exercises its actual asynchronous configuration gate before checking
FIFO/one-shot URL delivery. Bisect separates reset-only failure results from
modal command admission and waits for its actual owner release before requiring
exactly one Close callback. The original full recovery function and its assertions
remain in both the hosted receiver and the focused cached runner.

Eight native case/engine pairs pass: startup and Blame with system/bundled Git,
and full Bisect recovery with system, 2.37.1, 2.39.5 and packaged Git. Initial
failures and affected-only repairs are recorded; no Core or unrelated native
family was rerun. Together with the preceding checkpoint, all seven known CI
failures have local corrections and focused passes. A complete hosted pass on
corrected source and physical Finder acceptance remain open. Signed build38 above
now includes these corrections; the earlier build37 predates them.

## Installed local testing build37

[Signed build37](qa/signed-consolidation-build37-2026-10-29.json), `0.1.0 (37)`,
is installed from source `a25f65ab`. It includes the Finder retirement continuation
and the repaired asynchronous Merge startup check. The single universal build,
strict signatures, frozen inputs, sealed public Core/packaged Git probe, bundled
Help and ZIP/inventory round trip pass. The full installed inventory matches;
build36 rollback copies remain available. Installation left the app closed and
restarted no Finder/Dock process or login/service preference.

The hosted run finished with Core and SVN passing and seven native lanes failing.
All seven failed jobs have local corrections and focused passes recorded above.
A complete hosted pass on corrected source and physical Finder cold command,
badge and real large-repository latency acceptance remain open. No public upload,
notarization or Store submission occurred.

## Installed local testing build36

[Signed build36](qa/signed-consolidation-build36-2026-10-29.json), `0.1.0 (36)`,
is installed from frozen source `939ea9fe`. It includes accepted repository setup
and transition outcomes, retained Finder claim reuse and Settings watch ownership.
The universal build, strict signatures, sealed public Core/packaged Git probe,
Help and ZIP inventory pass. A probe-only Unicode fixture repair was required;
the sealed application did not change. Build35 rollback copies remain available.

The private physical check loaded all five changes and reached Finder cache Ready.
Settings Git OK and Remote Cancel both closed and reopened correctly. Shutdown
sampling found a costly warm-cache retirement rewrite. The [source continuation](qa/finder-retirement-and-startup-2026-10-29.json)
passes focused Core and native checks, but is not yet in build36; installed
large-cache lifecycle performance and Finder cold menus/badges remain acceptance gates.
Test apps quit normally; the private saved repository permission was removed.
No Finder/Dock restart, public upload, notarization or Store submission occurred.
The later CI split into eight dependency-complete lanes is source `54168b21`;
a complete hosted result remains required.

## Installed local testing build35

[Signed build35](qa/signed-consolidation-build35-2026-10-29.json), `0.1.0 (35)`,
is packaged from clean source `e0f1c559`. It adds source marked-screen-row status
and caching, accepted Settings publication recovery, and branch/tag/worktree
creation acceptance across late cancellation. The universal AppStore-configuration
build, frozen inputs, strict seals, packaged Help and ZIP roundtrip inventory pass.
Its disposable signed sandbox parent executes the sealed production Core and
packaged Git, including the three new public contracts; it does not exercise the
shipping AppKit UI or outside file grants.

Following user approval, build35 replaced build34 after a normal quit and was
reopened. The installed bundle matches all 6,381 verified inventory members;
rollback copies of build34 are preserved. The workspace was observed after reopen.
Finder was not restarted, and login/service preferences were not changed.
No public upload, notarization or Store submission occurred. All global acceptance
and Store terms gates below remain open.

## Installed local testing build34

[Signed build34](qa/signed-consolidation-build34-2026-10-29.json), version
`0.1.0 (34)`, is installed from clean source `b7085d24`. It consolidates Unified
Diff zoom/cursor work, Merge AutoAdd completion, standalone image tools,
report-header icons, historical folder archives and safe raw-file transfers.
All eight app-owned components contain arm64/x86_64 code. Frozen inputs, strict
signatures, packaged Help and ZIP extraction/inventory checks pass.

The focused signed parent exercises the sealed production Core framework and
packaged Git for image selection and raw historical archive/file delivery in a
private sandbox container. A deterministic held Git request is independently
identified by its PID and kernel executable path, then reaped. This does not
exercise the shipping AppKit UI, outside repository grants or physical drag/drop.

[The idle installation receipt](qa/signed34-installed-2026-10-29.json) records a
verified atomic swap, complete installed inventory equality and preserved build33
rollback copies. The app was closed before replacement; the idle installation itself launched,
quit or signalled no app process. After the later Compare/Merge checkpoint,
the installed build34 was reopened with the owner's explicit authorization
(main process 88077 observed). Finder/Dock and login/service preferences were
not restarted or changed. Registration refresh caused macOS to
reload the extension host while the Finder process stayed running.

The local package is `TurtleGit-for-Mac-0.1.0-build34-signed.zip` (SHA-256
`0dfa6bffd0c2fedf74a6b1b71cdd0419bc96c1f1e0099b2b8a58c2928f667fa4`).
It is a local Apple Development testing artifact. No public binary release,
notarization or App Store submission was performed. Complete hosted, source,
physical, signed external-grant, Intel/minimum-macOS and Store gates remain open.

## Previous installed build33

[Signed build33](qa/signed-consolidation-build33-2026-10-29.json), version
`0.1.0 (33)`, was built from clean source `4daef1a3`. It includes the three Unified
Diff navigation/editing batches and leading-scalar codec repairs. The unchanged
source-input audit, strict signatures, eight app-owned arm64/x86_64 components,
packaged Help and signature-preserving ZIP extraction/inventory checks pass.
A focused signed-parent check executes the actual production Core framework's
new navigation, selection/byte and BOM/NFD paths under the sandbox; it does not
exercise the shipping AppKit editor or NSUndoManager.

The local package is `TurtleGit-for-Mac-0.1.0-build33-signed.zip` (SHA-256
`e3a7ee07c20243747de3f07e9d8b851aaa0deb5bdef9bcd5721e6e15927818ff`).
It is a local Apple Development testing artifact, not a public release download.
[Build33 was installed and reopened with user approval](qa/signed33-installed-2026-10-29.json).
The complete installed inventory matches the candidate and its strict signature
passes. The original app exited after a delayed normal quit; no signal was sent.
Build32 is preserved for rollback. Finder/Dock were not restarted and no
repository-permission change, App Store upload or notarization was performed.
The workspace was visually confirmed; physical installed workflows,
Intel/minimum-macOS execution, complete hosted CI and full-port acceptance remain
separate.

## Earlier installed checkpoint

[Signed build32](qa/signed-consolidation-build32-2026-10-29.json), version
`0.1.0 (32)`, was installed from clean source `144fdf78`. It adds retained-byte
Blame encoding, Finder returned-volume recovery and metafile canvas/source-alpha
corrections. All eight app-owned components contain arm64 and x86_64; measured
inputs, strict signatures and the complete installed inventory pass. The focused
signed-parent Metafile check passed, including captured Windows alpha samples.
With user approval, TurtleGit quit normally, was replaced and reopened to its
workspace. Build31 is preserved for rollback. This does not establish physical
Intel execution, every installed workflow, physical Finder badges or a complete
hosted CI pass. No App Store submission or notarization was made.

[Build27, version 0.1.0 (27)](qa/signed-consolidation-build27-2026-10-28.json)
was installed from `3d0cf270` and is now preserved for rollback. Measured
inputs, strict signatures, eight owned arm64 components, bundled Help and complete
installed inventory pass. Build26 and universal build22 are preserved. Finder and
Dock were not restarted; only TurtleGit's extension registration was refreshed.

The installed Commit check exercised actual Amend checkboxes in both Git Gui and
Classic, restored the empty draft and original presentation, and made no commit.
Manual menu activation remains unverified after automation targeting errors.
The installed Finder Log check exercised loaded-row selection, full message and
changed files while history continued. Its 1.081-second selection-to-data phase
is one sample excluding click/AX/full-history latency. Focused checks separately
cover graph cancellation, coalescing, stale results, close and Quit ownership.
Both owned app processes exited, and repository HEAD/index were unchanged.

## Hosted Sync tag and LFS repair

The [bounded hosted snapshot](qa/hosted-history-lfs-2026-10-31.json) found
two terminal older-source failures while other jobs remained active. The
[repair checkpoint](qa/hosted-history-lfs-repair-2026-10-31.json) fixes actual Sync
tag actor ownership through local/remote mutation and refill, and corrects the
LFS receiver to use Commit’s existing owned column transaction. Focused Core and
both affected native engines pass. These are local repairs; complete matching-source
hosted CI remains required. Installed build48 includes the repair.

## Replay, Blame and current manual screenshots — November 23, 2026

The connected recovery report and bidirectional Blame revision/source selection
are implemented with native report menus, source icons, exact conflict stages,
settings/backend capture, cancellation and owned child cleanup. The bounded
[Replay report](REPLAY-RECOVERY-REPORT-PARITY.md),
[Blame focus](BLAME-REVISION-FOCUS-PARITY.md) and
[grouped checkpoint](qa/replay-blame-family-2026-11-23.json) separate passed
workflow scopes, failed attempts and remaining acceptance.

The homepage, Getting Started, dialog guide and bundled Help now use current
light/dark Commit, Log, Resolve and Sync captures. The
[capture receipt](qa/manual-primary-captures-2026-11-23.json) retains the initial
rejected geometry and corrected originals, including the different source
provenance of retained and recaptured images. Neither documentation screenshots
nor local native checks certify every upstream dialog. Installed build52 and the
immutable signed54 artifact have not been replaced by this source batch.

## Independent comparison consumers — November 23, 2026

Add's explicit menu, Resolve's HEAD/working and unified commands, and Log's working
sentinel now retain their actual source operands through the native owner pipeline.
Sync's historical lists and conflict menu mask remain unchanged after source review.
The [grouped record](qa/remaining-comparison-consumers-2026-11-23.json) separates
actual native passes on both Git engines, fixture and compile repairs, the CI
admission correction, and remaining physical/signed/hosted limits. Earlier
stage-1 Resolve and generic Log working-path descriptions are historical receipts,
not the current configured menu behavior. No installed application or immutable
signed candidate was replaced by this source checkpoint.

## Remaining acceptance gates and support limits

| Gate | Evidence and remaining work |
| --- | --- |
| Source behavior and layout | [Family records](PORTING.md#current-component-and-workflow-state--october-25-2026) describe connected implementations. The [resource ledger](DIALOG-COVERAGE.md) keeps partial controls and unmapped platform/example resources explicit. Complete dialog states, command eligibility, layout, keyboard and accessibility acceptance must be established from their actual consumers, rather than counting screens. |
| Connected workflow evidence | Commit cross-presentation workflows have a [grouped checkpoint](qa/commit-presentation-workflows-2026-10-29.json). Explicit working-file Compare/conflict intent, captured requesting-repository routing, and Browser read-to-panel/launch ownership now pass their [connected native checkpoint](qa/file-comparison-browser-ownership-2026-10-29.json) with both Git engines and affected regressions. Explicit unchanged-file, copy/rename, Amend first-parent and added/deleted gitlink comparisons pass their [content checkpoint](qa/working-file-content-selection-2026-10-29.json), including read-only index preservation. The later [Log file inspection checkpoint](qa/log-streamed-file-navigation-2026-10-29.json) covers historical navigation and delivery during streamed history; its shared list-control regression is recorded separately. Current Commit screenshots cover both layouts and appearances; signed workflow acceptance remains separate. |
| Current hosted integration | The [Build 74 GitHub run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46857148066) checks the published authentication changes. The SVN runtime producer and unsigned App Store bundle audit passed. The full result is outstanding. Build 75 additionally carries the Finder change from its local source snapshot. |
| Installed workflow acceptance | Build 73 is installed. Finder registration and opening Commit from Finder with the app running passed in a private repository. Finder badge coverage and Commit with the app closed remain open. The [local acceptance checklist](LOCAL-TESTING-CHECKLIST.md) covers both Commit layouts, Log, Settings and Finder. |
| Finder and permissions | [Build18 cold registration](qa/signed-consolidation-build18-2026-10-27.json) records badges and menus without an unwanted workspace. Current-version first-use grants, persisted watched folders, background refresh, multiple repositories, external file grants and the complete command set still need scoped physical acceptance. Finder Sync's native badge placement is the macOS integration. |
| Startup and large repositories | The [connected readiness batch](qa/finder-readiness-publication-2026-11-03.json) separates usable workspace facts from optional Finder publication. Installed52 first shows usable commands at1.225s while publication continues, and correct Commit rows at the first successful5.569s observation. These include automation overhead and warm filesystem/cache state; cold Finder delivery and every-repository latency remain unproven. |
| Image menu ownership | The [native image menu family](qa/image-main-menu-2026-10-31.json) connects comparison, standalone selection and repository conflict File/View commands, toolbar state and key ownership. Its record distinguishes hidden native checks from physical menu/keyboard/VoiceOver acceptance. Installed build48 contains this family. |
| Editor Open ownership | The [text Open transaction checkpoint](qa/text-open-transaction-2026-10-31.json) records cumulative native source/Open/replacement/Scene passes and final patch permission transfer/retirement. Installed build48 contains this family. Complete physical/signed and full-source behavior acceptance remains separate. |
| Blame navigation | The [caret/navigation checkpoint](qa/blame-caret-navigation-2026-10-31.json) covers actual caret starts, rapid repeated searches, manual interruption, Find rebinding/retirement and physical sheet-drain ownership with bounded Core/native evidence. The unsafe upstream terminal reverse loop is an explicit adaptation. Installed52 includes this family; complete physical, translated and signed workflow acceptance remains separate. |
| Text, image and document compatibility | [Comparison](IMAGE-COMPARISON.md), [metafile compatibility](IMAGE-METAFILE-PARITY.md), [formatted text](METAFILE-TEXT-PARITY.md) and the document-tool records retain unsupported formats, encodings, font/locale differences and external application boundaries. These are documented support limits. The owner froze WMF/EMF capability work; further work is limited to reported errors. |
| Historical filename boundaries | [Historical materialization/comparison](RAW-HISTORY-PARITY.md#materializationcomparison-checkpoint), [folder archives](BROWSER-ARCHIVE-PARITY.md) and [safe individual-file transfers](RAW-HISTORICAL-FILE-TRANSFER-PARITY.md) are implemented and separately checked. Raw original-path checkout, working-tree mutation/comparison, literal folder promises/exports with raw descendants and submodule checkout resolution retain the explicit [namespace boundaries](REPOSITORY-BROWSER-NAMESPACE-PARITY.md). A native-host filename probe does not establish every filesystem's capabilities. |
| Provider and external transport acceptance | Native issue adapters, credentials, SSH, hooks, Git/LFS/SVN and Office adapters have their own bounded records. Authenticated public services, vendor-specific providers, receiving applications and real external permissions remain separate from private loopback/stub tests. |
| Intel and minimum macOS | Universal binary and deployment-target checks establish structure. Execution on Intel and the minimum supported macOS, including UI, helper and Finder workflows, remains unverified by those checks. |
| Localization and accessibility | The [history language checkpoint](qa/history-languages-2026-10-31.json) adds actual German/French native menu/header/filter consumers with literal metadata. The generated catalog retains English fallback where source translations cannot be used safely. Label counts do not establish every dialog's translation, VoiceOver reading order, IME behavior or keyboard usability. |
| Distribution and store terms | The [Build 73 installer](#build-73-installer--december-1-2026) has matching source and license notices. Store export requires distribution signing, provisioning and clearance of the [GPL/App Store terms](DISTRIBUTION.md#gpl-and-app-store-terms--unresolved-release-gate). The [submission draft](APP-STORE-SUBMISSION-DRAFT.md) records the proposed paid listing. |
| Publication | README, manual, offline Help and the screenshot site exist. Release downloads, store listing and any store submission must describe the actual accepted build. The owner will test locally before publication; no App Store upload or notarization has been performed by this checkpoint. |

## How checkpoints are interpreted

A family record separates its implementation, actual validation, failed attempts
and remaining limits. Native tests use private repositories/preferences and owned
process cleanup. A local focused pass does not silently certify signed Finder,
physical UI, a different SDK, complete hosted integration or unrelated dialogs.

The [October 28 image checkpoint](qa/metafile-spatial-effects-2026-10-28.json)
records 140 distinct focused Core methods cumulatively passing and both native
Git-engine workflows, with retained source-reference and fixture failures. The
[Log checkpoint](qa/log-lfs-family-2026-10-28.json) records its actual native
selection, progress, cancellation, refresh and cache-replacement scope. Neither
record marks the whole port complete.

The previous chronological blocker table is retained in
[the source history at 04a5d7f3](https://github.com/jfk-solutions/turtle-git-mac/blob/04a5d7f336178ec4f32627b10d1f73507a7728cf/docs/RELEASE-BLOCKERS.md).
Its old pending statements and run statuses must be read with later family
continuations; they are not the current feature backlog.
