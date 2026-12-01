# TurtleGit for Mac — full port tracking

The [release checkpoint](RELEASE-BLOCKERS.md) tracks the current installer,
exact app source and hosted validation. The [dialog ledger](DIALOG-COVERAGE.md)
and [source-resource review](PENDING-RESOURCE-REVIEW.md) track the remaining
TortoiseGit dialog and platform differences.

## Testing candidate and CI — November 27, 2026

[Signed build60](qa/signed-consolidation-build60-2026-11-27.json) is installed
for the next owner launch. Its exact app/runtime source is `da754caa`; the
[installation record](qa/signed-consolidation-build60-installation-2026-11-27.json) preserves
build59 for rollback and records that no user session was terminated or app
launched. The single universal build, strict signatures/role entitlements,
frozen Help/localization resources, bounded signed public-Core/Git check and
complete app/source archive round trips pass.

Build60 includes the post59 Compare/three-way caret and Reload fixes,
Commit/Working Tree/Revert primary-action authority, Import Patch Quit/Save
continuation, initial-read editor commands and stable Log pane geometry. No
new renderer work is included. Earlier dated records below retain their
original scope and are superseded by this candidate only for included behavior.

[Hosted run 45995227210](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/45995227210)
is still running against `da754caa`. Pages and SVN passed; the four initially
active lanes passed app/Finder and SwiftPM preparation. Commit/repository stopped
before testing on a GitHub artifact-list request timeout; GitHub refuses its
single-job retry while the workflow is active. The [recovery record](NATIVE-CI-RECOVERY-2026-11-26.md)
retains the prior failures and affected local repairs. A complete current hosted
pass remains required; neither this candidate nor the coverage ledger certifies
all dialogs or physical Finder/visual acceptance. No public release, notarization
or App Store submission has been performed.

## Compare presentation and localized workflow recovery — November 25, 2026

The [native presentation repair](qa/compare-native-selection-recovery-2026-11-25.json)
preserves caret and Unicode/multiline selection through the direct and SwiftUI
Compare presentation paths, including provisional reload projections and live
font changes. One Debug build and seven affected editor cases pass. The
[localized lists checkpoint](qa/localized-file-lists-recovery-2026-11-25.json)
passes six file/history locale processes, retaining earlier Settings passes.
The separate [handoff/selected-file checkpoint](qa/command-handoff-status-merge-recovery-2026-11-25.json)
passes its 34 distinct case/engine runs with affected-only repairs and no full
Core/native repeats. All recorded owned helpers are reaped.

[Signed59](qa/signed-consolidation-build59-2026-11-25.json) is packaged from
`1ad1d98f`; it includes the Browser/Rebase fixes, but not the later Compare caret
repair. The [owner-approved installation](qa/signed59-installed-2026-11-25.json)
reopened build59 and preserved build58 for rollback. The subsequent Reload
implementation and its validation limits are recorded in the current batch above.
Full corrected-source hosted, signed/physical and complete visual acceptance
remain separate; no new renderer work or public submission was performed.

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
Build59 now packages this correction in its frozen local candidate;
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
Initial failed assumptions and the exact repairs remain recorded. Five other
failures from the old d38 final editor receipt remain under source review; this
is not a complete hosted result. Signed56 and the installed app are unchanged.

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


## Clone acceptance and native history readiness — November 23, 2026

Successful Clone now keeps its bounded repository verification when cancellation
arrives after Git exits zero. Configuration cancellation, durable receipts,
current-owner adoption and read-only recovery retain their separate roles.
[Clone evidence](qa/clone-accepted-cancellation-2026-11-23.json) records seventeen
focused Core tests and two native engine passes.

Repeated same-key Log opening reuses its live history load instead of creating
another window. Blame pane focus uses guarded native readiness. The
[history checkpoint](qa/hosted-history-readiness-2026-11-23.json) records eighteen
distinct native case/Git passes cumulatively, with stale Blame/Browser/Log
fixtures and Graph compilation repaired separately from product defects.
All 51 logged owned compiler/receiver PIDs are absent. These changes are not in
signed55 or installed52; full hosted, signed/physical and owner acceptance remain
open. No new WMF/EMF work or publication was performed.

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

## Mixed Log activation and CI admission — November 23, 2026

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

## Current hosted evidence — November 22, 2026

Source9741751 has a successful Pages run and a failed macOS run. The
[diagnostic record](qa/hosted-ci-9741751-diagnostic-2026-11-22.json) preserves
actual job states and the small Statistics failure artifact. That artifact proves
a timeout at native alert OK dispatch, with the underlying cause still unknown;
other failed-step names do not prove their causes. No complete hosted pass is
claimed for this source or newer uncommitted work.

## Conflict reports and local candidate54 — November 22, 2026

The [Resolve/Sync report family](RESOLVE-CONFLICT-REPORT-PARITY.md) replaces fixed
reports with persistent native columns, stable typed sorting, captured clipboard
routes, selected-row checking and keyboard/accessibility menus. It retains
separate Resolve stage identities and Sync command/child ownership. Review caught
refresh-row, selection/focus and font issues before the single app build. The
[checkpoint](qa/conflict-report-family-2026-11-22.json) records twelve distinct
native case/Git passes cumulatively, including retained Resolve actions, owned
Sync recovery and existing refresh consumers. Fixture path/ownership failures
and focused repairs are retained. All 21 logged native PIDs are absent.

Separately, [signed54](qa/signed-candidate54-2026-11-22.json) is packaged from
exact75557ca8 with matching source, licenses and evidence. Static, two signed
helper phases and ZIP/source checks pass their stated scope. It excludes this
later report implementation, and installed52 remains unchanged. Corrected-source
hosted CI, physical UI/Finder, platform execution and whole-port acceptance remain
open. No public binary upload, notarization or Store submission occurred.

## History operation presentation and current dependencies — November 22, 2026

The [Log/Sync family](HISTORY-OPERATION-PRESENTATION-PARITY.md) stabilizes Log's
information, feedback and footer while retaining full diagnostic access. Sync
owns actual Resolve and nested Reset with captured preferences, root and backend;
completion waits for native/worker drainage. Native verification exposed real
duplicate-load and sheet-close races, now repaired. Eight distinct case/engine
pairs pass cumulatively after the recorded focused repairs. No Core suite was
repeated for these native consumer changes.

The [checkpoint](qa/history-operation-presentation-2026-11-22.json) also records
the dependency rebuild blocking this app checkpoint: shared MakeMaker PM staging
failed under parallel binding targets. Only those targets were serialized; the
corrected build reused completed components. All eleven preparation/promotion
operations passed, with original default kits preserved and independent current
Git/SVN/MergeDiff targets retained. Runtime builders used their standard ad-hoc
seals; no signed54 application or installation occurred. All 23 recorded native
compiler/receiver PIDs are absent. Full hosted, signed/physical and whole-port
acceptance remain open.

## Runtime source recovery — November 22, 2026

The [runtime record](qa/runtime-source-recovery-2026-11-22.json) identifies a
hosted source-download404 boundary, preserves dependency versions/digests while
moving Apache pins to archived releases, and adds diagnostic source identities
and a no-build `--fetch-only` entry. Actual remote archives and fetch-only inputs
verify; the grouped Python checks pass. This directly addresses the producer
blocking all app validation lanes. Native app/runtime builds, installed52 and
signed53 are unchanged; corrected-source hosted acceptance remains open.

## Native contextual keyboard entry — November 22, 2026

The [connected file/history batch](HISTORY-CONTEXT-ENTRY-PARITY.md) adds missing
Shift-F10/accessibility menu entry in Add, Synchronization incoming/outgoing
files and Blame's embedded Log. Existing commands, icons, Git operations and
selection ownership remain shared with pointer entry. Synchronization history
and reference/tag menus use current selected rows and real native owners;
Blame source/gutter selection and change navigation respect blocking owners.
The later [Resolve/Sync report family](RESOLVE-CONFLICT-REPORT-PARITY.md)
supersedes the old SwiftUI conflict-table accessibility gap. Physical, signed
and complete application acceptance remain open.

The [checkpoint](qa/history-context-entry-2026-11-22.json) retains six distinct
native case/engine passes after the recorded Sync source repair and fixture
corrections. Both local build invocations exit zero with their contradictory
local SDK diagnostics preserved. All seventeen recorded owned compiler/receiver
PIDs and workspace runtime images are absent. Installed52 is unchanged.

## Editor history and Clone destinations — November 22, 2026

Clone now derives the repository child directory from its initial clipboard or
history URL after applying the launch's exact-path policy. A Finder parent plus
`rough.git` suggests `parent/rough` before the URL field is edited. Subsequent
suggestions replace their previous automatic component; existing manual/Browse
and exact command-line target handling remain intact.

Merge's result history now belongs to the document and restores through its
current native pane across Classic/P4 presentation changes. Compare keeps its
ordered all-pane history and adds codec state to atomic format transactions.
Native writability and current-owner checks cover Save completion, Undo/Redo,
source/format choices, typing, clipboard and Find replacement. Saved output
baselines and targets remain outside restorable edit snapshots. Reload and
retirement still reset history.

The [family review](EDITOR-SAVE-HISTORY-READINESS-PARITY.md) and
[checkpoint](qa/editor-clone-save-history-2026-11-22.json) record three focused
Core methods, the Debug build and fourteen native case/engine pairs passing
cumulatively. Fixture actor isolation, read-only policy setup and retained Save As
root/lifetime failures remain in the record; only affected native consumers were
rechecked. Help and localization resources match the built app. All 22 logged
owned compiler/receiver processes and workspace runtime images are absent.

The [completed d368 hosted snapshot](qa/hosted-d368-terminal-summary-2026-11-22.json)
records actual terminal lane failures without inferring causes from step names.
Matching corrected-source hosted success, wider physical/signed/platform and
complete source-dialog acceptance remain open. Installed52 and signed53 are not
updated by this batch.

## History, Browser and Export recovery — November 8, 2026

Browser refresh and folder navigation now cancel pending stored-file delivery
without discarding ownership of its actual worker. Directory and transfer
inventory reads retain the backend accepted with their snapshot. Closing the
Browser waits for its owned children and physical parent detachment, while
accepted external file promises retain their independent captured lifetime.
Native drag admission also binds the originating hit row or tree item.

Log retains Graph's saved visibility and source default position. Its header
menu starts after Graph; Follow temporarily hides it and restores the saved value.
The containing-reference dialog follows the optional list font, keeps a compact
subject/Show log row and carries captured actors through Log, Browse, Compare and
owned pickers. Stale menu selections and parent epochs cannot dispatch later.

Ordinary Export now refuses destination or parent replacement before publishing
its archive. Git command completion remains distinct from filesystem publication;
a refused target retains its diagnostic and reviewed recovery path.

The [family contract](HISTORY-BROWSER-RECOVERY.md) and
[grouped checkpoint](qa/history-browser-recovery-2026-11-08.json) distinguish
production repairs from stale receiver assumptions, actual checks and remaining
acceptance. Graph gesture receivers now use real zoomed geometry and owner
receipts. The separate ordinary Merge Save/history failure and complete matching
hosted, physical/signed and whole-port acceptance remain open. Installed52 and
the immutable signed53 candidate are unchanged.

## Finder cache and image recovery — November 7, 2026

Finder publication now plans a complete root cohort once and patches affected
entries while retaining unrelated cold path maps. An unchanged retirement avoids
copying those maps or rewriting the warm archive. Independent nested repositories,
ancestor contributions, exact UTF-8 names, overlay/index flags and publisher
leases remain protected. Cancellation checks also cover long merge scans. A
changed large archive still requires copying and serialization; the source
optimization is not a new signed-build timing guarantee.

The Metafile family now keeps bounded, conversion-local immutable raster/coverage
reuse while charging the original work budgets. A conservative admission pass
rejects excessive unconditional embedded playback before painting; unusual state
uses the existing runtime guards. Explicit-zero and floating-point-rounded
zero-area draws remain accepted. The original excessive-playback fixtures retain
their bytes, and a separate single-child fixture preserves coverage-budget refusal.
Native and Core image consumers distinguish the recorded background checkpoint,
intrinsic bitmap, composited texture and actual final pixels, retaining independent
colour, alpha, palette, stride, transform and Windows pixel controls.

The [batch checkpoint](qa/cache-metafile-recovery-2026-11-07.json) records
98 distinct focused Core methods and fourteen native case/engine pairs passing
cumulatively. It retains the initial nested-merge/fixture/budget failures and
rechecks only affected source families. The complete Windows interpolation and
quality passes were retained rather than repeated. All twenty logged owned
compiler/receiver processes are absent. Installed52 and the immutable build53
package remain unchanged; these newer source changes require a later signed
candidate and do not establish complete hosted or upstream-dialog acceptance.

## Local candidate consolidation — November 7, 2026

The [tracked-branch consumer correction](qa/reference-tracking-consolidation-2026-11-07.json)
now waits for actual picker cancellation and accepted-child detachment before
checking configuration and mutation state. It holds a real Git tracking write to
check F5/Close/Quit gates deterministically. Both Git engines pass the connected
family; original byte, reference and ownership assertions remain. Production
behavior and the previously checked Core/Debug app were unchanged.

[Signed build53](DISTRIBUTION.md#signed-local-testing-build53) now has its own
clean source identity, signed package and matching source archive. Its
[checkpoint](qa/signed-candidate53-2026-11-07.json) records cumulative signed
Git/image checks and a private shipping-app Commit/Log/Push/Clone walkthrough.
Installed52 remains unchanged. The walkthrough exposed slow normal Quit while
merging the large Finder warm cache; the next implementation batch addresses
publication, replacement and retirement work without losing unrelated roots.
Complete corrected-source hosted, candidate53 Finder and full-port acceptance
remain open.

## Push and Clone accepted results — November 7, 2026

The connected Push/Clone family now preserves actual command receipts through
later cancellation, hooks, inspection and retirement. Post-push warnings remain
visible without relabelling completed publication. Follow-ups retain the accepted
repository settings and wait for owned native windows/workers to drain. Clone
inspection and SSH configuration can be cancelled and retried without cloning
again. Verified Finder registration is separate from workspace adoption; a Quit
transition refuses a queued adoption while retaining registration.

The [batch record](qa/push-clone-recovery-2026-11-07.json) retains 56 focused Core
passes and 28 native case/engine pairs passing cumulatively, including initial
failures and affected repairs. Installed build 52 remains unchanged. Complete
hosted, physical/signed and full source-parity acceptance remain open.

## Stash and Submodule recovery — November 7, 2026

The connected Stash workflow now owns identity repair, preserves actual command
results through later reference-read failures and refreshes repository views after
retired operations drain. Replay retains saved changes with an unknown stash
identity and requires explicit recovery rather than retrying or popping it.
Submodule Add starts Browse at the reviewed folder/key; Add, Update, Sync, Diff
and Conflict preserve accepted backend settings, partial results and native sheet
ownership. Optional Update discovery cannot replace a completed Git result.

The [batch record](qa/stash-submodule-recovery-2026-11-07.json) retains initial
failures and focused repairs. Forty Core cases and 34 native case/engine pairs
passed cumulatively, using one grouped checkpoint followed only by affected
rechecks. This source batch does not update installed build 52. Full hosted,
physical, signed and remaining upstream parity acceptance are still separate.

## Reference filter publication — November 5, 2026

The [connected filter family](REFERENCE-BROWSER-FILTER-PARITY.md) now follows
the pinned browser's one-second typing/field timer. Draft edits keep accepted
rows and selection stable; cached model and native table projections avoid
whole-catalog filtering, sorting, cell-signature and selection scans on every
draft repaint. Clear, Escape, namespace navigation and refresh remain immediate.
Owned child/rename/read/close transitions retain cancellation, and Quit drains
pending delays before continuing its existing document policy. A declined Quit
resumes only still-live drafts. Commit's existing Check/Uncheck group menu also
gets the shared command icons and owning preference.

One Debug build and eight native case-and-engine combinations pass, including
actual controls, held stale completions, native cache consumers and a real dirty
document declining Quit. The existing source range-picker assertion now awaits
actual release before checking the original pair and exactly-once result.
[The checkpoint](qa/reference-filter-publication-2026-11-05.json) retains that
failure and passing-output diagnostics. No Core algorithm or installed build
changed. Complete hosted, physical/signed and whole-port acceptance remain open.

## Switch tracking and Finder owners — November 5, 2026

The [connected checkpoint](qa/finder-switch-owners-2026-11-05.json) fixes Switch
tracking being reset by an unchanged native branch-name write-back. Real UTF-8
name edits still apply the upstream suffix rule; all three tracking states,
reference defaults, native callbacks and busy/retired ownership are retained.
One Debug build and fourteen native case-and-engine combinations pass: full
Switch source/pickers/progress, Finder cold/warm launch and cache Settings/
lifecycle/roots. The Finder corrections concern actual utility discovery,
asynchronous Service delivery, private application identity and explicit fixture
window/path ownership. Initial failures and passing-output diagnostics remain in
the record. No Core suite was repeated and installed build52 is unchanged;
complete hosted, signed/physical and full source/layout acceptance remain open.

## Compare/Merge document owners — November 5, 2026

The [connected local checkpoint](qa/compare-document-owners-2026-11-05.json)
passes complete editing-history scenarios with both Git engines and all six
Compare/Merge header command/ownership case-and-engine combinations. Mounted
replacement hosts use production sizing and exact editor/viewport ownership;
zero-sized viewports retain pending caret restoration until native layout resumes.
System AX assertions remain intact, with per-call traces, public paged root
queries and bounded publication retries. The initial local root query failure
and the earlier hosted timeout remain distinct diagnostics. These fixture and
workflow corrections change no product/Core code and are not a new installed
build or complete hosted/physical/source-parity acceptance.

## Installed consolidated local build52

[Build52](qa/signed-consolidation-build52-2026-11-03.json), source `3702643e`,
is installed and left closed; build51 is preserved for rollback. It consolidates
the earlier Commit, Finder, Settings and Switch repairs with the connected
cache/readiness continuation. Universal signing, exact resources, source/install
inventories and the candidate-specific signed Git sandbox probe pass. Installation
precedes ZIP compression; the subsequently accepted local package also passes
copy/extraction inventories and strict seals.

The connected cache/readiness source continuation separates ordinary workspace
facts from optional overlay publication, preserves strict Services/registration
requirements and retains worker cancellation/drainage. Large cache bodies retain
their exact and legacy fields without Foundation JSON object-key sorting.
Its [grouped checkpoint](qa/finder-readiness-publication-2026-11-03.json) passes 69
focused Core checks, the Debug build and eight native case/engine pairs. The
installed private 34,304-path check observes usable workspace commands at 1.225s
while Finder publication continues, and correct Commit rows at the first successful
5.569s observation. Automation overhead, sparse sampling and warm filesystem state
limit those measurements. This closes the demonstrated foreground/publication
coupling in that bounded workflow, not every startup or Finder acceptance gate.
The nested-folder Finder attempt does not establish access/registration/badges or
cold command delivery; its windows/app are closed and test records/preferences
removed or restored. See the
[acceptance queue](RELEASE-BLOCKERS.md#current-acceptance-queue) for current gates.
Complete hosted CI, physical/platform and full-port requirements remain open.
No public binary upload, notarization or App Store submission occurred.

## Direct file-list Revert — November 3–4, 2026

Commit, Add, Status, Log Working Tree and workspace file-list actions now retain
the captured selection through confirmation and progress instead of inserting
the repository/Finder selection planner. The source's modified/type-change
ordinary-file warning defaults to Yes. Mixed unversioned/ignored selections keep
their actual Git error and recovery copies; Retry retains the complete intent
and captured disposal policy. Parent cancellation, sheet dismissal and forced
retirement keep their actual workers and access alive until drainage.

The [grouped checkpoint](qa/revert-direct-selection-2026-11-03.json) records 43
distinct Core methods passing cumulatively, the bundled mixed/read subset, one
Debug build and eight native case/engine combinations. The first Core run caught
a rename-counterpart Retry policy regression; its targeted repair retains the
existing recovery and symlink assertions. Native fixture API, route-admission and
retired-owner corrections retain the original behavior checks. All 11 attempted
receivers are reaped and independently absent. Four native list routes are
exercised; workspace physical/menu acceptance remains separate. Installed52 is
unchanged; complete hosted, signed/physical and full-dialog acceptance remain open.

## Commit read feedback and file-action consumers — November 4–5, 2026

Optional lock/template notices now remain with the accepted Commit file list
after alert acknowledgement. Hide/reset/retry retain unrelated diagnostics and
retire only the corresponding ownership warning. The fixed feedback area preserves
the actual report/header geometry. Regex list/editor content sizes are explicit,
and primary file menus retain concrete per-owner eligibility checks.

The [grouped checkpoint](qa/commit-file-actions-feedback-2026-11-04.json) passes
one Debug build and nine native cases/engine combinations. Core code is unchanged
and its suite was not repeated. All 11 attempted receivers are reaped and absent.
Current `f7a0a97f` CI exposed an older compiler rejecting the discarded function
returned by workspace Revert; this batch uses an explicit discard. Corrected-source
hosted confirmation remains open. Installed52 is unchanged.

## Native Log label and history projection continuation

The older hosted replay checkpoint reached a nil cell in a fixture-created,
unmounted table coordinator. The [connected fixture batch](qa/log-history-projection-native-2026-11-03.json)
mounts actual hidden message tables for the complete label/history-walk family,
retains rows/counts/selection/graph/ref metadata and exact repository bytes, and
checks captured native callback retirement. Both Git engines pass. The initial
intrinsic-size assertion was repaired for production's explicitly fixed host
sizing; actual mounted viewport/message dimensions remain asserted. No app/Core
build or Core suite was repeated, and installed build52 application code is unchanged.
The full default receiver and current hosted requirement remain intact.

## History feedback and warning presentation — November 1, 2026

History information, structured reference deletion warnings and related native
feedback now use safe named-field presentation instead of looking up Core prose
containing Git metadata. Log, References, RefLog, Rebase, Graph and Sync retain
count rules, warnings, action choice/default indices and byte-identical diagnostics.
The [batch record](qa/history-feedback-languages-2026-11-01.json) distinguishes
implementation and checkpoint evidence from pending physical/signed/full-port
acceptance. Installed build48 predates this source continuation.

## Connected hosted native recovery — November 1, 2026

Seven actual hosted failures are addressed as one batch: same-content UDiff
reload/Undo admission, selected historical folder provider/promise names,
unavailable child-commit Log pins, account-home root aliases on older Foundation,
and three receiver capture/readiness corrections. Native commands and ordinary
typing wait for the adopted document reset; submodule pins are verified in the
captured child without changing parent namespace or general-history policy.
Directory metadata uses the selected item, while Root/explicit-directory and raw
filename guards remain separate. Account root aliases are rejected lexically
without filesystem access, symlink resolution or whitespace trimming.

The [grouped record](qa/hosted-native-recovery-2026-11-01.json) retains exact
hosted failures and source boundaries. Five focused Core methods, the Debug app
build, historical transport and Unified Diff/submodule Log/image question/targeted
metafile checks pass; native families use both Git engines. The initial retired
Log wait was corrected to observe actual worker drainage. Finder provider passes,
but its effects receiver was interrupted by a Quit AppleEvent from Vorssaint;
remaining effects and ownership acceptance are pending that external interruption.
No/Yes, worker/sheet, byte/index, one-transaction Undo and stale-owner assertions
remain; default CI coverage is unchanged. Passed checks are retained, and
installed48 predates this family.

## Installed consolidated local build48

[Build48](qa/signed-consolidation-build48-2026-10-31.json), source `d6ac61b8`, is
installed and left closed. It consolidates the editor Open/menu/selected-block,
Blame caret/navigation, history language and Sync tag authority batches. Build47
is retained for rollback. Universal code, strict signatures/entitlements, 206
runtime entries, exact Help and all compiled language payloads, ZIP/source archive
and installed inventories pass. One owned signed public-Core/Git probe passed;
its parent and observed child are independently absent. No workflow suites were
repeated for assembly. No shipping GUI/physical Finder, complete hosted CI,
minimum macOS/Intel execution or later Store distribution is inferred.

## Blame document-owned recent-history publication

The [Blame workflow batch](qa/blame-recent-publication-2026-10-31.json) keeps
successful initial/replacement annotations usable when recent-bookmark or archive
storage fails. Save warnings are separate from real Git/decoding errors. Reload
retries registration for the exact loaded model, path, revision, grant and archive;
closed/replaced callbacks refuse publication. Retained undecoded data joins MRU
only after a successful readable HEAD projection, and historical entries remain
excluded. The user guide and offline Help now lead with native usage; source and
historical check details have their separate [reference](BLAME-FILE-OPEN-PARITY.md).

The Debug build and four native case/engine pairs pass. Only Services repeated
after a fixture access-level compiler repair; no Core suite or passing Open/build
cohort was repeated. All five owned receivers are absent. Installed46 predates
this continuation. Complete hosted/physical/signed acceptance and the separate
narrow linked-worktree metadata-authority gap remain open.

## Connected editor CI admission and image inventory

The [editor CI repair batch](qa/editor-ci-family-2026-10-31.json) corrects stale
scene admission expectations: local/Open/Help readers bypass unrelated Git setup,
while real patch review/generation retain their captured preparation barrier.
The complete native image consumer inventory now runs in bounded serial cohorts
with exact name/hash plans, per-image state and retained timeout evidence.
Historically named but supported images use independent positive pixel oracles;
517 genuine malformed inputs retain their refusal assertions.

Scene checks pass with both Git engines. Combined initial and affected-only system
runs cover all refusal cases; positive/lifecycle and historical-positive routes
also pass with bundled Git. Passing cohorts were not repeated. All16 owned
receivers are absent; no Core suite, app build or installed app launch was needed.
Build46 is unchanged. Complete hosted CI and the newly observed selected-file
Services Blame failure remain open; the next source batch reviews nonfatal recent-
history persistence and captured document ownership together.

## Installed consolidated local build46

[Signed build46](qa/signed-consolidation-build46-2026-10-31.json), `0.1.0 (46)`,
is installed from exact clean `9ebe7e98`, with build45 retained for rollback. It
consolidates the connected report, account-home and creation/Finder workflows
below. The universal signed build, strict seals, exact packaged Help, complete
ZIP/source/install inventories and one sandboxed public-Core/packaged-Git probe
pass. All owned probe processes exited. No local feature/Core/native suites were
repeated, no installed UI was launched, and Finder/Dock were not restarted.

Pages for this source succeeded; the macOS run is still pending behind older
active lanes. Later Merge-scene and metafile-consumer fixture work remains
separate from this frozen candidate. Owner acceptance, complete hosted CI,
physical/signed Finder grants, full source/layout/accessibility, Intel/minimum-OS
and final distribution/Store gates remain open. No public binary was uploaded.

## Connected creation and Finder lifecycle

The [creation workflow batch](qa/creation-finder-lifecycle-2026-10-31.json) adds
automatic Finder registration for verified new worktrees through both direct
creation and Worktree List Add. It retains captured destination/common metadata
authority, waits for durable cache/recents publication and offers registration-only
retry without repeating accepted Git creation. Cancellation and retirement retain
real worker/scope ownership and refuse late UI publication.

Shared reference controls now deliver one accepted focus request through native
attachment/enablement/sheet completion. Branch/Tag and Worktree separately admit
new pickers and results from the exact picker they own; the old shared predicate
rejected valid results. Reference Cancel preserves drafts/options without a new
read or focus request, and captured Worktree controls refuse stale form callbacks.

The Debug build and three affected native cohorts pass with system Git after the
recorded source and fixture repairs. Passing cohorts and the unchanged Core suite
were not repeated. All owned receivers are absent. Installed45 is unchanged; this
does not prove current-source hosted CI, physical/signed Finder grants, complete
source parity or App Store readiness.

## Account-home defaults and path interpretation

The [connected path batch](qa/account-home-workflows-2026-10-31.json) gives report
discovery/redaction/choosers, SSH key-folder suggestions, Merge/Open/completion,
image loading and Finder home patterns a shared current-account location policy.
The account lookup is bounded, thread-safe and cached once per process. Explicit
folders and grants retain their existing authority; Git environment/configuration
and private cache storage keep their separate home policies.

One Debug build,35 focused Core methods and three grouped native cohorts pass.
Only the Paths cohort was retried after its driver indentation and stale Export
caption/load-readiness fixture repairs. No full Core or unrelated native suite
was run. The manual/offline Help and site checks pass. Installed45 predates this
source continuation; real signed/default-folder and broad platform acceptance
remain separate.

## Connected problem-report workflow continuation

The [report workflow batch](qa/support-workflow-continuation-2026-10-31.json)
adds retained report/recovery ownership, cancellable imports that preserve the
reviewed draft through actual worker drain, stable feedback geometry, contextual
Help and a termination-only IPS summary fallback. Accepted atomic Save keeps its
existing ownership. The new [user guide](REPORT-PROBLEM.md) is in the offline
book and guide-first manual. No uploader or server solution workflow is added.

One Debug build,13 focused Core methods and the connected native receiver pass.
The initial native fixture assumed NSButton subviews for SwiftUI controls; only
the repaired native check was repeated. This invisible run used contextual F1
and captured cancellation receipts when public accessibility had no actionable
button. Physical button clicks and signed scopes remain separate. All owned
receivers drained/closed/reaped. Installed45 predates this source continuation.
No full Core or unrelated native suites were repeated.

## Historical local testing build45 and guide-first manual

[Signed build45](qa/signed-consolidation-build45-2026-10-31.json), `0.1.0 (45)`,
was installed from exact frozen `416fa56b` source; build44 is preserved for rollback.
It includes the retained utility ownership and explicit Store-listing policy.
The universal signed build, sandboxed packaged Git probe, exact Help and local
ZIP/source archive inventories passed. Actual About shows build45 and the disabled
Store action. Actual About and global Settings retain their utility on reopen;
Settings Cancel/normal Quit and selective geometry cleanup completed. The Updates
process exited normally before inspection, so that installed acceptance is not
claimed. All three owned app processes are absent and both preference dictionaries
match their launch snapshots. No repository was selected or new grant issued.

The full `416fa56b` CI run stopped every lane at the shared workflow guard before
compilation: the new Statistics evidence upload had not been registered. The
[exact contract repair](qa/statistics-evidence-lane-contract-2026-10-31.json)
keeps the immutable original inventory and passes20 focused methods; corrected
hosted integration remains required. No further app/Core/native checks were run.

The [manual navigation batch](qa/manual-navigation-2026-10-31.json) opens with49
user guides, retaining73 references and395 source audits through explicit scopes.
All517 documents remain searchable, with static no-JavaScript navigation and
loading/error fallbacks. One grouped site checkpoint and local browser review
passed. Historical gaps remain in the audit documents. Public deployment is
tracked separately; this website and CI-only continuation is not a rebuilt app.

## Current consolidation and utility ownership — October 31, 2026

[Signed local build44](qa/signed-consolidation-build44-2026-10-31.json),
`0.1.0 (44)`, is installed from exact source `23f85514`. It includes the Log
ownership, command diagnostics, Blame artwork and fixed Commit feedback layout.
The local ZIP has a matching tracked-source archive; neither was publicly
uploaded. Universal signatures, packaged runtime checks and archive/install
inventory passed. Build43 is preserved for rollback. Installed About was
observed; this is not physical acceptance of every workflow.

The subsequent [utility/distribution batch](qa/utility-distribution-ownership-2026-10-31.json)
keeps retained and pending utility owners ahead of Cocoa's advisory reopen flag,
while explicit workspace commands and ordinary reopen after Close remain
available. About and Updates distinguish local build configuration from a
published App Store listing; no listing is configured and no generic Store
launch is offered. The controlled native checks cover ownership through factory,
activation, command queue, error acknowledgement and retirement. The installed
About Close/reopen observation has ambiguous callback timing and does not prove
that an active About window itself caused an unwanted workspace.

One Debug build, two focused Core methods and grouped utility/About/update/
diagnostics/Services checks pass. Fixture-only failures and affected retries are
retained. This newer source family is not installed in build44. The hosted
Services/line-menu consumers and classic GDI fixture contracts have their own
[focused native](qa/native-service-line-host-2026-10-31.json) and
[14-method Core/native](qa/classic-gdi-fixture-contracts-2026-10-31.json)
checkpoints. A single instrumented Statistics ownership diagnostic passes;
[the older hosted timeout remains unexplained](qa/statistics-export-diagnostic-2026-10-31.json).
Complete corrected-source CI, signed acceptance of the newer source, hardware,
accessibility and the explicit source/layout gaps remain release gates.

## Log comparison and refresh continuation

The [Log ownership batch](qa/log-refresh-ownership-2026-10-31.json) retains
coalesced repository/manual refresh requests until reload can actually start.
Unified/followed comparison completion preserves other history/file-navigation
owners. Whole-revision requests survive incidental same-selection detail loading;
changed selections cancel captured work. Close cancels pending comparison work
and waits for drain, while forced retirement retains its completion ownership.
A closed model stays retired; reopening uses a fresh model.

One incremental Debug build and the grouped native Log checks pass with both Git
engines. The existing parent/working comparison, grouped merge/Revert and unified
routing assertions remain in the group. The old hosted wait reused a retired
model; the fixture now has named stages, observable reload admission and private
state, with the initial fixture compilation failure retained. No Core suite was
repeated. This source continuation is included in build44; wider physical,
signed and corrected-source hosted acceptance remain open.

## Installed local testing build43

[Signed build43](qa/signed-consolidation-build43-2026-10-31.json), `0.1.0 (43)`,
is installed from clean source `e2c1f19c`. It consolidates the local patch-document
and utility/local Merge startup continuations below, including the isolated
selected-Git metadata probe. Context Settings and repository commands retain
actual configuration and authority preparation; every build42 workflow remains.

The universal signed build, strict seals, eight owned code components, 206 runtime
layout entries, 96 Help source members and all 6,382 ZIP/install members pass.
One private sandbox parent executes the packaged Git/public-Core local-tools
workflow and the new poisoned-config/context metadata probe. Ordinary Git calls
reach their preparation barrier; cancellation and temporary cleanup pass.
No unchanged native/Core family suite was repeated for packaging.

Build42 is retained for rollback. The app was closed at installation and left
closed; Launch Services registration succeeded without a Finder/Dock restart.
This is a local development signature, with no notarization, public binary
release or Store submission. Physical Finder/current UI, wider source parity,
minimum-OS/Intel and complete corrected-source hosted CI remain separate gates.


## Utility and local-tool startup continuation

The [utility startup batch](qa/utility-startup-2026-10-31.json) opens About, Help,
other application utilities, global Settings and local Merge Open/two/three-way
inputs without unrelated Git configuration or saved-repository preparation.
Context Settings, Git-backed patch review/generation and Git-first FIFO retain
their existing readiness and authority. About and engine Settings use an isolated
owned version probe; ordinary Git commands, including generic `--version`, keep
their configuration barrier.

Two focused Core methods and four native case/engine pairs pass after the recorded
malformed-configuration repair. All owned native receivers are reaped. The
screenshot refresh could not obtain native computer-control state; the private
preview was terminated and verified absent, with no new images published. The
existing light/dark screenshots remain. Both source batches are now included in installed build43; build42 predated
them.

The older build41-source hosted Core failure is the already repaired WMF text
background mismatch; its [earlier scoped checkpoint](qa/metafile-wmf-text-background-2026-10-30.json)
remains the evidence, without another local rerun. That run's distribution lane
is still active. A complete corrected-source hosted pass, fresh physical
acceptance and the remaining full-port/release requirements remain open.

## Historical installed local testing build42

[Signed build42](qa/signed-consolidation-build42-2026-10-31.json), `0.1.0 (42)`,
is installed from clean source `5eda4182`. It consolidates the Finder snapshot/
saved-permission, clicked-row activation, Browser footer and Sync SSH options
continuations below. Commit now keeps asynchronous feedback in the existing
fixed toolbar row; Amend, author/date reads and cancellable file operations no
longer move the message editor, lists or headers. The
[feedback checkpoint](qa/commit-feedback-layout-2026-10-31.json) records both
presentations, actual geometry and its accessibility/physical limits.

The signed universal build, strict seals, eight owned code components, 206 runtime
layout entries, 96 Help source members, focused sandbox local-tools execution,
and all 6,382 ZIP/install inventory members pass. Build41 is retained for rollback;
no user app was terminated, no shipping UI was launched and Finder/Dock were not
restarted. Earlier build41 physical checks remain scoped to that build. Current
physical Finder/large-repository acceptance and a complete corrected-source
hosted CI pass remain open. No public binary release, notarization or Store
submission occurred.

The [subsequent startup/document batch](qa/startup-document-delivery-2026-10-31.json)
removes unrelated Git configuration and saved-repository initialization from local
patch viewing. Git requests retain ordered readiness and authority. It also
repairs the older hosted first-use Services and chart-export fixture expectations.
Eleven distinct native case/engine pairs pass cumulatively after the recorded
affected-only repairs. Public and bundled Finder documentation now agrees with
the single Open Service. Installed build43 now includes this continuation; complete corrected-source
hosted CI remains required.

## Historical source continuations included in build42

## WMF text-control background continuation

The [WMF text checkpoint](qa/metafile-wmf-text-background-2026-10-30.json)
reproduces and resolves the hosted comparison failure without changing the
renderer. Original WMF null-pen edges are transparent; the EMF text control
painted them white. Explicit PATCOPY background derivatives now make the text
inputs equivalent while preserving every existing wire and separate alpha
assertions. Five focused Core methods and both native workflows pass with exact
RGBA equality. Hosted confirmation remains required; installed build41 is
unchanged.

## File activation and Sync options continuation

The [connected checkpoint](qa/file-activation-sync-options-2026-10-30.json)
fixes source clicked-row activation in four status-list dialogs and Repository
Browser, stable Browser footer geometry, and prepared SSH identity ownership
through full Fetch/Pull options and remote-reference picker cancellation.
Sixteen native case/engine pairs pass across system and bundled Git; failures
and affected-only repairs remain in the record. These app-only changes did not
rerun Core. Installed build41 predates both this and the Finder continuation.

The build41-source hosted run reports a long-caption native readiness failure
(now repaired locally with both engines) and the later diagnosed WMF text
background mismatch, whose scoped repair is recorded above. Other lanes continue; a complete corrected-source hosted pass remains required.

## Finder startup and saved-permission continuation

The next source batch reuses live/restart snapshots written by this process,
avoiding another complete decode on the next queued cache transaction. External
file changes still invalidate reuse. Registration and Services commands resolve
saved permissions on workers, including distinct primary grants for multi-root
transport, while retaining cancellation, stale-record and chooser ownership.
See the [publication](FINDER-PUBLICATION-PARITY.md#reuse-of-locally-written-snapshots--october-30-2026)
and [registration](FINDER-REGISTRATION-PARITY.md#saved-grant-preparation--october-30-2026)
continuations and their [grouped checkpoint](qa/finder-startup-reuse-2026-10-30.json).
Sixty distinct Core methods cumulatively and twelve native case/engine pairs pass;
the record retains the two fixture failures and affected-only repairs. Build41
predates these changes. Broader installed/Finder/large-repository acceptance
remains separate.

## Installed local testing build41

[Signed build41](qa/signed-consolidation-build41-2026-10-30.json), `0.1.0 (41)`,
is installed from clean source `87701028`. It includes the Commit column-ownership
and Finder encoding batch. Frozen inputs, strict seals, eight universal app-owned
components, all 206 runtime layout entries, 96 Help source members and the
6,382-member ZIP/install inventory checks pass. One signed sandbox parent
executes the packaged local-tools public-Core workflow; it does not exercise
Finder or shipping UI.

A separate installed acceptance session verifies Classic row selection/message
editing, initial saved columns, actual Git Gui double-click Stage/Unstage,
interface return, Log commit/file selection and read-only comparison, the bordered
Remote list, and Settings Cancel/OK. Only a private repository was changed; its
index/preferences/registration were restored and the app quit normally. The
first ready workspace observation followed the folder-open action by about
9.3 seconds including tool overhead; this is not a general startup benchmark.
Build39 is preserved for rollback. Current-source hosted CI, wider Finder/large
repository acceptance and the remaining full-port requirements remain open.
No public binary release, notarization or Store submission occurred.

## Historical prepared local testing package40

[Signed build40](qa/signed-consolidation-build40-2026-10-30.json), `0.1.0 (40)`,
consolidates the current source and Help from clean revision `3ef55703`.
Universal signing, frozen inputs, packaged Help, focused signed-parent Git and
19-case metafile execution, and all 6,382 recorded ZIP round-trip members pass.
The metafile phase includes eight exact captured Windows HALFTONE pixels.
An inapplicable unsigned-validator invocation is retained separately; signed
helper execution passed through its actual sandbox parent. All probe parents and
observed helpers are absent, with no forced cleanup.

At that checkpoint build40 was packaged without installation or public release.
Build39 remained selected for TurtleGit application/URL handling. Full current-source hosted CI and remaining dialog/end-to-end
acceptance are open; this checkpoint does not certify the complete port or
App Store distribution.

## Historical installed local testing build39

[Signed build39](qa/signed-consolidation-build39-2026-10-30.json), `0.1.0 (39)`,
is installed from source `fa5f05fe`. It isolates Classic Commit's file-table
presentation from message typing and opens the first-use Finder permission picker
at the selected folder. Valid saved access avoids another picker. The signed
universal build, strict seals, frozen source inputs, packaged Help, private
packaged-Git sandbox probe and ZIP/install inventory checks pass within the
receipt's stated scope. Build38 rollback copies remain available.

The owner confirmed that build38's Add to TurtleGit registration, Finder menus/
badges and cold Finder Commit command work. That feedback does not establish
every dialog's visual parity or complete minimum-OS/Intel acceptance. Build39's
folder targeting and Commit presentation have their own bounded native evidence.
Later source continuations, including the WMF HALFTONE work, are not installed
in build39. A complete corrected-source hosted CI pass and final distribution
acceptance remain open. No Store submission or public binary release occurred.

## WMF HALFTONE and connected playback continuation

The [October 30 rendering checkpoint](qa/wmf-halftone-sampling-2026-10-30.json)
replaces the measured Bitmap16 shrinking approximation with independently
reconstructed integer sampling. Serialized and immutable source-DC copies retain
original rounded transfer geometry, signed reflection, clipping and bounded work.
The connected repair adds WMF SetPixel and preserves transparent unpainted output
and the measured null-pen rectangle edges.

Sixteen focused Core methods pass cumulatively after the recorded failures and
affected-only repairs. The retained Windows corpus covers 612 basis/color cases,
400 original sampling cases and 55 full-frame signed/historical cases. Both native
Git-engine checks pass, with private repositories and hidden windows; both owned
receivers were reaped and independently absent. Universal helper and Debug app
builds pass. This source continuation is not installed in build39. Affine and wider
source-size/enlargement profiles, independently captured signed self copies and
fractional/embedded null-pen rectangles remain explicit limits; this is not
complete WMF/EMF or whole-port certification.

## Graph framing and first-use manual continuation

The [graph/manual checkpoint](qa/graph-framing-first-use-manual-2026-10-30.json)
corrects enhanced-metafile header bounds shared by Statistics and Revision Graph.
The header now uses inclusive endpoints; authored vector coordinates, drawing
record bounds and physical frame stay unchanged. The native checks distinguish
transparent pre-Picture coverage from the final filter's legitimate edge mixing,
retaining complete images and original-coordinate geometry checks.

Five focused writer Core methods and six native case/engine pairs pass after the
recorded repairs. Both Git engines cover Statistics formats/styles/appearances
and shared Statistics/Revision Graph rendering. All ten attempted receivers,
including failed attempts, were reaped and independently absent. No unrelated
suite was repeated. The first-use manual now explains extension activation,
folder grants and registration separately, uses the actual Watched Repositories
settings path, and documents staging double-clicks. Bundled Help is regenerated
and checked. Installed build39 does not contain this continuation; complete
corrected-source hosted and release acceptance remain open.

## Previous local testing build38 checkpoint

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
Finder badge/cold-command acceptance.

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

## Native file interactions and standalone Open checkpoint

The [grouped native checkpoint](qa/native-file-interactions-2026-10-29.json)
repairs two production timing defects found by the hosted run: Commit checkbox
focus no longer expires the unchanged row action, and completed progress menus
use current owner availability instead of a stale SwiftUI snapshot. Add and
Resolve retain independent live keyboard guards; Clone, Fetch, Sync and Reset
already provide their complete live predicates. Row identity, operation/policy
boundaries, Quit, retirement and once-only callbacks remain enforced.

Commit identity/staging and Revert/retained Add/Resolve checks pass with both Git
engines. The older standalone Open fixture now exercises the existing asynchronous
Save-first Mark Resolved contract with held choices, cancellation and retirement;
its focused check passes. One fixture compilation mistake was repaired without
changing production immutability or dropping assertions. First Start now preserves
unchanged custom SSH authority, captures the selected URL before panel teardown,
and consumes reentrant replies once. Its six engine/case checks pass with actual
security bookmarks; the exact hosted bookmark failure remains unconfirmed. A
PowerPoint fixture compiler-limit repair preserves the descriptor schema and passes
its focused automation check. Eighteen native cases/engine pairs pass in total;
no Core or unrelated native suite was repeated.
Installed build37 predates these production corrections. Complete hosted CI and
physical Finder registration/cold Commit/badges remain open.

## Current Finder acceptance and pending-control review

The [installed build37 first-use check](qa/installed37-finder-first-use-2026-10-29.json)
reached the private repository in Finder and observed the intended creation,
registration and utility commands. Services contained only Open in TurtleGit.
Menu invocation then met computer-control context guards and capture failures;
registration, cold Commit and physical badges remain unverified. No product failure
is inferred from the control-tool failures, and the private test window received a normal Close attempt. Its subsequent
control read could not confirm closure; the Escape request is now resolved.

The [bounded pending-control review](qa/pending-control-source-review-2026-10-29.json)
retains all85 exact original occurrences and matching pinned/native line references.
It found Windows-specific, dormant, example/test and native shared-consumer cases;
it established no new missing end-user workflow family from those entries.
This static review neither changes ledger statuses nor certifies visual/runtime
parity, accessibility or release readiness.

## Finder retirement and asynchronous tool startup checkpoint

The [retirement continuation](qa/finder-retirement-and-startup-2026-10-29.json)
reuses verified-current warm archives, batches required retirement writes across
repositories and preserves exact path metadata, nested ownership and expired-peer
fences. It passed 46 focused Core methods and the native lifecycle/root group.
The actual hosted Merge scene failure was a stale synchronous fixture expectation;
the repaired held-preparation check passes with system and bundled Git while
retaining once-only delivery and no-workspace assertions. No unrelated dialog
families were rerun. Installed build36 predates this source continuation; physical
Finder cold menus/badges and complete hosted CI remain open.

## Installed workflow acceptance and large-cache publication

The installed build35 private UI check verified Classic and staging lists, actual
double-click Stage/Unstage, historical Log selection/file comparison and Remote
list selection. It exposed a live same-process Finder cache contention error;
physical Finder cold launch and Settings close acceptance remain unresolved after
computer-control errors. The related [publication continuation](FINDER-PUBLICATION-PARITY.md#large-live-cache-claim-and-publication-work--october-29-2026) removes redundant large-cache work and separates Settings-owned watch actions. The [grouped checkpoint](qa/finder-large-cache-2026-10-29.json) passes 68 distinct Core methods and the native cache persistence/Settings ownership groups after restoring optional warm-cache warnings. Build35 predates this source repair.

## Repository setup and transition completion batch

Current source retains accepted Clone, Init, Submodule Add, Switch and Reset
results across late cancellation, owner retirement and failed follow-up inspection.
Opening/inspection and Clone/Submodule SSH configuration have separate retry
paths; none repeats the accepted mutation. Clone configuration checks the captured
repository identity. Pure parent refresh remains tied to the accepted attempt;
automatic opening and child actions require a live owner and explicit continuation
after cancellation. Build35 predates this batch. The [grouped checkpoint](qa/repository-setup-transitions-2026-10-29.json) passes 65 distinct Core methods and ten native case/engine pairs after the recorded fixture and callback repairs.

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

[Signed build36](qa/signed-consolidation-build36-2026-10-29.json) installs the
repository setup/transition and Finder/Settings continuation above. Frozen inputs,
universal components, strict seals, private signed public Core/packaged Git,
Help and ZIP inventory pass. The signed probe required a Unicode fixture-only
repair against the unchanged production bundle. Build35 is preserved for rollback.

The physical private check reached all five changes and Finder cache Ready;
Settings OK/Cancel and Remote selection worked. A retirement stack sample still
showed expensive warm-cache encoding/sorting, which requires a source continuation.
Finder cold command/badge acceptance and the complete hosted CI result remain open.
The private saved permission was removed, the owned apps quit normally, and Finder
was not restarted. No public or Store release occurred.

## Installed local testing build35

[Signed build35](qa/signed-consolidation-build35-2026-10-29.json) consolidates the
marked-row, accepted Settings publication and creation-outcome families below.
Frozen source, strict signatures, all eight owned arm64/x86_64 components,
packaged Help, sandboxed public Core/packaged Git and ZIP extraction/inventory
checks pass. Following user approval, build35 is installed and reopened with an
exact inventory match; build34 is preserved for rollback. Finder was not restarted.
No public binary release, notarization, App Store submission or whole-port
acceptance is inferred.

## Installed local testing build34

[Signed build34](qa/signed-consolidation-build34-2026-10-29.json) consolidates the
recent Unified Diff, Merge AutoAdd, image-tool, report-menu and historical
archive/file-delivery batches. It is installed with an exact signed inventory
match and recoverable build33 copies. The app was closed for its idle-only atomic update and was subsequently
reopened with the owner's authorization. Public Core and packaged Git pass the focused private sandbox
check; no shipping GUI, physical Finder/external grants, complete hosted pass or
Store release is inferred. See [current release gates](RELEASE-BLOCKERS.md).

## Branch, tag and worktree creation outcomes

[Creation acceptance and recovery](CREATION-OUTCOME-PARITY.md) retain actual
successful Git mutations across late cancellation, separate bounded verification
from command acceptance, refresh captured parents once and reuse accepted results
for explicit follow-up work. Failed/pre-command cancelled operations are not
adopted. Installed build34 predates this continuation; its grouped evidence is
recorded separately.

## Accepted Settings publication continuation

[Settings publication recovery](SETTINGS-PUBLICATION-RECOVERY-PARITY.md) keeps
accepted Finder-menu, cache-menu and persistence choices retryable after a shared
write fails. Independent durable requests preserve newer accepted preferences
across Cancel, error dismissal and reopening. Installed build34 predates this
continuation; its focused evidence is recorded separately.

## Compare and Merge marked-row continuation

[Displayed-row status](MERGE-PANE-PRESENTATION-PARITY.md#marked-displayed-rows--october-29-2026)
now follows source wrapping and folding rules while preserving occurrence
highlighting. Caret-only updates reuse cached counts. The actual native-field
readiness check also addresses the recorded hosted failure. Installed build34
predates this correction; scoped validation is recorded separately.

## Historical raw-file transfer continuation

[Raw historical-file transfers](RAW-HISTORICAL-FILE-TRANSFER-PARITY.md) connect
Browser and shared Log/comparison providers, promises and drag pasteboards to
safe native names while retaining original Git identity, pinned content and
captured materialization policy. Empty endpoints remain text-only; working-tree
and literal raw-folder restrictions remain. Installed build33 predates this family.

## Historical Browser folder archive continuation

[Historical folder archives](BROWSER-ARCHIVE-PARITY.md) connect a pinned Browser
directory to a safe chosen archive, including raw descendants, historical-only
folders and bare repositories. Full Git-relative member names and commit archive
attributes remain intact. This does not enable original-path checkout, raw
working mutation or literal raw-name folder promises; their filesystem boundaries
remain explicit. Installed build33 predates this family.

## Standalone IDiff selection and local entry continuation

[Local image selection](IMAGE-TOOL-SELECTION-PARITY.md) connects dedicated startup,
source arguments and side results, actual byte-preserving selection, native
three panes, input/output authority, optional binary conflict resolution and
owned completion/cleanup. Installed build33 predates this family; its grouped
checkpoint remains separate.

## Merge saved-output AutoAdd completion continuation

[Automatic Add discovery and completion](MERGE-AUTOADD-COMPLETION-PARITY.md)
connects ordinary Compare and three-file Merge saves to explicit no-repository
versus missing-authority outcomes, accepted index publication and late Cancel
adoption. The original hosted comparison failure remains recorded; installed
build33 predates this source batch.

## Unified Diff basic cursor continuation

[Character and display-line movement](UNIFIED-DIFF-CURSOR-PARITY.md) connects all
eight arrow/Shift-arrow routes, directional stream/rectangle transitions and
shared desired-column state across line/page navigation. Installed build33
predates this family; its grouped checkpoint remains separate.

## Unified Diff temporary zoom continuation

[Temporary zoom and printer magnification](UNIFIED-DIFF-ZOOM-PARITY.md) connect
source zoom bounds, native keys/wheel/menus, font and rectangle reflow, editor
lifetime and unzoomed immutable printing. Installed build33 predates this batch;
its grouped checkpoint remains separate.

## Unified Diff complete boundary navigation continuation

[Word, boundary and page navigation](UNIFIED-DIFF-NAVIGATION-PARITY.md) connects
logical/display/document endpoints, source word classes and caret-plus-viewport
page commands, including source selection transitions and owned native menus.
This family is included in installed build33.

## Unified Diff selection editing continuation

[Selection transformations and boundary deletion](UNIFIED-DIFF-SELECTION-EDITING-PARITY.md)
connect all six source edit commands to byte-backed transactions, native keys and
menus, explicit rectangle ranges and Undo/Redo. This family is included in
installed build33; its grouped checkpoint is recorded separately.

## Unified Diff block navigation continuation

[Block and viewport navigation](UNIFIED-DIFF-BLOCK-NAVIGATION-PARITY.md) connects
source paragraph commands, selection extension and caret-aware line scrolling to
the native Caret menus and keys. This family is included in installed build33.

## EMF+ untouched-alpha continuation

[Initial source alpha](METAFILE-INITIAL-ALPHA-PARITY.md) removes the implicit Plus
white matte, uses actual retained Windows samples and separates explicit display
backdrops from raw pixel checks. Its connected Compare/conflict/raster checkpoint
retains original byte, cancellation and operation-ownership assertions.

## Metafile canvas-bounds continuation

[The canvas-bounds repair](METAFILE-CANVAS-BOUNDS-PARITY.md) addresses hosted
source `c366f2b3`'s 326 assertions in the classic-gradient and image-effect families.
Original inclusive device bounds, physical-frame allocation and recorded Plus
streams retain distinct handling. Existing assertions and Windows reference bytes
are unchanged; the local EMF+ unpainted-background profile remains explicit.

## Blame retained-byte encoding continuation

[Blame encoding projection](BLAME-ENCODING-PROJECTION-PARITY.md) reinterprets
accepted annotation bytes without repeating Git/history reads, including recovery
from a failed codec in an opened or recent file. Its grouped checkpoint and
remaining automatic-codepage policy boundary are separate from installed build31.

## Finder returned-volume recovery continuation

[Volume recovery](FINDER-VOLUME-RECOVERY-PARITY.md) now reconnects unavailable
saved grants and re-resolves failed live roots after mount/rename events, without
restarting healthy watches or widening a deferred dialog router's scope. Owned
authority preparation, exact grant fences, moved-path publication cleanup and
shutdown drain have their own grouped checkpoint. Installed build31 predates it;
physical remounts and current signed helper acceptance remain separate.

## Log inspection continuation

The [streamed file inspection family](LOG-STREAMED-FILE-NAVIGATION-PARITY.md)
keeps loaded historical files usable during an independent history walk,
including navigation, comparisons, document delivery, Copy and file promises.
Reload binds a retained selected commit's details to the current accepted prefix
and preserves unchanged file selections at final settlement. The family receipt
separates native checks from installed-build and physical input acceptance.
These changes are included in signed build31.

## Installed local testing build33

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

## Earlier installed checkpoints

The later [DIB metadata family](METAFILE-DIB-PROFILES-PARITY.md) follows measured
Windows Picture byte-RGB playback for V4/V5 color headers, embedded/linked
profile metadata and recorded ICM state across raster, brush and direct-band
image consumers. It is included in installed build31.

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

[Build27](qa/signed-consolidation-build27-2026-10-28.json), version 0.1.0 (27),
was installed from `3d0cf270` and is now preserved for rollback. Measured inputs,
strict signatures, eight owned components containing arm64, bundled Help and
complete installed inventory pass. Build26 and universal build22 are preserved.

This consolidates the Commit option routes and owned background Log projection.
Actual Amend checkboxes in Git Gui and Classic views loaded HEAD metadata and
restored the original empty draft when unchecked. The original presentation was
restored. Physical menu activation was not established after automation targeting
errors; private native menu/shared-handler checks remain separate evidence.

Actual signed Finder Show Log starts the closed app. On Ladybird, selecting a
commit while history continues loading updates its full message and changed
files. One phase-log sample measured 1.081 seconds from accepted native selection
to detail-data readiness; this excludes click delivery, AX observation and the
full-history walk. Focused Core and both Git-engine native checks cover graph
semantics, superseded results, responsive inspection and actual worker/Quit drain.
Both owned physical-check app processes exited; HEAD/index remained unchanged.
See [Log parity](LOG-PARITY.md) and the build27 receipt for exact scope.

The retained dialog-first startup fix avoids redundant foreground workspace/Finder
publication on sixteen self-loading routes. Build25's measured Ladybird cold-main,
warm-filesystem sample presented Commit in 1.283 seconds and completed its read
at 3.360 seconds from Finder's callback. This timing was not repeated for build27;
see [the startup record](FINDER-STARTUP-PERFORMANCE.md).

The unchanged Metafile runtime retains the separate focused signed-parent
execution from [build20](qa/signed-consolidation-build20-2026-10-28.json).
Build27 checks its bundled identity and provenance without repeating that
execution. Physical input/VoiceOver, Intel/minimum-macOS, complete hosted and
whole-port acceptance remain separate gates.

## Commit option workflow continuation

The [option workflow checkpoint](qa/commit-option-workflow-2026-10-28.json)
aligns all eleven native menu options with shared form admission and fixes late
Amend metadata startup. Unchanged callbacks preserve selected files and manually
rechecked submodules; Sign-off uses the current form and modal guards. The native
menu/shared-handler family passes with both Git engines, including real gitlink
and held metadata cases. The invisible SwiftUI receiver still cannot dispatch an actual checkbox action.
Installed build27 separately verifies basic Amend checkbox action in both
presentations; this does not prove every physical option/lifecycle state or a
complete hosted pass.

## Compare and Merge linked pointer scrolling

The [pointer scrolling continuation](VIEWPORT-NAVIGATION-PARITY.md#linked-pointer-scrolling--october-28-2026)
connects horizontal scrollbar positions, relative wheel/trackpad movement,
source modifier directions, independent pane limits and interruption ownership.
Classic aligned panes share vertical movement; P4/Base previews retain their
unaligned vertical policy. The [focused checkpoint](qa/merge-pointer-scrolling-2026-10-28.json)
keeps the actual build, native outcomes, failures and remaining physical input
scope explicit. This continuation is included in installed build22; its remaining physical input
acceptance is not established by static signing checks.

## Previous installed checkpoints

[Build19](qa/signed-consolidation-build19-2026-10-27.json), version 0.1.0 (19),
was the previous installed package from `6de62e8848529871d5c0c92cf320c8b68d1eace9`.
The October 28 read confirmed its installed version and main executable SHA-256
against that receipt. It did not repeat the receipt's complete signature,
6,367-member inventory or universal-component checks, and performed no physical
acceptance. The receipt records a build18 recovery backup. Later Commit, history/delivery and image-effect work was absent from build19;
its current consolidation is identified above.

The older [build16 checkpoint](qa/signed-consolidation-build16-2026-10-27.json)
records installed Commit main-menu Undo/Redo and physical shortcuts restoring
private draft states on the tested keyboard layout. HEAD, index, configuration
and working inputs stayed unchanged; its private grant was forgotten and the
owned app quit. Initial folder authorization needed a second explicit
repository-open step after a cache-lock warning. Those dated results are not a
renewed build19 first-launch or Finder acceptance. Other adapters, IME/VoiceOver,
physical Finder, Intel/minimum-macOS and full hosted acceptance remain open.

[Build14](qa/signed-consolidation-build14-2026-10-27.json) records the preceding
bounded signed patch-editing check and eight current native documentation
captures. [Build13](qa/signed-consolidation-build13-2026-10-26.json) retains its
separate toolbar, metafile and packaged-runtime evidence. Those older checks are
not a repeated certification of every current workflow.

## Replay instruction framing and older Git

The [owned replay framing continuation](REBASE-LEADING-SQUASH-PARITY.md#owned-instruction-framing--october-27-2026)
addresses the actual Git2.39 failure found in hosted integration. Reconstructed
nonempty done/todo streams now retain line boundaries across regroup, approval,
Split and recovery publishers; raw external receipts and journals keep exact byte
witnesses. The [checkpoint](qa/replay-instruction-framing-2026-10-27.json) records
the causal reproduction and grouped validation. Installed build16 predates it.

## Finder action startup and publication

The [startup/publication family](FINDER-STARTUP-PERFORMANCE.md) separates action
routing from unrelated watched-root scans, retains complete background authority,
and reduces repeated exact-path and immutable-payload validation within one
publication operation. Its grouped validation and bounded performance evidence
are recorded separately; installed build16 predates this work. The first
20,000-entry comparison did not establish a substantial publication speedup.
The [pipeline continuation](qa/finder-publication-pipeline-2026-10-27.json) removes
repeated projection/decoding/ordering and measures 21.54 to 12.86 seconds for the
same synthetic workload, with identical results. Complete installed Commit timing
and remaining publication cost still need attention.

## Shared Commit display reads

The [Commit loading continuation](COMMIT-REFRESH-PERFORMANCE.md#shared-display-read--october-27-2026)
shares three combined diff comparisons and one tagged index inventory within a
reload. Parent-Amend reuses those same facts; classic/staging rows, flags, file
recovery, hooks and atomic native publication remain connected. The
[checkpoint](qa/commit-shared-display-read-2026-10-27.json) records actual command
counts and grouped validation. Complete installed startup latency remains a
separate measurement; build16 predates the continuation.

## First-use Finder permission and launch intent

[Build17](qa/signed-consolidation-build17-2026-10-27.json) packages the Finder,
replay-framing and shared Commit-read batches. Actual private registration,
Finder badges/menus and Commit staged/unstaged inventories pass, with repository
bytes preserved and owned UI closed. It exposes an unwanted empty workspace
after the first folder grant. The [connected launch ownership correction](DIALOG-LAUNCH-PARITY.md#first-use-permission-and-launch-ownership--october-27-2026)
separates automatic AppKit callbacks, explicit workspace intent and attached-host
onboarding. Build17 predates that correction; subsequent native and signed
physical evidence must be assessed separately.

## Unified Diff line-number and selection gutter

The [gutter family](UNIFIED-DIFF-GUTTER-PARITY.md) adds source-style line numbering,
dynamic font/digit width and whole-line click/Shift/drag selection to the native
editor and read-only patch previews. It retains exact patch bytes and existing
selected-line/hunk operations, with owner-bound cancellation and native appearance.
Its grouped checkpoint and remaining physical/signed limits are recorded separately;
this does not mark the full Unified Diff viewer or port complete.

## Unified Diff whole-line editing

The [line editing family](UNIFIED-DIFF-LINE-EDITING-PARITY.md) adds native menus,
editor-local shortcuts, block indentation and exact-byte line transactions with
single-operation Undo/Redo. Its source contracts distinguish copy/cut endpoints,
caret-line deletion, transpose and source Tab/BackTab semantics. Current signed
execution and the wider port remain separate requirements.

## Unified Diff column selection and editing

The [column editing family](UNIFIED-DIFF-COLUMN-EDITING-PARITY.md) extends that
editor with measured rectangles, per-row selection identity, native clipboard
shape, source-specific multi-range line commands and exact reciprocal Undo.
It preserves upstream's primary-only ordinary typing policy. Its
[dated checkpoint](qa/unified-column-edit-family-2026-10-27.json) records 35
focused Core methods, the repaired Debug build, a complete bundled-Git native
group and cumulative system-Git phases passing. All owned receivers are absent;
the original build and fixture failures remain recorded. Build14 packaged this
continuation and records bounded physical patch editing; build16 inherits it.
Complete physical input, current signed execution of every path, minimum-version/Intel
and full hosted acceptance remain open.

The preceding [build 11](qa/signed-consolidation-build11-2026-10-26.json) was
installed as a universal app from `77f0f4f9`. Its measured 1,510 source inputs,
strict signatures, all eight universal app components and 6,362-member
source/staged/installed inventories passed. Build 10 remains preserved for recovery.
The changed metafile helper was rebuilt from current sources before signing.
Six signed sandbox cases passed actual packaged runtime execution and cleanup.

Build 11 includes the later Rebase/Split and preserve-merges continuations,
working-file Revert policies, Commit ignored-copy metadata and report-row/closed-
owner/native-row identity repairs. Actual installed Working Tree and Git Gui-style
Commit loaded the private sample changes; the compact selector, status artwork and
About build/banner were reviewed, and Commit Cancel/Yes closed its owned dialog.
The sample HEAD, semantic index and file hashes stayed unchanged. Only its temporary
folder permission was removed, preserving the two original saved repositories.

Signed sandbox receivers passed cleanup, and the installed GUI process exited
after ordinary Quit. One headless main instance restores the
pre-update Finder-watch service, with fresh shared status for the reported
repository. The installed extension registration is enabled. Physical badge/menu
rendering and tooltip hover were not reasserted. Repeated automation activation
also exposed an empty workspace; About versus ordinary reopen behavior was not
isolated. Full signed/physical and hosted acceptance remain open.

The [build 10 checkpoint](qa/signed-consolidation-build10-2026-10-26.json) records
the earlier installed Add retry and Commit refresh acceptance on the reported
repository. Its collection timings remain a separate read-only benchmark, not
complete dialog startup timing. No user cache was reset or Finder restarted.

The older build 9 installation and recovery evidence remains historical below.

The [build 8 checkpoint](qa/signed-consolidation-build8-2026-10-25.json) retains the
actual signed initial file-chooser cancellation: owned process exit 1, no editor
or misleading permission-renewal error, and restored preferences. No new build 9
physical Finder, image or mail acceptance is claimed. All native recovery
receivers were independently absent, and installation left the app closed.

The [Finder registration and compact error checkpoint](qa/finder-directory-registration-errors-2026-10-25.json)
retains evidence for actual permission, canonical publication, visible badges and
repository commands with nested untracked/ignored checkouts. The compact error
controller is included in build 9: short content is 148 points high, and long
selectable details scroll. The later screenshot's build is unidentified.
A separate restart-cache defect has now been reproduced: invalid decoded warm
status could enter live contributions and block a fresh Add. Its connected recovery
batch is included in installed build 9; physical acceptance on the reported
repository remains unverified.

At the build 11 consolidation observation, the [Pages run for `77f0f4f9`](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/40324250071)
succeeded. Its [macOS run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/40324250010)
was pending, with the [preceding `38f1085f` run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/40315633554)
still in progress. The completed
[macOS run for `e3f5476c`](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/40294921577)
failed in Core integration: 2,987 tests, two skips and three assertions across two
methods. The [recovery record](qa/ci-e3f5476c-core-recovery-metafile-2026-10-26.json)
tracks the legacy failed-Pick receipt migration, obsolete metafile rejection
expectation and interior gradient seam exposed by translated controls. Focused local checks do not establish a complete hosted macOS pass
or App Store acceptance. The grouped repair passes 32 distinct focused methods
cumulatively, universal metafile helper reconstruction and the final Debug build.
No native UI receivers were launched for this Core/helper correction.

## Latest source batches

The [WMF Bitmap16 transfer family](METAFILE-WMF-BITMAP16-PARITY.md) connects
monochrome and measured 32-bit device bitmap records to shared native image
comparison/conflict consumers. It includes live colors, DDB prior-surface copies,
crop/mirrors, clipping, saved state and stretch sampling. The
[checkpoint](qa/metafile-wmf-bitmap16-2026-10-26.json) records 34 distinct Core
methods cumulatively passing, the repaired universal helper/Debug app and both
native engine pairs, with both receivers absent. The nonintegral Windows
HALFTONE kernel remains a documented rendering
compatibility difference. Installed build12 predates this source batch.

The [WMF text family](METAFILE-WMF-TEXT-PARITY.md) replaces legacy SVG text
with shared native font outlines, charset decoding, saved text state, alignment,
spacing, clipping and embedded transforms. Independent Windows playback resolves
WMF PDY, stock selectors and signed spacing; Unicode fallback retains the actual
selected glyph font. The [checkpoint](qa/metafile-wmf-text-2026-10-26.json) records
26 distinct relevant Core methods passing cumulatively, the rebuilt universal
helper, Debug app and both native engine pairs, including valid Johab decoding
through system libiconv. Both owned receivers are absent. Current signed build12
does not include this source batch.

The [compact/batched classic text family](METAFILE-CLASSIC-TEXT-RECORDS-PARITY.md)
connects SmallTextOut, PolyTextOutA/W and ANSI ExtTextOut through shared native
font, background, clipping, path and current-position execution. Independent
Windows playback establishes low-byte Unicode/glyph handling, absent-rectangle
flags, multibyte spacing and the unusual zero-offset Poly spacing. Its
[checkpoint](qa/metafile-classic-text-records-2026-10-26.json) records actual grouped
validation and remaining bounds separately from earlier text support. Build12
does not contain this helper update.

The [manual illustration checkpoint](qa/manual-log-renders-2026-10-26.json)
refreshes light/dark Log images across the homepage, README and guides, adds
illustrated Commit/Log sections to the Dialog Guide and regenerates bundled Help.
These are reviewed native content-view renders; the existing reviewed Commit
screenshots remain because replacement renders had a clipping artifact. Site,
Help, links and search checks pass. The source Help updates are not installed in
build12, and none of this supersedes its signed interaction limits.

The [working-file report-row batch](STATUS-REPORT-ROWS-PARITY.md) gives Resolve,
Working Tree and Revert one font-derived row height, single-line path/metadata
captions, bounded source icons and live font updates that retain highlighted
selection. Resolve’s probe also retires on actual window close. Its
[checkpoint](qa/status-report-rows-2026-10-26.json) records six dialog/Git geometry
cases and the existing native selection-adapter check passing after documented
repairs, including a shared runtime-row crash and closed-host subscriptions.
All 19 attempted receivers are absent. Offscreen tooltip display remains
unverified, and complete visual/signed acceptance is open. Installed build 11 includes this source.

The working-file Revert family now consumes the existing master Trash setting and
the independent renamed-file policy across Commit, Add, Revert, Working Tree,
Resolve and Rebase. Confirmation, execution and Retry retain one captured policy;
progress and recovery list actual saved copies only. Its grouped validation also
found and repaired missing local-copy metadata for ignored staged deletions while
keeping the fast status scan. The [checkpoint](qa/working-file-revert-disposition-2026-10-26.json)
records exact checks, failed attempts and acceptance limits. Installed build 11 includes this source batch.

The preserve-merges leading-Squash continuation connects owned staged groups to
structural parent labels, later branch resets and descendant merges. It includes
normal approval/Split, conflicts, pending edits and durable recovery; the
[grouped checkpoint](qa/rebase-structural-no-commit-2026-10-26.json) records 49
Core methods passing cumulatively, Debug builds and normal native workflows with
both Git engines. One actual rescheduled-checkpoint duplication was repaired and
only its affected method repeated. Installed build 11 includes this source batch.

The [leading-Squash Split continuation](REBASE-LEADING-SQUASH-PARITY.md#split-continuation--october-26-2026)
adds normal selected/staged parts from an owned no-commit accumulator, editable
source author/date presets, durable Cancel/reopen/Abort and exact group/HEAD
ownership. Native child handoff waits for actual sheet/window/worker release.
The [grouped checkpoint](qa/rebase-no-commit-split-2026-10-26.json) records 26
affected Core methods passing cumulatively, a Debug build and the native Add
family passing with system and bundled Git. Installed build 11 includes this source. That checkpoint excluded preserve-merges orphan groups; see the
continuation above.


The [Commit refresh correction](COMMIT-REFRESH-PERFORMANCE.md) removes ignored-file
metadata and the complete Working Tree inventory from Commit’s change scan,
retaining changed rows, exact index flags, staging and cancellation ownership.
The [checkpoint](qa/commit-refresh-2026-10-26.json) records 11 Core checks, a Debug
build and four native case/engine pairs passing. Read-only status/metadata/flags
collection on the reported clean large checkout measured 18.76 seconds before
and 0.44 seconds after; full dialog startup is not certified by those timings.
This correction is included in installed build 10.


The [Pull conflict-result continuation](PULL-RESULT-PARITY.md) distinguishes accepted
Close from Cancel, title-bar dismissal and selected post-actions. It captures the
actual Pull exit status/full result, owns the final See Changes sheet through
detachment and dispatches captured Working Tree review only after the progress
and options owners drain. The connected [leading-Squash continuation](REBASE-LEADING-SQUASH-PARITY.md)
implements source no-commit groups, normal new-commit approval and durable
conflict/reopen/Skip/Abort handling. The [grouped checkpoint](qa/pull-leading-squash-2026-10-26.json)
records 35 affected Core methods passing cumulatively, a Debug build and four
native case/engine pairs. It retains the actual failures and scoped repairs.
This source is included in installed build 10; new-group Split and preserve-merges
orphan topology remain open.

The connected [advanced Cherry Pick parent-choice family](REBASE-MAINLINE-PARITY.md)
replaces whole-plan merge-parent questions with durable decisions at each reached
merge occurrence. Earlier ordinary commits and empty-subject reviews run first;
Cancel preserves replay progress, and Continue/reopen, Skip, Abort and pending-row
edits retain their session/occurrence ownership. Parent acceptance is fenced to
the captured HEAD, original parents and replay files. This source is newer than
installed build 9. Its [grouped checkpoint](qa/rebase-mainline-2026-10-25.json)
records 15 affected Core methods passing cumulatively, a Debug build and both
native engine cases passing. First-leader Skip exposing an orphan Squash was
that checkpoint’s stopped-plan boundary; the newer continuation above addresses
supported linear groups. Full source parity is not claimed.


The connected [Finder restart-cache recovery](qa/finder-warm-recovery-2026-10-25.json)
validates optional saved subtrees before live admission and rebuilds malformed
archives from fresh, validated status. A typed successful recovery notice allows
Add to complete its paired Recent record; actual write, live-publication and
child-collection failures still fail. Other live repositories survive recovery,
and no global cache reset or new permission grant is used.


The connected [standalone authorization family](MERGE-AUTHORIZATION-PARITY.md)
separates lexical Open roles from post-grant file validation and distinguishes
normal CLI chooser cancellation, corrective selection and actual fresh-scope
failure. Panels remain owned through detachment and late replies cannot revive
retired preparation. Its [checkpoint](qa/merge-authorization-2026-10-25.json)
records the actual focused Core/native scope and compiler-bridge repair.

[Stored decisions](SAVED-DATA.md) now clears exact project-hook approvals and
denials, refreshes an already loaded Hook Settings page, and preserves drafts,
script permissions and accepted running hooks. The
[reset checkpoint](qa/hook-decision-reset-2026-10-25.json) records eight focused
Core methods, two retained hook engine cases and the native Saved Data case
passing. The [pane-header acceptance correction](qa/merge-pane-acceptance-corrections-2026-10-25.json)
records six final native scenario/engine pairs passing after repairing the real
load-title overwrite and correcting the accessibility oracle. These corrections
are included in installed build 9; their focused local checks do not establish
physical acceptance of every workflow or full hosted acceptance.

The [patch export-to-mail family](PATCH-EXPORT-DELIVERY-PARITY.md) replaces lossy
attachment-list filtering in Sync and Format Patch with complete verified delivery.
It retains actual Git completion/output, already-written files, owner cancellation
and late-child refusal. The [grouped checkpoint](qa/patch-export-delivery-2026-10-25.json)
passes 17 focused Core methods, one Debug build and four native case/engine pairs
without a repair cycle; all owned receivers are absent. Installed build 7 includes
this source. Pages deployment for `4b90f77a` succeeded; its macOS workflow remains
in progress at the observed application-build step, so full hosted acceptance
remains unproven.

The [Compare/Merge pane-header family](MERGE-PANE-HEADER-PARITY.md) adds original
source comparisons, saved-target Reveal and connected Save As menus in classic
and compact headers, with owner and layout replacement handling. Its affected
Debug build and six cumulative native case/engine pairs pass after recorded
startup and fixture repairs. The [general path-gradient family](METAFILE-GENERAL-PATH-GRADIENT-PARITY.md)
extends EMF+ rendering to cubic, multiple-figure and crossing boundaries against
retained Windows references; 12 focused Core methods and two actual native
Compare/Conflict engine workloads pass. Installed build 7 includes these source changes. Subsequent header
acceptance corrections remain newer than that candidate. Physical/full-dialog parity, current hosted CI, distribution
signing and App Store submission remain open.

## Earlier connected implementation checkpoints

The connected parity batch covering [Commit category checking](COMMIT-CHECK-LINKS-PARITY.md)
and [Settings context/page handoffs](SETTINGS-CONTEXT-HANDOFF-PARITY.md). Source
comparison confirmed the existing Commit checkbox layout and graph-first Log
presentation, while identifying actual category-mask and asynchronous Settings
request loss. Its [grouped checkpoint](qa/commit-settings-source-parity-2026-10-25.json)
records 13 focused Core methods, both affected bundled-Git filter cases and 16
native case/engine pairs passing after recorded repairs. Its original Commit
table-reentrancy warning is followed by the later
[Commit report-row checkpoint](COMMIT-REPORT-ROWS-PARITY.md), whose bounded final
checks contain no reentrancy warning. That does not prove global resolution of
every earlier shared-table diagnostic. Complete dialog/application parity and a
current full hosted CI pass remain unproven.

The [Browser Git filename family](REPOSITORY-BROWSER-NAMESPACE-PARITY.md) preserves
raw tree identities instead of rejecting a complete directory because one name
is not UTF-8. It connects tree navigation and refresh, read-only stored-blob
inspection, explicit path-action admission and recursive transfer preflight.
Its [grouped checkpoint](qa/repository-browser-namespace-2026-10-25.json) passed
33 focused Core methods and 14 native case/engine pairs after a recorded compile
repair. A later stored-blob delivery batch adds explicit unfiltered Save, Open,
Open With and alternative-editor actions for raw-name files, using ASCII blob
filenames and the existing owned panels and preview lifecycle. Its
[grouped checkpoint](qa/repository-browser-stored-file-2026-10-27.json) records
12 focused Core methods passing after a fixture repair and eight native
case/engine pairs passing after a compile repair; the older checkpoint does not cover these
new actions. Original-path raw-byte filesystem operations, physical/signed acceptance and full
Browser parity remain open. Build 6 includes this source; the Browser-specific
physical acceptance was not repeated as part of the Finder registration check.

The [signed viewer-family checkpoint](qa/viewer-families-installed-2026-10-25.json)
records that earlier recoverably installed Apple Development candidate: measured
`8569ede1…` inputs at a955f566 with preserved dirty work, eight universal owned
components, 206 runtime items and matching 6,356-member inventory. Actual signed
stdin/title, native Save with exact bytes, window-local Dark Mode and Quit passed.
That acceptance found duplicate Close commands; the repaired signed candidate
then passed static/install checks and its actual File menu has one standard
Close. Its Close exit passed; a later CUA accessibility observation reopened a
workspace, which was separately quit and shell-verified absent. Final menu
evidence is accessibility text only because no screenshot was returned. Existing
helper functional sandbox modes were not rerun. Full source visual/physical,
external signed grants, current hosted CI and App Store delivery remain open.

The [standalone Unified Diff family](UNIFIED-DIFF-STANDALONE-PARITY.md) adds
explicit file, empty-document and raw stdin entry without Git or a repository
workspace. It retains source titles, bounded bytes, owned cancellation and Quit
drain, regular-file admission, explicit sandbox file selection and per-window
Dark Mode. Existing document editing and Save/Apply workflows are reused, with
Git resolved only for Apply. The checkpoint records 17 cumulative Core method
passes, five native cases and a real executable pipe launch/close. The Unicode
path repair and fixture compile failure remain recorded; complete viewer visual
parity, signed grants and App Store deployment remain open.

The October 27 dedicated continuation adds the waiting `turtlegit-udiff`
launcher, default stdin, literal filenames and distinct initial-input process
results. Completion waits for the exact owner's accepted Open/Save/Apply work;
retired owners cannot block Quit or reopen delayed diagnostics. Its
[checkpoint](qa/unified-diff-tool-2026-10-27.json) records 22 focused Core methods,
the wrapper check, Debug and six cumulative native cases passing after recorded
production and fixture repairs. No new signed installation or complete hosted
acceptance is implied.

The [native list interaction family](NATIVE-LIST-INTERACTIONS-PARITY.md) preserves
full-row/label selection, native checks, colors and drag while deferring unsafe
row-construction work and fencing delegate/client/reuse/retirement handoffs.
Its [checkpoint](qa/native-list-interactions-2026-10-25.json) initially passed Debug and
six native case/engine pairs after retained fixture-oracle repairs. A later
physical Debug Log check proved duplicated label text, then early truncation.
Measured primary-label geometry and direct attributed drawing now pass a fresh
six-pair checkpoint plus focused consumers with both Git executables, and
physical Log dark/light checks show complete labels. Failed fixture and physical
attempts remain recorded. Owned receivers are reaped and final cleanup restores
preferences/grants. Six original offscreen images remain diagnostic only.
Full visual acceptance of all three consumers, external signed grants, full
hosted CI and App Store delivery remain open.

The [status refresh ownership family](STATUS-REFRESH-OWNERSHIP-PARITY.md) keeps
Working Tree, Commit, Log working-tree previews and Finder display reads fresh
without publishing optional index-stat updates. Busy Cancel drops older passive
reloads while preserving accepted scope requests and later external changes.
Its [checkpoint](qa/status-refresh-family-2026-10-25.json) records four distinct
Core methods with each Git executable, final Debug and six native case/engine
pairs passing after the recorded production and fixture repairs. All eight
attempted receivers are absent. Reentrant NSTableView delegate warnings remain
open. Signed build/static checks, recoverable install and focused physical
refresh/close acceptance passed with raw index bytes preserved; wider Finder,
App Store and full current hosted CI acceptance remain open.

The [Finder comparison and delivery family](FINDER-DELIVERY-SERVICES-PARITY.md)
adds eight selected-file Services to existing native comparison, patch/mail and
repository export/request workflows. Captured document bytes/settings, independent
file grants, mark ID races, fresh source admission, live cache context and actual
child/worker retirement are implemented. Its [grouped checkpoint](qa/finder-delivery-services-2026-10-21.json)
passes 57 Core methods and seven distinct native scenarios across recorded
fixture-only repairs. All nine receivers are independently absent. Original
47 declarations remain unchanged;55 total registrations do not imply whole-port
completion. Physical/signed/full-hosted and source-dialog acceptance remain open.

The [bounded metafile raster continuation](METAFILE-RASTER-ROI-PARITY.md)
implements four-corner device regions, global operand sampling, a single verified
native destination checkpoint and reachable SVG snapshots without deleting live
GDI objects. Existing truth matrices, cumulative limits and the 15-second decoder
deadline are retained. Its [grouped checkpoint](qa/metafile-raster-roi-2026-10-21.json)
records 39 distinct passing Core methods across focused repairs, the final Debug
build and four native comparison/conflict case/engine pairs. All four receivers
are independently absent. Both universal helper slices convert the full truth
matrices locally under the unchanged deadline; complete Windows rendering
identity and a current hosted pass remain open.

The [classic direct bitmap and gradient family](METAFILE-SCANLINE-GRADIENT-PARITY.md)
connects EMF/WMF scanline bands and full compressed direct input with classic
rectangle/triangle meshes through existing native comparison and conflict panes.
Its [grouped checkpoint](qa/metafile-scanline-gradient-2026-10-21.json) passes
16 focused Core methods, universal runtime reconstruction/conversion, Debug and
four native case/engine pairs after a runtime constructor-label repair. All four
receivers are absent. Format/signed/physical limits remain explicit; this does
not implement Windows metafile graph writing.

The [Statistics save/calculation family](STATISTICS-EXPORT-PARITY.md) implements
source filter groups and filename-selected encoders, captured exports, cancellable
atomic publication, actual sheet/worker retirement and a consistent captured diff
backend. The [grouped checkpoint](qa/statistics-export-family-2026-10-21.json)
passes 23 focused Core methods, Debug and ten native case/engine pairs across
recorded repairs. All twelve owned receivers are absent. Windows graph metafile
output and physical/signed/full-hosted acceptance remain open.

The [Blame embedded Log family](BLAME-HISTORY-PRESENTATION-PARITY.md) adds captured reference/tracking/HEAD metadata, shared source-colored labels, configured fonts and adaptive rows, source column migration and fitted Reset, guarded header/activation receipts and drained ownership across File Open/closure. Its [grouped checkpoint](qa/blame-history-presentation-2026-10-21.json) passes 25 focused Core methods, the Debug build, four functional native case/engine pairs and the native capture case after recorded fixture/capture repairs. Two complete light/dark captures were reviewed and all eight owned receivers are absent; physical and signed acceptance remain open.

The [revision-list drag family](FILE-LIST-DRAG-PARITY.md) connects Changed Files, Log, Rebase Revision Files and both Sync file lists to captured native file delivery. Historical hashes, exact paths, backend preferences and access leases belong to the accepted drag; working lists offer actual file URLs. Sync preserves the source base-revision rule. Its [grouped checkpoint](qa/file-list-drag-2026-10-21.json) passes six focused Core methods, the Debug build and six native case/engine pairs after recorded fixture repairs. All nine owned receivers are absent. Physical gestures and signed cross-application grants remain open.

The [classic bitmap-brush family](METAFILE-CLASSIC-BRUSH-PARITY.md) adds serialized WMF patterns, EMF monochrome/DIB brushes, late palette selection/edits and live text/background state through the existing comparison/conflict paint consumers. The [grouped checkpoint](qa/classic-patternbrush-2026-10-21.json) passes eleven focused Core methods and both native case/engine pairs on the final rebuilt universal helper, with measured embedded runtime identity. Device-dependent color layouts and full Windows rendering identity remain open.

The [retained Commit staging repair](COMMIT-CONFLICT-INDEX-PARITY.md#retained-rename-rows-and-fresh-conflict-state--october-21-2026) preserves selected rename paths through repeated Stage/Unstage while consulting fresh conflicts, keeping copies destination-only and unrelated index content intact. Its [grouped checkpoint](qa/commit-retained-staging-2026-10-21.json) passes 21 Core methods and four native case/engine pairs after recorded fixture repairs. Both previously failing hosted methods pass locally; a complete current hosted pass remains open.

The [Export archive format and owned chooser batch](EXPORT-PARITY.md#archive-formats-source-chooser-and-ownership--october-21-2026) implements source format choices, Git filename inference, captured save/overwrite decisions and drained native completion ownership. Ten distinct Core methods and six native case/engine pairs pass across the recorded checkpoint and focused repairs. Four complete captures were reviewed; signed destination grants and physical Finder acceptance remain open.

The [Bisect source form and completion family](BISECT-PARITY.md#source-form-revision-picker-and-completion-ownership--october-21-2026)
connects sorted Good/Bad choices and native focus, exact child Log end/selection
and preferences, native source-ordered completion actions, real child/question/
worker drainage, retired cache refusal and captured Submodule Update presentation.
Six distinct native pairs pass across the grouped checkpoint and focused fixture
repairs. All eight receivers are absent; four complete light/dark captures were
reviewed. The [user guide](BISECT.md) is bundled in Help. The
[dated checkpoint](qa/bisect-source-controls-2026-10-21.json) records actual checks
and remaining physical, source, signed and hosted acceptance. Core was unchanged.

The [Clone/Create navigation and result family](REPOSITORY-CREATION-SETUP-PARITY.md)
connects source sticky Browse/Open, captured local/remote navigation, native form
commands/tooltips and bounded fields, plus optional verified-bare folder artwork
with preserved customization and nonfatal warnings. Eight distinct default native
case/engine pairs pass across recorded fixture repairs and a production compact
Init sizing repair. Four complete light/dark captures were reviewed; all sixteen
receivers, including failed attempts, are absent. The
[dated checkpoint](qa/clone-create-source-2026-10-21.json) retains a separate failing
accessibility probe: offscreen SwiftUI virtual help exposure is unverified. Core
was unchanged and not rerun. Full source, physical, signed and hosted acceptance
remain open.

The [submodule dialog actions family](SUBMODULE-DIALOG-ACTIONS-PARITY.md) connects
sticky native Show diff/Compare actions, source action rows and colors, captured
child Log/Reset preferences and exact revisions, retired cache replacement,
deferred conflict handoff and real child/worker cleanup. Eight distinct native
case/engine pairs pass across the grouped checkpoint and affected routing repair.
Four complete light/dark captures were reviewed; all eleven receivers, including
the failed fixture attempt, are absent. [Dated evidence](qa/submodule-review-family-2026-10-21.json)
records compiler/caption/fixture repairs and retained contradictory build diagnostics.
Core was unchanged and not rerun. Full source, physical, signed and hosted
acceptance remain open.

The [conflicted Commit family](COMMIT-CONFLICT-INDEX-PARITY.md) connects source
checkbox selection and live staging state, current-content Stage, remembered
OK/Ignore and merge hints, unchecked conflict resets, CLI command-phase effects
and the distinct single-write library policy. Forty-four distinct relevant Core
methods pass across the grouped checkpoint and focused repairs; all eight native
case/engine pairs pass and all owned receivers are absent. Four complete light/dark
captures were reviewed. [Dated evidence](qa/commit-conflicted-selection-2026-10-21.json)
retains compiler/fixture/mode repairs and the limits of this local checkpoint.
Full source/layout, physical/signed and hosted integration acceptance remain open.

The [classic region/flood family](METAFILE-CLASSIC-REGION-FLOOD-PARITY.md) replaces
silent flood omissions and per-rectangle frame approximations with destination
connectivity and union-aware logical borders. It connects WMF region object
lifetime, copied device clips, transforms, brush/ROP2 state and native image
consumers. Seven distinct relevant Core methods and both offscreen native
case/engine pairs pass across the grouped checkpoint and focused repairs.
[Dated evidence](qa/classic-region-flood-2026-10-21.json) records actual scope,
the initial clip/fixture failures, explicit native-grid/geometry policies and
remaining physical, format and signed acceptance.

The [classic EMF extended-pen family](METAFILE-CLASSIC-PEN-PARITY.md) connects
custom/alternate device and geometric strokes, cap/join/InsideFrame geometry,
hatch/DIB brushes, transforms, clip/ROP2 and saved miter state. Six relevant Core
methods pass across the grouped checkpoint and focused repairs. Both offscreen native
case/engine pairs also pass. The checkpoint and retained build diagnostics are recorded in
[dated evidence](qa/classic-extpen-2026-10-21.json); this remains a partial image
rendering family, with region/flood painting and full format acceptance open.

The [Synchronization commit-list family](SYNC-COMMIT-LIST-PARITY.md) adds captured
In/Out menus, source SVN metadata, scoped layouts and confirmed content-fit reset,
font-sized native rows, owned root feedback and event-specific Shift comparisons.
The Debug app and four native case/engine checks pass after correcting a fixture's
SVN trailer assumption; production was unchanged by that correction. Core was not
repeated. Four configured-font light/dark captures were reviewed and all three
receivers are absent. [Evidence](qa/sync-history-controls-2026-10-21.json) keeps
legacy installed migration, physical, signed and complete source acceptance open.

The [Synchronization reference/tag result family](SYNC-REFERENCE-RESULTS-PARITY.md)
adds fixed native source tables, captured menus and selected Log/Shift Compare/
RefLog routes, local header filters and owned tag confirmation/error retirement.
The Debug build and six native case/engine checks passed on first attempts; Core
was unchanged. Four light/dark captures were reviewed and both receivers are
independently absent. [Evidence](qa/sync-reference-results-2026-10-21.json) retains
actual scope and remaining physical, signed, transport and complete source gates.

The [Synchronization file-list family](SYNC-FILE-LIST-PARITY.md) adds native
incoming/outgoing tables with source comparison and clipboard commands,
historical icons/colors, exact path selection, sort/display-order dispatch and
separate saved columns. Reset, tab/snapshot replacement and closure retain owned
guards. The Debug app and both native groups with both Git engines pass; the
affected rendering group passed after a newline-caption repair. Four final
captures were reviewed and all owned receivers are absent.
[Evidence](qa/sync-file-list-2026-10-20.json) records failures and actual scope;
Core was unchanged. Physical, signed and complete source acceptance remain open.

The [native reference and transport controls](SOURCE-FORM-CONTROLS-PARITY.md)
connect source form menus and focus across Branch, Tag, Switch, Merge and Reset,
owned Push F5 refresh, four Synchronization split controls and one-second typing
coalescing. Long names retain their full menu/tooltips while fitting the native
window, whose minimum survives hosting updates. TurtleGit Blame uses the fork's
mascot and Git lettering. One relevant Core method, the Debug app, branding and
identity checks, and both native groups with both Git engines pass. Fourteen
light/dark captures were reviewed; all fifteen owned receivers are absent.
[Evidence](qa/source-form-controls-2026-10-20.json) retains failures and repairs.
Physical, complete source and signed distribution acceptance remain open.

The connected [Edit Notes lifecycle family](EDIT-NOTES-PARITY.md)
adds the source author/committer Settings repair loop across Log, RefLog, Rebase
and Synchronization, captured commit/ref saves, owned cancellation and bounded
post-interruption outcome recovery. Drafts and Undo survive ordinary errors;
confirmed saved-but-refresh-failed results have an owned completion warning or
retained Synchronization status. Parent closures drain actual preparation,
Settings, save and warning work. The Debug app, ten distinct focused Core methods (six also with bundled Git) and
ten native case/engine checks passed. [Evidence](qa/commit-note-lifecycle-2026-10-20.json)
retains fixture failures, focused repairs, four inspected offscreen captures and
owned cleanup. Full physical, multi-ref compatibility and signed acceptance remain open.

The [Commit result and next-draft family](COMMIT-RESULT-LIFECYCLE-PARITY.md)
connects saved-file restoration before client PostCommit, captured failed-attempt
Recent messages and an editor-owned ReCommit Undo/reset boundary. It includes
reset observer, raw editor/attempt buffer separation and completion cancellation
ownership. The Debug app and ten native case/engine checks passed across the
grouped checkpoint and focused repairs; Core was unchanged. [Evidence](qa/commit-result-lifecycle-2026-10-20.json)
retains the Git partial-failure discovery, exact-byte checks and owned cleanup. Full physical, signed and application parity remain separate work.

The [Commit safety and draft-recovery family](COMMIT-SAFETY-PARITY.md) connects
detached-HEAD Yes/Create Branch, No and Cancel, actual branch re-reading and
owned child cancellation with issue-field recovery in cancelled message history.
It retains explicit index-order adaptations and physical/signed/full-dialog gaps.
Eight focused Core methods, the Debug app and six native case/engine checks passed
across the grouped checkpoint and focused repairs. [Evidence](qa/commit-safety-family-2026-10-20.json)
retains actual failures, private-context scope, captures and owned cleanup.

The [Commit preparation and SSH signing family](COMMIT-IDENTITY-PARITY.md)
adds the source identity gate before status/template/Start-hook loading, owned
Git Settings repair, effective author defaults and retained command/replay
presets. Local SSH signing uses the existing secure helper with explicit helper
precedence and cancellation. Eleven distinct focused Core methods and eighteen
native case/engine checks passed across the grouped checkpoint and affected
repairs. [Evidence](qa/commit-preparation-family-2026-10-20.json) records failures,
cleanup and actual scope; physical, external-agent and signed acceptance remain
open.

The [Open XML presentation revision family](POWERPOINT-COMPARISON-PARITY.md#open-xml-revision-decisions-and-editable-output)
adds a bounded ZIP reader/writer, package-aware slide/shape/group decisions,
dependency graph import, undo/redo and editable-copy output. Native ownership
connects unresolved/dirty state, original/alias protection, Save As, cancellation
and Discard/Cancel closure. An unavailable PowerPoint installation permits
package metadata review for PPTX/PPTM. The [legacy/result continuation](POWERPOINT-COMPARISON-PARITY.md#legacy-inputs-combined-result-rendering-and-identity-matching)
adds private binary PPT normalization/Save As, explicit combined-result previews,
regenerated-ID matching and classic comment remapping. The recursive group continuation described below adds independent child
decisions. Complete mixed-reference combinations and physical/signed acceptance
remain open.
The Debug build, 28 distinct focused Core methods across the checkpoint and
affected repair, native workflow checks and independent saved-output ZIP/XML
checks pass. [Evidence](qa/presentation-revision-family-2026-10-20.json) records
the actual failures/repairs, captures and ownership scope.


The recursive [presentation group review continuation](POWERPOINT-COMPARISON-PARITY.md)
adds sibling-scoped nested matching, independent child changes and local stacking
order, with whole-group fallback for changed group shells. Editable export
resolves the complete selected tree before assigning globally unique IDs and
mapping connector endpoints; the native list retains full group paths and source
icons and report ancestry. Twenty-eight distinct focused Core methods, the Debug
app and both native review/save/lifecycle cases passed across the grouped
checkpoint and affected repairs. [Evidence](qa/presentation-group-family-2026-10-20.json)
retains the opaque-content, assertion and minimum-window layout repairs,
independent saved-output verification, captures and owned cleanup. Modern
threaded comments, whole-slide reference restrictions, live Office and
physical/signed acceptance remain explicit gaps.


The connected [Word/LibreOffice handoff family](WORD-AUTOMATION-PARITY.md) adds
unavailable-Word comparison fallback, pinned outline/master/reading view gates,
result-window/document exclusion checks, verified macro-security restoration,
exact private-input cleanup and cooperative cancellation with worker draining.
Merge remains Word-only unless LibreOffice is explicitly selected. New-window
identification is conservative; concurrent user window activity and live Office,
TCC, format and signed distribution acceptance remain open. The subsequent PowerPoint family above adds shape-level
revision decisions and editable output while retaining explicit parity gaps.
The Debug build and all eight focused native case/engine combinations pass;
[batch evidence](qa/word-office-family-2026-10-20.json) records the injected Office
boundary and owned-process cleanup. Core was unchanged and was not rerun.


The connected history/editor presentation batch adds the source-available
[three-way line-diff inspection pane](MERGE-CONFLICT-INSPECTION-PARITY.md),
[Blame incremental style/highlight/layout updates and attribution date preferences](BLAME-RENDERING-PARITY.md),
and [Revision Graph filter marks, menu artwork/shortcuts and full bounded hover metadata](GRAPH-PRESENTATION-PARITY.md).
The three families retain captured preferences, native input ownership and
read-only inspection semantics. Three-way source editing and inline traversal
remain source-disabled; Graph's existing geometry persistence is preserved.
The family records distinguish these changes from complete dialog and signed
acceptance. The Debug build and all three scoped native families passed with
Apple and bundled Git across grouped validation and focused repairs.
[Evidence](qa/history-editor-presentation-2026-10-20.json) retains the initial
failures, actual repair scope and owned cleanup; Core code was unchanged.

The [list-selection presentation family](LIST-SELECTION-PARITY.md) ports the
source FullRowSelect policy across file, reference, progress and related
Settings/Find/Import lists, preserving forced-full revision history.
The Core policy/store group, Debug app and grouped native checks passed across
the checkpoint and focused repairs. Real light/dark captures caught and verified
the source-list painting and fallback-baseline corrections; the family record
retains source/platform and full-dialog acceptance gaps.

The [Finder status-policy family](FINDER-STATUS-POLICY-PARITY.md) connects all four
cache choices, exact index-case policy, source stat/content thresholds and global
command ownership across Settings, foreground/watched publishers, the helper and
Finder. Query-only IPC preserves the separate grant endpoint, and transactional
Apply fences old readers. Universal helper checks, 80 distinct Core methods,
the Debug app and grouped native checks with Apple/bundled Git passed across the
initial checkpoint and focused repairs. Actual light/dark page captures accompany
the family record; installed signed Finder and complete source acceptance remain
open.

The [hosted Core repair checkpoint](qa/hosted-core-repairs-2026-10-20.json)
addresses the terminal `813fc0f5` run: process-local Unicode reference handling,
explicit tree-expression fixtures, current stale-confirmation behavior and the
actual post-stash inspection boundary. Its 59 affected Core tests passed; that
focused result does not certify a complete current hosted CI pass.

The [positioned metafile text family](METAFILE-POSITIONED-TEXT-PARITY.md) connects
driver strings, caller-provided glyph indices and classic text displacements to
native font geometry and the existing comparison/preview/conflict consumers.
Its checkpoint records grouped runtime, Core and native validation alongside
remaining Windows font, physical and signed acceptance.

The [EMF+ custom-cap family](METAFILE-CUSTOM-CAP-PARITY.md) connects versioned
cap objects, native endpoint geometry and brush painting through comparison,
preview and conflict panes. Default fill/stroke precedence, adjustable arrows,
physical endpoints across dashes/compound paths, bounded nested decoding and
world clipping share the existing image workflow. Analytic geometry evidence
and remaining Windows pixel/metric limits are recorded separately.

The [Rebase/Cherry Pick execution recovery family](REBASE-EXECUTION-RECOVERY-PARITY.md)
connects ordinary failed-Pick decisions, checked Retry/Skip, per-replay remembered
Skip and retained cleanup intent. Empty-result, conflict and Edit/Squash recovery
remain distinct. The family record separates implementation and actual validation
from unsupported setup failures and remaining platform/source acceptance.

The [Finder cache persistence and restart family](FINDER-CACHE-PERSISTENCE.md)
connects source CacheSave to native Settings, foreground/watched publishers and
the independent helper. Warm data, process-session live status, shutdown drain,
owner-aware removal, crash fencing and persistence-failure recovery have explicit
contracts and validation boundaries. Catalogue presence alone is not a completion
claim for other Advanced preferences or the full Finder extension.

The [EMF+ pen stroke family](METAFILE-PEN-PARITY.md) connects all nine stroke
commands to bounded native geometry and the existing brush pipeline. Linear nib
transforms, compound bands, independent caps, four joins, dashes, physical/world
units and Center/Inset positioning have independent pixel oracles and explicit
remaining format/Windows-metric limits. [Batch evidence](qa/metafile-pen-2026-10-19.json)
retains the initial failures, focused repairs and actual validation scopes.

The [durable pending replay action family](REBASE-PENDING-ACTIONS-PARITY.md)
adds future Pick/Edit/Squash/Skip and per-row cycling while paused, with saved
occurrence/mainline/message metadata, checked todo publication and journal
recovery. Native drafts and ownership survive the handoff. [Batch evidence](qa/rebase-pending-actions-2026-10-18.json)
records the grouped Core/native checkpoint and remaining acceptance.

The [Rebase revision menu family](REBASE-REVISION-MENU-PARITY.md) adds source
row-action eligibility/order, all merge-parent/unified mode choices, inherited
icons/default comparison, native keyboard/AX entry and exact captured receipts.
[Batch evidence](qa/rebase-revision-menus-2026-10-18.json) records the grouped
checkpoint. The [older/external session adoption family](REBASE-SESSION-ADOPTION-PARITY.md)
extends recognized structural recovery; arbitrary custom commands and the
remaining shared Log menu commands remain open.

The [captured Settings sheet family](SETTINGS-SHEET-PARITY.md) repairs real
Close/OK/Cancel across Rebase, Git Properties and Unified Diff. It preserves
captured preferences, property drafts and queued dirty-document decisions through
actual sheet detachment. [Batch evidence](qa/settings-sheets-2026-10-18.json)
records grouped native checks and remaining physical, hosted and signed gates.

The connected [Resolve review/automation family](RESOLVE-PARITY.md#resolve-command-modes-and-shared-ownership--october-18-2026)
adds all four `silent`/`noquestion` entry modes, literal force-staging with first
failure/cancellation semantics, source side-file cleanup, retained reviews and
captured permission/adoption/preferences. Silent work owns cancellation and Quit
through actual drain; source noquestion-only Skip behavior stays explicit.
[Batch evidence](qa/resolve-commands-2026-10-18.json) records checks and remaining
Windows protocol, physical, hosted and signed acceptance.

The connected [LFS completion and native-readiness family](LFS-PARITY.md#connected-lfs-completion-and-native-readiness--october-18-2026)
retains reported server effects through incomplete/cancelled terminal replies,
refuses false success/Pull, preserves captured Force targets, settings and exact
window ownership, and addresses the next hosted native-header settlement failure.
[Batch evidence](qa/lfs-completion-2026-10-18.json) records focused validation and
remaining physical, hosted and signed acceptance.

The connected [conflict editor entry/routing family](CONFLICT-EDITOR-PARITY.md)
adds standalone normal/alternative command entry, captured working-tree/metadata
authorization and adoption, original preference inheritance across all four
specialized editors, and exact preparation/Delete/Submodule window identities.
Duplicate native drafts survive entry; owner/retirement cancellation holds pending
work through actual drain. [Batch evidence](qa/conflict-commands-2026-10-18.json)
records actual checks and remaining external, physical, source and signed gates.

The connected [service utility command family](COMMAND-LINE.md#daemon-updates-autotext-and-introduction-entry)
adds Daemon normal/bare entry, visible/quiet/forced update behavior and download
visibility, owned no-Git Autotext entry, and a native launch explanation with
Help/Documents actions. Utilities preserve their existing drafts/workers and
preferences; update checks coalesce without interrupting accepted downloads.
[Batch evidence](qa/service-commands-2026-10-18.json) retains actual validation and
public-network, physical, source and signed acceptance gaps.

The connected [dropped-file command family](COMMAND-LINE.md#dropped-file-move-and-copyadd-entry)
adds source Move, Move/Rename and Copy/Add command routes, source/target separation,
owned destination authorization/adoption, automatic explicit operation startup and
captured preferences. Existing name/collision/error/metadata prompts, Git actions,
source icons and cancellation counters remain shared with native transfers.
[Batch evidence](qa/transfer-commands-2026-10-18.json) records actual checks and
remaining physical Finder, complete source and signed acceptance.

The connected [application utility entry family](COMMAND-LINE.md#settings-about-help-and-first-start-entry)
adds source Settings page selection/defaults, About/Help routes without repository
requirements, and explicit First Start page/bootstrap ownership. Native Settings
retains its transaction through idle page navigation, suppresses Remote Fetch for
source command entry, and uses captured context adoption. Supplied handoff owners
remain authoritative through drain. [Evidence](qa/utility-commands-2026-10-18.json)
records actual validation and remaining platform/source acceptance.

The connected [Request Pull/Send Mail entry family](COMMAND-LINE.md#request-pull-and-send-mail-entry)
adds source presets and ordered duplicate file inputs, captured native
permissions/inspection, linked sender metadata grants, independent global sender
contexts and owning preferences. Competing Request Pull entry preserves its
existing draft/progress; opening mail options does not deliver. Existing forms,
icons and delivery remain shared. [Batch evidence](qa/mail-commands-2026-10-18.json)
separates local checks from physical, public-service and signed acceptance.

The connected [Worktree entry and destination family](COMMAND-LINE.md#worktree-creation-and-management-entry)
adds Create/List/drop command routes, source destination presets, inherited
settings, retained drafts/progress, captured native destination authorization,
compound Submodule Update grants and deferred manager refresh. Existing forms,
source icons and Git operations remain shared. [Batch evidence](qa/worktree-commands-2026-10-18.json)
separates actual validation from physical/signed and remaining source parity.

The connected [historical output/comparison entry batch](COMMAND-LINE.md#historical-comparison-cat-references-and-graph-output)
adds ShowCompare, filtered Cat, standalone containing references and normal/hidden
Revision Graph entry. Outputs retain separate grants, staged atomic publication
and owner/Quit cancellation; historical virtual paths use authorized ancestors.
Existing source windows, icons and native renderers remain the consumers.
[Batch evidence](qa/history-commands-2026-10-18.json) records actual checks and
remaining source/platform acceptance; no complete-port claim follows.

The [Revision Graph save continuation](GRAPH-SAVE-PARITY.md) connects Pictures,
Graphs and All Files to filename-driven encoders, source extension defaults and
JPEG fallback. Native acceptance and CLI output authorization use the final
destination; graph preferences, cancellation, Quit and retired save replies
remain owned across the handoff. Windows metafile graph writing, physical/signed
save grants and complete graph parity remain open.

The [Compare/Merge input-encoding family](MERGE-INPUT-ENCODING-PARITY.md) ports
per-pane decoder reload independently from output-format conversion. Raw source
bytes, read-only/historical input choices, regeneration through the current
comparison/merge engine and owned dirty Save/Discard/Cancel decisions remain
connected. Source copies and replaced editors retain their own input identity;
full editor, physical/signed and distribution acceptance remain open.

The connected [Synchronization/SVN command batch](COMMAND-LINE.md#synchronization-and-svn-entry)
adds Sync, SVN Fetch/Rebase/DCommit/Ignore entry paths, source sequence placement,
owning settings and preserved SVN options/questions through competing commands.
It reuses the native transport forms, progress and Git workflows.
[Batch evidence](qa/sync-svn-commands-2026-10-18.json) retains actual checks and
source/platform limits; no whole dialog or application certification is implied.

The connected [Submodule entry batch](COMMAND-LINE.md#submodule-add-update-and-sync-entry)
adds Add, Update and Sync command routes, source parent/bkpath superproject
lookup, Update filtering/preselection, preserved reviews, active-progress refusal
and owning preferences throughout forms/progress. File-only Sync remains empty
rather than expanding to whole-project work. Existing source forms/icons and Git
operations remain the consumers. [Batch evidence](qa/submodule-commands-2026-10-18.json)
retains validation scope and source/platform gaps.

The connected [Bisect command family](COMMAND-LINE.md#stateful-bisect-entry)
adds fresh-state source routing, optional Good/Bad Start presets, active custom-term
classification, Skip/Reset, preserved native reviews and captured progress/picker
preferences. Conflicting-state errors retain recovered session ownership and
Reset availability. [Batch evidence](qa/bisect-commands-2026-10-18.json) separates
actual Git/lifecycle checks from full source, physical and signed acceptance.

The connected [patch command batch](COMMAND-LINE.md#patch-series-archive-and-mailbox-entry)
adds source Format Patch, archive Export and mailbox Import entry, revision
presets, preserved command drafts and owning preferences. External mailbox inputs
retain separate grants, and an owned chooser handles repository selection without
late/cancelled handoffs. Existing source icons, native controls and Git workflows
remain the consumers. [Batch evidence](qa/patch-commands-2026-10-18.json) separates
focused validation from full source, signed and App Store acceptance.

The connected [Merge/Stash entry batch](COMMAND-LINE.md#merge-and-stash-command-entry)
adds the source Merge/Abort and four Stash commands, preserved native command
drafts, owning preferences, scoped pending-operation guards and request-specific
untracked warning replies. Existing native dialogs, source icons, Git progress
and result/post-action workflows remain the consumers.
[Batch evidence](qa/integration-commands-2026-10-18.json) records actual Git effects,
grouped checks and remaining source/platform limits.

The connected [Compare editing-history batch](MERGE-TYPING-PARITY.md#document-owned-editing-history--october-18-2026)
addresses the hosted combined-row Undo failure with document-owned history and
native pane-role rebinding. A production view-reuse fixture reproduced the owner
failure locally after the ordinary typing case passed. Snapshots retain exact
text, row metadata and caret across native pane replacement; stale role callbacks
refuse mutation. [Batch evidence](qa/merge-edit-history-2026-10-18.json) separates
local validation from hosted, physical and full-port acceptance.

The [repository maintenance entry family](COMMAND-LINE.md#repository-creation-cleanup-and-ignore)
adds source Create Repository, Cleanup and Ignore commands with captured native
folder authorization, parent permissions for new destinations, preserved Cleanup
drafts and linked-worktree exclude grants. Exact ignore/removal identities survive
rule deduplication. Existing dialogs and actual Git operations remain the workflow.
[Batch evidence](qa/maintenance-commands-2026-10-18.json) records validation and
remaining platform/source limits: 35 focused Core passes, eight native case/engine
passes on their first runtime attempts, and all eight receivers reaped. The complete
port is still in progress. Previous-commit hosted CI now reports a typing/system
“Combined cycle Undo failed” assertion; that editor repair remains open.

The [source-file launch family](COMMAND-LINE.md#source-file-actions-and-annotation-launches)
adds Blame revision/line viewers, Previous Diff file/directory/unified routes,
source-style file Add progress and folder checklist, Rename and Remove/keep
confirmation. Delayed Add preparation owns cancellation/permissions and preserves
existing drafts and another repository's output. The native dialogs, colored
source icons and existing Git operations are reused. See
[batch evidence](qa/source-file-commands-2026-10-18.json) for actual validation and
remaining entry/platform limits: 54 distinct focused Core passes, ten native
case/engine passes after unified-range and busy-transfer repairs, and all twelve
owned receivers reaped. No all-dialog completion is inferred.

The connected [Clone/Init workspace handoff family](CLONE-PARITY.md#workspace-completion-handoffs--october-18-2026)
replaces busy polling with captured completion ownership, unifies permission and
rollback behavior with ordinary Open, preserves compound grants and stops
superseded transport batches. Explicit Open/Close, workspace closure and
termination retire queued results. The original reproduced stall and grouped
validation are recorded in [batch evidence](qa/repository-handoffs-2026-10-18.json):
eight distinct native case/engine passes after the actual closed-dialog grant
release repair, with all thirteen owned runtime attempts reaped.
Signed Finder/App Store and all-dialog acceptance remain open.

The [network/reference launch family](COMMAND-LINE.md#clone-transport-and-reference-dialog-launches)
connects eleven further command handlers to native options and browser windows,
including Clone exact-path handling, reference names/base revisions, RefLog and
Force Rebase presets, plus per-repository Fetch/Pull/Push preparation. Dialogs
retain their own grants and no operation starts on launch. Validation and remaining
source/platform differences are recorded in [batch evidence](qa/network-reference-launch-2026-10-18.json):
38 focused Core passes, eight distinct native case/engine passes, the deferred-Force
and directory-URL repairs, and all ten owned receivers reaped.

The [command input/output family](COMMAND-LINE.md#path-list-input-and-log-revision-output)
connects path-list permissions, bounded reads and explicit list deletion to native
dialogs, adds source Log hash/Cancel output, and opens unified Diff or a requested
source line through existing viewers. Owned workers hold grants through drain;
remaining CLI and distribution gaps stay explicit. [Batch evidence](qa/command-file-io-2026-10-18.json)
records 37 focused Core passes, six distinct native case/engine passes, the source-line
startup repair, cancellation fences and all eight owned receivers reaped.

The connected [Compare/Merge pane presentation work](MERGE-WRAPPING-PARITY.md#stable-native-pane-and-source-presentation-ownership--october-18-2026)
separates native split/viewport ownership from source styling and inline ticks.
Exact peer/source changes invalidate shared presentation caches; unchanged hosted
updates preserve editor owners, folds, wrapping and selection. See
[batch evidence](qa/merge-pane-presentation-2026-10-18.json) for one passing Debug
build, thirteen distinct grouped native passes, the fixture setup repair and all
fourteen owned receivers reaped. Hosted Intel timeout resolution remains unproven.

The [primary command-line entry family](COMMAND-LINE.md) now connects startup
readiness, repository/file authorization and editable Commit/Log presets to six
existing native workflows. Diff reuses historical, standalone pair and directory
routes. Remaining CLI switches and commands are listed explicitly in that guide.
Validation records [27 distinct scoped Core passes and two complete native
family/engine passes](qa/primary-commands-2026-10-18.json), including the actual
Log eager-load repair, two final focused bare-repository guard passes and all
seven owned receivers reaped. The older hosted
wrapped-editor timeout [still persists](qa/ci-wrapped-stack-after-presentation-2026-10-18.json);
this batch does not claim to repair it.

The connected [Resolve/Rebase conflict path family](CONFLICT-PATH-IDENTITY-PARITY.md)
now carries exact UTF-8 stage, checked and highlighted identities through both
native lists, source binary checkboxes, refresh, captured menus and checked Rebase
recovery. Private commit-index preparation retains new canonical peer identities
before Git discovers current content. The initial failure, affected repair, 148
distinct Core passes, two Debug builds and fourteen native case/engine passes
are recorded in [batch evidence](qa/conflict-path-identities-2026-10-18.json).
All fifteen owned receivers are absent. The retained Revert table warning and
full hosted/physical/signed acceptance remain open.


The connected [whole-source Merge recovery](TEXT-MERGE-PARITY.md#whole-source-recovery-after-free-result-editing--october-18-2026)
now keeps Mine/Theirs whole-file choices available after custom editing invalidates
result row mappings. Selected endings, excluded source records, complete result
alignment and native Undo/Redo share one captured command; format changes fence
stale menu targets. The first-attempt Debug build, 57 scoped Core passes and eight
grouped native case/engine passes, with all owned receivers absent, are recorded
in [batch evidence](qa/merge-whole-source-family-2026-10-18.json). Full hosted,
physical and signed acceptance remains open.


The connected [Compare/Merge presentation family](MERGE-WRAPPING-PARITY.md#stable-presentation-and-redraw--october-18-2026)
now preserves settled fold and wrap geometry on unchanged hosting updates and
keeps Find/marked-word paint until an actual input or source-style change. Both
editor families share an atomic presentation checkpoint, and palette colors
retain identity across redraws. The single Debug build, 26 focused Core passes
with one expected skip and 13 distinct grouped native passes are recorded in
[batch evidence](qa/merge-presentation-family-2026-10-18.json), including fixture
repairs and cleanup of all 18 receivers. The captured macOS 15 Intel timeout
still requires a passing current hosted run; local acceptance does not close it.


*A macOS fork of TortoiseGit*

The connected [Add/Revert file-command flow](ADD-REVERT-FILE-FLOW-PARITY.md) now
uses source checked-path ordering, once-only acceptance and owned native file
choosers through copy/launch drain, including forced closure and late replies.
A hosted equality-overload compilation failure was diagnosed and repaired without
changing Blame selection behavior. The checkpoint passed 53 distinct relevant
Core cases and twelve native case/engine combinations across retained and affected
runs; three affected fixture callers compile, and all owned helpers are absent.
[Batch evidence](qa/add-revert-file-flow-2026-10-17.json) records the native cache/
refresh fixture repairs, hosted failures and remaining physical/signed/CI limits.

The connected [Add/Revert selection family](ADD-REVERT-IDENTITY-PARITY.md) now
retains exact Git path keys through checked/highlighted native rows, marked menus,
refresh and private-index Add/mode/Revert/Retry operations. Revert checkbox clicks
follow the highlighted-row rule; Add context actions retain command/payload/epoch
receipts. The checkpoint passed 43 relevant Core cases and twelve distinct final
native case/engine combinations with system/bundled Git. Four raw light/dark
captures were individually reviewed and all owned receivers/helpers are absent.
See [batch evidence](qa/add-revert-identities-2026-10-17.json) for the initial
compile/fixture repairs, existing AppKit diagnostic and remaining acceptance.

The connected [Commit/Working Tree selection family](WORKING-FILE-IDENTITY-PARITY.md)
now preserves exact Git path membership through native row IDs, checked/highlighted
sets, marked menus, groups, refresh and selected-index preparation, including the
shared Sync conflict table. Native programmatic replacement handles a SwiftUI
multi-to-subset failure independently reproduced with an ASCII control. The
checkpoint passed 67 distinct relevant Core cases and ten final native case/engine
combinations; four updated fixture callers also compile. All owned receivers are
absent. Original failures, four reviewed light/dark captures and remaining
identity/physical/signed limits are in [batch evidence](qa/working-selection-identities-2026-10-17.json).

The [Send Mail source family](SEND-PATCH-PARITY.md) now connects exact native
recipient/history controls, synchronous Combine/Subject transitions and captured
list/form callbacks with owned target discovery and retained preparation lifetime.
Options/progress have explicit host bounds and native minimum constraints. Four
final-build case/engine checks pass with system/bundled Git, including independent
loopback MIME verification; all eleven receivers and five servers are absent.
See [the batch record](qa/send-source-family-2026-10-17.json) for the layout
diagnosis, actual light/dark captures and physical/signed acceptance limits.

The [serial-import source family](IMPORT-PATCH-PARITY.md) now uses a native
headerless checked list with right-side source commands, colored row outcomes,
four options, saved divider and in-pane Patch/Log tabs. Captured input/menu
callbacks, owned picker/questions and retained worker/provider cancellation
connect the form to real serial imports and recovery. Both source and full
retained workflows pass with system/bundled Git on the final build; twelve
receivers and their fixture helper paths are absent. See [batch evidence](qa/import-source-family-2026-10-17.json)
for the capture/fixture repairs, actual screenshots and open acceptance gates.

The connected [reference browser](REFERENCE-BROWSER-PARITY.md) and
[remote-tag dialog](REMOTE-TAGS-PARITY.md) now add source filter cues, synchronous
filter/scope handling, captured OK range choices and full-width native tag
scrolling. Source layouts and retired callbacks have ten distinct grouped native
case/engine passes after a layout repair and initial-load fixture correction.
All thirteen receivers are absent; actual light/dark captures, remaining gates
and the validation boundary are in [the batch record](qa/reference-source-family-2026-10-17.json).

The connected [Submodule Add](SUBMODULE-ADD-PARITY.md) and
[Update](SUBMODULE-UPDATE-PARITY.md) forms now retain source option layout with
captured native fields, synchronous scope/title changes, cancellable metadata
reads, diagnostic Retry and retired list callbacks. Eight grouped native
case/engine checks pass after fixture repairs; all owned receivers are absent.
Light/dark captures and remaining Unicode/physical/signed limits are recorded in
[the batch evidence](qa/submodule-source-family-2026-10-17.json).

The [native Merge command-menu family](MERGE-COMMAND-MENUS-PARITY.md) now connects
File/Edit/Navigate/View/Help commands, active-pane Save As, F6 pane focus, named
regex and checked comparison/view choices to the existing owners. Source icons,
focus epochs and busy/field/sheet/Open/replacement fences retain native clipboard/
Undo and unrelated app menu items. Nine grouped native runs and the affected
transition recheck pass; all owned processes are closed. Toolbar fading persists
with enabled/active diagnostics; full menu-root/physical/signed acceptance remains
open. [Batch evidence](qa/merge-command-menus-2026-10-16.json).

The [Merge view-controls family](MERGE-VIEW-CONTROLS-PARITY.md) now adds guarded
left/right input exchange with reversed Save/Save As/reload routing, saved native
Toolbar/Status Bar visibility and an owned two-pane divider fraction preserved
through combined view. The Debug build, icon checks and all eight native
case/engine runs pass after fixture/resource repairs; every owned receiver is
closed. Faded toolbar icons in optional captures, full input-route/physical and
signed acceptance remain open; [batch record](qa/merge-view-family-2026-10-16.json).

The [moved-block family](MERGE-MOVED-BLOCKS-PARITY.md) now adds the source detector,
saved View toggle, original colored margin icons/tooltips, bidirectional whole-block
navigation and combined-view routing. Surviving view-record links move with edits
and return with Undo/Redo; accepted toggle reloads share owned Save/Cancel handling.
The Swift detector matches 1,265 cases from the compiled pinned implementation;
45 focused Core cases and eight native editor cases pass within the recorded
repair scope. Actual light/dark captures and ownership evidence are included in
[the batch record](qa/merge-moved-blocks-2026-10-16.json). Full row-pairing, edit
boundaries/tooltips, physical and signed acceptance remain open.

The [wrapped editor navigation family](MERGE-WRAPPING-PARITY.md#wrapped-navigation-and-viewport-reflow--october-16-2026)
now enters actual first/last wrapped fragments, retains context-click sublines and
restores shared reading positions through width/font/wrap changes. Explicit input
and completed Find/Go to Line own reading intent; transient locator/selection
publication and redundant scroll feedback are suppressed. All seven grouped native
cases pass after repairs, with reviewed light/dark captures and all owned receivers
closed. Physical gestures, full TextKit/Windows equivalence and signed acceptance
remain open; [batch evidence](qa/merge-wrapped-navigation-2026-10-16.json).

The [checkbox Commit index family](COMMIT-CHECKBOX-INDEX.md) now resets unchecked
ordinary rows to the comparison base and optionally restores unchecked additions,
deletions and renames after the Git attempt. Native Commit captures the source
preference and path set; staging mode retains exact index contents. The grouped
[batch evidence](qa/commit-checkbox-index-2026-10-16.json) records validation and
remaining action-mask, external-writer, physical and signed acceptance.

The independent helper now has the [optional cache menu](CACHE-MENU.md): source
counts, a bounded activity window, shared cache-mode controls and awaited Exit.
CacheTrayIcon has an effective consumer; accepted shared overlay settings remain
authoritative when the app next opens. Signed service/Finder and physical menu-bar
acceptance remain open; [batch evidence](qa/cache-tray-2026-10-16.json).

The [image conflict family](IMAGE-CONFLICT-PARITY.md) now uses source extension
routing, keeps undecodable sides selectable by their captured bytes, and supports
empty Base selection in add/add conflicts. Rebase-state checks, workspace-owned
Merge Tool settings, one-response resolution sheets and actual worker/Quit
lifetime are connected. See [the batch record](qa/image-conflict-family-2026-10-16.json)
for validation, capture review and remaining physical/signed acceptance.

The [connected image/tool routing family](DIFF-TOOLS-PARITY.md#connected-imagetool-dispatch--october-16-2026)
now separates source Merge, IDiff and configured-program selection. Captured Shift
and Settings determine dispatch before image decoding. Reload preserves that
choice; explicit Load Images and Merge Open/source views retain their own viewer.
Unsupported image sides keep IDiff diagnostics, and retired launches cannot
publish late viewers. Validation scope is recorded in
[the batch evidence](qa/image-tool-routing-2026-10-16.json); complete image format,
physical and signed acceptance remain open.

The [Excel comparison family](EXCEL-COMPARISON.md) now connects full/fast workbook
comparison, source-style value highlighting and worksheet handling, protected-sheet
warnings, private copies, Settings associations and serialized Automation ownership.
Thirty-one Core cases and six grouped native case/engine pairs pass after a fixture
return repair and a native warning-window sizing repair. Light/dark warning captures
are published. Live Excel rendering/security/locales, synchronized scrolling and
signed acceptance remain open; see [the batch record](qa/excel-comparison-2026-10-16.json).

The [Word merge family](WORD-MERGE.md) now connects three-way stage preparation,
owned instructions, Word handoff and explicit reviewed-result resolution. Merge
Settings/defaults and both Word handlers share automatic-macro suppression with
security restoration attempts. Twenty-seven Core checks and five grouped native
case/engine pairs pass; actual Word output/security and signed acceptance remain
open.

The [Word comparison family](WORD-COMPARISON.md) now connects six document-format
associations, exact private snapshots, a fixed native Apple-event handler and
retired-worker/permission ownership. Twenty-three focused Core cases, the Debug
build/package audit and all three grouped native comparison cases pass. The
handler compiles against installed Word terminology; actual Word execution and
signed AppStore acceptance remain open.

The [bundled comparison family](BUNDLED-COMPARISONS.md) now adds native binary
byte/version reports (PE and Mach-O), source Mathematica notebook preparation/
handoff, shared default associations and retained/failed launch ownership.
Nineteen focused Core cases and both native family cases pass; light/dark binary
window captures are published. Actual Mathematica execution and signed acceptance
remain open.

The bundled [ZIP comparison](ZIP-COMPARISON.md) now connects default associations,
Advanced Restore Defaults, bounded ZIP64/Unicode metadata reading and a read-only
native inventory viewer. Raw Shift comparison and saved custom associations are
preserved. Fourteen focused Core checks and the real-archive native workflow pass.
Other Windows document scripts and full physical/signed acceptance remain open.

The [remote-management family](REMOTE-TAGS-PARITY.md#remote-management-operation-ownership--october-16-2026)
now owns tag confirmation, worker drain, ordered error acknowledgement and fresh
reload independently of its window. Remote-reference selection accepts once;
Add Remote captures submission and shows saving/cancelling state. Four native
case/engine pairs pass; physical and signed acceptance remain open.

The shared [path-entry family](PATH-ENTRY-PARITY.md) now connects source filesystem
completion to Clone, New Worktree, Rename and Export with native full-field
completion, owned directory reads, access scoping and retired-result guards.
Literal input, owner-icon Complete Path menus, caret ownership and native
completion Undo/Redo binding now pass across all four dialogs.
Physical keyboard/IME/popup and signed acceptance remain open.

The [application identity/file-open family](APPLICATION-IDENTITY.md) now packages
original app/document icons, full macOS icon slots, native patch/diff file-URL
routing and scoped document Save/Undo ownership. The website uses the same
artwork. Physical Finder/Launch Services and signed acceptance remain open.

The native [Dock progress family](DOCK-PROGRESS.md) now connects transport,
Commit, replay and shared local command progress, including unknown/paused/error
states, simultaneous operations, reduced motion and closed-window retirement.
Physical Dock and signed acceptance remain open.

Rebase/Cherry Pick Add and merge-parent preparation now share cancellable ownership,
atomic plan/draft publication, private multi-selection Log preferences and retired
question/picker callbacks. See [Add and mainline preparation](REBASE-ADD-PARITY.md#owned-add-and-merge-parent-preparation--october-16-2026).
Physical, full source and signed acceptance remain open.

Log range commands now follow source raw/displayed-row continuity through search,
graph projection and streamed rollback. Single/two-row exceptions remain; Compare,
Format Patch and Combine no longer treat hidden rows as adjacent selection.
Captured popup/Combine replies expire on projection replacement. See
[range selection](LOG-POPUP-VARIANTS.md#filtered-and-projected-range-selection--october-16-2026).
Physical, full consumer masks and signed acceptance remain open.

Changed Files and Rebase Revision Files now prepare Revert per file so copied/
missing historical files can use source Ignore/Abort and completed-count results.
Root comparisons expose empty-tree Revert, and historical export reads only the
chosen destination. See [connected recovery](SUBMODULE-DIFF-PARITY.md#per-file-recovery-and-empty-tree-revert--october-16-2026).
Physical, full copy/gitlink/Trash variants and signed acceptance remain open.

Create Branch/Tag now owns creation, cancellation questions, Switch acknowledgement
and description-only retry independently of the options window. Cancel drains
metadata/creation workers; forced closure closes its Switch sheet and refuses late
handoffs. Tracking-name suffix behavior and source tooltips are restored. See
[Branch/Tag completion](BRANCH-TAG-PARITY.md#owned-creation-cancellation-and-completion--october-16-2026).
Physical signing/transport, full visual and signed acceptance remain open.

Commit staging activation now closes the old preview, refreshes in the new mode
and presents the owned three-state explanation with the source's remembered hint
choice. Serialized mode/preview preference writes own cancellation, error/retry,
input and Quit lifetimes while preserving the draft, checks and index. See
[staging activation](COMMIT-PARITY.md#staging-activation-and-preview-preferences--october-16-2026).
The incremental staging follow-up now retains source rows/groups/status while
refreshing independent index state and partial previews. Whole-file rename and
unborn mixed-file unstage targets are corrected. See
[incremental staging](COMMIT-PARITY.md#incremental-staging-list-and-whole-file-targets--october-16-2026).
Full physical, amend and signed acceptance remain open.

Blame's annotation menus now capture line/text/parent/rename targets, honor owner
icon preferences and support Shift-F10/accessibility menu requests in both source
and gutter. Source and embedded Log invocations dispatch once and reject stale
document targets. See [annotation menus](BLAME-PARITY.md#captured-annotation-menus-and-keyboard-access--october-16-2026).
Full physical, visual, command-artwork and signed acceptance remain open.

RefLog now distinguishes full Refresh's missing-reference fallback to HEAD from
post-deletion row reload, and owns cancellable refresh/parent/unified reads through
actual worker drain. Delete/Clear confirmations, per-error sheets and exclusive
mutations retain their source defaults and closed-window/ Quit lifetimes. See
[RefLog lifecycle](REFLOG-PARITY.md#refresh-read-cancellation-and-deletion-ownership--october-16-2026).
Full physical, visual, menu/caller and signed acceptance remain open.

Repository Browser's revision picker now inherits its owner preferences/theme,
connects the shared selectable-Log actions and owns one modal selection lifetime.
The header shows source-style friendly reference labels while preserving pinned
objects; folder summaries include names and captured tree/file menu actions run
once. See [Browser revision selection](REPOSITORY-BROWSER-PARITY.md#revision-picker-labels-and-captured-actions--october-16-2026).
Full physical, visual, Finder and signed acceptance remain open.

Log Revert now preserves the original selected rows through its native workflow.
Mixed working-tree/root selections can undo the root; merge/stash batches keep
source Skip/Abort policy without guessing a mainline. Empty working-tree hashes
are skipped before Git, and earlier inverses/messages survive Abort. See
[Revert selection context](LOG-REVERT-PARITY.md#original-selection-context--october-16-2026).
Physical, complete caller, visual and signed acceptance remain open.


Log revision popups now follow source single/root/merge/multi-selection and
bare/working-tree command groups. The common Find/clipboard tail, captured Find
selection mark, synthetic working-tree clipboard and contiguous working-tree
comparison endpoints are connected. See [popup variants](LOG-POPUP-VARIANTS.md).
Full consumer-mask, physical and signed acceptance remain open.


Rebase's action row now has the source-ordered sticky bulk split button, corrected
oldest-commit Squash rules, canonical reference metadata tooltips and footer
Edit/Split placement. Completion also remembers its chosen command through the
shared native control. See [action controls](REBASE-ACTION-CONTROLS.md).
Full physical, visual and signed acceptance remain open.


Rebase's Revision Files pane now connects the Changed Files inspection family:
comparison/unified, Revert, history, Blame, historical Open/Save/export,
clipboard and independently saved native column layouts. Original status colors
and icons, root/parent snapshots and owner-bound cancellation accompany the
shared controls. See [Revision Files and native captures](REBASE-REVISION-FILES.md).
Full source-menu, physical and signed acceptance remain open.


Log-to-Rebase now carries the selected canonical branch/tag identity into native
options, including configured child Logs. Same-named tags cannot replace a
preferred local branch. Core commit-ID reads separate successful stdout from
warning diagnostics, retaining Git's typed-revision resolution. See
[Log parity](LOG-PARITY.md) and
[Rebase reference preparation](REBASE-REFERENCE-PREPARATION-PARITY.md).
Full dialog, physical Finder and signed distribution acceptance remain open.

The shared status-text family now preserves raw source colors and conversion
while adapting low-contrast dark text against composited native table backgrounds.
Working Tree and Commit count columns use their owning stores. The final Debug
build, pinned 29-input C++/settings oracle and both native engine cases passed;
nine real captures include live custom-color Apply pixels. See
[status text](STATUS-TEXT-APPEARANCE.md). Full physical, selected-row, all-dialog
and signed acceptance remain open.

The connected Log scope/information family now adds source revision endpoints,
file-selection and line/status totals, old/current-name word queries, hidden-file
selection cleanup and persisted Whole Project history/title/reopening with Follow,
busy and retired guards. Debug, five Core cases and both native engine cases
passed; current footer captures are reviewed. See [scope/information](LOG-FOOTER-PARITY.md).
Physical/signed and complete visual acceptance, including dark rename contrast,
remain open.

The Log filter/layout family now combines source-ordered native filter menus,
one-second typing, immediate clear/Return/Escape, actual ECMAScript validation,
owner preferences and cancellation/retirement/Quit accounting. Header and footer
commands follow the source layout; current light/dark compositor captures were
reviewed. Debug, eight Core tests and both native Git-engine cases passed. See
[Log filters](LOG-FILTER-PARITY.md); full physical/signed and complete Log parity
remain open.

The connected Finder overlay path-policy family now compiles source precedence
rules per refresh, follows per-directory volume/case metadata across mount
boundaries, resolves Finder badge aliases, refreshes on volume events and reports
precise include/exclude editor errors. Existing icon sets and handler choices
retain their shared Apply/Cancel workflow. See [overlay parity](FINDER-OVERLAY-SETTINGS-PARITY.md).
Real mount, physical Finder and signed acceptance remain open.

The connected transport selection family now uses the shared source/destination
reference browser in Push, private owned Log/RefLog selectors and repository-bound
commands, plus captured-draft and post-sheet handling across Push/Pull/Fetch/Sync.
Remote and branch names containing slashes retain their configured namespaces.
See [Push parity](PUSH-PARITY.md). Physical, authenticated-server and signed/App
Store acceptance remain open.

The connected file-history comparison family now reconstructs renamed endpoint
paths for Follow renames, shares direct native comparison preparation across
primary/picker Logs, preserves numbered-parent and live working content, and
uses recovered names for selected/parent/working unified diffs. Cancellation,
selection replacement and requested/forced Close share the owned reader lifetime.
See [Log parity](LOG-PARITY.md). Filtered/ambiguous merge walks, physical and signed
acceptance remain open.


The connected Changed Files action family now adds both-version Revert, Blame,
Export and child-submodule Log with source rename/deletion rules, pinned data,
owned folder/error/result sheets and protected checkout cancellation/Close
lifetimes. See [Changed Files parity](SUBMODULE-DIFF-PARITY.md). Revision entry now has delayed validation and native completion, shared owned
reference/Log/RefLog pickers, source query filtering and saved file-table layout.
Physical and signed acceptance remain open.


The connected Revision Graph command family now adds source menu groups and
one-use popup ownership, configured external unified viewers with captured Shift
choice and owned errors, selected-node Shift-F10 menus and native accessibility
nodes/selection actions. See [Graph parity](REVISION-GRAPH-PARITY.md). Physical,
third-party viewer and signed acceptance remain open.


The connected Log working-tree action family now includes Clean up and Abort
Merge, shared repository-bound primary/picker dialog routing, path-scoped Commit,
fresh merge/stash/submodule gates and cancellable metadata preparation through
Close/Quit. Revision Reset/Branch/Tag/Export availability follows the active bare
and stash source rules. See [Log parity](LOG-PARITY.md). Full consumer masks and
physical/signed acceptance remain open.


The connected Log inspection family now includes forward/reverse/symmetric range
Logs with path-aware child reuse, first-parent change-set comparison, continuous
multi-row endpoint comparison and merge-parent/combined unified choices. These
use the existing native Log and comparison dialogs, original menu artwork and
owned preparation lifetimes. See [Log parity](LOG-PARITY.md). Full source masks,
rename-following parent paths and physical/signed acceptance remain open.

The Log revision-menu family now binds 46 existing selectors to a one-use popup
snapshot, preserving native item artwork and typed payloads while rejecting
selection/reference changes, reload and retired/blocked owners. Fresh callbacks,
working-tree commands, byte-distinct refs and existing real Revert/Combine
workflows passed both grouped Git-engine cases. See
[menu ownership evidence](qa/log-popup-ownership-2026-10-15.json). Source menu
variants, physical/accessibility and signed acceptance remain open.

The Blame pane interaction family now adds saved native tab groups, group
auto-hide/pinning, caption drag sessions and outside-workspace floating with
captured-document guards. Native pane/File Open checks passed on both engines;
the final pane-only recheck passed after the documented layout/selector repairs.
Four current light/dark tab captures were reviewed. See
[pane evidence](qa/blame-pane-tabs-2026-10-15.json). Physical drag, full MFC docking
and signed acceptance remain open.

The workspace permission family now includes a native access manager under
File → Open Recent. It connects repository/extra-folder lists, independent stale
renewal, captured Add/Replace pickers and confirmed Remove/Forget, with workspace
and Quit guards and live-grant retention. Debug, 18 Core checks and both grouped
native engine cases passed; light/dark captures were reviewed after a sizing repair.
See [access guide](REPOSITORY-FOLDER-ACCESS.md) and
[evidence](qa/repository-access-manager-2026-10-15.json). Signed acceptance remains open.

Workspace opening now prepares external Git metadata permissions for linked
worktrees, submodules and shared object stores, with owned folder sheets,
per-repository saved grants, cancellation/rollback and child-window scope lifetime.
The final Debug build, 35 affected Core tests and both grouped native engine cases
passed. See [folder access](REPOSITORY-FOLDER-ACCESS.md) and
[batch evidence](qa/workspace-metadata-access-2026-10-15.json). Signed sandbox and
Finder acceptance remain open.

The connected Clone/Create Repository family implements owned browse/permission
sheets, captured submission choices, cancellable metadata discovery and guarded
warning/result lifetimes. Debug, six initialization tests and four unique native
cases passed after the recorded repairs. See
[batch evidence](qa/repository-creation-owned-2026-10-14.json); physical/signed
acceptance remains open.

The connected remote-manager family adds source Sync history cleanup on Rename/
Remove, timed native origin help, owned collision reads and draft-preserving
Push catalog refresh on manager return, with Pull/Fetch/Sync consumers. Its grouped
validation passed: Debug plus six native cases across system/bundled Git, with
all owned receivers reaped. See [batch evidence](qa/remote-management-family-2026-10-14.json);
full physical/signed acceptance remains open.

The connected Commit/patch/comparison preview batch implements movable sticky
previews, screen-aware placement, mode reuse, unwrapped patch extent/reset and
comparison navigation after viewport layout. Debug and six unique native cases
passed; two current light/dark preview captures are in the gallery. See
[batch evidence](qa/preview-viewport-2026-10-14.json). Full physical/signed acceptance
remains open.

The connected Push/Pull/Fetch preparation batch implements cancellable metadata,
source/remote replacement, Retry loading, close settlement and complete Push
preflight/post-hook ownership. Debug, 15 Push Core checks and six grouped native
cases passed after a real Core cancellation repair. See
[batch evidence](qa/transport-preparation-2026-10-14.json); full physical/signed
acceptance remains open.

The connected Statistics/Revision Graph continuation implements calculation close/
retry, source summary-control visibility, owned exports and destination scopes.
Debug and four grouped native cases passed; see
[batch evidence](qa/graph-workflows-2026-10-14.json). Full visual/signed acceptance
remains open.

The connected bundled SVN authentication batch implements five native callbacks
with combined credentials, explicit certificate details/trust, secure certificate
passwords and command-owned client-certificate copies. The pinned runtime retains
its dependency caches and records the native adapter/Keychain/plaintext policy.
See [authentication parity](SVN-AUTHENTICATION-PARITY.md). The certificate
inspection follow-up adds DER SHA-1/SHA-256, original artwork and an owned read-only
Open certificate sheet. Live server, other callers and signed/physical acceptance
remain open.

The native SMTP caller now connects its actual TLS handshake to certificate
review, including same-connection STARTTLS, default Cancel, exact temporary
acceptance and an owned read-only inspector with DER/PEM export. Authentication
and upload wait for the decision; cancellation and Quit retain actual worker
and sheet ownership. See [SMTP certificate parity](SMTP-CERTIFICATE-PARITY.md)
for the grouped validation record and separate Git HTTPS/signed/physical gaps.

Native Issue Tracker Integration now connects its formerly missing association
page/editor and embedded provider to Commit, with project fallback, owned selection,
message/ID results, pre-commit checks and completion interfaces. The two settings
dialog families and Commit button have explicit partial native mappings.
See [native issue-provider parity](NATIVE-ISSUE-PROVIDER-PARITY.md); Windows COM
provider execution, vendor native ports and physical/signed acceptance remain open.

The connected working-file Revert recovery batch adds owned cancellable preparation,
streamed private-index Git output, captured progress closing policy, retained
Trash locations/action logs and fresh-status Retry. Forced retirement keeps
protected-step lifetime accounting while suppressing late results. See
[Revert parity](REVERT-PARITY.md) and the [user guide](REVERTING-FILES.md);
physical/signed and complete source acceptance remain open.

Workspace and Working Tree URL drops now connect the active upstream Move,
Move/Rename and Copy/Add choices to the existing operation windows, with captured
repository/destination context and owned preparation/picker retirement. See
[dropped-file transfer parity](FILE-DROP-TRANSFER-PARITY.md). Installed Finder
right-drag and signed/physical acceptance remain open.

The connected Rename/reference-management batch covers guarded file/folder Rename,
inline branch Rename, tracked-branch Set/Drop and ordered local/remote deletion.
Owned questions, cancellable streamed results, retained action logs and final
catalog/parent refresh now share operation lifetimes. Description retains its
source Input layout with captured-tip validation. See [Rename parity](RENAME-PARITY.md)
and [reference browser parity](REFERENCE-BROWSER-PARITY.md); these remain partial
family audits, with physical/signed and full upstream parity gates open.

The comparison configuration batch adds custom comment profiles in Application
Support and a native editor with draft/Apply/Cancel, validation and stale-edit
protection. Both viewers capture profiles on reload; the three-pane editor
retains its dirty Save/discard/Cancel workflow. See
[comment comparison parity](MERGE-COMMENTS-PARITY.md).

The merge locator batch adds colored Left/Bottom/Right stripes, viewport tracking,
nonselecting navigation, an optional fish-eye lens and saved native View/Settings
controls in both viewers. See [locator parity](MERGE-LOCATOR-PARITY.md).

The merge Save batch adds Backup original file and the source empty-result
Delete/Keep workflow to both viewers, including absent-file recreation and
deleted conflict staging retry. See [save workflow parity](MERGE-SAVE-WORKFLOWS-PARITY.md).

The whitespace display batch adds source space/tab/EOL overlays and original
CR/LF/CRLF icons to both viewers, with saved View/Settings controls and original
ending metadata preserved. See [display parity](MERGE-WHITESPACE-DISPLAY-PARITY.md).

The General settings batch adds native fixed-pitch font/size choices, live pane/
ruler metrics, an inline-diff length bound and source load-navigation flags.
See [General settings parity](MERGE-GENERAL-SETTINGS-PARITY.md).

The Merge Colors page adds native light/dark foreground/background controls,
selective defaults and shared palette updates across text panes, locator and
whitespace rendering. See [Colors parity](MERGE-COLORS-PARITY.md).

The Encoding/Go To batch adds the source nine/ten-choice native format sheet in
both viewers, atomic draft validation and source navigation bounds.
See [format dialog parity](MERGE-FORMAT-PARITY.md).

The native Merge Open dialog routes one/two standalone files, three-file merges
and unified patches/clipboard bytes through retained file permissions.
See [Open parity](MERGE-OPEN-PARITY.md).

The Merge Find/Replace family now uses native pane-local windows with the
source search options, Count, Replace/Replace All and grouped Undo/Redo in both
viewers. See [Find parity](MERGE-FIND-PARITY.md).

The About family now has native app/tool windows with original attribution,
selectable packaged runtime reports, source links and bundled license access.
See [About parity](ABOUT-PARITY.md).

The target is complete behavioral parity, with native macOS windows and Finder
integration. This first implementation establishes the architecture and common
workflows. It does **not** represent the complete port or reproduce all upstream
windows. No item is complete merely because its underlying Git command runs.

Format Patch's three export modes and no-prefix command are implemented in the
repository layer with seven tests, including binary mail patch
application. Its native dialog, live source-style progress and captured mail handoff have
hidden native verification with system and packaged Git; physical UI, full Send
Mail options and signed sandbox acceptance remain pending. See
[FORMAT-PATCH-PARITY.md](FORMAT-PATCH-PARITY.md) for the audited controls and scope.

Configured Send Mail's View Patch action now opens the highlighted file in a
read-only native unified-diff viewer, preserving its original bytes independently
of the Send checkbox. Shift uses the alternate viewer setting; owned reads,
missing-file recovery and close fencing have hidden native verification. Review and Apply now open independent native patch-review/serial-import tools
with inherited file grants; real working-tree application and two-commit import
have hidden native checks. Mail-client delivery, physical UI and signed grants
remain pending. See [Send Patch parity](SEND-PATCH-PARITY.md).

Direct mail now groups To/CC recipients by domain, resolves system MX exchanges,
and submits domain-specific envelopes while preserving full MIME headers. Retries
skip domains that already accepted the message; definite failures still permit
later domains to receive mail, while ambiguous uploads stop failover. Cancelling
a retry wait retains partial-domain acceptance.
Format and Import use the native Send Mail options/progress route for direct as
well as configured SMTP. Request Pull now uses that route with full ordinary
document text and a custom subject independent of Combine One Mail. Focused core tests, hidden native route checks and the
built SDK framework's private loopback queue passed. Public mail delivery,
mail-client parity and signed/physical acceptance remain unverified. See
[Send Patch parity](SEND-PATCH-PARITY.md).

Mail-client mode now shares native Send Mail options for Format/Import/Request
Pull and has a captured Apple Mail visible-draft adapter with separate To/CC and
immutable attachments. The client now retains recipient display names and applies
MAPI path-map attachment deduplication/UTF-16 ordering. Progress distinguishes draft preparation from actual mail
delivery. Actual Apple Mail, signed automation and full mail-client lifecycle
acceptance remain unverified. See [Send Patch parity](SEND-PATCH-PARITY.md).

The Log’s **Show branches this commit is on** action now opens a native modeless
reference dialog with containment filtering, original branch/tag artwork, one/two/
many selection menus, comparisons and owned Browse References/Log/Reflog pickers.
Targeted Core and hidden native checks pass; light/dark content captures are on
the website. Abort Merge progress now also has reviewed native control mappings.
Synchronization has native outgoing/incoming graph and file tabs, reference
changes, bounded transport output, separate checkout/fast-forward progress and
Fetch & Rebase source choices. Shift+Pull/Fetch opens owned full options and
refreshes results after dismissal. The backend covers nine source CLI actions;
the native Compare Tags tab adds sorting, icon menus, confirmed tag actions and
owned loading/command progress. Native Push variants and owned Shift Push options are implemented; project hooks, remaining
controls, full visual matching and signed acceptance are still pending. See
[Synchronization parity](SYNCHRONIZATION-PARITY.md).
Across the 130 inventoried dialogs:
120 dialogs have recorded partial family audits and 10 await a family review.
No dialog is certified complete. Of 1,659 static controls, 1,566 have recorded
native mappings and 93 still await control review. These are audit-coverage
counts, not a feature-completion percentage. See [all dialog coverage](DIALOG-COVERAGE.md).
See [the reference dialog audit](COMMIT-CONTAINING-REFS-PARITY.md).

Log commit ordering now has the source’s four-choice native sheet, deferred
header entry, draft OK/Cancel, Return/Escape and saved Git walk preference.
Core three-engine and native two-engine checks pass, including retained selection
and owned sibling/modal close behavior. See [the ordering audit](LOG-ORDERING-PARITY.md).

Abort Merge now owns its Changed Files sheet and opens a separate Reset progress
window, with mode-specific retry and cancellation through all owned reads.
Hidden controller and key-equivalent checks pass with system and packaged Git;
inspected light/dark content captures are on the website. Physical input, full
progress options and signed acceptance remain pending. Reset output now streams
through the shared bounded parser; the native selectable output adds original-icon
Copy/Copy All, error and link styling, current-work/percentage presentation and
a source-style completion footer with optional elapsed time. See
[the Merge follow-up](MERGE-PARITY.md#abort-merge-ownership-follow-up-october-10).


Git configuration now has a native Settings page with scoped source views,
identity inheritance, line-ending choices, three-state QuotePath/Prune and a
separate save destination. Implementation is still in progress and has not been
compiled or tested. Config editors and remembered sandbox directory grants are
implemented; their displayed and signed execution checks remain in scope.
See [the Git configuration continuation](GIT-CONFIGURATION-PARITY.md) and
[the unverified native Settings tree](SETTINGS-NAVIGATION-PARITY.md).

## Audited baseline

Worktree creation, listing, locking, unlocking, removal and pruning now have a
repository-layer port with disposable-repository tests. New Worktree has a native
dialog and create routing with actual model verification. Worktree List and
management menus now have native implementation and actual model verification;
full native/signed acceptance remains pending. See
[WORKTREE-PARITY.md](WORKTREE-PARITY.md).

Upstream: https://github.com/TortoiseGit/TortoiseGit

Commit: `7338078f8ddd924b8cddee35f512f2286072136d`.

The checked-in inventory covers 3,277 tracked entries and 130 dialog resources.
`upstream-files.csv` maps paths, blob hashes, review status, replacement and notes.
`upstream-dialogs.csv` lists dialog resources and captions, including the settings
pages and helper applications. Gitlinks must be recursively audited before using
those dependencies. Resources such as menus, icons, accelerators and strings also
require review; a dialog count is not a count of all upstream UI.

## Current integration verification

The [October 28 Commit observer checkpoint](qa/commit-option-observers-2026-10-28.json)
records a completed hosted Core stage with 3,153 methods, two skips and zero
failures. The subsequent native Commit option step failed; the source repair
passes local Commit and ReCommit editing checks with both Git engines. A complete
hosted macOS pass on the current release source remains required.

The [spatial image checkpoint](qa/metafile-spatial-effects-2026-10-28.json)
records 140 distinct focused Core methods cumulatively passing, the current
universal helper, Debug app and both native Git-engine workflows. Its initial
failures, source-reference observations and affected repairs are retained.
The later [Log checkpoint](qa/log-lfs-family-2026-10-28.json) records both native
Git-engine passes for LFS entry, cancellation/refresh and retired-window reuse.
Core was unchanged for that native-only batch.

[Installed build20](qa/signed-consolidation-build20-2026-10-28.json) has separate
measured-input, signature, universal-component, installed-inventory and focused
signed sandbox evidence. It predates the Log LFS batch. These results do not
certify every source dialog, physical Finder workflow, Intel/minimum-macOS
execution, complete hosted integration or App Store readiness. Current remaining
gates are listed in [local testing and release gates](RELEASE-BLOCKERS.md).

## Current component and workflow state — October 25, 2026

This consolidated table supersedes the old first-pass feature backlog. It uses
implemented consumer paths and the dated family checkpoints linked below;
“implemented” does not certify every upstream control, visual state, physical
interaction or signed deployment. Full-port completion is not claimed, and the
resource ledger is not a feature percentage. The newer family records at the
top of this document retain failed attempts and the exact scope of later passes.

### Architecture replacements

| Upstream component | Implemented macOS replacement and bounded evidence | Remaining boundary |
| --- | --- | --- |
| TortoiseProc / MFC | SwiftUI/AppKit repository windows, native menus, progress/confirmation and owned child workflows across the families below; source artwork and status colors retained | Source-complete per-dialog layout/controls, physical/accessibility and signed acceptance remain separate |
| src/Git | Repository actors, captured Git execution and bundled universal libgit2 helpers; selected diff/transport/metadata/revision readers and unconditional source Notes path. [Backend metadata](BACKEND-METADATA-PARITY.md), [revision lookup](REVISION-LOOKUP-PARITY.md), [Notes](NOTES-BACKEND-PARITY.md) | Backend/source-policy differences and exceptional object/encoding states remain bounded by each record; this is more than basic status/mutation, not universal source equivalence |
| TortoiseShell / COM | Finder Sync menus/badges, URL/Services dispatch and captured repository/file grants; actual installed scoped Commit/Log/two-file Diff and background badge transitions are recorded in [installed evidence](qa/installed-current-family-2026-10-24.json) and [workspace continuation](WORKSPACE-REPORT-OWNERSHIP-PARITY.md) | Selected installed commands passed, not all shell commands/modifiers/grants or distribution acceptance; Finder Sync is the platform replacement for Explorer/COM |
| TGitCache | Embedded independent cache agent, persisted watched roots, FSEvents, recursive status collection and shared App Group publication. [Runtime](FINDER-CACHE-SERVICE-RUNTIME.md), [deployment](FINDER-SERVICE-DEPLOYMENT.md), [persistence](FINDER-CACHE-PERSISTENCE.md) | Independent operation is implemented; wider authenticated/signed grant, login/minimum-OS and failure acceptance remains scoped |
| TortoiseMerge | Encoding-aware comparison and three-pane conflict editors with block operations, menus, guarded saves and standalone tool entry. [Text Merge](TEXT-MERGE-PARITY.md), [Merge entry](MERGE-TOOL-ENTRY-PARITY.md), [literal tool configuration](LITERAL-TOOL-CONFIGURATION-PARITY.md) | Every source editor/format/protocol combination and physical/signed acceptance remain open; not an UTF-8-only initial editor |
| TortoiseGitBlame | Historical annotation, Lexilla syntax, source/settings/properties panes, Find/line navigation, embedded Log and captured menus. [Blame dated continuations](BLAME-PARITY.md), [embedded history](BLAME-HISTORY-PRESENTATION-PARITY.md) | Every lexer/encoding/menu/focus state and physical/signed acceptance remain open; syntax and embedded history are implemented |
| TortoiseIDiff | Native comparison/conflict panes, overlay/XOR, sizing/zoom/transparency/playback, input inspection and Windows-container/metafile readers. [Image comparison](IMAGE-COMPARISON-PARITY.md), [metafile scope](IMAGE-METAFILE-PARITY.md) | Remaining graphics-format behavior and exhaustive Windows-rendering identity need their explicit records; no blanket format parity |
| TortoiseUDiff | Editable byte-preserving document viewer, Find/appearance/printing/settings and standalone file/stdin input, including a dedicated waiting launcher with default stdin and per-owner result. [Viewer](UNIFIED-DIFF-VIEWER-PARITY.md), [standalone entry](UNIFIED-DIFF-STANDALONE-PARITY.md) | Native failure presentation differs explicitly; dated focused checks and an earlier physical pipe check do not certify every menu/encoding/signed grant |
| Revision Graph | Universal OGDF layout plus native canvas, filters/search, node commands, navigation and vector/raster/PDF/EMF export. [Graph dated continuations](REVISION-GRAPH-PARITY.md) | All layout/export/gesture/permission combinations and physical/signed acceptance remain bounded |
| SshAskPass / TortoisePlink | OpenSSH, private agent, askpass/Keychain/key grants and connected transport loading. [SSH transport](SSH-TRANSPORT-PARITY.md), [agent](SSH-AGENT-PARITY.md) | Native OpenSSH replaces Windows Plink dialogs; actual external authentication, every consumer and signed grants remain separate |
| GitWCRev / COM | Native CLI, byte/UTF-16 templates, source keywords/switches and JSON automation; packaged universal execution is recorded in [WCRev](WORKING-COPY-REVISION.md) | Exact pathspec/locale/automation cases remain scoped; Windows COM is replaced rather than reproduced |
| Setup / distribution | Universal app/helper packaging, Apple Development signed candidates and recoverable installed Finder registration. [Current refresh installation](STATUS-REFRESH-OWNERSHIP-PARITY.md), [release gates](RELEASE-BLOCKERS.md) | Distribution signing/notarization, current archive/export/submission and App Store approval remain open. A newer signed build is not automatically an installed acceptance |
| Languages / ResText | Bundled source-derived Localizable.xcstrings; latest recorded check covers 38 locales/1,325 labels | Missing/fuzzy/ambiguous entries retain English fallback; resource counts do not prove complete UI translation |

### Connected workflows

| Workflow family | Current implemented behavior and dated evidence | Remaining implementation differences or acceptance |
| --- | --- | --- |
| Working Tree / Add / Commit | Scoped checked lists, source options/staging/actions, message and identity controls, issue/hooks, owned results/Push continuation, file menus/drag/layout and fresh read-only status/statistics. [Status](STATUS-PARITY.md), [Add](ADD-PARITY.md), [Commit scope/report/Push](COMMIT-SCOPE-REPORT-PARITY.md), [refresh ownership](STATUS-REFRESH-OWNERSHIP-PARITY.md), [shared lists](NATIVE-LIST-INTERACTIONS-PARITY.md) | Vendor-specific issue-provider adapters and remaining file-type/source-layout combinations; full physical/accessibility/signed coverage. Generic menus/progress/cancellation/preferences are not absent foundations |
| Log / RefLog / Notes / Browser | Front graph/ref labels, search/date/walk/working-tree views, changed-file groups and revision operations; exact named RefLog actions, editable Notes, lazy pinned historical Browser and gitlink navigation. Raw names retain byte identity through OID inspection, Log/Blame, historical comparison/patches and single-file Open/Save with safe chosen output names. [Log](LOG-PARITY.md), [RefLog identity](REFLOG-REFERENCE-IDENTITY-PARITY.md), [Notes](NOTES-BACKEND-PARITY.md), [historical navigation](HISTORICAL-NAVIGATION-PARITY.md), [historical delivery/comparison checkpoint](RAW-HISTORY-PARITY.md#materializationcomparison-checkpoint) | Raw original-path checkout, working-tree comparison/mutation, folder transfer containing raw descendants and submodule checkout resolution remain explicit in [namespace scope](REPOSITORY-BROWSER-NAMESPACE-PARITY.md). Full source visual/gesture/VoiceOver, external receiving applications and signed handoffs remain open. Older “full chooser/search controls missing” text is not a current inventory |
| Diff / comparison / document tools | Side-by-side text and encoding controls, syntax, external tool routing, image comparison, text conflicts, patch viewing and document-specific comparison workflows. [Text Merge](TEXT-MERGE-PARITY.md), [image](IMAGE-COMPARISON-PARITY.md), [literal tools](LITERAL-TOOL-CONFIGURATION-PARITY.md), [standalone UDiff](UNIFIED-DIFF-STANDALONE-PARITY.md) | Format/lexer/encoding compatibility has explicit remaining limits; standalone entry differences and complete visual/physical/signed behavior remain open |
| Fetch / Pull / Push / Sync | Remote/URL options and histories, literal refspec/destination forwarding, source choosers, captured streamed progress/Retry/cancellation, SSH loading, Rebase continuation and Sync split actions/lists. [Fetch/Pull refspecs](FETCH-REFSPEC-PARITY.md), [Push destinations](PUSH-DESTINATION-PARITY.md), [Sync](SYNCHRONIZATION-PARITY.md), [literal Sync refs](SYNC-LITERAL-REFERENCE-PARITY.md), [reference refresh](REFERENCE-REFRESH-PARITY.md) | Actual public authentication/transport and every recovery/options combination, physical/VoiceOver and signed grants remain scoped; progress/settings/handoffs are implemented |
| Rebase / cherry-pick / revert / merge | Interactive action plans, reorder/add/recovery/conflict workflows, owned reference/catalog refresh and real Git continuation/abort/results. [Rebase](REBASE-PARITY.md), [reference refresh](REFERENCE-REFRESH-PARITY.md), [cherry-pick](CHERRY-PICK-PARITY.md), [revert](REVERT-PARITY.md), [Merge](MERGE-PARITY.md) | Complete structural/conflict/post-action combinations and source visual/physical/signed acceptance remain open; interactive Rebase and conflict continuation are implemented |
| Clone / Init / Branch / Tag / Switch | Native source option groups, exact revisions/reference collisions, captured progress/result and repository adoption routes. [Clone](CLONE-PARITY.md), [repository creation](REPOSITORY-CREATION-SETUP-PARITY.md), [branch/tag](BRANCH-TAG-PARITY.md), [Switch](SWITCH-OPERATION-PARITY.md), [revision lookup](REVISION-LOOKUP-PARITY.md) | Network/SVN/LFS/signing and picker/grant/adoption variants need their separate acceptance; reference choosers and operation progress are implemented |
| Reset / Resolve / conflicts / Stash | Source options, owned streamed result/recovery, reference/file pickers, conflict editors and stash Save/Apply/Pop/List/Drop/Clear. [Reset](RESET-OPERATION-PARITY.md), [Resolve](RESOLVE-PARITY.md), [submodule conflict](SUBMODULE-CONFLICT-PARITY.md), [Stash](STASH-OPERATION-PARITY.md) | Exceptional conflict/submodule/reopened-session combinations, full displayed/keyboard/signed acceptance remain scoped; full editor/progress foundations are not missing |
| Rename / Copy / Move / Remove / Ignore | Real guarded Git/file effects, captured source/destination authority, collisions, delete/keep-local, menus and streamed recovery. [Rename](RENAME-PARITY.md), [transfer](FILE-TRANSFER-PARITY.md), [Finder transfer](FINDER-TRANSFER-PARITY.md), [Move](FILE-MOVE-PARITY.md), [Remove](REMOVE-PARITY.md), [Ignore](IGNORE-PARITY.md) | Filesystem metadata/type/collision edge cases, real drag gestures/modifiers and signed grants remain scoped |
| Patch / mail / export | Format/import/apply serial/review workflows, continuation/abort, source Send Mail modes, MIME/SMTP/certificate handling and configured queue/retry; native archive/export workflows. [Format Patch](FORMAT-PATCH-PARITY.md), [Review Patch](REVIEW-PATCH-PARITY.md), [Send Patch](SEND-PATCH-PARITY.md), [Export](EXPORT-PARITY.md) | Actual external delivery/Keychain and wider encoding/address/drop-grant acceptance remain open; Apply and mail are implemented, not future foundations |
| Submodules / worktrees | Add, Sync, Update, conflict/comparison/history, command batches and partial recovery; worktree create/list/lock/unlock/remove/prune. [Submodule actions](SUBMODULE-DIALOG-ACTIONS-PARITY.md), [Update recovery](SUBMODULE-UPDATE-RECOVERY-PARITY.md), [worktrees](WORKTREE-PARITY.md) | Network/permission/exceptional nested repository and physical/signed cases remain scoped; independent cache recursion and historical pins are implemented |
| Bisect / Clean / repository services | Native options and owned operations for Bisect, Clean, Request Pull, daemon and related Log/Finder entry points. [Bisect](BISECT-OPERATION-PARITY.md), [Clean](CLEAN-PARITY.md), [Request Pull](REQUEST-PULL-PARITY.md) | Full source-option combinations, external clients/transports and physical/signed acceptance remain open; these commands are no longer wholly unimplemented |
| Settings / First Start | Native retained page tree, Git/Remote, tools/hooks/credentials/network, overlays/dialog/color/editor pages and owned Apply/OK/Cancel/failure/retirement. [Settings](SETTINGS-NAVIGATION-PARITY.md), [completion](SETTINGS-COMPLETION-PARITY.md), [literal tools](LITERAL-TOOL-CONFIGURATION-PARITY.md) | Per-page control/hierarchy mapping and full source visual/physical/signed acceptance remain explicit; Git identity/tools/hooks/network are not entirely absent. Native bundled translations replace Windows language-pack installation |
| Finder / Services / watched roots | Source icons/selection clauses, scoped command delivery, separate menu/overlay preferences, foreground/background cache, persisted roots and selected installed workflows. [Services](FINDER-DELIVERY-SERVICES-PARITY.md), [cache deployment](FINDER-SERVICE-DEPLOYMENT.md), [installed checkpoint](WORKSPACE-REPORT-OWNERSHIP-PARITY.md) | Remaining physical commands/multiselection/modifiers, external grants/authenticated service and minimum-OS/distribution cases remain open; daemon/FSEvents/watched-root management are implemented |

### Open work versus platform mappings

The connected [Inaccessible repository workflow](INACCESSIBLE-REPOSITORY-PARITY.md)
now has a native implementation: source-style Finder/command-line entry before
adoption, unconditional typed libgit2 diagnosis, separate configuration-folder
authorization and explicit exact-root trust, retained workspace/drafts, and owned
Retry/Close/cancellation. The source anchors are `TortoiseShell/MenuInfo.cpp:29–30`,
`TortoiseShell/ContextMenu.cpp:964,1006–1011,1300–1301`, and
`TortoiseProc/Commands/{InaccessibleCommand.cpp:25–77,Command.cpp:465–488}`.
Existing global/XDG entries are preserved; Retry reopens only the diagnosed root
as an explicit native adaptation. The [grouped checkpoint](qa/inaccessible-repository-2026-10-25.json)
records 83 distinct focused Core passes, eight native case/engine pairs, and
affected Finder/Settings source checks. Physical installed Finder/sandbox grants and complete source acceptance
remain separate; this does not imply it was the only remaining workflow.

Native behavior boundaries remain explicit in the linked families; the table
above is not an exhaustive missing-control inventory. Raw original-path checkout,
working-tree comparison/mutation, literal filesystem folder delivery containing
raw descendants and raw submodule checkout resolution remain restricted. The
[bounded source review](qa/namespace-graphics-review-2026-10-30.json) does not
establish byte-exact invalid-UTF8 checkout in pinned Windows Browser either: tree
names are decoded into CString before the checkout route. A decoded substitute
must not be treated as original-name support. This is source-path evidence,
not a universal Windows or Mac filesystem claim.

Historical single-file comparison and safe chosen-name delivery are connected in
the [materialization checkpoint](qa/raw-historical-materialization-2026-10-27.json);
individual-file promises and exact-name historical folder archives have later
continuations above. These do not remove the original-name filesystem restrictions.
CLI and selected-helper Open/Save retain their distinct upstream filter policies.
Other differences include provider-specific integrations outside the embedded
adapters, recorded graphics/encoding compatibility limits, and UDiff's explicit
native entry behavior. In particular, nonintegral WMF Bitmap16 HALFTONE still uses
a bounded native quality profile whose pixels differ from retained actual Windows
Picture observations; the stretch-sampling continuation needs independent
reference evidence before replacing that approximation.
The dedicated `turtlegit-udiff` launcher now defaults to stdin and accepts a
literal filename; the combined app preserves its existing empty-document marker
and filename routing. Input failure remains visible until its owner closes,
instead of immediately exiting like upstream. The [dedicated tool checkpoint](qa/unified-diff-tool-2026-10-27.json)
records its validation state separately from earlier viewer acceptance.
The dated records distinguish deliberate
native adaptation from unsupported behavior; none amounts to complete parity.

Acceptance is a separate workload: every source dialog/control and exceptional
Git state, physical keyboard/VoiceOver/drag/focus, full visual comparison,
current complete hosted CI, signed external grants/authentication, Intel/minimum
OS and distribution/App Store archive/export/submission. Selected local/native/
installed passes do not close these global gates. No new test/build is required
merely to update this state summary.

The older de753 hosted run reached 2,836 Core methods with two skips and two
unexpected History Inspection failures. Their protocol fixtures were stale;
the repair retains existing assertions and adds a strict malformed-revision
case, with three focused methods passing in session 12430. See
[the hosted fixture repair](qa/history-inspection-hosted-repair-2026-10-25.json).
This is focused local evidence, not a complete latest hosted green run.

The pending resource ledger likewise is not a queue of ten missing user dialogs.
Its ten currently pending resources are five Windows CrashServer dialogs, a
Windows 11 context-registration dialog, testCache, a contributed example wait
label, the Windows Plink login resource (native OpenSSH/askpass replaces it), and
the dormant URL dialog with no active caller. Other unmapped controls include
Explorer process/elevation/registry slots, drive-letter exclusions, hidden
Cygwin/MSYS/animation and language-pack installer controls. The source's
statistics file-changes-per-unit controls have inactive presentation updates;
the shared patch-view editor already has native continuations. These bounded
source findings need their mapping rationale, not invented active workflows.
They do not excuse skipping genuine user-facing differences in partial families.

## Porting method

1. Review a file and its related call sites, resource IDs, tests and documentation.
2. Record whether it is portable, requires a framework replacement, is an external
   dependency, or is Windows infrastructure with a documented macOS equivalent.
3. Implement its behavior in the named macOS module. Shared upstream logic can be
   retained as C/C++ where that reduces divergence; Windows UI is rewritten.
4. Compare native dialogs against upstream controls, options, defaults, shortcuts,
   error behavior and selection semantics. Preserve familiar workflow ordering and
   status colors while using macOS layout, menus and accessibility.
5. Exercise real Git fixtures for expected results and failure/conflict cases.
6. Mark a feature parity-complete only after all relevant source/resource mappings,
   behavior tests and UI acceptance checks pass. Platform exclusions need explicit
   rationale and a replacement or an acknowledged gap.

Every unreviewed file remains pending. The initial mapped command and dialog rows
are marked **partial**, not complete. A broad Swift rewrite still needs this
source-by-source audit; copying C++ files alone would not establish parity.

## Verification records

Recent Add receiver checks and unsigned build/package results are recorded in
[Add history](qa/add-history-2026-10-06.json) and
[Add missing-file comparison](qa/add-missing-pair-2026-10-06.json) and
[Add current-column clipboard](qa/add-current-column-2026-10-06.json) and
[Add unified diff](qa/add-unified-2026-10-06.json) and
[Add restoration copies](qa/add-restore-2026-10-06.json) and
[Add Revert](qa/add-revert-2026-10-06.json) and
[Revert progress table](qa/revert-table-2026-10-06.json) and
[Add index flags](qa/add-flags-2026-10-06.json) and
[Log search fields](qa/log-search-2026-10-06.json) and
[Log subject and case search](qa/log-search-case-2026-10-06.json) and
[Log filter selection](qa/log-search-selection-2026-10-06.json) and
[Log reference search](qa/log-ref-search-2026-10-06.json) and
[Log notes search](qa/log-notes-search-2026-10-06.json) and
[Log annotated-tag search](qa/log-tag-search-2026-10-06.json) and
[Log changed-path search](qa/log-path-search-2026-10-06.json) and
[Log history cancellation](qa/log-history-cancel-2026-10-06.json).
These checks do not establish full application parity, displayed-window acceptance,
signed Finder activation or distribution readiness. Workflow-specific parity files
record the remaining requirements.

## Earlier validation milestones

The following records describe earlier milestones. Test and icon counts belong to
those milestones; use the recent QA records for current validation scope.

`swift test` covers raw path parsing, renames/conflicts, stage/unstage including an
unborn branch, multiline commits and log parsing, working-tree diffs, literal
wildcard filenames, ignored files, linked worktrees, large output without deadlock,
failure propagation, blank message rejection, directory badge aggregation and
branch/tag/switch/merge/rebase argument compatibility with Git.

Manual UI checks on a disposable repository verified the branding, status list,
selected-file diff and history. They also caught and fixed an absent shared-cache
directory failure and a commit-layout issue that squeezed the file list.

The application, shared framework and embedded Finder extension compile using
`xcodebuild` with signing disabled. These checks do not establish Finder activation,
signed App Group access, accessibility, full UI correctness, credential prompts,
Intel compatibility or upstream parity.

## App Store preparation

Saved security-scoped repository permissions and a separate sandboxed AppStore
configuration have been added. The runtime selector requires a bundled Git engine
for that configuration. The pinned runtime build includes HTTPS helpers and source
material. See `DISTRIBUTION.md` for runtime acceptance, signing,
worktree permissions and license gates. These changes do not narrow the full-port
objective or establish App Store readiness.

The following paragraph records early bring-up at `1b66080`; its test/icon counts
and local toolchain problem are historical, not current release evidence. Current
feature-specific QA records live under `docs/qa`, and signed/hosted acceptance
remains separate from local unsigned builds.

The early Swift package built and 78 tests passed, including topological graph
continuity, root/merge/rename file statistics, annotated tag resolution, commit
search, and decoding all 37 original upstream icons. Finder source type-checks
with application-extension restrictions. The early local Xcode bundle build was blocked
by a missing CoreSimulator.framework in the Xcode installation. Subsequent local
Debug and AppStore bundle builds pass; that toolchain block is resolved. GitHub's macOS CI
successfully compiled the app and embedded Finder extension in both Debug and
sandboxed AppStore configurations at `1b66080`. Bundle validation confirmed all
32 original icons, their hashes and license, the shared framework, and the embedded
Finder extension in both configurations. The [CI run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/37120088567)
also passed the 24 Swift tests. Signed Finder appearance remains unverified.

Finder requests now carry all selected paths as repeated URL fields, preserving
literal filename characters. One security grant must contain every item; each
item's containing repository is checked before replacing the current session or
running a command. Mixed and nested repository selections are rejected. Selected
folders expand to changed rows using path component boundaries. Finder Diff uses
the requested paths even when no status rows exist, and Log accepts multiple path
filters with a Show Whole Project checkbox. The commit dialog now keeps checked files separate from highlighted rows.
Checkbox mode commits selected working-tree files; staging mode commits the index.
Other upstream shell commands remain pending. New tests cover URL parsing, legacy requests, malformed input, directory
selection, literal multi-path history, and clean-file diff isolation.

The Commit window now follows the upstream message-above-file-list arrangement,
with category check links, original status icons, line counts, amend, author and
sign-off controls. Its optional staging support uses native three-state checkboxes
in the same file list. Git integration tests cover unchecked index preservation,
unborn commits, staged rename/deletion, amend with no checked files, custom author,
sign-off, partial index contents, and rejection by a pre-commit hook. A native UI
commit on disposable sample data committed only README.md and left the unchecked
Sources/Repository.swift change staged. Native staging checkboxes, mixed-state rendering, stage/unstage of an unversioned
file and an index commit preserving later working-tree edits were also exercised
on disposable sample data. The right-hand patch window now stages/unstages selected lines and hunks in
tracked UTF-8 text files, with native UI and real Git integration verification. See COMMIT-PARITY.md for remaining parity.

Submodule conflict chooser now has native Base/destination groups and choice
actions, with 167 passing tests and actual light/dark captures. See
SUBMODULE-CONFLICT-PARITY.md for the remaining full-port requirements.

Resolve now matches upstream file-to-gitlink checkout and failed submodule
removal Delete/Abort choices, with native Abort/Delete and recoverable Trash
verification. Remaining type transitions, registered/multi-item removal and full
progress still require audit.

Text merge source panes now align base removals, additions, conflicts and gaps
with upstream light/dark colors and original source line numbers. The latest
full suite passes 180 tests; alignment tests reconstruct exact source contents
over exhaustive and seeded Unicode/CRLF cases. Actual native captures verify
the palette and layout. Full libsvn segmentation parity, source scrolling QA
and broader keyboard acceptance remain incomplete; see TEXT-MERGE-PARITY.md.

The text editor's source context menus now expose Use this whole file with
undoable original-stage replacement. Native Mine/Theirs, keyboard Undo/Redo and
unsaved-close Cancel are verified. Reload now exposes existing stage reload
with original artwork and history reset; its native dirty prompt/Cancel are verified, while confirmed reload remains
pending. Full source-block selection and upstream EOL handling are still partial.

The merge Reload prompt now includes Save before Reload. A real-Git regression
test verifies Unicode/CRLF/EOF draft saving followed by conflict regeneration
without changing unresolved stages or unrelated data. Native Save and Reload
saved exact Mine contents; final view/history acceptance remains pending.

EOF conflict choices now retain original missing-final-newline metadata across
saves, with five real-Git ending combinations and native combined-choice Save
verification. Upstream EOL normalization and native CRLF/Undo/resolve coverage
remain partial.

The text merge result now offers the upstream nine-style line-ending submenu
with reversible conversion. A shared UTF-16 scanner fixes CRLF marker detection
and caret line numbers. Native CRLF → LF, Undo/Redo and unresolved Save warning
were verified; complete EOL/encoding metadata and exotic native combinations
remain partial. See TEXT-MERGE-PARITY.md.

The text merge context menu now includes upstream leading tabs/spaces
conversion and Trim right, with single-step Undo and conditional availability.
Native conversion, Undo and exact Unicode/CRLF Save bytes were verified.
Global tab-width preferences, EditorConfig and locale-specific Unicode trim remain
pending. See TEXT-MERGE-PARITY.md.

The merge editor now has independent 1/2/4/8 tab-width menus in each pane.
Native width changes preserved clean state and Undo history; merged-result
conversion and Save bytes at width eight were verified. Global persistence,
global insertion-mode preferences and EditorConfig remain pending.

Merge pane menus now include Tab/Space and Smart tab char. Native Space
insertion, nearby-tab Smart choice, multiline Tab/Shift-Tab, Undo and exact Save
bytes were verified. Global preferences, EditorConfig, precise partial-column
selection restoration and broader key/view behavior remain pending.

Advanced Settings now has a native Name/Value editor for all 52 registered
source settings, with source defaults, deferred Apply and blank-value reset.
Most setting consumers, the complete settings host and native/signed acceptance
remain pending. See [ADVANCED-SETTINGS-PARITY.md](ADVANCED-SETTINGS-PARITY.md).

The October 10 Abort Merge control audit maps its nine already-implemented native
roles from pending review to partial. This is an inventory correction, not a new
completed dialog: modal comparison, Quit/forced-close cancellation and separate
options/progress windows still need work. See
[the owner audit](qa/merge-abort-owner-audit-2026-10-10.json).

## Hosted Git runtime dependency order (October 11, 2026)

The macOS workflow now builds pinned universal Git before the Debug application
and all tests that explicitly select the bundled executable. Previously the
Synchronization and Log checks appeared before that build, which left their
Git path absent on a clean checkout. The move preserves all other steps.
Local ordering checks pass; hosted execution remains pending. The observed
prior macOS job was queued with no assigned runner, whose cause is not yet
established. See [ordering verification and hosted limits](qa/ci-git-runtime-order-2026-10-11.json).

## Git/LFS deployment validation (October 11)

Hosted run 38160034341 passed the repaired universal graph build and then failed
on the Git LFS deployment-target count. The old validator counted `minos` lines
from default `otool -l` output across a universal file. The log does not include
raw load commands, so the exact host-output cause remains unproven.

The replacement reads each architecture's Mach-O deployment command directly,
accepting modern macOS `LC_BUILD_VERSION` and legacy `LC_VERSION_MIN_MACOSX`. It
requires one target per slice, validates command bounds/platform, and enforces
the pinned maximum macOS version independently. Publisher LFS provenance and
dependency gates remain intact. Three regression tests and explicit per-slice
otool comparisons for real Git/LFS pass, as does the full local Git runtime
audit. Hosted Intel execution is still required; this is not a green CI claim.
See [the deployment record](qa/ci-git-deployment-2026-10-11.json).


### Implementation and validation cadence

The requested cadence is to implement a complete major port section before
building and testing it. Small command groups and individual dialog edits are
not separate validation milestones. Accumulate the related UI, menu, icon,
backend, ownership and documentation work, then run a combined verification
pass for that section. During implementation, read the pinned upstream source
and review diffs; defer builds, native receivers, bundle audits and broad suites
until the section is ready. Correct a concrete failure from that pass and rerun
only the affected checks. Reuse completed evidence within its proven scope.
Always close the owned test receiver and child processes when a check ends.


### Shared Settings section, 2026-10-11

Implemented native host OK/Cancel/Apply with page-ordered draft participants for
currently available pages, asynchronous Git/Remote saves, failure-page selection,
input shielding during save and a termination guard. Dialogs/Commit no longer
persist every click in this host. Color, font, viewer, history-limit and saved-data
preferences participate; Unified Diff retains both subpage drafts. Standalone
settings retain their local controls. Remote immediate actions remain immediate.

Validation was grouped after the implementation batch: Debug build passed and
three focused Git configuration tests passed. No app/native receiver was launched
and no full suite was rerun. Native workflow/visual/sandbox acceptance remains
open; see `qa/settings-history-batch-2026-10-11.json`. This does not certify any
additional inventory dialogs or the full port.


### Dialogs 1/2 source continuation, 2026-10-11

Added working source Describe strategy/format/first-parent controls, optional
asterisk message sections and abbreviated rename presentation. Split implemented
Misc/Commit preferences into Dialogs 2 and isolated Message Editor extras; aligned
Commit with the source shared history-limit key. This is the next major section
in progress, with source/diff review only. Builds, tests and app launches remain
deferred until the rest of this section is implemented. Remaining behavior and
acceptance is listed in SETTINGS-NAVIGATION-PARITY.md; no inventory certification
has changed.


### Dialogs 2 behavior continuation, 2026-10-11

Connected remaining source Misc preferences to .mailmap display/clipboard,
validated FETCH_HEAD picker entries and detached/new-branch checkout semantics,
source Sync position sequencing, reversed native tag choices and shared operation
sounds. Explicit raw amend-author reads prevent display mailmaps from changing
author identity. Added source timeout/history Apply validation. Native sounds are
enabled only by actual application startup, not headless logging installation.

This extends the same major Dialogs section without a new build, test or app
launch. The next section work is persistent Log cache and Dialogs 3; combined
validation follows implementation. Details and acceptance limits are in
SETTINGS-NAVIGATION-PARITY.md. Inventory remains unchanged.


### Log cache and Dialogs 3 backend continuation, 2026-10-11

Added persistent opt-in Log changed-file caching and its source checkbox, with
configuration/tree/index/attribute invalidation, cancellation fencing, bounded
atomic records and Git fallback on cache failure. Added all five Dialogs 3 project
settings with source scopes/inheritance, .tgitconfig hierarchy, bare HEAD reads
and source-ordered writes. Native page/editor integration remains in progress.

No build, tests or app launches were run for this continuation; validation stays
with the whole Dialogs section. See LOG-CACHE-PARITY.md and
SETTINGS-NAVIGATION-PARITY.md for implementation scope and open acceptance.


### Development cadence and General/setup batch, 2026-10-11

Implement substantial feature sections before grouped validation. Repeat checks
only for failures, meaningful subsequent changes or unresolved concerns. Close
every app instance launched for testing. Avoid full-suite or UI relaunch loops
between small edits.

The General engine preferences, update checking and five-stage First Start Wizard
were validated together: Debug native build exited 0 and 13 focused Core tests
passed. Compile failures were repaired within that checkpoint. No app was
launched. Native, network and sandbox acceptance remains open; see
`qa/general-setup-batch-2026-10-11.json`. Full-port certification is unchanged.


### Credential settings implementation batch, 2026-10-11

Implemented scoped/origin-aware credential configuration, exact-file advanced
writes/removal, simple helper choices with confirmed simplification, native
source-layout controls, original credential icon, shared Settings Apply/Cancel
and the First Start Wizard's owned Advanced credential sheet. Keychain Access
replaces Windows Credential Manager. No build/test/app launch was run for this
continuation; validation is deferred to the authentication-section boundary.
See CREDENTIAL-SETTINGS-PARITY.md for current behavior and acceptance limits.


### Authentication section checkpoint, 2026-10-11

Added the native SSH Key Generator using bundled OpenSSH and owned wizard/menu
entry points, secure passphrase helper channels, exclusive key-pair publication
and cancellable process cleanup. Validated together with the preceding credential
settings batch: Debug native build exited 0; 17 focused Core tests passed. No
app or full suite was launched. Remaining native/sandbox/source utility parity
is recorded in SSH-KEY-GENERATION-PARITY.md and
`qa/authentication-settings-batch-2026-10-11.json`.


### Network settings implementation batch, 2026-10-11

Added source-layout Network controls, global proxy configuration and retained
disabled drafts with Keychain password storage, custom OpenSSH bookmarks and
validation, shared Apply/Cancel, actual Git process environment integration and
the original source icon. No build, tests or app launch were run for this
continuation; validation remains grouped with the next Finder-settings section.
See NETWORK-SETTINGS-PARITY.md for behavior and remaining acceptance.


### Finder overlay settings and Network checkpoint, 2026-10-11

Added source-grouped Icon Overlays/Overlay Handlers pages, original artwork,
volume/path filters, handler suppression and unversioned/subrepository folder
propagation. Direct overlay entries are cached independently of raw menu status;
App Group preferences and notification reloads drive the extension. Validated
with the preceding Network batch: native Debug build exited 0 and 22 focused
Core tests passed. No app or full suite was launched. Remaining source/native/
signed acceptance is in FINDER-OVERLAY-SETTINGS-PARITY.md and
`qa/network-finder-settings-batch-2026-10-11.json`.

### Finder icon/index/menu continuation, 2026-10-11

Ported all 16 source overlay icon sets (144 original ICO files and per-set notices)
with native List/Symbols previews and shared Apply/Cancel selection. Finder reloads
all nine badge images on set changes. Main/submodule snapshots now retain Git
skip-worktree and assume-unchanged flags, with source normal-state precedence and
handler toggles. Subtree refresh clears stale flags and preserves independent
repositories. Known roots retain versioned menus despite aggregated untracked or
ignored status; untracked files keep Add eligibility. One grouped native build
exited 0 and 34 focused tests passed, zero failures, with no app launch. Native
Finder/UI/signed acceptance and complete source certification remain open; see
`qa/finder-icons-batch-2026-10-11.json` and FINDER-OVERLAY-SETTINGS-PARITY.md.

### Context Menu settings continuation, 2026-10-11

Added the two upstream Context Menu pages with all 55 source list entries,
original command icons/labels/64-bit IDs, page-specific defaults and one shared
Apply/Cancel draft. Implemented commands can move to Finder's main menu, stay in
the TurtleGit submenu or require Shift. Hide-unversioned and source-specific
path exclusions now apply before command capture, including mixed selections.
Grouped Ignore/Bisect/Merge commands share source preference IDs; empty submenus
are omitted. The toolbar remains flat. Advanced icon preferences preserve saved
menu policy and stale page drafts re-read the current icon choice on Apply.
Unavailable Finder commands and drag-menu integration remain explicit. See
CONTEXT-MENU-SETTINGS-PARITY.md for the source comparison, validation and remaining
native/signed acceptance. The full port remains incomplete.

### Finder command and native Settings ownership continuation, 2026-10-12

Added eight source menu entries and their original clauses/order/icons: Sync,
previous-version Diff, parent gitlink Log, Blame, conflict editor and application
Settings/Help/About. Previous Diff uses source path-history semantics and immutable
directory comparison/patch scope. Submodule-folder Log revalidates registration
and authorizes the parent. App/Finder Settings now share a native property-sheet
owner; global requests suppress local config sources and known-repository requests
retain normal authorization. Dirty/busy context switches retain existing drafts.
The source catalog now exposes 47 groups; eight commands remain unavailable.
See FINDER-COMMAND-HANDOFF-PARITY.md for grouped evidence and remaining physical/
signed acceptance. The full port remains incomplete.

### Finder LFS and mail continuation, 2026-10-12

Added source LFS group and its three inner actions using cached marker metadata,
original icons, shared placement/Shift policy and fresh literal versioned-file
preflight. Existing LFS results/Force/cancellation/Pull/Quit flows now support a
standalone progress owner. Send Mail launches the native composer outside Git
with file/root grants and an exclusive owned global-sender context; opening it
does not submit mail or change the active checkout. Outside-repository Review/
Apply chooses a target working repository with owned-sheet/late-reply fencing.
The catalog exposes 49 groups; six remain unavailable. Native LFS/mail receivers
now compile once and run together. See FINDER-LFS-MAIL-PARITY.md for exact source,
validation and remaining signed/physical/patch-review acceptance.


## Git daemon batch — 2026-10-12

Daemon now uses the upstream warning/remember-choice and serving defaults, with
a native progress window, URLs, bounded output, cancellation and process-tree
cleanup. App and Finder commands share one window per root, including bare
repositories, source icon/conditions/order and menu preference mapping. The
catalog now exposes 50 of 55 groups; four SVN groups and Review Patch remain
unavailable. Incoming-network entitlement is configured, with signed sandbox,
physical layout, firewall and LAN/IPv6 acceptance still open. See
[DAEMON-PARITY.md](DAEMON-PARITY.md). Validation is grouped after the complete
implementation batch, using loopback-only real Git serving and native receiver
fixtures; no installed app or Finder extension is activated.


## Single-patch review and directory-target batch — 2026-10-12

The missing Review/apply single patch Finder group now routes to native owned
patch/target choosers and the existing before/after editor without adopting a
repository or applying on launch. Source artwork, single-file/Extended clauses,
placement before Send Mail and shared menu preferences are retained. Directory
mode supports plain targets and nested Git folders, anchors patch paths via
disposable administration, preserves the real index during application and
avoids initializing Git in ordinary folders. Edited new files auto-add only
when the target is a Git working tree. Outside-repository Send Mail Review uses
the same workflow; serial import still chooses a working Git repository.
The Finder catalog now exposes 51 of 55 groups; the four SVN groups remain
unavailable. Full clipboard/path-guessing/TortoiseGitMerge behavior, physical
layout and signed acceptance remain open; see REVIEW-PATCH-PARITY.md.


## SVN workflow/runtime batch — 2026-10-12

All four remaining Finder groups now have native routes: source DCommit radio/
remember/stash flow, Fetch with captured Diff/Log, source fetch/fast-forward/
Rebase handoff and both Ignore destinations. The common svn/.metadata marker is
cached with backward-compatible decoding, exact source clauses/order/icons and
original preference masks. The catalog now has implementation routes for all
55 groups; this does not certify full application/dialog/Finder parity.

The previously disabled git-svn stub is replaced by a relocatable universal
dispatcher and private per-CPU Perl/Subversion/Serf/OpenSSL runtime, with pinned
sources, notices, reconstruction, hashes, contained dependencies and macOS 13
deployment. Real private file:// clone/fetch/dcommit/ignore validation passed
with build-prefix fallbacks hidden. CI builds the interpreter component on
Apple Silicon, transfers a permission-preserving tar payload, and retains the
Intel main test job. Remote CI, signed inheritance/trust/credentials, physical
dialog matching and release review remain open; see SVN-PARITY.md and
GIT-SVN-RUNTIME.md.


## Clipboard patch and target-matching batch — 2026-10-12

The diff viewer copies original patch bytes into native/legacy custom formats,
and File → Review Clipboard Patch captures that snapshot before its owned target
chooser. Single-patch preparation now follows the upstream current/ancestor/
immediate-child/directory matching order and strict one-third threshold, with
Suggested/Selected/Cancel confirmation and permission-bounded searches. Git
headers use p1 and plain unified paths p0. Preflight cancellation/late-reply
fences retain the existing target grants and Quit ownership. Remaining Open
accessory/Finder clipboard/format/physical/signed gates are recorded in
PATCH-CLIPBOARD-TARGET-PARITY.md; the complete port remains active.

Development cadence requested by the user: implement substantial connected
feature batches before validation. Run one relevant grouped validation pass
at the batch boundary; repair actual failures with focused checks. Do not
repeat broad suites after successful checks without new changes or unresolved
evidence. Reuse native receiver compilation where possible and retire all
test-owned windows/processes when verification ends.

## Merge regex filters batch — 2026-10-12

The native filter-list and Name/Regex/Replace editor dialogs now connect to
two-pane comparisons, window-local filter selection, the bundled ECMAScript
replacement engine and original light/dark green filtered-row colors. Comparison
keys are separate from original source bytes and writable drafts. The complete
batch includes persistence/cancel, validation errors, cancellation, stale-reply
fencing, annotation remapping and owned-dialog cleanup before grouped checks.
Three-pane filtering and complete source/signed acceptance remain open; see
MERGE-REGEX-FILTERS-PARITY.md.

## Subversion merge engine foundation — 2026-10-12

The pinned Subversion diff2/diff3 APIs now have a universal native adapter, typed
Swift source ranges, optional ECMAScript keys, original line retention, bounded
cancellation/output validation, source/license reconstruction and app/CI build
integration. It shares existing GitSVN libraries. Twelve focused Core tests and
actual embedded arm64/x86_64 loading passed after implementation. Current editor
alignment and Git-generated result text are not switched yet; that integration
and resolved conflict children remain necessary work for source parity. See
SUBVERSION-MERGE-ENGINE.md.

## Three-pane engine and regex integration — 2026-10-12

Native conflict preparation now consumes Subversion ranges for source rows and
result generation, preserving original Mine/Theirs text, removed Base rows,
one-side gaps and filtered green rows. Window-local regex choices regenerate
only through the dirty Save/discard/Cancel workflow. Native Undo, successful
reload history reset, Save-before-Reload, explicit resolution and preparation
Close cancellation passed after a complete implementation batch. Core snapshots
retain engine source rows across saves; staged/working/HEAD checks pass. The older
Swift compiler's Remote Settings nested-defer actor error from CI was repaired.
Resolved children, two-pane conversion and physical/signed acceptance remain
open. Offscreen capture omitted SwiftUI toolbar text; those images were rejected.

## Two-pane engine and editing integration — 2026-10-12

Two-pane ordinary/filtered comparisons now request Subversion ranges while
retaining immediate native editing coordinates. Debounced requests cancel stale
work, preserve source selections and remap annotations before publishing the
authoritative result. Transfers/navigation/inline diff wait for completion;
engine errors clear alignment instead of silently using the projection. The
batch includes native typing, Unicode selection, Undo/Redo, marked Save and
encoding/EOL preservation checks. Source-engine resolved children, full options,
complete captures and physical/signed acceptance remain open.

## Resolved-child metadata and source padding — 2026-10-12

Protocol 2 exports Subversion's resolved children with their parent IDs and
validates side partitions, containment and repeated parent Base ranges. The
source rendering follows DiffData.cpp's first-child padding rule; parent result
blocks remain unresolved, including shared child lines. This corrects the earlier
assumption that the source split those parents into smaller resolved results.
Original numbered lines and block choices are preserved. Full source option,
segmentation, physical/signed and visual-capture acceptance remain open.

## Comparison options and settings batch — 2026-10-12

Both comparison workflows now expose source whitespace choices, Ignore line
endings and Ignore case, with saved defaults in Merge Editor settings. Defaults
retain source IgnoreEOL=true, case-sensitive and compare-whitespace behavior.
Original text/encodings stay separate from normalized keys. Three-pane changes
use the dirty reload transaction and persist only on success; two-pane changes
preserve drafts and recompute with existing cancellation/selection gates.
Comment profiles, Unicode locale equivalence and physical/signed acceptance
remain open; see MERGE-COMPARISON-OPTIONS-PARITY.md.

## Comment profiles and comparison batch — 2026-10-12

Pinned original profiles, extension precedence and the source UTF-16 comment
heuristic now feed comparison keys before regex/whitespace/case conversion.
Both viewers expose Ignore Comments only for supported extensions. Original
text/bytes and existing dirty reload/save/Undo flows remain separate. Core and
combined native checks pass after the connected implementation; original profile
packaging is verified. Source quote limitations are documented, with bounded
cancellation added. Overrides and physical/signed acceptance remain open; see
MERGE-COMMENTS-PARITY.md.

The two-pane Merge viewer now has a source-style Line Diff Bar: saved visibility,
Base/Mine pointer preview, forced inline/whitespace colors, original EOL markers
and horizontal-scroll alignment. See [Line Diff Bar parity](MERGE-LINE-DIFF-PARITY.md).
Physical whole-window layout and docking acceptance remain open.

Merge General's source Misc/Diffing grouping and signed patch-context setting
are now wired to the two-file Create patch file workflow, native File command
and owned Save panel. Git no-index output retains saved bytes/modes and quoted
comparison names, independently of unsaved drafts and display filters. See
[Create patch parity](MERGE-PATCH-PARITY.md); General and Colors remain partial.

Merge Colors now has all 17 source color channels with native wells,
Automatic/More colors menus, selected-channel/palette restore, independent
Light/Dark drafts and shared Settings Apply/Cancel. Owned color panels release
on page/window closure and fence late actions. See
[Colors parity](MERGE-COLORS-PARITY.md); physical/full-page acceptance remains open.

The combined Merge view now projects source removal/addition ordering into one
native editor with Mine edits, removed-row payload retention, Save/Undo/Redo,
mode-switch dirty prompts, a saved General default and combined locator/navigation.
See [one-pane parity](MERGE-ONE-PANE-PARITY.md) for state/menu/physical acceptance
that remains open.

The one-pane context menu now follows the source left-view role. Hidden-opposite
transfer operations are gated, right-view mark actions are omitted, and clipboard
commands retain their own pasteboard/editor context. Source-ordered encoding
menus dispatch by format identity. See
[context parity](MERGE-ONE-PANE-CONTEXT-PARITY.md); physical popup/full-menu
acceptance remains open.

Merge General's Default to UTF-8 control now shares the source detector with
completion scanning and feeds two-pane, Git conflict and standalone three-way
loads. Legacy Windows-1252 input can load/save losslessly; generic Core callers
retain their original detection defaults. See
[default encoding parity](MERGE-DEFAULT-ENCODING-PARITY.md) for locale/malformed
and remaining load-caller acceptance.

Merge viewers now provide saved long-line wrapping, native width/font/tab
reflow, horizontal-scroll gates and shared wrapped heights across aligned
source rows. Combined/result panes retain logical editing offsets. See
[wrapping parity](MERGE-WRAPPING-PARITY.md); full result-row alignment,
unchanged-section collapse and physical/large-file acceptance remain open.

Network settings now have grouped native verification of private real Git
writes, credential-cache boundaries, source-ordered partial failures and
Settings validation/Cancel. Forced deactivation no longer reactivates after
Apply, and late reads cannot touch the password cache. The Network resource is
reviewed as a partial native replacement; production Keychain/physical/signed
acceptance remains open. See [Network parity](NETWORK-SETTINGS-PARITY.md).


Credential settings now retain destination-only draft edits and restore the scope
on Cancel. Captured saves and read/selection responses are fenced on retirement;
Settings Apply does not reactivate a closed page. Private native receivers passed
with system and bundled Git, covering helper resets/chains, scoped copy,
confirmation choices, Remove, None and lifecycle. The Credential resource is
classified as partial; physical layout, production Keychain and signed acceptance
remain open. See [Credential audit](CREDENTIAL-SETTINGS-PARITY.md).


Advanced external tool associations now use a native AppKit table with sorted
Extension/Program columns, visible argument templates, double-click Edit routing
and source-style next/previous selection after Remove. Diff/Merge parent settings
share an explicit draft/validation/persistence model. Private native checks cover
association editing and shared Settings Apply/Cancel; actual receiving-app launch,
Windows-script replacement, exit-code trust and signed grants remain open. The
Advanced, association editor and Merge Tool resources are partial replacements,
not certified complete. See [Tool settings audit](DIFF-TOOLS-PARITY.md).


Blocking external Merge launches now own their wait/confirmation lifecycle.
Caller close and cancellation release TurtleGit's wait, preserve the external
application, and fence late Mark Resolved responses. Private native checks with
both Git engines verify exact working-byte staging and stale-stage refusal.
Actual external app/KVO/signed acceptance remains open; see the Tool audit.


Overlay settings now scroll within small native hosts; handler rows use the
selected source icon set. Shared draft validation, publication and unsigned
notices have private native acceptance across all three pages. Publication failure
retains the draft without saving local preferences or notifying Finder. Icon
Overlays, Overlay Handlers and Icon Set are partial native replacements; signed
extension refresh, mount handling and full physical layout remain open. See
[Overlay settings audit](FINDER-OVERLAY-SETTINGS-PARITY.md).


Email Settings now has explicit model ownership in the shared Settings host;
credential work blocks page switches/dismissal and app Quit. Forced host
retirement invalidates its model, fencing late credential responses. The existing
private Email receiver now joins the object-linked group and additionally checks
shared Apply/Cancel/busy validation and Quit gating. Email is a partial native
replacement; real Keychain, physical credential sheets and mail/signed acceptance
remain open. See [Email audit](SEND-PATCH-PARITY.md).


Commit progress now includes the source's conditional SVN DCommit action before
Push/Pull/ReCommit/Create Tag for git-svn metadata. Its callback preserves the
Commit repository/access context through the native SVN workflow. Both-engine
private commit checks passed, including once-only selection and the existing
cancellation/cleanup cases. Actual SVN submission, receiving-window/scoped grant
acceptance and physical menus remain open; see the Commit audit.


Hosted run 38267892128 failed in the grouped comparison receiver after reference
folders passed. The Comparison/Fetch/Create Branch fixture audit corrected
incomplete PID publication and added bounded failure cleanup while retaining the
original assertions. All three focused families passed with both Git engines;
newer CI remains unverified. See the Reference Browser audit and scoped QA record.


SVN workflows now freeze retired presentation and own their prompt/cancellation
lifetimes. Scoped window checks retain the Commit repository/executable/lease
under a different busy workspace and cover options reuse/conflicting operations.
Final private native checks passed with both Git engines after correcting an
initial fixture URL-equality assertion. Actual SVN authentication, physical UI
and signed App Store acceptance remain open; see the SVN audit.


SVN progress now shares the native styled output/control family with Commit and
Merge: links, colored prefixes, completion metadata and original-icon copy menus.
Actual native log checks with both Git engines cover private clipboard behavior,
light/dark warning colors and error/Retry state, alongside the existing SVN
workflow checks. Physical/signed/public SVN acceptance remains open.


The Bugtraq Regex Tester now has a native editable sample, source-order Message
part/Bug-ID fields, C++ ECMAScript highlighting and OK/Cancel expression return.
File → Bugtraq Regex Tester opens the utility with current repository expressions
when available; it does not write configuration. Invalid edits retain the last
valid expressions for styling current text. Owned debounce/helper work is fenced
against editing/closure and counted for Quit. The dialog is a partial replacement;
the full Issue Tracker configuration page/parent Apply integration and plugin
providers remain open. See [the issue audit](ISSUE-TRACKER-PARITY.md).


Settings → Issue Tracker Config now ports the source scope selector, BugTraq
fields/inheritance/booleans, provider metadata and Save-to control. It owns the
Regex Tester; tester OK edits the page draft, shared Apply writes the selected
configuration and Cancel restores unsaved values. The original Bugtraq icon is
bundled with provenance. Focused Core and native checks passed; provider execution,
physical/signed acceptance and Windows association adaptation remain open. See
[Issue tracker audit](ISSUE-TRACKER-PARITY.md).


Reviewed compositor captures now document Issue Tracker Config and Regex Tester
in both themes on GitHub Pages and README. The page uses a dedicated native host
with shared footer, not the complete Settings navigation window. Source field/
group order was compared with the pinned screenshot/resource; full physical and
signed parity remain open. Visual review corrected repeated placeholders in empty fields and refreshed the
captures after a passing Debug build. Core/behavior suites were not rerun.

## Autotext Tester

The native content/regex/Scan/results/timing/Exit workflow and owned Settings
entry point are implemented. It uses the original C++ capture engine. Physical
and signed acceptance remain open. See [Autotext audit](AUTOTEXT-TESTER-PARITY.md).

## Client Hook Scripts

The native Hook Scripts list and configuration dialog retain source controls,
with the original hook icon, global/project persistence, shared Apply/Cancel and
per-user repository-script approval. Owned execution is connected to the six
Commit/Push/Rebase boundaries and non-wait scripts remain cancellable through
File. Focused Core/native checks pass; alternate routes, precise source edge
cases and visual/signed acceptance remain open. See
[Client Hooks audit](CLIENT-HOOKS-PARITY.md).


Clean now owns manual folder authorization and fresh Retry, refuses duplicate
options submissions and cancels retired progress workers while retaining their
Quit/grant lifetime. Debug and six grouped native cases passed. Automatic access
discovery, durable additional grants and physical/signed acceptance remain open.
See [Clean audit](CLEAN-PARITY.md).


Both comparison editors now expose saved Collapsed view, source-context folding,
marker expansion and reveal-before-navigation without rewriting editor text.
Three-pane result expansion uses exact engine anchors retained in edit/Undo
presentation. Debug, 39 focused Core checks and a grouped native folding/wrapping/
editor receiver passed. Physical, VoiceOver, large-document and signed acceptance
remain open. See [folding audit](MERGE-FOLDING-PARITY.md).


Native File/Open now checks Save/discard/Cancel and replaces two/three-pane
content in the same window, retaining its geometry and ownership. Scoped Open/
Reload menus, duplicate/Close/Quit guards, independent pending Save lifetime and
identity-safe cached callers accompany the replacement. Debug and grouped native
Open/editor regressions passed after a frame repair and fixture window-lifetime
repair. Patch mode still opens the separate native Review/Apply workflow;
physical/visual/signed acceptance remains open. See [Open audit](MERGE-OPEN-PARITY.md).


File/Open patch mode now prepares and checks Review/Apply before replacing the
same native editor window; invalid patches/cancellation retain the original.
Review/Apply can Open back into comparison with existing dirty Save handling.
Scoped menus, shared keyboard ownership and preparation Close/Quit guards cover
the round trip. First Debug and grouped native patch/Open checks passed; Core
was unchanged. Physical/signed/full-source acceptance remains open. See the
[Open patch follow-up](MERGE-OPEN-PARITY.md).


Three-pane Save As now offers left/right/result, with source row inclusion,
encoding and owned export handling. Compare either source with Base opens a
separate native comparison of private read-only stage snapshots. Debug, 16 Core
checks and grouped native source/editor checks passed; source path rebinding,
physical/visual/signed acceptance remain open. See
[source tools](MERGE-SOURCE-TOOLS-PARITY.md).


Create Patch Serial now uses source no-tag Browse References and entered-revision
single-selection Log pickers, captured folder/range ownership, cancellable initial
and unified reads, source count limits and private viewer preferences. The connected
options/progress/streaming family passed grouped system/bundled native checks and
30 affected Core cases (plus the changed no-tag case recheck). Physical and signed
acceptance remain open; see [Format Patch](FORMAT-PATCH-PARITY.md).


Request Pull now owns its Start Log/options and closes cancellable branch,
validation and generation processes before ordinary retirement. Forced closure
fences generated documents and retires mail options while preserving operation
accounting. Its source End/URL presets also flow through authorized macOS action
links into editable native inputs. See [Request Pull](REQUEST-PULL-PARITY.md) for
grouped evidence, command-link syntax and physical/signed acceptance limits.


SSH key file permissions now have a user-facing Saved Data manager alongside
saved passphrases: inspect paths without reading keys, authorize, copy and
confirmed selected/all forgetting with stale snapshots and owned native panels.
See [SSH identities](SSH-IDENTITY-PARITY.md). Core CI also skips the duplicate
SwiftPM UI-executable build through an opt-in manifest mode; full Xcode app/native
checks remain in the workflow. The package graphs retain identical Core tests,
resources, SMTP and revision utility targets. Hosted execution is still pending.


The hosted Merge Find timeout in `583a6534` was reproduced and repaired in its
fixture: unresolved aligned placeholder rows are now checked before selecting
both sides and exercising the original three-match Find/Replace/Undo assertions.
The isolated native phase passed; this is not a full hosted CI pass. See
[the repair record](qa/merge-find-ci-repair-2026-10-16.json).


The older hosted run at `78bcdd06` failed its small Settings footer containment
check after passing the build/Core and earlier native steps. The native page/footers
now reserve explicit control-frame space; the original assertion plus a stricter
margin check passes locally, with six refreshed light/dark captures. Hosted
verification remains pending. See [the scoped repair](SETTINGS-NAVIGATION-PARITY.md#native-footer-containment-after-hosted-failure--october-16-2026).

## LibreOffice document workflow — October 16, 2026

The bundled [LibreOffice family](LIBREOFFICE-COMPARISON.md) now provides source
UNO tracked-change comparison and mine/theirs merge, literal private inputs,
isolated profile/runtime ownership, Settings associations and native Save As/
resolution flow. Live LibreOffice and signed sandbox acceptance remain open.
See [grouped evidence](qa/libreoffice-family-2026-10-16.json) for exact checks, repairs and limits.

## Merge menu lifecycle and source accelerators — October 16, 2026

The connected native menu batch restores detached application/submenu contributions,
defers structural changes while menus track, and adds source block/navigation and
selected-text search shortcuts through existing checked commands and Undo. See
[menu parity](MERGE-COMMAND-MENUS-PARITY.md#rebuilt-menus-and-source-accelerators--october-16-2026)
and [grouped evidence](qa/merge-menu-lifecycle-2026-10-16.json). Toolbar fading remains
a visual defect; enabled/full-opacity image diagnostics and public redraw/reset
attempts did not resolve it. Full physical menu, accessibility and signed acceptance
remain open.

## Merge typing family — October 16, 2026

[Insert/Overwrite and current-row endings](MERGE-TYPING-PARITY.md) connect native
typing, caret/mode feedback, source keys and Edit commands, exact row/Unicode
transformations, combined-view materialization and existing Save/Undo ownership.
Ctrl-M exposes existing comparison marks. Grouped evidence and remaining physical
input, appearance and signed limitations are recorded with that family.

## Native patch file panel — October 16, 2026

[The connected panel batch](PATCH-FILE-PANEL-PARITY.md) ports source selection,
explicit preview, native context/keyboard actions, captured-menu lifetimes, file
state presentation and hiding/restoration. It uses the existing owned per-file
application and comparison flows and shares the Merge main-menu owner. Initial
failed-hunk/conflict counts and complete patch-engine/source acceptance remain open.

## Recorded-base patch recovery — October 16, 2026

The [connected recovery family](PATCH-RECOVERY-PARITY.md) ports versioned-base
preparation, initial per-file classification, embedded Subversion merge/native
toolbar, guarded resolved Save and clean batch continuation. Missing-version and
special-file recovery, complete physical/signed acceptance and full port
certification remain open; the dated record distinguishes checks and repairs.

## Special-file patch recovery — October 16, 2026

Recorded-base recovery now prepares binary bytes, symbolic links and absent
endpoints. The existing native review window presents exact Current/Patched
choices, side previews, original action icons and scoped shortcuts, with owned
deletion confirmation and operation/retirement fences. The shared guarded save
validates all captured endpoints; batch application leaves these conflicts for
explicit choice. See [special-file recovery](PATCH-SPECIAL-RECOVERY-PARITY.md).

## Merge save ownership and read-only targets — October 16, 2026

Normal Compare and three-pane Save now redirect read-only outputs into an owned
Save As flow, retain the dirty draft on Cancel/failure and bind later saves and
backups to the selected target. Repository conflict copies preserve the original
index and disable resolution of a different target. Marked/empty/unresolved save
questions and output panels share cancellation and forced-retirement fences; late
choices cannot write or publish stale errors. PatchSave keeps its distinct
no-backup/zero-line deletion semantics. See [save workflows](MERGE-SAVE-WORKFLOWS-PARITY.md).

## Editor save folder scopes — October 16, 2026

Compare and Merge normal saves, read-only and explicit Save As, source/result
exports and unified patch output now share owned containing-folder authorization
in Store builds. Existing and related scopes are reused; file-only/sibling grants
do not authorize temporary/backup siblings. Cancellation and retirement retain
operation ownership while refusing late grants and writes. The unsigned injected
scope checks cannot certify signed sandbox acceptance. See [save workflows](MERGE-SAVE-WORKFLOWS-PARITY.md#containing-folder-authorization--october-16-2026).

## Commit native command family — October 16, 2026

Commit now exposes owner-scoped native commands with source action icons and live
checked/enabled states, current-action Control/Command-Return and dedicated macOS
ReCommit/Commit & Push shortcuts. Source Shift-check category direction applies
to checked files and staging; issue-field Return requests message focus. Sign-off
identity reads share owned cancellation/Close/Quit and late-retirement gates.
Menu repair and installation epochs reject detached/background targets. See
[Commit parity](COMMIT-PARITY.md#native-commit-commands-selection-direction-and-keyboard-flow--october-16-2026).

## Private SSH lifecycle and replacement — October 16, 2026

The connected agent/transport batch replaces stopped sessions and reloads cached
identities, validates the real socket, drains concurrent closure and terminates
owned helper descendants on normal exit. The observed hosted credential-loading
marker race is repaired through atomic readiness publication with all original
cleanup assertions retained. See [agent lifecycle](SSH-AGENT-PARITY.md) and
[transport ownership](SSH-TRANSPORT-PARITY.md). Full hosted and signed acceptance
remain open.

## Blame commands and native Go To — October 16, 2026

The connected Blame navigation batch supplies source F3 and Control aliases,
native Command conventions, F6 source/Log focus across docked/tabbed/floating
panes, shared menu availability and an owned native Go To Line sheet. Validation,
Cancel, accepted focus and forced closure use the actual document lifetime.
See [Blame parity](BLAME-PARITY.md#native-command-and-line-navigation-family--october-16-2026)
for source references and remaining physical/signed acceptance.

## Resolve interaction family — October 16, 2026

Resolve now accepts same-worktree file/folder drops, coalesces scoped status reads,
rechecks dropped conflicts and preserves manual unrelated checks. Owned provider
reads, Close/Cancel/Quit and source F5/Control-Return share existing lifetime
guards. Conflict-resolution parent list refreshes now consume the source Advanced
preference. See [Resolve parity](RESOLVE-PARITY.md#file-drops-source-keys-and-parent-refresh--october-16-2026)
for source behavior, native adaptations and remaining acceptance.

## Resolve captured file actions — October 16, 2026

Resolve now connects history/Blame, ordinary/submodule handoffs, Open/editor/Finder,
two-file and unified comparison, and shared clipboard formatting through a
one-use conflict-stage snapshot. Open With owns its native panel and validates
after the choice; parent closure retires associated unified viewers. The source
conflict group remains first. See [Resolve parity](RESOLVE-PARITY.md#captured-file-action-menu-family--october-16-2026)
for exact scope and still-missing mutation/physical/signed acceptance.

## Resolve mutation continuation — October 16, 2026

The source Revert/missing-mark Delete family now connects native confirmation,
shared progress/retry, exact conflict and HEAD validation, Trash/permanent index
updates, actual post-operation list reads and the submodule comparison handoff.
Captured selection marks are observed within the owning table and retired on
Close. See [Resolve mutations](RESOLVE-PARITY.md#revert-and-missing-file-delete--october-16-2026)
for remaining action-mask, physical and signed acceptance.


## Merge line-change margin family — October 16, 2026

Original added/removed/conflict/ignored/edited/equal/whitespace artwork now
connects to two/combined/three-pane view records and live history. Source
bounded whitespace-block classification, marked-before-moved priority, hover
labels and icon-only margins are retained. See [Merge margins](MERGE-MARGINS-PARITY.md)
for source limits and remaining physical/signed acceptance.


## Merge gutter interaction family — October 16, 2026

Native margin click/Shift/drag now keeps active text selection and peer row
boundaries distinct across comparison and aligned conflict panes. Wrapped entry,
fold/move double-click, autoscroll capture, stale/sheet rejection and owner cleanup
share the existing navigation/editing lifetimes. See [Merge margins](MERGE-MARGINS-PARITY.md).


## Comparison final-record family — October 16, 2026

Two-pane comparison now restores the source NoEnding final record for empty/ended
files, including Added/Removed and first-trailing-gap placement. Combined view
excludes the source’s two-pane-only record. Original line coordinates, encoded
output, input/history and block-transfer ending repair share the existing owners.
See [EOF records](MERGE-EOF-PARITY.md) for source rules and remaining acceptance.


## Reference browser presentation family — October 16, 2026

Source column controls now retain order/width/visibility, owned reset confirmation,
sizing and sort state; native splitter/filter alignment persists across browsers.
Window-scoped filter/list/F5/F2 behavior uses the existing captured-reference and
inline-rename paths. See [browser presentation](REFERENCE-BROWSER-PRESENTATION.md).


### Image pointer navigation family — October 16, 2026

Ported source Ctrl-wheel scale with pointer anchoring, linked origin handling,
Shift-drag isolation, unlinked border snapping and independent overlay-image
panning in alpha/XOR. Native input now shares the owning comparison/conflict
operation/sheet/retirement gates; replaced frame/scale/layout retires a drag.
See [image comparison parity](IMAGE-COMPARISON-PARITY.md) and
[batch evidence](qa/image-pointer-2026-10-16.json). Physical and signed acceptance
and full application parity remain open.


### Image drop and information family — October 16, 2026

Per-pane native file-URL drops now follow the source first-file preview rule,
including unsupported image content. Owned asynchronous reads retain scoped
grants and Quit accounting, fence late replies and disable competing actions.
Conflict drops preserve the source's original Select bytes and explain the
preview distinction. Shared metadata/tooltips now include zoom and both overlay
inputs. See [image comparison parity](IMAGE-COMPARISON-PARITY.md) and
[batch evidence](qa/image-drops-2026-10-16.json). Physical Finder drops and signed
sandbox/App Store acceptance remain open.


### Log selection-history navigation family — October 16, 2026

Connected source Back/Forward/select-versus-highlight, side-button, Jump and
clipboard-hash routes to the native window. Navigation preserves the history
cursor/future; manual selection branches it. Native text-editor and active-window
ownership gates retain normal editing, and hidden targets preserve selection.
See [Log parity](LOG-PARITY.md) and [batch evidence](qa/log-navigation-2026-10-16.json).
Physical input and signed acceptance remain open.


### Repository Browser presentation family — October 16, 2026

Moved divider persistence into the owning browser preference domain with native
restore/clamps and retired-observer fences. Header choices/default Reset now
follow ColumnManager; single-use popup/layout/generation captures reject stale
actions. Native Ctrl/Cmd list aliases, active-window F5/Enter and folder-copy
ownership complete this connected presentation batch. See
[Browser parity](REPOSITORY-BROWSER-PARITY.md) and
[batch evidence](qa/browser-presentation-2026-10-16.json). Physical and signed
acceptance remain open.


### Revert planning family — October 16, 2026

The Revert file-selection window now connects shared original-icon file menus,
comparison/export/application handoffs, native sortable/persisted columns and
source default checks. Atomic owned reads, coalesced same-repository drops,
confirmed context Revert/recovery children and related-dialog refresh replace
its older standalone handling. Planning, retained progress and shared file-menu
checks pass on both Git engines within the recorded repair scope; all owned
receivers are closed. Full source masks, visual/physical and signed
acceptance remain open. [Batch evidence](qa/revert-planning-2026-10-16.json). See
[Revert planning parity](REVERT-PARITY.md#revert-planning-family--october-16-2026).

### Revert saved-file command family — October 16, 2026

Revert now adds the source-enabled Save As/Mark/Compare commands, Finder mark/grant
import, owned save-panel/copy cancellation and captured column clipboard targets.
Original list-background artwork follows the current native viewport and source
preference. Working Tree/Commit/Resolve keep their source-disabled menu masks.
The Debug build, three icon checks and six native case/engine runs pass after
the recorded fixture correction. Light/dark captures are reviewed and published;
all owned receivers are closed. Full gitlink, physical and signed acceptance remain
open. [Batch evidence](qa/revert-file-commands-2026-10-16.json). See
[Revert saved-file commands](REVERT-PARITY.md#saved-comparison-save-as-and-list-artwork--october-16-2026).

### Prepared and renamed submodule comparison family — October 16, 2026

Revert's marked gitlinks now use the native Submodule Diff route with the source
index-to-checkout baseline, file-only Save As and mixed-target rejection. Old tree
paths survive Changed Files/Rebase/shared historical handoffs and staged direct
rename discovery. Native From (Index), rename headers, owner-scoped F5 and common
preferences connect the existing Log/Compare/Update lifecycle. Seventeen Core
cases and six native case/engine runs pass; two affected prepared and two Browser
presentation runs pass after display/compiler repairs. All owned receivers are
closed. Light/dark captures are published; exhaustive gitlink/copy cases, physical
and signed acceptance remain open. [Batch evidence](qa/prepared-submodule-2026-10-16.json). See [Submodule Diff parity](SUBMODULE-DIFF-PARITY.md#prepared-gitlinks-and-renamed-comparison-paths--october-16-2026).

### Native file-list refresh and input family — October 16, 2026

Commit full/incremental staging, Working Tree and Revert now connect successful
reads to actual native viewport/selection/focus settlement. Source position
preference, scope reset, filters, file-only Select All and newer reading intent
share owned cancellation. Working Tree includes LFS in atomic table publication;
full Commit reloads retain post-retirement Quit/access lifetime. Eight grouped native case/engine runs pass; all eleven owned receivers were reaped
and absent. Physical, complete metadata-pipeline and signed acceptance remain open.
See [the evidence](qa/file-list-refresh-2026-10-16.json).
See [file-list refresh parity](FILE-LIST-REFRESH-PARITY.md).

### Comparison common-record and interval family — October 16, 2026

Engine-captured options now drive two-pane common-row visibility. Combined common
records retain Mine payload/Base EOL, distinct from each side's input bytes and
encoding; editing/export uses that captured layout. Moved-block display joins
contiguous modified intervals before pairing and preserves original move plans.
See [source rules and acceptance limits](MERGE-COMMON-RECORDS-PARITY.md).

Seventy focused Core checks and all four grouped native workflows pass. The four
owned receivers were reaped and independently absent. See [batch evidence](qa/merge-common-records-2026-10-16.json) for scope and limits.

### RefLog native command and header family — October 16, 2026

Scoped source/native shortcuts and keyboard/accessibility row popups now share
the owning RefLog command gates. Popup sessions consume once, expire across model
refresh/replacement and capture tool modifiers. Header Reset owns its Yes/No
question and lifetime, keeps Hash visible, restores defaults and preserves native
selection/reading position. See [source mapping and limits](REFLOG-COMMAND-FAMILY-PARITY.md).

Twelve native case/engine combinations pass after the recorded fixture repairs.
All sixteen owned receivers, including failed attempts, were reaped and absent.
Core sources were unchanged and its suite was not repeated. See [batch evidence](qa/reflog-command-family-2026-10-16.json).

### Clone completed-command and history family — October 17, 2026

Clone now separates transport success from later SSH-setting warnings and opening
failures. Successful warning results retain Log/Finder actions for review; opening
retries cannot reclone a populated destination. Native histories support exact
saved deletion and source submission timing after read-only validation. See
[source rules and acceptance limits](CLONE-COMPLETION-PARITY.md).

Twenty distinct focused Core cases and eight grouped native case/engine runs
pass. The Core fixture repair and private cleanup are recorded; all eight owned
receivers were reaped and absent. See [batch evidence](qa/clone-completion-2026-10-17.json).

### Connected Clone/Submodule Add inputs — October 17, 2026

Source clipboard defaults and first-history fallback now enter new dialogs from
captured application input. Submodule Add shares bounded native deletion across
its source/path/key histories, exact source filename derivation and captured-draft
picker acceptance. Closed/replaced pickers refuse late folder/key replies and
controls inherit private preferences. See [source comparison and limits](REPOSITORY-INPUT-DEFAULTS-PARITY.md).

Six distinct native case/engine combinations and sixteen focused Core cases pass.
The affected capture recheck, compile/runner repairs and owned cleanup are recorded
in [batch evidence](qa/repository-inputs-2026-10-17.json). New reviewed light/dark
Submodule Add frames are published in the gallery.

### Clean metadata preparation family — October 17, 2026

Clean now prepares external Git/common/object access before parent and recursive
checkout reads, reuses compound workspace grants, and carries the same preparation
through full pre-removal revalidation. Required native pickers share cancellation,
retirement/late-response fencing and operation-scoped grant/Quit ownership. See
[CLEAN-PARITY](CLEAN-PARITY.md#metadata-preparation-and-recursive-access--october-17-2026).
Thirty-eight distinct focused Core cases and eight grouped native case/engine
combinations pass after two fixture/runner repairs. All ten owned receivers
were reaped and independently absent. Signed/physical and complete upstream
acceptance remain open; see [the batch evidence](qa/clean-metadata-access-2026-10-17.json).

### Complete Commit refresh publication — October 17, 2026

Full Commit refresh now collects required file/configuration/message metadata
before changing its accepted native display. Failed/cancelled reads retain the
old scope/checks/locks; Retry re-reads initial preferences and templates when the
first load never completed. Optional LFS failures, current draft precedence,
start-hook completion and dependent previews share the publication boundary.
See [file-list refresh parity](FILE-LIST-REFRESH-PARITY.md#complete-commit-read-publication--october-17-2026).
Twelve grouped native case/engine combinations pass after a template-newline
fixture correction. All thirteen owned receivers were reaped and independently
absent. Core Git algorithms are unchanged and its suite was not repeated. See
[batch evidence](qa/commit-refresh-snapshot-2026-10-17.json).

### Email Settings and native credential family — October 17, 2026

Email now detects the Apple Mail choice and uses an explicitly owned native
Password sheet with source focus/length/default-button behavior. Duplicate,
changed-context and retired replies cannot store credentials; modal Settings/Quit
ownership and immediate Store/Clear remain connected to the existing Keychain
work lifetime. See [Email Settings parity](EMAIL-SETTINGS-PARITY.md).
Both native families pass after a readiness-fixture repair. Four individually
reviewed passive light/dark captures are published; all three owned receivers
were reaped and absent. Sixteen source controls now have explicit native mappings.
Physical/signed acceptance remains open. See [batch evidence](qa/email-credential-editor-2026-10-17.json).

### Hosted combined-pane selection repair — October 17, 2026

The observed wrapped-editor CI failure retained a left-pane restore after switching
to combined view. Native registration/capture now refuses the absent pane and
checks actual owner attachment. A deterministic late-registration regression,
wrapped navigation and view switching pass locally; all owned receivers are
closed. Hosted verification remains pending. See
[the repair record](qa/ci-hidden-pane-restore-2026-10-17.json).

### Network source layout and SSH owners — October 17, 2026

Network now retains source proxy labels/group order and uses native SSH path
completion. Captured Browse requests reject changed/retired replies, while
independent read/chooser counts guard Quit and retain cancellation until drain.
Check now includes Cancel check and associates results with its captured client.
Source-ordered proxy/SSH Apply behavior remains. See
[Network parity](NETWORK-SETTINGS-PARITY.md#source-layout-and-ssh-readpicker-family--october-17-2026).
Four distinct native case/engine combinations pass; affected source rechecks
cover the recorded layout and cached-page repairs. Two reviewed passive page
captures are published, and all eight owned receivers are closed. Core was
unchanged and not repeated. See [batch evidence](qa/network-source-family-2026-10-17.json).

### Credential source inputs and refresh — October 17, 2026

Credential now retains field labels and the source editable Helper combo, keeps
chains until explicit edits, and fences callbacks by accepted editor identity.
Refresh accepts origins/list/helper metadata together, preserves failed reads and
clears externally removed selections. Independent selection requests guard
Settings/Quit, while the password-manager action remains available in simple
modes. See [Credential parity](CREDENTIAL-SETTINGS-PARITY.md#source-inputs-and-coherent-refresh--october-17-2026).
Four grouped native case/engine combinations pass with system and bundled Git. Both raw light/dark page captures were individually reviewed: labels, editable Helper, list, actions and footers fit without clipping. All four owned receivers were reaped and independently absent. Core algorithms were unchanged and their suite was not repeated. Physical keyboard, signed Keychain/Finder and complete upstream acceptance remain open. See [batch evidence](qa/credential-source-family-2026-10-17.json).

### Source tool forms and Browse ownership — October 17, 2026

Diff/Merge/Unified Diff/association forms now share persistent labels, native path
completion and captured, validated, owned Browse choices. Advanced uses the
source group/footer structure and returns focus to its sorted native table after
editing or removal. Merge draft acceptance rejects Diff-only adapters. See
[tool parity](DIFF-TOOLS-PARITY.md#source-tool-forms-and-browse-ownership--october-17-2026).
All three distinct native families pass after the recorded fixture/runner repairs, including actual Settings navigation; the two affected tool families pass again after the presentation-identity repair. Four raw light/dark captures were individually reviewed: the source group/footer and populated Extension/Program/Arguments captions fit without clipping. All eleven owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/tool-source-family-2026-10-17.json) for the build diagnostics, fixture failures and physical/signed limits.

### General source inputs and engine validation — October 17, 2026

General now uses native Git path completion and a persistent Extra PATH label,
captured executable Browse/update-disable questions, cancellable version checks
with independent worker drain, and changed-draft validation before Apply. Cached
page reactivation and actual owner closure share the lifecycle. See
[General parity](GENERAL-SETTINGS-PARITY.md#source-inputs-and-owned-engine-validation--october-17-2026).
Four distinct native case/engine combinations pass with system and bundled Git, with two affected source rechecks after the checkbox layout repair. Both raw light/dark captures were individually reviewed: compact groups, persistent labels and footers fit without clipping. All seven owned receivers were reaped and independently absent; source receivers also assert real child-process cleanup. Core was unchanged and not repeated. See [batch evidence](qa/general-source-family-2026-10-17.json) for the build/capture failures, repairs and remaining acceptance. Localization and Windows Library adaptation remain open.

### Browser historical file actions and source Path — October 17, 2026

Browser now has a relative selectable/read-only native Path field and owned
historical Save/Open/Open With operations. Atomic writes and preview creation run
off the UI thread; captured panels reject stale replies, while in-flight writes
and receiving-app callbacks retain independent Quit, scope and input lifetimes
after caller closure. See [Browser parity](REPOSITORY-BROWSER-PARITY.md#historical-file-actions-and-source-path--october-17-2026).
Four grouped native case/engine combinations pass with system and bundled Git after the recorded fixture URL repair. Both raw light/dark captures were individually reviewed: the native relative Path, tree/list and information/footer fit. All five owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/browser-file-actions-2026-10-17.json) for build diagnostics, failed-fixture details, intercepted launch scope and remaining acceptance.

### Git configuration source forms and owning editors — October 17, 2026

Git settings now publish level/origins/draft/destination coherently, reject changed
pre-write confirmation contexts, fence retired form/editor callbacks, retain the
source hierarchy row and use bounded native mixed-state inputs. Editor delivery
uses the owning preferences, and the recovery folder chooser owns Quit/Settings.
See [Git configuration parity](GIT-CONFIGURATION-PARITY.md#coherent-source-forms-and-owning-editors--october-17-2026).
Four distinct native case/engine combinations pass with system and bundled Git; the two affected source cases pass again after visual layout repairs and the recorded fixture correction. Both raw light/dark page captures were individually reviewed, including full-width CrLf and three editor columns. All eight owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/git-config-source-family-2026-10-17.json) for build diagnostics, fixture failures, intercepted editor scope and open physical/signed acceptance.

### Working Tree detailed footer and captured Stash — October 17, 2026

Working Tree now offers source-format action/line statistics in a selectable
read-only native field, plus source-ordered Stash choices with original icons and
single-use captured popup dispatch. Scope/filter acquisition, dormant source
controls and source normal-counter behavior are explicit. See
[Working Tree parity](STATUS-PARITY.md#detailed-statistics-and-native-stash-footer--october-17-2026).
Four distinct native case/engine combinations pass with system and bundled Git. Both raw light/dark captures were individually reviewed: the selectable statistics wrap without clipping and the native Stash footer fits. All eight owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/working-tree-footer-2026-10-17.json) for the fixture repairs and remaining acceptance. Physical/signed and all combined-action acceptance remain separate.

### Merge Open source form and chooser family — October 17, 2026

Merge Open now aligns source groups and five native path/Browse rows, validates
file/directory choices before grants, captures the form/slot/window for each
one-response choice, retains independent Quit ownership after forced closure and
refuses reentrant Open delivery while allowing failed preparation to retry.
All 24 static controls receive explicit partial mappings. See
[Open parity](MERGE-OPEN-PARITY.md#source-form-and-chooser-ownership--october-17-2026).
The Debug build and all four grouped native families pass: source form/chooser ownership, standalone Open, text replacement and patch replacement. The affected source case passes again after the footer-spacing repair. Both raw light/dark captures were individually reviewed; all five receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/merge-open-source-family-2026-10-17.json) for the fixture compile repair, captures, diagnostic warnings and acceptance limits.

### Merge search forms and pane ownership — October 17, 2026

Find now has fresh-controller close/reopen semantics, preserved live drafts,
source selection/empty seeding, separate relative pane positions, empty Count
option persistence and complete pending/retired control gates. Go to Line uses a
native source-shaped range/input/OK/Cancel sheet, one-response cancellation and
independent request drain for Quit. All 18 static controls have partial mappings.
See [search parity](MERGE-FIND-PARITY.md#source-search-forms-and-pane-ownership--october-17-2026).
All three native families have passing runs, including the actual Find/Replace/Undo Git-conflict workflow with system and bundled Git. The source-form and initial-navigation cases exercise native UI without Git commands; their repeated engine environments do not prove additional Git backend coverage. Affected source rechecks pass after capture/footer repairs. One initial-navigation block/caret assertion failed before the two passing diagnostic attempts; its intermittent cause remains open. Four final raw light/dark captures were individually reviewed, and all eleven receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/merge-search-source-family-2026-10-17.json) for exact failures, repairs, capture provenance and acceptance limits.

### Merge startup and viewport ownership — October 17, 2026

Compare now separates one-time appearance loading from explicit Reload, waits
for attached current panes before initial block/inline selection, fences deferred
viewport/history writes by visible owner/slot and retires native pane callbacks
without removing a newer replacement. Dirty drafts survive repeated appearance.
See [navigation parity](MERGE-NAVIGATION-PARITY.md#attached-pane-startup-and-deferred-writers--october-17-2026).
The Debug build and six grouped native families have passing runs: deterministic ownership, initial navigation, wrapping, margin, folding and Find. The first margin run timed out at editability; the unchanged assertion passed after adding diagnostics, without an app change. That intermittent timeout remains open. All seven owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/merge-viewport-ownership-2026-10-17.json) for the exact attempts and limits. The earlier intermittent initial-navigation observation is not treated as proven fixed merely from these changes.

### Merge Colors source contexts and footer — October 17, 2026

Merge Colors now captures palette/edit ownership across swatches, reset and
visibility changes, preserves authorized hidden-page Apply, and shares captured
single-use Automatic/More colors menus with other Settings pages. Source groups
and 17 channels remain; palette/reset choices now share the source footer row.
All 35 static resource controls receive explicit partial mappings. See
[Colors parity](MERGE-COLORS-PARITY.md#source-palette-contexts-and-footer--october-17-2026).
The Debug build and all three grouped native families pass on their first attempt: source contexts, retained Merge Colors and the six shared Settings color pages. Both raw light/dark page captures were individually reviewed; all 17 swatches, source columns/groups and palette/reset footer fit. All three owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/merge-colors-source-family-2026-10-17.json) for build diagnostics, capture provenance and acceptance limits.

### Merge Editor source form and profile owner — October 17, 2026

Merge Editor now has a coherent captured settings draft, source Misc/Diffing
layout, enabled/retired native font/context/UTF-8 controls, and an owned validated
Comment Profiles session with Settings/Quit guards. Inline profile failures and
profile-only recovery preserve unrelated drafts; a failed file save cannot save
other preferences. All 24 source controls receive partial mappings. See
[General parity](MERGE-GENERAL-SETTINGS-PARITY.md#source-form-and-comment-profile-ownership--october-17-2026).
The Debug build and four grouped native families have passing checks: source form/profile ownership, live fonts/preferences, default encoding and patch settings/export. The build catch-shadowing error and three fixture issues are recorded with their focused repairs; no app rebuild followed those fixture changes. Both raw light/dark captures were individually reviewed: source groups, paired controls, fonts and additional options fit. All seven owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/merge-editor-source-family-2026-10-17.json) for exact attempts, capture scope and acceptance limits.

### Native source Encoding sheet and editor lifetime — October 17, 2026

Encoding/EOL now uses a native pane/Encoding/EOL/OK/Cancel sheet with source
choices and one-response cancellation. Compare retains and retires its prompt;
three-pane requests keep independent Quit accounting until an actual response
drains after forced closure. All seven source controls receive partial mappings.
See [format parity](MERGE-FORMAT-PARITY.md#source-encoding-sheet-and-independent-drain--october-17-2026).
The Debug build and all three grouped native families passed on their first attempt: source prompt/retirement, retained two-pane format transactions and three-pane formatting/Undo/Save. Both raw light/dark captures were individually reviewed; pane, labels, choices and lower-right buttons fit. All three owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/merge-format-source-family-2026-10-17.json) for build diagnostics, capture provenance and acceptance limits.

### Merge Regex source list/editor session — October 17, 2026

The connected regex list/editor family now retains captured child sessions,
source action layout with original icons, draft-only Cancel and once-only OK.
External saves preserve older drafts with an inline conflict; stale controls,
validation replies and retired owners cannot mutate or persist them. Existing
ECMAScript validation retains independent worker accounting until drain after
forced closure. All fourteen source controls have partial mappings. See
[regex parity](MERGE-REGEX-FILTERS-PARITY.md#source-listeditor-ownership--october-17-2026).
The Debug build and both grouped native families pass: source list/editor ownership and retained actual comparison filtering. Raw light/dark captures of both windows were individually reviewed; source labels, complete fields, action icons and footer buttons fit. The first capture exposed collapsed editor width, now fixed with an explicit native content size. A retained fixture expected content at the final EOF row; diagnostics showed source line 3 plus the deliberate blank line 4, and assertions now check both and the complete draft. All five owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/merge-regex-source-family-2026-10-17.json) for exact attempts and acceptance limits.

### Source Context Menu settings pair — October 17, 2026

Both pages now retain headerless native checkbox/icon lists, selected-row keyboard
toggling, source groups and shared draft publication. Captured page/owner contexts
fence cached native callbacks; Apply validates first, preserves current Advanced
icons, rejects reentrant/changed drafts and orders notification after local save.
Errors and unsigned notices are separate. Source drag-menu limits remain explicit;
clipboard actions are a separate macOS group. All fourteen source controls have
partial mappings. See [context parity](CONTEXT-MENU-SETTINGS-PARITY.md#native-source-lists-and-shared-publication--october-17-2026).
The Debug build and both grouped native families pass: source pages/native actions and retained settings/publication/Advanced/transaction behavior. The initial source check found disabled native rows; diagnostics isolated the missing observation of model changes, repaired with direct observation and rendered-state readiness. All four raw light/dark captures were individually reviewed: source groups, original icons, native checkboxes, exclusions and page controls fit. All four owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/context-menu-source-family-2026-10-17.json) for exact attempts, provenance and acceptance limits.

### Release downloads and App Store isolation — October 17, 2026

Check for Updates now retains the source result/changelog/download hierarchy,
checked published files, size/digest validation, progress/Abort and native Finder
reveal. Folder scopes, private staging, non-overwriting publication, retained
partial results and actual request drain connect the whole workflow. App Store
builds stay on their own update path. All thirteen source controls have partial
mappings. See [release parity](RELEASE-UPDATES-PARITY.md#source-downloads-and-native-ownership--october-17-2026).
The Debug build, nine focused Core checks and both grouped native families pass. Core covers metadata/eligibility, old feeds and duplicate assets, real URLSession transport through a private URLProtocol, cancellation, digest/size rejection and non-overwriting file publication. Native checks cover captured feed/defaults, native/injected folder cancellation, two verified file installs, existing-file and digest failure, held request drain, late replies and App Store isolation. Initial captures exposed unbounded hosting growth; disabling automatic host sizing repaired it, and the affected source case passed again. All four final raw light/dark captures were individually reviewed, and all three owned receivers were reaped and independently absent. See [batch evidence](qa/release-download-family-2026-10-17.json) for exact scope and limits.

### Issue Tracker source configuration and Regex Tester — October 17, 2026

The connected configuration/tester family now retains source radio precedence,
field/inherit/Save to order, complete draft confirmation and tester-return guards,
and owner-aware cached forms. Exact UTF-8 changes drive settings dirtiness and
fresh UTF-16 issue styling; retired clipboard/editor bindings cannot publish.
All fifty source controls receive partial mappings. See
[issue parity](ISSUE-TRACKER-PARITY.md#source-configuration-and-exact-tester-drafts--october-17-2026).
The Debug build, 12 focused Core checks and five native case/engine runs pass. The initial source assertion and diagnostic recheck exposed Git’s argv precomposition; a private reproduction confirmed the cause, and the scoped writer now preserves exact values with a command-only override. Core verifies all writable scopes and the unchanged persistent preference; native source/configuration checks pass with system and bundled Git, plus the retained actual C++ Regex Tester. All four raw light/dark captures were individually reviewed, and all seven owned receivers were reaped and independently absent. See [batch evidence](qa/issue-tracker-source-family-2026-10-17.json) for exact attempts, provenance and remaining acceptance.

### Branch/Tag source forms and exact follow-ups — October 17, 2026

The connected creation family now captures fields, base selectors and picker
intent, preserves edited Unicode suggestions, and retires shared native radio/
Track targets. Tracking respects disabled parent forms and rapid source cycling.
Git creation, description, Switch and Push commands retain exact names/messages
without changing persistent path preferences. All 22 source controls have partial
mappings. See [Branch/Tag parity](BRANCH-TAG-PARITY.md#source-form-and-exact-creation-handoffs--october-17-2026).
The Debug build and eight grouped native case/engine checks pass. Core initially passed 32 of 35 cases; repairs to exact catalog reads and semantic error arguments then passed all 13 affected cases without rerunning unaffected checks. Native validation exposed a fixture entry-point error and delayed Track updates; both were repaired before the grouped pass. All four raw light/dark captures were individually reviewed, and all nine owned receivers from the attempts were reaped and independently absent. See [batch evidence](qa/branch-tag-source-family-2026-10-17.json) for failures, scope and remaining acceptance.

### Switch source form and accepted choices — October 17, 2026

The connected Switch options/validation/picker/progress family now uses captured
native form bindings, synchronous source suggestions and exact remote suffix
tracking, source eight-character commit suggestions and owned native radios.
Remembered tag/commit choices publish after validation/warning acceptance;
checkout rejects malformed object output and propagates failed existence probes.
All 17 previously pending static controls receive partial mappings. See
[Switch parity](SWITCH-PARITY.md#source-form-and-accepted-choices--october-17-2026).
The Debug build, 14 focused Core checks and six native case/engine checks pass. Two retained fixtures needed repairs: explicit owned/foreign key-window injection for F5 and command-option parsing for the held Switch cancellation helper. Production ownership and cancellation assertions remain intact; unaffected Core/source checks were not repeated. Both raw light/dark captures were individually reviewed, and all eight owned receivers from the attempts were reaped and independently absent. See [batch evidence](qa/switch-source-family-2026-10-17.json) for exact scope and remaining acceptance.

### Push/Fetch/Pull source forms — October 17, 2026

This connected three-form family now owns synchronous source/remote mutations, captured option/mode/history/chooser actions, exact Unicode native ref/remote choices and unique captured Push confirmations. Native targets retire with their owners, disabled dependencies reject callbacks and explicit hosting bounds retain source order. All 52 previously pending static controls have partial mappings. See [transport form parity](PUSH-PARITY.md#source-transport-forms-and-exact-native-selections--october-17-2026). The Debug build and ten native case/engine checks pass across system and bundled Git. Build repair added explicit main-actor coordinator isolation; a retained history fixture now waits for source preparation before submission. Raw review repaired Rebase left alignment. Six final captures were individually reviewed and all thirteen owned receivers from the attempts were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/transport-source-family-2026-10-17.json) for exact attempts and acceptance limits.

### Rebase/Cherry Pick source form and reviewed intent — October 17, 2026

The connected source form/reference/action/replay family now captures field and
phase callbacks, updates Force/Preserve/attribution synchronously, protects full
picker intent and retires native split segments. Typed one-use confirmations
retain reviewed plans/messages/conflict choices across presentation dismissal;
Close/Quit honor their lifetime. Fast-forward/idle footer labels match source.
All 23 previously pending static controls receive partial mappings. See
[Rebase parity](REBASE-PARITY.md#source-form-and-reviewed-replay-intent--october-17-2026).
Both Debug builds pass, with ten distinct native case/engine passes across system and bundled Git. Repairs corrected the source fixture’s internal Cherry Pick Force assumption, the retained reference helper’s global-option parsing and incoming refresh/Fetch ownership during confirmation. Only affected source cases were repeated after that final app repair. Six final raw captures were individually reviewed; all fourteen owned receivers were reaped and independently absent. Core was unchanged and not repeated. See [batch evidence](qa/rebase-source-family-2026-10-17.json) for cumulative scope and remaining acceptance.


## First Start five-page source forms — October 17, 2026

The native wizard now retains a persistent footer around its scrollable page body,
links Git runtime/OpenSSH help, owns executable selection and cancellable version
checks, rejects retained page/dependency actions and completes Finish once. Fourteen
previously pending static controls receive partial mappings. Native localization
and Windows language-pack/workaround adaptations remain explicit gaps. The Debug
build and two complete native case/engine flows pass with system and bundled Git.
All ten raw light/dark captures were individually reviewed and both owned receivers
were reaped and independently absent. Core was unchanged and not repeated. See
[FIRST-START-WIZARD-PARITY](FIRST-START-WIZARD-PARITY.md) and
[batch evidence](qa/first-start-source-family-2026-10-17.json) for scope and limitations.


## SVN source forms and accepted operations — October 17, 2026

DCommit and Import Ignore now capture all accepted choices before runtime checks
or stash questions, preserve that submission on Retry, and revalidate failed
initial eligibility before presenting options. Native option/result actions
retire across operations and owned questions; source-order compact forms grow
into explicit progress bounds with effective native minimum constraints. All twelve
source controls receive partial mappings. Four distinct source/workflow case-engine
combinations pass across system and bundled Git, with only affected source checks
repeated after the path-layout repair. All eight final raw captures were reviewed
and all four owned receivers were reaped and independently absent. Core was
unchanged and not repeated. See [SVN parity](SVN-PARITY.md) and
[batch evidence](qa/svn-source-family-2026-10-17.json) for scope and remaining
public transport, physical and signed acceptance.


## Shared patch Find source matcher and forms — October 17, 2026

Standalone and attached patch Find now use pinned Scintilla Unicode folding and
literal, complete-scalar matching with native UTF-16 ranges. Native fields, actions,
queued focus and editor registrations reject old document/form/attachment callbacks.
Six previously pending TortoiseProc Find-bar controls receive partial mappings.
The original C++ converter agrees for every valid Unicode scalar, eight focused
Core tests pass and six distinct native case/engine combinations pass across both
Git engines. Only two affected source checks were repeated after a visible label/row
layout repair. Four final raw captures were reviewed and all eight owned receivers
were reaped and independently absent. See [Unified Diff parity](UNIFIED-DIFF-VIEWER-PARITY.md)
and [batch evidence](qa/unified-find-source-family-2026-10-17.json) for actual
source/backend scope and remaining physical, codepage and signed acceptance.


## About source family — October 17, 2026

All five native About variants now retain original tool artwork and source-style
header/version/attribution grouping. App and Merge include the pinned water effect,
with Reduce Motion and owned timer retirement. Captured selected-Git reads cancel
on closure and hold Quit accounting until settlement; registered links and reused
windows reject stale/foreign actions. The grouped checkpoint and ten raw light/dark
captures are recorded in [About parity](ABOUT-PARITY.md) and
[its QA record](qa/about-source-family-2026-10-17.json). Twenty-seven source controls
receive partial mappings; no dialog is certified complete. Source/component version
details, Retina/physical acceptance and signed distribution remain open.

The previous Pages run failed because generated Mac Help lagged DIALOG-GUIDE.md.
The Help book has been regenerated and its freshness check passes locally. A new
hosted run is still required; local success is not a hosted integration result.


## Project-dialog source settings — October 17, 2026

Dialogs 3 now uses captured source/dependency contexts throughout its native
fields, source/destination pickers and icon Browse flow. Current-icon folder and
path display, once-only chooser results, exact UTF-8 modified-state, owner-close
retirement, invalid-value refusal and readable scrolling are implemented together.
Bare HEAD project configuration stays readable while worktree-only destinations
stay unavailable. The grouped native family passed with both Git engines, including
real five-key writes/removals, exact Unicode property-sheet Apply, private picker
cancellation and held reads/writes across closure. Core serialization was unchanged.
Two raw appearance captures were reviewed; all four owned receivers are absent.
Four source separator controls map partially to the native hierarchy hint. Full
physical/geometry/signed sandbox acceptance remains open. See
[scope and evidence](CONFIGURATION-LIFECYCLE-PARITY.md#project-dialog-source-forms--october-17-2026).


## Finder overlay and watch controls — October 17, 2026

The three overlay settings pages now capture page/owner/dependency generations,
preserve exact UTF-8 path-rule edits, retain shared Apply/Cancel and retire after
owner closure. Watched-repository root/grant choosers and confirmations own their
native Settings window, reject stale/duplicate responses and support captured
multi-selection Refresh/Remove. Accepted operations stay under the existing watch
manager. Debug builds, 12 overlay Core checks and the combined two-engine native
family pass. All three receivers are absent and eight raw appearance captures
were reviewed. Windows cache engines/registry/overlay-slot controls, physical
Finder activation and signed/App Store acceptance remain open. Coverage counts
remain partial, with no newly certified dialog. See
[Finder control scope](FINDER-OVERLAY-SETTINGS-PARITY.md#owned-finder-controls-and-exact-overlay-drafts--october-17-2026).


## Exact submodule paths — October 17, 2026

Submodule index/.gitmodules catalogs, Update scope/selection/focus/persistence and
Sync containment retain exact UTF-8 identities. Add/Update/Sync commands disable
argv precomposition per invocation; Add's contained absolute path suffix is also
exact. Ambiguous rows expose byte-distinguishing tooltips/accessibility labels.
Add/Update minimum constraints are effective on native hosting views. The grouped
checkpoint passed 58 Core tests and ten distinct native case/engine pairs
cumulatively; one bounded-progress error regression was repaired and only affected
native cases repeated. Four raw captures were reviewed; all 13 receivers are absent.
Fifteen Add source controls gain explicit partial mappings. Existing working-file
String-set models, filesystem-specific aliases, physical/signed Finder and App
Store acceptance remain open. See [scope and evidence](SUBMODULE-UPDATE-PARITY.md#exact-submodule-path-identities--october-17-2026).


## Native problem-report review and export — October 17, 2026

Help → Report a Problem now supplies captured bundle versions, reproduction steps,
owned Apple IPS/legacy crash import, explicit inclusion, home-path replacement,
a selectable exact preview and local Copy/Save. A separate action opens the blank
fork issue form without report data in its URL. Reads, accepted snapshot exports,
pickers, cancellation/closure, scopes and application Quit counts are connected.
The SwiftUI root retains its controller weakly so closed windows can release.

Six Core cases and one grouped native workflow pass. Core covers supported Apple
formats, original Unicode text, invalid/binary/oversized input, file type/symlink/
cancellation boundaries and explicit inclusion/redaction limits. Native checks
cover private Copy/Save snapshots, native chooser cancellation, late/duplicate
replies, failed writes, retained work after owner close and release-after-close.
Both raw appearance captures were reviewed; the receiver is absent. Generated
Mac Help passes its freshness check. Direct Windows DrDump transport, minidumps/
assert collection, server solutions, unsaved-session recovery and physical/signed
acceptance remain open; original crash resource controls remain unmapped.
See [scope and evidence](CRASH-REPORTING-PARITY.md).


## Fresh universal distribution candidates — October 17, 2026

Release and AppStore archive builds now measure repository input bytes and modes
before and after compilation and retain the actual build revision and dirty-input
flag. Reusing an audit requires its original complete source/bundle inventory;
changed resources, aliases, modes and stale source inputs are refused. Local
preview packaging verifies the unsigned copy before signing and compares the
signed app against its independently extracted ZIP. CI uses the measuring build
entry point directly. These guards establish recorded source/bundle provenance;
they do not claim hermetic or bit-reproducible builds.

Seven provenance contract checks pass. One fresh universal Release build and one
fresh unsigned AppStore archive pass their package/cache audits; eight archived
app components have matching universal dSYMs. One ad-hoc preview packaging run
passes app and extracted-ZIP seals and inventory matching. The 349,429,725-byte
local ZIP is retained under `build/previews/TurtleGit-2026-10-17`, with checksums,
license notices and a manifest. Existing unrelated work was measured and preserved.
No app was installed, launched, registered, uploaded or submitted by packaging.

Hosted integration remains open: one run timed out in the native folding case.
A focused local reproduction with temporary phase diagnostics passed, and its
owned receiver was reaped and independently absent; this is not a production fix.
Another run exposed a hosted compiler type-check limit in the About water oracle
test. The pixel expression now uses explicit typed RGB components with the same
reference assertions. All three affected Core checks pass locally, including 96
reference RGB frames; full hosted confirmation remains open. See [batch evidence](qa/distribution-provenance-preview-2026-10-17.json)
for exact artifacts, validation and outstanding physical/signed/full-parity gates.


## Statistics source form and accepted graph saves — October 17, 2026

This connected Statistics batch adds the source author-slider activity cutoff,
contribution/commit ranking shared with graphs, bounded native input, stale form
callback protection and captured File menu ownership. Its summary uses source
label/value rows and right-aligned Average/Min/Max columns, retaining blank/zero
activity for empty history. Native styles use original icons with selected-state
feedback; the minimum content size preserves controls and footer.

Save Graph retains the graph, metric, style, viewport and appearance captured
before its owned picker. Old/duplicate/closed/replaced-form replies are rejected.
Accepted atomic saves run outside the main actor and keep Quit protection after
forced owner closure; ordinary close waits, errors belong to the original window,
and closed owners suppress late UI. Existing export encodings and calculation
semantics remain intact.

Sixteen Core checks and the grouped native family pass with system and bundled
Git. Build repair added explicit self captures; a stale menu object was rebuilt
before receivers ran. Raw review repaired activity-column alignment, followed only
by its narrow capture recheck. Four final raw light/dark captures were individually
reviewed, and all three owned native receivers were independently absent. Help and
source parity documentation are updated. Full physical, visual, VoiceOver, large
history and signed acceptance remain open. See
[batch evidence](qa/statistics-source-family-2026-10-17.json).


## Exact changelist storage and Commit/Working Tree groups — October 17, 2026

This connected changelist batch replaces normalized Swift dictionary/set identity
with exact UTF-8 path/name keys. Native group equality, stable row IDs, Move menu
items, ambiguous-name help/accessibility and Commit menu invalidation now retain
canonically equivalent spellings separately. Source ordering uses UTF-16. Version
2 metadata writes array records; legacy version 1 JSON and upstream UTF-8/BOM
UTF-16 import remain supported, with atomic locked mutation, cross-actor reload,
exact scoped pruning and cancellation. Commit retains unchecked/restored keys
before set insertion for cleanup. Product consumers use exact lookups; the old
String dictionary projection remains a limited compatibility API.

One Debug build, sixteen focused Core checks and one native group across system
and bundled Git pass, with no repair/repetition. A real selected-file commit prunes
its own assignment and retains the two exact unchecked names. Four raw light/dark
Commit/Working Tree captures were individually reviewed; both owned native
receivers were reaped and independently absent. The later working-file identity continuation advances status parsing and metadata
joins. File-table selection, checked-path and restore-copy identity migration
remains open, along with physical and signed acceptance. This is a changelist
family improvement, not full filename or application certification. See
[batch evidence](qa/changelist-identities-2026-10-17.json).


## Atomic folding and aligned-result expansion — October 17, 2026

The shared comparison folding family now reveals selected folded runs in one
mutation/projection/expansion batch. Attributed fold application/restoration uses
TextKit editing transactions; result anchors use an exact UTF-16 offset index.
Aligned result expansion uses source display coordinates rather than serialized
conflict-marker row positions. Source/result synchronization runs once per batch,
while gates, original text, attributes, anchors and Undo state remain intact.

One Debug build, 23 focused Core checks, seven receiver ownership contracts and
all eight grouped native cases pass. A fixture-only repair normalizes AppKit's
emoji fallback font before capturing the restoration baseline; its strict full
attribute assertion remains. No Core/build repeat followed. A stronger short-section/two-conflict coordinate fixture also passed its focused
folding recheck without repeating other cases. All eleven owned native receivers
from the attempts were reaped and independently absent. Persistent
native phase diagnostics and bounded timeout output tails retain evidence if the
hosted folding timeout returns; no timeout/assertion is weakened. The earlier
hosted implementation has now passed Git integration and reached native checks,
but full current hosted and physical/signed acceptance remain open. See
[batch evidence](qa/merge-folding-transactions-2026-10-17.json).


## Native language resources and selection — October 17, 2026

The connected General/First Start language family now bundles English and 37
pinned TortoiseGit PO catalogs as native String Catalog resources. There are
1,242 safe matching literal keys; this is resource coverage, not complete UI
translation. Fuzzy, ambiguous, formatted and plural entries retain English
fallback. Translator headers, source blob pins and notices travel with the app.

General Language participates in Apply/Cancel with captured lifecycle/revision
bindings. First Start saves Language on Next and retains that save after later
Cancel. System removes the app-specific override; no global preference is changed.
The app asks for a restart. Shared source-icon command captions and AppKit
checkboxes localize while user-derived names remain verbatim. A bundled Languages
guide is available offline.

Five PO contracts and three Core preference cases passed; after correcting Xcode's
Serbian locale canonicalization only the affected choice case was repeated. The
Debug app, full bundle audit, German/French/English native checks and 48-topic Help
receiver passed. Four actual German light/dark captures were reviewed; partial
English remains visible. All owned receivers were reaped and independently absent.
See [batch evidence](qa/language-family-2026-10-17.json) for failures and repairs.
Full dynamic/AppKit/formatted/plural/RTL translation, physical input and signed
acceptance remain open. No source dialog is newly certified complete.


## Synchronization child progress family — October 17, 2026

Separate Checkout, fast-forward Merge and tag progress now consume live work and
percentage, native completion/timing details, Copy/Copy All source-icon menus,
one Action log entry and the shared Dock adapter. Compact tag waits retain parent
error handoff and explicit source auto-close behavior. Abort is once-only and
keeps natural success while its question remains pending.

Forced closure retires late publications while retaining the repository lease,
independent Quit guard and parent continuation through actual worker drain. The
parent receives one result after drain, avoiding overlapping mutation/recovery.
Natural completion does not cancel the shared parent token. A grouped regression
found that token-cancellation defect; it was repaired and the affected families
rechecked on both system and bundled Git. The native activity indicator was
constrained after visual review exposed unwanted expansion.

The Debug build, two progress engine cases and two Compare Tags engine cases pass;
four final raw light/dark captures were reviewed. Every owned receiver was reaped
and independently absent. Core was unchanged and not repeated. The source Merge
failure conflict/Commit post-action, full generic progress controls and physical/
signed acceptance remain open. See [batch evidence](qa/sync-child-progress-2026-10-17.json).

Separately, hosted d7133b3b passed Git integration but failed the Merge menus step
with `Conflict menu choice lost Undo`; the receiver was reaped. That outstanding
Undo defect is distinct from the earlier folding timeout. No full hosted green
result is claimed from this local batch.


## Native Merge editing and history readiness — October 17, 2026

Native conflict commands now require an attached result editor carrying the
current source-layout and presentation revisions. Toolbar, menu, footer and actual
model dispatch share the gate, preventing an early/detached choice from using the
model-only fallback without Undo. Headless model computations retain their path.
Result edit/Undo/Redo synchronously installs aligned text, row colors, folding,
whitespace and ruler data; queued rendering uses coherent current source/result
projections. Whole-source context commands now capture their source/layout/result
identity and reject retained actions after edits or identical-text Undo.

Seven grouped native cases pass: menus, typing, three-pane engine, result formats,
folding, wrapping and initial navigation. The menu case checks immediate Undo/Redo
and light/dark colors, detach/reattach, stale/fresh whole-file actions and unchanged
inputs. Ten owned receivers including the initial diagnostic and interrupted
render-loop attempt were reaped and independently absent. Core was unchanged and
not repeated. The batch needed a missing-declaration build repair and removal of
an unconditional view-update history publication; a process sample confirmed that
render loop. History flags now publish only changed values.

The older hosted `Conflict menu choice lost Undo` timing was not reproduced by
the local diagnostic, and a current hosted pass remains necessary. Complete
physical input, source behavior and signed acceptance remain open. See
[batch evidence](qa/merge-edit-history-2026-10-17.json).


## Synchronization failure recovery and Commit handoff — October 17, 2026

The source separate fast-forward failure callback now reads actual unmerged
entries and offers Resolve with its original artwork. The native action closes
the acknowledged progress result, drains the worker and calls the existing
whole-project Commit route. Failure inspection has its own cancellable token;
its errors or cancellation cannot rewrite the original Git result, exit-code
footer or completion timestamp. No action is offered without confirmed conflicts.

Captured recovery receipts reject nested-sheet, duplicate and retired clicks.
Cancellation questions capture their current worker, so an old Git answer cannot
cancel a replacement read. Forced closure cancels that read and retains lease,
Quit guard and parent continuation until actual drain; late actions/footer stay
retired. Windows' separate-process Commit launch is adapted to the app's existing
acknowledged-result post-action route.

One Debug build and the expanded connected native family pass on system and
bundled Git. Actual Sync-to-Commit presentation retains conflicted index stage
entries, HEAD and file bytes. Four raw light/dark captures were reviewed. Two
fixture repairs selected the synchronous sheet overload and supplied an NSError
with the intended localized diagnostic. No app/Core rebuild followed those
fixture-only fixes. All three owned receivers were reaped and independently
absent. Core was unchanged and not repeated. Physical/signed behavior, full
Commit/Sync parity and current hosted CI remain open. See
[batch evidence](qa/sync-recovery-2026-10-17.json).


## Synchronization conflict status-list family — October 17, 2026

The generic conflict List has been replaced by a native multi-select five-column
status table matching SyncDlg's column mask. It shares Working Tree actual status/
statistics, colors, file operation ownership, list font/artwork, focus mark and
clipboard/header adapter. Its ConflictSyncDlg column profile and reset defaults
are independent of Working Tree.

The captured source action mask now provides direct conflict editing, current/
Mine/Theirs resolution with rebase labels, Log, alternative editor, Open/Open With,
Finder reveal and clipboard formats. It excludes unrelated destructive/flag/
changelist commands. Real conflict changes use the existing optional refresh
policy; F5 explicitly reloads. The active empty conflict tab remains valid. An
owned application chooser gates Close/Quit and is cancelled/retired on forced
closure, retaining the actual worker/security-scope lifetime and rejecting late
launches.

Four grouped case/engine combinations pass: new Sync conflict files and existing
Working Tree menus with system and bundled Git. Actual Mine/Theirs resolution,
stale/retired routes, isolated settings, native chooser cleanup, unchanged HEAD and
restored unresolved stage entries are covered. Both actual light/dark captures
were reviewed; all four receivers were reaped and independently absent. Core was
unchanged and not repeated. The first build needed a missing row parameter; the
final pre-native review aligned Status colors and retained the empty active tab.
See [batch evidence](qa/sync-conflict-files-2026-10-17.json). Full source, physical,
path-identity and signed acceptance remain open.

The latest inspected terminal hosted 33391321 run failed the moved-block family
with `Discard/reload did not restore move mapping`, with receiver 24007 reaped.
The newer a4811601 run was in progress and a0138ef3 pending at observation. Pages
deployed a0138ef3 successfully. A full current macOS pass is still required.


## Compare Reload, view changes and history — October 17, 2026

Explicit Reload and two-pane/combined switching now share the owned comparison
Save/Don't Save/Cancel transaction, including separate Save left/right/both
choices when both panes are dirty. Cancel retains drafts and mode; accepting
reload invalidates document-owned Undo even between native view replacements.
Sheet dismissal retains the pending operation until AppKit releases the sheet,
and combined reload selects Mine. See [reload parity](MERGE-COMPARISON-OPTIONS-PARITY.md#shared-reload-and-pane-switch-decisions--october-17-2026)
and [batch evidence](qa/merge-reload-family-2026-10-17.json).

The Debug build and six grouped native cases pass: savepoints/reload decisions,
chronological history, combined view, moved blocks, viewport ownership and folding.
An existing insertion fixture omitted the source-compatible EOF record; precise
diagnostics showed the correct payload and two added rows, and its assertion now
compares the exact two-row delta and restored baseline. Only fixture compilation
was repeated for that repair. All seven receivers from diagnostics/attempts/final
checks were reaped and independently absent. Core was unchanged and not repeated.
Localization generation/check and the 267-page site build pass. Full hosted and
physical/signed acceptance remain open.


## Local post-crash report recovery — October 17, 2026

App launch now discovers recent matching Apple reports and offers native
Review/Dismiss. Exact process/bundle matching, bounded background reads,
regular-file/no-follow checks, age limits, private handled-content hashes and an
opt-out preference connect discovery to the existing support editor. Review
keeps crash inclusion off; busy editors allow retry. Closure cancels scans and
rejects late presentation while retaining drain/Quit ownership. No report is
uploaded, removed or silently included. See [crash parity](CRASH-REPORTING-PARITY.md#local-launch-discovery-and-recovery--october-17-2026)
and [batch evidence](qa/crash-recovery-family-2026-10-17.json).

Ten focused Core checks and the expanded grouped native support workflow pass.
The Debug app build passes, followed by an incremental build to copy regenerated
Help. All four raw light/dark recovery/editor captures were individually reviewed
with visible labels and footers. Receiver 90665 was reaped and independently
absent. Help freshness, localization and the site build are checked separately.
Actual system-crash delivery, installed signed/App Store access, physical input
and complete Windows collector/transport/solution parity remain open.


## Exact working-file reads, metadata and index flags — October 17, 2026

Status coalescing, row equality/hashing, rename/statistics/gitlink joins, Working
Tree and amend status aggregation now retain canonically equivalent valid UTF-8
spellings separately. GitPathMap carries metadata through Commit staging, Working
Tree, Revert, Rebase and Finder flags. The index-flag writer selects each exact
stage-zero path and supplies NUL-delimited stdin. Finder absolute flag keys avoid
Foundation suffix normalization; snapshot records retain exact keys alongside a
legacy compatibility object. See [scope and remaining migration](WORKING-FILE-IDENTITY-PARITY.md)
and [batch evidence](qa/working-file-identities-2026-10-17.json).

There are 48 distinct relevant Core passes across the initial retained checks and
affected repairs, plus four native case/engine passes for Commit staging and
Working Tree. The initial clipboard fixture type, invalid numstat fixture and
actual Foundation-normalized absolute flag keys were repaired. Only affected
identity/amend checks were repeated after those changes. Both Debug builds pass;
all four owned receivers were reaped and independently absent. Core metadata and
native sorting/clipboard checks do not certify String-based row selection,
filesystem aliases, arbitrary invalid UTF-8 paths or signed Finder/App Store
acceptance. No dialog is newly certified complete.

### Persistent Log cache, Saved Data ownership and consistent branding, 2026-10-17

Repaired cache reuse (Git echoed a parsing marker), exact newline metadata and
global attribute paths, byte-stable attribute fingerprints, bounded cancellable
reads, descriptor-pinned atomic records, and namespace-safe eviction/clear.
Saved Data owns background cleanup through completion and application Quit; new
Log windows capture the source cache preference. The complete application turtle
with Git on its shell now replaces the older small branding artwork in About,
setup, menus, Finder and authentication prompts, including small AppIcon slots.
Original command/status artwork and attribution remain.

Focused Core checks and affected repairs, three bundled-engine cache cases,
three icon checks, four grouped native cases and packaged branding audit passed.
Failed attempts, limitations and all seven receiver cleanup checks are retained
in [dated evidence](qa/log-cache-branding-family-2026-10-17.json).
No full Core/hosted CI, signed deployment, physical Finder or complete dialog
parity claim follows from this checkpoint. Inventory counts are unchanged.

### Connected Log external document opening, 2026-10-17

Log Open, Open With and alternative editor now retain the originating file epoch
through Git reads, application choice, preview creation and Launch Services.
Historical/working reads have cancellation/Quit ownership; application and
repository grants survive handoff. Historical previews retain exact read-only
bytes, undispatched copies are discarded, and possibly accepted inputs survive
uncertain launch receipts. Editor settings are captured before deferred work.
Normal Close can retire preview/launch sessions; late callbacks cannot overwrite
a retired/new selection's errors. Native source menus/icons are unchanged.

Both Debug builds, twelve focused Core cases and four distinct grouped native
workflow/engine combinations passed. Final Close review required only the two
affected handoff cases to be repeated. All six receivers were reaped and
independently absent. [Scope and limits](LOG-DOCUMENT-OPEN-PARITY.md) and
[dated evidence](qa/log-document-open-family-2026-10-17.json) retain the actual
checks. Physical receiving-app/AX and signed App Store acceptance remain open;
this does not certify the whole Log or application port.

### Native certificate inspector and public export, 2026-10-17

Open certificate now supplies native expandable macOS certificate fields plus
the read-only Text report. Copy uses the exact named fingerprints; Export captures
DER/PEM encoding before its owned Save panel. Cancelled, repeated and retired
callbacks cannot write, and an accepted write retains the destination scope until
completion before a closing authentication helper returns its response. Native
trust editing is disabled and this view does not accept the SVN connection.

Seven focused Core cases and the grouped native authentication/inspector receiver
passed. Initial Debug packaging failed because an added Core import accidentally
linked the standalone helper against the app framework; the helper now keeps
shared source models, packaged artwork paths and native URL scope handling. The
Debug repair passed with the runtime audit intact. No Core repeat followed the
helper-only repair. Raw light/dark captures were individually reviewed; receiver
35542 was reaped and independently absent. [Guide](CERTIFICATE-INSPECTOR.md) and
[evidence](qa/certificate-inspector-family-2026-10-17.json) retain scope/limits.
Live TLS, physical/AX, signed helper/save grants and full application parity remain
open. Dialog inventory counts are unchanged.

### Clipboard patch Finder/chooser entry family, 2026-10-17

The existing source-eligible Finder Review action now captures registered patch
clipboard bytes for a non-patch selection, while a selected patch file retains
priority. A one-use App Group cache receipt carries exact bytes without putting
the patch in a URL or treating it as repository permission. The app loads that
snapshot through its owned review preparation, rejects recent repeated receipts,
and retains folder authorization/target matching and explicit Apply.

The native patch source chooser offers Use Clipboard Patch with original artwork.
It validates only on explicit activation, retains the chosen bytes through the
later target chooser, and keeps invalid text in the file chooser for retry.
Source/target responses wait for sheet release and reject cancelled, repeated,
old or closed-owner callbacks. The existing Merge Open checkbox remains.

Twenty focused Core cases and two grouped native cases passed. Initial Debug
caught a catch-variable naming error; the repair passed. The default shared
cache path moved under Library/Caches; injected-root Core checks were not repeated.
Both receiver PIDs 36893/37008 were reaped and independently absent. [Scope](PATCH-CLIPBOARD-ENTRY-PARITY.md)
and [evidence](qa/clipboard-patch-entry-family-2026-10-17.json) retain physical,
privacy, signed/cross-process and format/performance limits. No full hosted CI,
App Store or complete dialog/application parity is certified.

### Exact Finder repository-root family, 2026-10-18

Repository metadata now shares the existing lossless file path map. Root/child
ownership, mixed-selection eligibility, request-relative paths, folder/submodule
badges, collection failures, service directory counts, queued removals and subtree
publication preserve exact UTF-8 identities. Current readers prefer lossless
metadata records while a stable reduced legacy field remains for older extensions.
Writer state migrates to version 2, fences old lossy writers and preserves known
counters/tickets; canonical peers cannot supersede or remove one another's work.
Unique filesystem aliases remain supported and ambiguous aliases fail closed.

The scoped checkpoint has passing evidence for 71 distinct Core cases, both Debug
builds and both native engine cases. Compile/legacy-fixture failures and the final
submodule-alias parent-owner repair are retained in [dated evidence](qa/finder-root-identity-family-2026-10-18.json).
Only affected transfer/creation and native checks were repeated for that repair.
All owned receivers/helpers exited. The native wire fixture does not assert that
the host volume has two physical canonical-peer folders. Installed signed-version
migration, other grant boundaries, physical Finder and full port/App Store/hosted
acceptance remain open. No dialog is newly certified by this cache batch.

### Finder snapshot query and directory-menu family, 2026-10-18

Finder snapshots now reuse immutable exact namespaces, watched-root sets and
owner-grouped descendant states. Menu eligibility no longer rebuilds all path
prefixes for every predicate or scans every cache entry for each folder action.
Badge projection finds an exact owner by ancestor lookup. Copies share query data
until a relevant field changes, then detach without altering a retained snapshot.
The existing wire format and exact/unique-alias/nested-root rules remain intact.

All 48 scoped Core cases, the Debug build and both grouped native engine cases
passed on the first checkpoint. Dense-cache timing, concurrent reads and all
copy/field/encoding assertions are retained in [dated evidence](qa/finder-query-family-2026-10-18.json).
Native original-icon menus, changed generations, fresh badges and retained
exact-root/foreground/event/cross-process workflows pass. All owned processes
exited. Full Core/unrelated families were not repeated. Synchronous snapshot
reading/reload, huge/remote-volume performance, physical Finder and signed/App
Store acceptance remain open. No whole dialog or port certification is implied.

### Current universal preview and AppStore archive, 2026-10-18

Refreshed the actual local app/ZIP and unsigned archive at ae48b26a. Each build
ran once using its existing derived-data cache; both generic-macOS builds and
package/cache audits passed. Eight app components have both architectures, and
the archive's eight matching dSYMs and 6,303 members are inventoried. The separate
preview's app and extracted ZIP pass ad-hoc code seal/full-inventory checks. It
contains exact LICENSE/NOTICE copies, checksum and measured build provenance.
Preview notes now state that an ad-hoc process cannot access Finder's App Group.
No GUI installation/launch, registration, distribution export/upload or submission
was performed. No full Core or native workflow suite was repeated.

[Artifact evidence](qa/distribution-current-preview-2026-10-18.json) preserves
both builds' shared input hash and dirty script state, including unrelated
pre-existing development work that remains unstaged. Hosted bdf35802 separately
failed after five wrapped cases passed; the wrapped receiver timed out and was
reaped. Its uploaded stack was downloaded and verified against the upload digest;
[stack evidence](qa/ci-wrapped-stack-2026-10-18.json) records active UI layout/draw
frames without claiming a cause or repair. That blocker, physical/current signed
acceptance and complete port/App Store clearance remain open.

### Direct LFS commands and cancellation ownership, 2026-10-18

Ported all three pinned `LFSCommands.cpp` primary entries together: server-wide
Locks, direct Lock and Unlock, with Force accepted only for Unlock. Typed options
survive authorized path-file resolution; literal paths, missing/unversioned
files and whole-batch validation retain the source command semantics. Finder
keeps its stricter versioned selection policy. Existing list choices/result
review are preserved, and list/progress inherit workspace presentation settings.
Delayed preparation retains its original repository/access/window, cancels on
owner close or retirement and remains accounted for until it drains. Parent
closure now retires/cancels an attached progress controller and rejects late data.

Diagnosed the older hosted LFS/mail failure with one local reproduction: a
cancelled Working Tree reload retained its complete prior ownership snapshot,
while the assertion expected empty ownership. The corrected check verifies the
unchanged owners/locks/known flag/file IDs, rejects the late reply and requires
the next successful empty query to publish known-empty ownership. Product data
retention was preserved.

All 47 focused Core cases and the single Debug build passed. The new command
receiver passed with both engines after a fixture idle-wait repair. The affected
LFS/mail subset of the hosted runner and bundled LFS regression passed once,
including private loopback SMTP MIME checks; all owned processes were reaped.
[Exact batch evidence](qa/lfs-commands-2026-10-18.json) records attempts, failures,
log hashes and scope. Full hosted CI, public-provider authentication, physical
visual/input acceptance and current signed/App Store distribution remain open.
No complete dialog/port certification or replacement distribution is implied.


### Parallel Commit, Log and historical comparison batch, 2026-10-18

Three implementation agents completed connected workflow families before the
parent checkpoint. Commit now has the source empty/read-state captions, owned
hidden-unversioned Yes/No/suppression behavior, staging-compatible submodule
selection policy, and independently merged date/time controls with source bounds.
Log now routes its source Find/focus/select-filter/Refresh/Escape/Copy commands,
protects Return in the revision table, and offers captured one-shot message Copy,
Copy all and Edit Notes actions. Quit confirmation gates those commands and
message callbacks through the application shutdown drain.

Diff now accepts the actual source submodule switch and historical path2 pairs,
retains directory/unified precedence, normalizes working/index sentinels, supports
missing historical files and explicit historical bare comparisons, and preserves
its originating owner/preferences through authorization and child handoffs.
A native check exposed directory-bit-sensitive URL identity selecting a child
repository instead of its indexed parent. Discovery now compares exact normalized
path bytes while retaining containment, indexed gitlink and registration checks.

The parent owns grouped validation and records initial failures, focused repairs,
actual checks and process cleanup in [batch evidence](qa/parallel-port-families-2026-10-18.json).
Commit's [source review and light/dark captures](COMMIT-PARITY.md),
[Log command review](LOG-SOURCE-COMMANDS-PARITY.md) and
[Submodule/Diff review](SUBMODULE-DIFF-PARITY.md) retain remaining behavior and
platform gaps. The README/privacy guide now reflects the recorded older installed
Finder check and actual app/cache/service storage behavior. Current hosted CI,
complete physical input/visual/accessibility review and signed distribution remain
open. These batches do not certify a complete dialog or the whole port.

Read-only planning identified standalone Merge-tool command-line entry and Git
mergetool/difftool integration as a substantial next workflow family; existing
Merge Open editors can be reused. Reference-badge branch-description hover remains
a smaller Log gap. Older partial notes must be reconciled with later implemented
sections before scheduling replacement work.

Checkpoint outcome: 103 distinct focused Core cases and 16 distinct native
case/engine combinations pass. The initial build access error, Commit fixture
compile annotation, nondeterministic Log fixture query, actual submodule root
selection defect and fixture snapshot-owner mismatch are retained in the evidence.
Only affected checks repeated; the complete Core suite was not rerun. All 22
recorded receiver/metadata child processes are absent. Four owned inactive-window
Commit captures were reviewed in light/dark. Hosted integration remains separate.


### Standalone Merge-tool and Git editor entry, 2026-10-18

Ported the connected source/native command family across parser, independent
merged-output snapshots, missing-input empty panes, source descriptive/reflected
labels, readonly/Blame mutation policy, initial line and mandatory-save behavior.
The waiting wrapper now launches native two-/three-file editors, Open fallback,
reverse/readonly patch review or byte-preserving unified output. Authorization
retains original preferences and file/folder grants. Startup and approved Quit
return actual saved/unresolved/unsaved status after owned work drains; discarded
requested Git results remain failed through File/Open replacement.

Integration review completed the same-window current-controller handoff,
pre-load readonly patch policy, cancelled retired model/patch/export work,
ownerless output Save As and empty Open chooser retirement. Explicit temporary
input cleanup preserves changed objects and merged output. The source command
options and remaining frame/Blame/reflected-header/platform states are retained in
[entry review](MERGE-TOOL-ENTRY-PARITY.md), [comparison review](MERGE-TOOL-COMPARISON-PARITY.md)
and the user-facing [Git tool setup guide](MERGE-TOOL.md).

All 24 distinct focused Core cases and ten distinct native/workflow receipts
pass; all 21 recorded owned processes are absent. Only checks affected by actual
repairs repeated. [Evidence](qa/merge-tool-entry-2026-10-18.json) preserves the Core
Unicode failure, native fixture repairs, integration changes and exact build scope.
Fixed the prior hosted Pages stale-help failure by regenerating the offline book;
local resources now check 39 documents/48 topics, without claiming complete help
or localization coverage. Current hosted CI, dedicated standalone scene/menu
acceptance, complete visual/input/accessibility review and signed distribution
remain open. The whole port is not certified complete.


### Merge frame, Blame and reflected patch family, 2026-10-18

Three parallel implementation owners completed the connected standalone frame
family. Command startup chooses between concrete repository and tool App types;
the tool creates only its requested native editor/chooser and explicitly
activates the process. Its native commands reuse macOS's localized menu roots,
retain the existing lifecycle/epoch checks, and include focused Save All and
Close through the controller's ordinary save/cancellation policy.

Pinned source review corrected two earlier notes: Merge Blame does not add
columns, and reflected patch rewriting belongs to
`MainFrm.cpp::OnEditCreateunifieddifffile`, not a `TryGitUnifiedDiff` symbol.
Blame now matches the source's converted-file gates and fixed 66 UTF-16-unit
prefix rule while preserving displayed source rows. Three-way readers supply
actual input encodings on fresh reads and rebound-source comparison. Editor
unified exports rewrite applicable reflected paths relative to a common working
tree, preserve hunk bytes, and quote literal path bytes; CLI raw export keeps its
source header behavior. File/Open retains current reflected frame metadata and
Blame policy, including after Switch Sides, while clearing old document output,
descriptive labels, initial line and required-save intent.

All 27 distinct focused Core cases and 17 distinct native/wrapper receipts pass,
including both Git engines and retained toolbar behavior. The first SceneBuilder
compile failure, real-process activation/localized-menu defects, source review
correction and affected-only rechecks are retained in
[batch evidence](qa/merge-frame-2026-10-18.json). The final real app shows one
localized menu-root set and no repository window; physical menu-action checking
was interrupted by UI state changes and remains unproven. Every recorded owned
process is absent, and all private QA app bundles were closed.

The earlier Pages help repair is confirmed by a successful hosted Pages run for
`a291a1b1`; no full hosted macOS pass or current signed/universal distribution is
claimed. See the [frame review](MERGE-TOOL-FRAME-PARITY.md),
[Blame review](MERGE-BLAME-PARITY.md),
[reflected export review](MERGE-REFLECTED-PATCH-PARITY.md) and
[presentation review](MERGE-TOOL-PRESENTATION-PARITY.md). Reflected-path
EditorConfig semantics, shared installed-app identity/interleaved external
requests, complete physical visual/input/VoiceOver, minimum-OS/Intel and signed
App Store terminal-grant acceptance remain open. This is a partial port record,
not whole-dialog or whole-application certification.


### Editor metadata, Log references and external request family, 2026-10-18

Three parallel implementation owners completed related EditorConfig, Log and
Commit work, integrated with independent workspace handoff from standalone Merge.
Comparison panes resolve reflected EditorConfig filenames before temporary files,
retain pane identity across Switch Sides, source rebinding and result Save As,
and serialize owned permission/parser work with cancellation and actual drain.
The source indentation-only behavior preserves existing saved bytes.

Log branch badges read local descriptions with source fallback and UTF-16 limits.
Painted hit geometry and native accessibility share canonical reference identity;
stale document/geometry generations refuse actions. Commit author/date callbacks
check live ownership and model gates, retire replaced native targets, and keep
cancelled metadata work counted until its actual return.

External Finder/patch events have one application receiver. Ordinary startup
queues them in order; standalone Merge requests a separate workspace instance,
retains launch/error acknowledgment ownership and returns its original Git result
after accepted handoffs drain. The injected native checks do not prove physical
signed Launch Services delivery or transfer of sandbox authority.

The [batch evidence](qa/metadata-port-2026-10-18.json) records grouped validation,
actual failures and affected-only repairs. See the
[EditorConfig review](EDITORCONFIG-REFLECTED-PARITY.md),
[Log reference review](LOG-REFERENCE-INTERACTION-PARITY.md),
[Commit ownership review](COMMIT-METADATA-LIFETIME-PARITY.md) and
[workspace handoff review](WORKSPACE-OPEN-HANDOFF-PARITY.md).
The earlier hosted Commit receiver's SIGSEGV is confirmed, but its precise cause
is unproven without a crash stack. No full hosted pass, current signed/universal
package, complete physical accessibility or whole-application parity is claimed.


### History/reference action and replay identity family, 2026-10-18

Three parallel owners completed source Log command-mask policy, Reference Browser
context dispatch and Rebase identity/hook boundaries; the integrated Blame consumer
uses that shared policy in its actual embedded history list. Original command
icons, canonical captured targets and native child/Git operation ownership remain.
Log filters commands before binding their original action receipts, preserves the
source Show log and range exceptions, and emphasizes the default comparison.
Blame adopts source parent/repository command order, WC/HEAD gates, clipboard
submenu and the actual double-click comparison preference.

Reference Browser now supports selected-row keyboard/accessibility context menus,
retains an empty leaf selection for namespace menus, refuses replay of captured
commands, preserves comparison preferences and reads local first-entry branch
descriptions. Rebase checks all four source author/committer values after autostash,
loops through its owned Git Settings repair, and only then invokes PreRebase.
Cherry Pick shares the identity check without acquiring an invented client hook;
automatic Merge commits retain source behavior. Sync/Fetch continue to inherit
the existing Rebase path.

The [grouped batch evidence](qa/history-actions-2026-10-18.json) records actual
checks and repairs. See [Log policy](LOG-CONTEXT-MENU-POLICY-PARITY.md),
[Blame policy](BLAME-HISTORY-POLICY-PARITY.md),
[Reference Browser](REFERENCE-BROWSER-PARITY.md) and
[client hooks](CLIENT-HOOKS-PARITY.md) for precise source scope and remaining
behavior. Physical input/VoiceOver/menu tracking, minimum-OS/Intel, current hosted
CI and signed App Store/Finder acceptance remain separate gates. This partial
connected batch does not certify an entire dialog or the whole application.

The user-reported replay Settings sheet Close/OK/Cancel refusal was reproduced
with an enabled transaction and disabled sheet title button. The owned close path
now retains its delegate policy and waits for actual sheet release. The same
batch replaces the Remotes selector's unbounded appearance with a bordered native
list, stable selection/scrolling during edits and explicit keyboard/draft ownership.
See [Remote Settings](REMOTE-SETTINGS-PARITY.md) and the batch evidence for actual
checks and acceptance limits. Automated receiver windows stay invisible/offscreen.

All 33 selected Core cases and 22 distinct native case/engine receipts pass.
Actual failures included an optional-title fixture compile, the user's Settings
sheet close refusal, an invalid Remote constraint activation and lost keyboard
focus across the Remote read. Only affected checks repeated after repairs. All
27 recorded receiver processes are absent. Four Remote content-cache renders
were inspected but have incomplete backdrops/button layers; they are not
publication screenshots or complete visual parity evidence. No full hosted or
current signed distribution pass is inferred from this local checkpoint.


### Rebase connected history tools, 2026-10-18

The [history tools batch](REBASE-HISTORY-TOOLS-PARITY.md) connects occurrence-based
Find, Export, containing references and forward/reverse/symmetric range logs to
the replay table. Existing native consumers retain repository/access/preferences,
source artwork and captured single-use menu receipts. Parent action/close ownership
and actual cancelled-read lifetime extend through helper retirement. The remaining
shared Log/reference menu family, complete visual parity, physical acceptance,
current hosted CI and signed App Store deployment remain open.


### Connected history/reference consumers, 2026-10-18

The [connected workflow batch](HISTORY-REFERENCE-WORKFLOWS.md) implements Rebase
reference-pointed commands, Blame parent/file actions and Reference Browser
comparison/child release. Canonical targets, captured alternative-tool choices,
source artwork, actual cancelled-read ownership and inherited preferences remain
part of the end-user workflow. Its evidence records the grouped checkpoint and
remaining Windows matrix, physical/visual, signed and whole-port gaps.


### Commit, replay message and transport workflow batch, 2026-10-18

Three parallel owners extended [Commit option transitions](COMMIT-OPTION-TRANSITION-PARITY.md),
[Rebase message editing](REBASE-MESSAGE-EDITING-PARITY.md) and
[Fetch/Pull handoffs](FETCH-PULL-HANDOFF-PARITY.md). Message-only list actions,
checked-file Edit amendment, stopped-message drafts, actual native sheet release,
failed owned-Rebase recovery and delayed Quit belong to these connected operation
workflows. Follow-up windows inherit their originating presentation preferences.
The grouped checkpoint is recorded in
[operation workflow evidence](qa/operation-workflows-2026-10-18.json).

This remains a partial source-family audit. Existing source controls are not a
completion percentage; full visual comparison, physical macOS/Finder acceptance,
current hosted integration and signed/App Store distribution remain separate,
unfinished gates. Bundled Mac Help is regenerated with included guide changes;
the Pages source check must pass before website rendering and deployment.


### Credential editing and Merge operation family, 2026-10-18

The next connected batch ports [Credential advanced editing](CREDENTIAL-ADVANCED-EDITING-PARITY.md)
and [Merge preparation/messages/completion](MERGE-OPERATION-PARITY.md). Credential
Apply retains untouched origin values while explicit Save keeps its separate
replacement behavior; Merge owns identity repair, replay checks, encoded/cleaned
messages and Git-SVN completion. The [Credential guide](CREDENTIAL-SETTINGS.md) is
also available from that Settings page's dedicated offline Help topic.

Scoped grouped outcomes, repairs, hosted evidence and remaining gaps are recorded
in [batch evidence](qa/credential-merge-workflows-2026-10-18.json). This is another
partial source-family checkpoint, not a whole-port, signed Finder or App Store
acceptance claim. The previous operation batch's Pages run
[39150619295](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/39150619295)
built and deployed successfully, including bundled Mac Help source validation.


### Stash and Submodule recovery family, 2026-10-18

Three parallel owners extended [Stash preparation/completion](STASH-OPERATION-PARITY.md),
[Submodule Add recovery](SUBMODULE-ADD-RECOVERY-PARITY.md) and
[Submodule Update/Sync partial results](SUBMODULE-UPDATE-RECOVERY-PARITY.md).
Stash owns identity Settings repair and closes results before post-actions.
Submodule Add distinguishes a completed Add from failed child SSH key configuration
and retries only that configuration against its captured checkout. Update batches
large explicit selections without widening scope; Update and Sync retain attempted
results for repository refresh after partial failure or cancellation. Successful
completion callbacks remain separate. Follow-up Bisect and Working Tree windows
inherit their originating preferences, and Quit waits for actual workers and
native sheet release.

The grouped checkpoint is recorded in
[Stash/Submodule evidence](qa/stash-submodule-workflows-2026-10-18.json).
The preceding Credential/Merge [Pages run 39152335835](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/39152335835)
built and deployed successfully. Its macOS workflow was still pending when this
batch began. No full dialog, physical Finder, signed or App Store acceptance is
inferred from this scoped checkpoint.


### Switch, Reset and Bisect operations, 2026-10-18

Three parallel owners extended [Switch execution and completion](SWITCH-OPERATION-PARITY.md),
[Reset preparation and recovery](RESET-OPERATION-PARITY.md), and
[Bisect review and progress](BISECT-OPERATION-PARITY.md). This connected batch keeps
captured targets/options, source completion actions, owned confirmation/cancellation
and actual sheet release through next-operation handoffs. Reset treats stdout as
its object/reference protocol so successful Git warnings cannot contaminate its
accepted target. Bisect retains attempted-mutation receipts for refreshed views,
source split actions and completed progress. Root descendants retain their actual
originating preferences, including Log, express Switch and Reset Cleanup routes.

The grouped checkpoint is recorded in
[operation evidence](qa/switch-reset-bisect-workflows-2026-10-18.json).
The previous Stash/Submodule [Pages run 39154284210](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/39154284210)
built and deployed successfully; its macOS workflow was still pending at this
batch's start. Dialog/control audit coverage, physical Finder integration,
current signed/Intel/older-SDK behavior and App Store distribution remain separate
acceptance work.


The Debug build, 23 selected Core cases and 30 distinct native case/engine
combinations pass. The checkpoint found and repaired early Switch progress-sheet
acknowledgement. Retained fixtures were also corrected for actual reference
refresh readiness, Git global-option parsing, captured menu-action targets,
range-log dispatch and final model invalidation. Their behavioral assertions
remain. All 40 recorded receiver PIDs are independently absent. Local passing
cases do not establish a complete current hosted or signed deployment pass.

#### Remaining feature audit at this checkpoint

The 93 pending control reviews are not 93 missing features. The ledger includes
external Windows examples, DrDump, Plink and test resources, as well as hidden or
platform-specific controls. Several earlier chronological paragraphs describe
features implemented in later batches; they are historical findings rather than
a current missing-feature checklist. This review does not certify the remaining
controls or all dialog behavior.

Two confirmed functional gaps need explicit treatment: upstream TortoiseIDiff
advertises WMF/EMF and uses Windows GDI+; the native ImageIO/SVG decoder cannot
render those metafiles. Native comparison routing also needs the corresponding
format coverage. Finder drag-destination menus are absent; clipboard Copy/Move
workflows already exist, while the Explorer drop-menu integration needs a macOS
design. Neither adding Worktree Move/Repair (absent from the pinned upstream UI)
nor repeating implemented Settings/Remote work would close those gaps.

Other open work includes source-layout/input/accessibility acceptance across the
implemented dialogs, remaining workflow completion/recovery behavior, the custom
TurtleGit artwork, current full hosted integration and current installed signed
Finder/app acceptance. The signed preview and unsigned App Store archive remain
evidence for their recorded older source revision. Distribution signing/export
and App Store acceptance have not been completed. These requirements remain
part of the full port; this scoped batch does not replace them.


### Windows metafile comparison family, October 18, 2026

The previous checkpoint identified WMF/EMF decoding as a genuine feature gap.
This batch adds a pinned MIT renderer in a universal JavaScriptCore helper,
native drawing/encoding adapters, EMF+ transforms/state/clipping and dual-mode
playback, original font names, embedded bitmap conversion and physical sizing.
The [renderer source comparison](IMAGE-METAFILE-PARITY.md) records the exact
record support and remaining Windows graphics compatibility.

[Native consumers](METAFILE-CONSUMER-PARITY.md) decode comparisons, preview drops
and conflict sides off the main actor, retain the accepted grants and operation
lifetime through decoder drain, and discard retired results. WMF/EMF file types
appear in the native Load Images filter; accepted Open waits for actual sheet
release. Explicit IDiff/unsupported-side and explicit Merge routing remain.
[Runtime reconstruction](METAFILE-RUNTIME.md) retains the exact source archive,
license, adaptations and compiler/package provenance without a Node or browser
dependency. Source files and conflict selections retain their original bytes.

This is a connected implementation batch with grouped evidence in
[metafile workflow checks](qa/metafile-workflows-2026-10-18.json). A successful
scoped checkpoint does not certify every Windows drawing operation, every native
layout or current signed Finder/App Store deployment.


### Direct Finder source transfers, October 18, 2026

Finder's selected-item Transfer action captures source URLs independently of the
clipboard, then adopts the selected destination working tree through normal root
and metadata permission checks. A native transfer chooser retains source-style
Move/Move+Rename/Copy+Add eligibility, a validated destination and bounded recent
destinations per repository. Accepted operations inherit captured preferences and
wait for actual chooser/panel detachment; owner close, cancellation and deferred
Quit fence late work while tokens/grants remain alive through drain.

The [source comparison](FINDER-SOURCE-TRANSFER-PARITY.md) and
[batch evidence](qa/finder-source-transfer-2026-10-18.json) retain concrete checks
and remaining gaps. Exact Finder right-drag menu replacement has no public
FinderSync callback; this batch implements the native selected-source adaptation.
Physical gestures, current installed signed Finder/grant delivery, every original
control layout and full App Store distribution remain separate acceptance.


### Settings teardown and reattachment, October 18, 2026

The older hosted `ea108cf9` history workflow exposed a SwiftUI exclusive-access
abort when closing Git Settings: its native probe synchronously published from
graph destruction. The connected repair covers Git, Credential, Network,
General, Context Menu, Merge main/colors, Remote, Hook Scripts and Email pages
and the shared Settings transaction. Retirement revokes controls and captured
requests immediately, defers observable cleanup and terminal replies until
actual captured sheet release, and protects newer attachments from obsolete
cleanup. Quit/navigation retain actual worker and modal lifetimes.

The [source comparison](SETTINGS-TEARDOWN-PARITY.md) describes the native ownership
contract. The grouped checkpoint retains the exact failed Replay workflow and
affected consumers. [Recorded local evidence](qa/settings-teardown-2026-10-18.json)
covers 24 distinct case/engine pairs, actual failed attempts and independent
receiver cleanup. Hosted Intel/SDK execution, current installed signed workflows, physical
layout/input acceptance and complete Settings parity remain separate requirements.


### Metafile painting interoperability, October 18, 2026

The user-provided layout2vector EMF/EMF+ writers supplied an independent source
comparison for reusable ImageAttributes, transformed bitmap placement and gradient
brush records. TurtleGit now handles the documented subset of linear presets and
blend factors, centered elliptical radial gradients, tile/axis flips, clamp colors,
float/Int16/relative image destinations and separate ARGB opacity. Original source
bytes remain authoritative for comparisons and conflict results.

Native SVG limitations require bounded gradient raster paints with vector clips
and explicit visible bitmap copies. Serialized tile budgets and radial precision
guards reject inputs that cannot be rendered within the documented limits. The
[source comparison](METAFILE-PAINTING-PARITY.md) and [batch evidence](qa/metafile-painting-2026-10-18.json)
record implementation, actual failures/repairs and final focused checks. This
extends the accepted format subset; the remaining record/font/painting gaps,
full hosted integration and current signed distribution acceptance remain open.


### Merge activation reload and retained edits, October 18, 2026

Two- and three-pane native editors now defer external-source checks on activation,
matching the source Load/Ignore/Cancel workflow. Kept versions remain visible;
observation acknowledgement grants no overwrite authority. Source copy Save As,
independent result copies and rebound panes retain their own guarded save receipts.
The batch also covers Single/combined input roles, identical-byte atomic writes,
File/Open window adoption and actual probe/sheet/grant drain across close and Quit.

The [source comparison](MERGE-EXTERNAL-RELOAD-PARITY.md) and
[dated batch evidence](qa/merge-external-reload-2026-10-18.json) record actual
repairs and focused results: 59 distinct Core methods, the Debug app, and eight
native case/engine pairs with every owned receiver reaped. Physical activation,
all supported filesystems, current full hosted integration and installed signed
App Store acceptance remain open; these checks do not establish the whole port.


### Blame zoom and revision hover, October 18, 2026

Blame now provides per-document source zoom through native View menus, existing
zoom artwork, keyboard shortcuts, modified wheels and pinch. Source/attribution
fonts, row geometry and gutter widths update together while retaining wrapped
logical/pixel anchors, horizontal position and UTF-16 selection. Configured font
preferences remain separate; the initial viewer now reads its owning defaults.
Rich row tooltips use loaded full revision metadata, with cancellable missing
origin lookup for complete path-filtered history and bounded Unicode previews.

The [source comparison](BLAME-PRESENTATION-INTERACTION-PARITY.md) and
[batch evidence](qa/blame-presentation-interaction-2026-10-18.json) retain actual
compile/fixture failures and final results: 38 focused Core cases, the Debug app
and six native case/engine pairs, with owned receivers reaped. Physical gestures,
tooltip timing, accessibility, full hosted integration and current signed App
Store acceptance remain open. This is scoped Blame progress, not whole-port
completion.


### Finder Worktree destination and post-create continuation, October 19, 2026

Finder now offers New Worktree for one watched working-tree root or bare
repository, using the existing Worktrees menu settings and source icon. The app
captures the source before choosing a destination parent, revalidates both,
retains metadata grants and opens the existing creation form with the upstream
basename preset. No repository mutation occurs until OK. Public FinderSync lacks
Explorer's right-drag interception, so source selection plus a destination chooser
is the documented native adaptation; the command-line drop backend already existed.

Creation retains its completed percentage, status and timing. Submodule Update
captures the created path, related source/destination scopes, appearance and
preferences, waits for actual creation-window/sheet/worker release, then opens
its child once. Cancellation, owner closure, late replies, retirement and deferred
Quit retain ownership until their operations drain.

The [source comparison](FINDER-WORKTREE-PARITY.md) and
[batch evidence](qa/worktree-finder-handoff-2026-10-19.json) record actual failures
and passing scoped results: 30 Core methods, Debug app build and eight native
case/engine pairs. Every receiver was reaped; unrelated user WIP was preserved.
Physical installed Finder delivery, real signed grants, complete dialog/input and
VoiceOver acceptance, full hosted integration and App Store distribution remain
open. This does not certify the whole port.


### EMF+ region and pattern painting, October 19, 2026

Image Compare and conflict panes now render bounded EMF+ Boolean regions,
FillRegion/SetClipRegion, all 53 canonical hatch cells and bitmap texture brushes.
Device clips and rendering origins survive indexed state and containers; brush
matrices, wrap/reflection, Clamp and DoNotTransform retain independent semantics.
Unequal-alpha hatch coverage uses premultiplied interpolation. Converted metafiles
use bilinear final sampling to preserve device cells instead of wide-filter halos.

Wine's hatch table is isolated with pinned LGPL provenance, complete license,
notices and corresponding patch source in the packaged runtime. Forty-four new
original fixtures include geometry/color/alpha/transform and malformed/budget
cases. The [source comparison](METAFILE-REGION-PATTERN-PARITY.md) and
[dated evidence](qa/metafile-region-pattern-2026-10-19.json) preserve actual failures
and focused repairs: 26 distinct Core methods, Debug app, six cache checks and
four native case/engine pairs pass, with every receiver reaped. Existing user WIP
was preserved. Relative/RLE region paths, negative region rectangles, singular
region fills, nested-metafile textures, older format gaps, full Windows rendering
acceptance, current hosted integration and signed App Store acceptance remain
open. This is real format coverage, not complete GDI/GDI+ or whole-port parity.


### Main Synchronization and Add/Resolve progress, October 19, 2026

The connected progress family now distinguishes upstream Sync's inline command
surface from GitProgressList's Action/Path notifications. Sync replaces the input
band while running, preserves phase and percentage, and records actual Git
completion before reference/conflict metadata. Its colored timed footer and Dock
state retain the command outcome independently of workflow completion.

Add and Resolve have native Action/Path tables, original background artwork,
source file menus, distinct keyboard/menu clipboard text, finished timing and
action logging. Add captures kill-confirmation and automatic-close settings;
Resolve drains file notifications before completion. Commit captures repository
access, preferences and appearance and waits for actual result-window, sheet and
worker release. Root and Rebase continuations share those ownership gates. Quit
counts owned work even after forced window closure.

The [source comparison](SYNC-ADD-RESOLVE-PROGRESS-PARITY.md) separates these
changes from full upstream dialog, physical input/Dock/VoiceOver, installed signed
Finder and App Store acceptance. [Dated grouped evidence](qa/sync-add-resolve-progress-2026-10-19.json) records
four focused Core methods, Debug build and ten native case/engine pairs passing,
with actual failures and focused repairs retained. All receivers were reaped;
unusable optional content captures were not published. No screen or fixture
count certifies the whole port.


### Hook Scripts editor and owned decisions, October 19, 2026

Hook Add now begins disabled with no type or path, Copy clears its new scope,
and local/global toggling retains the typed global draft. Existing-folder checks,
the five-column native checked list and whole-row editing follow the pinned
settings family. Choosers capture their owner and draft and publish only after
actual detachment; equivalent binding writes do not discard accepted responses.

Scope/command identities and approvals compare original bytes while preserving
existing configuration fields. Script grants use exact path records, retain
legacy ordinary entries and renew only the same resolved stale grant. Partial
acquisition and process failures release acquired access. Approval/failure
questions and actual script/read work retain their ownership through cancellation,
retirement and drain; pending launches block Quit too.

[Source comparison](CLIENT-HOOKS-PARITY.md) and
[dated evidence](qa/hook-scripts-family-2026-10-19.json) record nine Core methods,
Debug build and six distinct native case/engine pairs passing. Failed attempts
and focused repairs are retained. A hidden Return event was not delivered; the
actual No default cell and button action were verified instead. Physical input,
the existing-local editor value presentation, signed sandbox grants and whole-port
acceptance remain open. No new screenshots or full hosted pass are claimed.

### Repository Browser working actions and child handoffs, October 19, 2026

Browser contents menus refresh the shared working-file mark before capturing
their actions. New marks replace the current choice; repeated publication of the
same mark preserves a subsequently chosen local historical mark. Clearing the
shared mark removes the matching imported working choice while retaining a local
historical choice. A changed or cleared mark rejects an old captured comparison.
The live removal is an explicit native extension of the pinned source's nonempty
DiffLater import. Initial contents focus waits for the first owned table/load
settlement and is applied once; refresh, user folder/field focus and owned children
do not repeatedly lose focus.

Working and marked comparisons, child submodule Log/Browser and Update routes
capture their originating browser preferences, appearance and repository access.
The unavailable-submodule question retains its request through actual sheet
detachment before routing Update. Duplicate, stale, cancelled, retired and Quit
replies cannot open a child; actual pending work remains counted through drain.

Working comparison, submodule resolution and historical Revert validate every
path prefix against raw tracked paths and actual directory entries. Device/inode
lookup identity detects Unicode/case aliases on the current volume, including
untracked and ignored items, without rejecting distinct entries on sensitive
volumes. The exact indexed scope may authorize macOS's equivalent Unicode disk
spelling; an untracked or differently cased alias cannot substitute for it.
Historical blob reads retain their pinned exact paths. Raw invalid-UTF8 filenames
remain outside the supported boundary. Filesystem changes between validation and
use remain an unavoidable race in this path-based Git workflow.

[Browser source comparison](REPOSITORY-BROWSER-PARITY.md) and the forthcoming
[grouped batch record](qa/repository-browser-family-2026-10-19.json) describe this
scope; no passing build or check is claimed here before results are recorded.
Physical menus/focus, Finder delivery, VoiceOver, exhaustive submodule/Revert
combinations, signed grants and complete Browser/application parity remain open.

### Primary Merge progress and recovery handoffs, October 19, 2026

Primary Merge now uses the shared native selectable progress output, including
source diagnostic/URL styling, icon-aware Copy/Copy All, terminal status and the
timing/date suffix. Timing is captured at Git completion before recovery reads or
questions; disabling timings retains the status. The current-work label changes
to the result and the completed progress bar retains 100 percent. Original Git
output remains separate for repository refresh and error classification.
Cancelled Git results keep their real exit code. Cancellation before a process
result uses the explicit native User cancelled fallback; failures without an exit
code use Operation failed. Failed conflict-status reads remain visible diagnostics.

The source result/recovery choices retain their order and conditions. No Commit
and Squash offer Commit without adding committed-branch Push/removal/SVN actions.
Conflict reminders, process-cancellation questions and branch-deletion questions
settle after actual sheet detachment; duplicate/late/retired/Quit replies cannot
start stale work. Post-actions wait for result-window, child and actual worker/read
drain, carrying their originating repository permission, preferences and appearance.
Per-instance pending-work accounting and `workDidDrain` keep forced closure owned
until actual producers and one-shot questions settle. A forced close cannot run
a queued handoff. Commit, Resolve, Abort, Stash Save/Pop, Push and SVN receive an
appearance/opacity value snapshot from the closing progress window, avoiding
retention of that window merely to present the next child.
Unrelated-history retry keeps its own attempt/completion boundary. Close keeps
the merge result; Cancel/title-bar dismissal checks conflicts before Abort Merge.

[Source comparison](MERGE-PARITY.md) and the forthcoming
[grouped evidence](qa/merge-progress-family-2026-10-19.json) describe the scope;
no passing validation is claimed before results are recorded. Physical output/
question/menu/default/Escape/VoiceOver acceptance, complete source geometry,
all recovery/post-action combinations, signed sandbox/Finder and whole-port
acceptance remain open. Windows taskbar and native Dock rendering differ.

### Switch/Reset command progress and recovery, October 19, 2026

Switch and Reset now capture the real Core command invocation immediately before
launch and prepend its quoted executable/argument display to progress output.
There is no second UI argv builder, and display quoting does not change Git's
argument-array execution. Existing styled native output now includes distinct
completion ranges, execution timing/date, result current-work text and retained
100 percent completion. Post-command metadata retains its own diagnostic boundary;
a failed Reset bisect-state read does not relabel a successful command. Cancelled
Git results use their real exit code, with explicit native labels when no process
result exists.

Queued start/retry work reserves per-instance and Quit ownership before scheduling.
Actual command/metadata work retains its token and grant through invalidation and
drain. One-shot kill questions wait for actual sheet release; result closure and
child handoffs wait for work and native children. Forced closure cannot dispatch a
queued child. Captured appearance/opacity values and the original preferences/
access reach Switch's Submodule/Merge/Pull/Commit/Stash and Reset's Submodule/Clean/
Bisect factories. Switch's source Resolve-labelled failure action still opens
Commit. Existing source post-action ordering and Reset's original-plan/changed-HEAD
guard remain authoritative.

[Switch comparison](SWITCH-PARITY.md), [Reset comparison](RESET-PARITY.md) and
the forthcoming [grouped record](qa/switch-reset-progress-family-2026-10-19.json)
define this scope; no passing validation is claimed before results are recorded.
Physical menus/questions/keyboard/VoiceOver, all recovery combinations, complete
source geometry/rendering, signed grants, Windows libgit2-progress equivalence
and whole-application acceptance remain open.

### Stash Save/Export results and follow-up ownership, October 19, 2026

Stash Save and Export now prepend the actual Core command invocation and retain
styled completion ranges, timing/date and 100 percent after command settlement.
Save's final stash-reference read and Export's atomic destination replacement
remain distinct owned phases. Later metadata/finalization diagnostics preserve the
actual Git receipt, and completion actions require full workflow success. Both
native output views receive captured preferences and private clipboard ownership.
Save's source Pull/Merge/Pop/Apply order and Export's success-only Explore action
remain; Apply/Pop retain their source system-progress/result-question workflow.

Queued start reserves work before scheduling; invalidation/forced closure retains
actual worker/read/finalization drain. One-shot kill questions and result/options
callbacks wait for real sheet detachment. Intended child/reveal handoffs follow
actual closure; forced closure and Quit cannot dispatch stale work. Stash child
factories and Restore→Working Tree carry appearance/opacity snapshots, preference
identity and repository grants. Different Working Tree preference owners retain
independent drafts/cache entries, and repository refresh/rename fan out to all
owners of that root. Export options and results participate in Quit fencing.

[Stash comparison](STASH-PARITY.md), [Export comparison](EXPORT-PARITY.md) and
[grouped evidence](qa/stash-export-progress-family-2026-10-19.json) distinguish
source behavior, native adaptations and actual validation. This scoped work does
not establish exhaustive visual/physical/Finder/signed/App Store acceptance,
complete hosted CI or completion of the entire port.

### Repository creation result family, October 19, 2026

Clone now shares the styled native command log, captured Copy/preferences,
actual invocation and completion receipt/footer/timing100. Command success,
post-clone configuration warnings and repository inspection retain separate
outcomes. Retry/open-only retry, source actions and independent workspace adoption
remain. Options/panels/result/questions retain actual worker/native release
ownership; stale form, forced-close and Quit callbacks cannot launch late children.
Show Log/Explore dispatch only after intentional result/options closure, carrying
captured repository access, preferences and appearance values.

Init retains source Bare/text/buttons and simple warning/error/success workflow.
It captures the accepted bare form, owns one-shot actual-detached questions and
retains init/discovery/grants through forced closure. Errors remain reviewable for
retry; success closes only after acknowledgment. Root retains the originating
workspace and prevents reopening an already retiring cached Init controller.

[Clone comparison](CLONE-PARITY.md), [Init comparison](INIT-PARITY.md) and the
[grouped record](qa/repository-creation-results-family-2026-10-19.json) define the
implementation and actual verification scope. Physical/all-source UI parity,
Finder folder artwork, live authentication/git-svn, signed sandbox/App Store and
whole-port acceptance remain open.

### Branch/Tag acceptance and captured creation family, October 19, 2026

Creation now follows the source form-acceptance boundary before remembering its
Switch/Push checkbox. Invalid name/cross-name Abort preserve saved defaults;
accepted forms remember their choice before later base/Git errors. Immutable Core
form/plan phases preserve existing exact names, prepared local/tag hashes and Git
remote tracking semantics, without pretending to provide an atomic transaction.

Native source-default cross-name, error and cancellation questions settle after
actual sheet detach. Actual queued create/load/description/chooser/Switch and
native child release retain owner/Quit lifetime after forced closure. Description
recovery does not recreate or re-checkout a branch. Tag Push opens only after an
intended drained creation close with captured full ref, preferences, access and
appearance; forced or stale/Quit replies cannot dispatch it. Source controls,
icons, option order and direct-Git result behavior remain.

[Source comparison](BRANCH-TAG-PARITY.md) and
[grouped record](qa/branch-tag-creation-family-2026-10-19.json) distinguish actual
checks from physical/full visual/signing/transport/sandbox/App Store acceptance.


### EMF+ indexed and 16-bit bitmap family, October 19, 2026

The shared renderer now decodes indexed1/4/8 palettes and RGB555/RGB565/ARGB1555
raw bitmaps in image objects and texture brushes. Shared parsing accounts for
palettes before scan lines, retains packed ordering, alpha, signed row layout
and padding, and refuses malformed palette/index/stride/storage combinations.
The existing 24/32-bit conversion and original comparison/conflict bytes remain
in use. Native Compare, preview and conflict consumers receive the formats through
their existing background decoder, rather than introducing another UI.

[Format contracts and remaining graphics behavior](METAFILE-BITMAP-FORMATS-PARITY.md)
and [batch evidence](qa/metafile-bitmap-formats-2026-10-19.json) distinguish this
implementation from complete GDI+/physical/signed/App Store acceptance.


### Custom TurtleGit application identity, October 19, 2026

New generated turtle/Git artwork replaces the earlier upstream-derived app
branding across the ten native application icon slots, patch-document ICNS,
shared menu/Finder/cache/authentication image, launch introduction and all five
About variants. The unmodified high-resolution RGBA source and exact generation
prompt/hash remain tracked. Deterministic packaging derives the native sizes
and website artwork; pinned upstream originals remain separately attributed.
Ordinary command glyphs and Finder status overlays retain their source artwork.

[Application identity](APPLICATION-IDENTITY.md) records the actual source,
consumer and bundle checks, previews and remaining physical/signed/App Store
acceptance. Historical screenshots are not retouched to imply newer captures.


### Current signed metafile runtime, October 19, 2026

The universal development-signed AppStore candidate now includes the packaged
metafile helper and custom TurtleGit artwork. Actual disposable sandbox parents
pass Git/Lexilla/App Group sharing and denial, and native loading of eight
WMF/EMF/EMF+ images spanning vector/text/bitmap/gradient/region/hatch and selected
indexed4/RGB565 texture behavior. Malformed refusal, a post-launch helper deadline,
source preservation and private/process cleanup pass. The complete shipping
candidate inventory stays unchanged. [Dated evidence](qa/signed-metafile-2026-10-19.json)
retains measured dirty inputs and exact scope. Installed shipping GUI/Finder,
all-format fidelity, physical Intel/minimum macOS and distribution/App Store
acceptance remain open; the older preview/archive were not regenerated.

### Format Patch progress review and mail continuation, October 19, 2026

The connected export→progress→Send Mail family now uses an actual Git command
receipt for review/copy, captured output preferences/private clipboard and owned
native progress/question retirement. Mail begins after the progress sheet really
detaches, carrying captured output permissions. Cancellation, forced closure,
Quit epochs and late callbacks retain/drain their work without launching stale
continuations. Existing export modes, full-stdout patch discovery, policies,
retry and shared Send Patch composition remain in use.

[Source comparison](FORMAT-PATCH-PARITY.md) and
[batch evidence](qa/format-patch-workflow-2026-10-19.json) separate selected checks
from physical/visual, live mail, signed external grants, Finder and App Store
acceptance. Full source parity remains unproven.


### Request Pull waiting, configured editor and authentication, October 19, 2026

The connected Request Pull family preserves source branch ordering through
originating preferences, accepts its form before owned indeterminate generation
progress and waits for actual Git/private-write/native-sheet drainage before
editor, mail, error or cancellation continuation. Generated documents use the
configured Alternative Editor and retain Open request recovery; shared Send
Mail options retain captured files/permissions/appearance. Source histories and
End validation timing remain. Git/SSH askpass inheritance now includes the
actual request-pull transport command. Picker reads, submission/field contexts,
Quit epochs and forced closure fence stale continuations.

[Source comparison](REQUEST-PULL-PARITY.md) and
[batch evidence](qa/request-pull-workflow-2026-10-19.json) distinguish the selected
checks from public transports, real editor/Apple Mail/TCC/credentials, physical
visual/input parity and signed/App Store acceptance.


### Connected exact-text settings family, October 19, 2026

Git identity, credential grouping/selection/field masks, proxy credentials and
SSH preferences now distinguish exact entered Unicode spellings. Invocation-local
Git config argument handling preserves those values even when the repository's
stored precompose preference is enabled. Shared save confirmation, captured
drafts, stale snapshot refusal, source write order, included origins and unknown
credential fields remain connected to their existing native settings consumers.

[Source behavior and remaining gaps](SETTINGS-EXACT-TEXT-PARITY.md) and
[batch evidence](qa/settings-exact-text-2026-10-19.json) separate the grouped
private-state checks from production Keychain, live transports, signed grants,
physical controls and complete source/App Store acceptance.


### Explicit metafile native raster family, October 19, 2026

A terminal hosted follow-up passed app/extension compilation but failed three
metafile pixel methods (86 assertions within 2,089 Core methods). The native
SVG fallback previously assumed an unspecified intermediate image was always
2× and then reconstructed it again, blurring hatch cells and wrapped gradients
on the hosted platform. The continuation controls intrinsic raster dimensions,
sRGB color and embedded-paint interpolation, removes the helper's backing-scale
guess, and retains pixel, alpha, phase, geometry and resource-limit assertions.

[Compatibility evidence](qa/metafile-raster-compatibility-2026-10-19.json) records
the terminal hosted failure, local grouped scope and remaining hosted/Intel,
physical and current signed distribution acceptance. Earlier local checks alone
do not establish cross-platform rendering parity.


### Optional libgit2 Clone/Fetch/Sync transport — October 19, 2026

The previously stored UseLibgit2 master switch now has connected Clone/Fetch
consumers with the source operation mask and unchanged command-line defaults.
The actual pinned engine, native combined credentials, same-connection HTTPS
certificate review, source-shaped fields, temporary authority/certificate
exceptions, progress and cancellation/export ownership are connected through
Clone, Fetch, Fetch & Rebase and Sync tag fetch. The universal private runtime
carries source, patch, licensing and reconstruction metadata. See
[scope and QA](LIBGIT2-TRANSPORT-PARITY.md). Other libgit2 command consumers,
complete HTTP/provider compatibility and public/signed/physical/App Store
acceptance remain open; this is not complete backend or whole-app parity.


### Symbolic-link Blame family — October 19, 2026

Committed symbolic links now participate in the same Blame blob/attribution,
history/rename and previous-revision workflow as regular files. File Open/MRU,
Log and Browser handoffs retain the link's own path. Finder/command-line entry
and native grant reuse use parent/root containment without reading the link's
target. Captured callbacks, actual cancellation and old-document retention stay
within their existing owners. [Source scope and QA](SYMLINK-BLAME-PARITY.md)
separate this implementation from physical Finder/powerbox, signed grants,
accessibility and complete Blame/App Store acceptance.


### Remote-reference engine family — October 19, 2026

Remote reference/tag catalogs and remote tag/branch deletion now honor the source
libgit2 mask through native remote pickers, Browser deletion and Sync tag work.
The actual engine retains per-reference rejection/partial success, native prompt
and cancellation ownership, captured preferences and source HEAD-list differences.
[Source comparison and batch evidence](REMOTE-REFERENCE-ENGINE-PARITY.md) keep
the shared authentication continuation, other backend consumers and public/signed/physical
App Store acceptance explicit rather than declaring the engine or port complete.


### Historical materialization continuation — October 19, 2026

The [historical file family](HISTORICAL-MATERIALIZATION-PARITY.md) connects the
source default GetOneFile backend to historical opening/editors, Save As and
selected/recursive output. Accepted operations retain their engine choice through
panels and delayed file delivery. Raw comparison and Blame readers remain distinct;
source filter semantics and actual grouped evidence are recorded in that family.


### Clone checkout-filter continuation — October 19, 2026

The [Clone checkout family](CLONE-CHECKOUT-FILTERS-PARITY.md) connects configured
custom smudge filters to selected libgit2 Clone and its recursive checkout option.
It distinguishes initial destination cleanup from later recursive partial work,
retains bare/no-checkout suppression and owns actual filter cancellation/progress.
Configured LFS one-shot smudge, source boundaries and grouped evidence are tracked
in that family; it does not claim persistent filter-process or complete providers.


### Shared Git transport authentication — October 19, 2026

The [shared authentication family](REMOTE-AUTHENTICATION-PARITY.md) covers the
native credential form layout, username-dependent focus, missing-value feedback,
readable certificate identity/validation diagnostics and temporary certificate
acceptance across separate helper calls. Actual authority/port/DER scoping,
operation-private exchanges and prompt/export retirement preserve cancellation
ownership. Password persistence and permanent trust are outside the selected
source callback. Grouped evidence records the verified scope; physical/signed,
public-provider and full hosted acceptance remain open.


### Source-selected Add/index family — October 19, 2026

The [Add/index continuation](ADD-INDEX-FILTERS-PARITY.md) connects source-default
Add10 selection, configured clean filters, private-index publication and mode
post-actions to the native Add/status family. Commit's explicit Add now owns the
shared progress sheet; Rebase and workspace entry retain accepted backend and
preference snapshots. Per-path receipts, actual worker cancellation and final
publication remain owned. General Commit staging and its separate backend bit
retain their independent contracts. Grouped evidence and remaining acceptance
are recorded with that family.


The [Commit index engine](COMMIT-INDEX-ENGINE-PARITY.md) and
[Blame author/details panes](BLAME-AUTHOR-DETAILS-PARITY.md) complete two further
implementation families in a shared grouped checkpoint. Commit owns its separate
source engine choice/cleaned tree and Blame gains native selected-value and author
controls. [Evidence](qa/commit-index-blame-details-2026-10-19.json) separates actual
checks from the remaining full hosted, physical/signed and source-layout gates.


### Revert completed-result workflow — October 19, 2026

The Revert result family now connects the shared native file-progress surface:
source-ordered file menus, double-click open/reveal, independent selected-path
and action/path copying, post-completion sorting and status colors. Captured
result attempts, chooser/launch lifetime, sheet detachment and Quit ownership
cover standalone and workspace, Resolve and Rebase callers. The existing Trash,
Retry and submodule post-actions retain their operation boundary. Source scope
and grouped verification are tracked in the [Revert result parity guide](REVERT-RESULT-ACTIONS-PARITY.md); this
implementation does not establish full physical, signed or source-layout parity.


### Optional Clone/Fetch result notifications — October 19, 2026

The captured libgit2 Clone/Fetch branch now carries typed full-OID reference
updates and literal checkout-file receipts from the private helper into native
Action/Path result lists. Captured old/new Log ranges, recursive repository
identity, file actions, separate copy formats, sorting, saved action logs and
owned chooser/launch cancellation accompany the source backend gate. Metadata
loss produces an explicit warning while preserving the actual Git result.
The [source scope and grouped evidence](REMOTE-PROGRESS-NOTIFICATIONS-PARITY.md)
keep default command-line/SVN behavior and remaining physical/signed/full-layout
acceptance separate from this implementation family.


### Compare/Merge pane input — October 19, 2026

The connected input family covers caret and Shift-selection traversal around
collapsed source sections, source smart Home with native aliases, and deletion
through Empty alignment records while preserving actual blank lines. Both
comparison panes and the merged result use the existing edit/Undo transactions;
source panes keep navigation with their read-only protection. Explicit Find,
Go To Line and history reveal remain separate from ordinary movement. The
[source contract and checkpoint](MERGE-PANE-INPUT-PARITY.md) record the actual
validation and remaining physical/signed/editor parity limits.

### Selected Reset and Log commit-revert backend — October 20, 2026

The connected selected-engine family adds Reset5 and Revert6 dispatch, captured
preferences, Hard Reset pre-overwrite recycling, typed checkout/progress records
and owned native result actions. Parent-side macOS Trash acknowledgments retain
literal targets and partial outcomes through refusal/cancellation. Log preserves
its commit-level Skip/Abort loop, message aggregation and Commit review, including
the pinned library's zero-result conflict state. The [source contract](RESET-REVERT-BACKEND-PARITY.md)
and [dated checkpoint](qa/reset-revert-backend-2026-10-20.json) distinguish actual
validation from physical, signed and remaining source acceptance.

### Selected-file macOS Services — October 20, 2026

The six Log/Commit/status/Diff/Clone/Create Services capture literal selected URLs
outside Finder Sync's watched roots and route through owned repository permission
and discovery. Cold-start, standalone-tool forwarding, busy/Quit rejection and
chooser cancellation retain the request's original owner and paths. The
[implementation scope and remaining acceptance](FINDER-SERVICES.md) distinguish
macOS Services placement from Explorer menus. The Debug app, 23 distinct focused
Core methods across the checkpoint and repair, provider check and both Git-engine
native routing cases passed. [Evidence](qa/finder-services-family-2026-10-20.json)
records the encoded-NUL and fixture URL repairs and owned cleanup. Physical
registration, signed sandbox and App Store delivery remain open.

### Apply Patch Serial identity and recovery ownership — October 20, 2026

The connected mail-import family checks all four effective identity fields before
Apply and completed OK, uses the full owned Git Settings loop, and retains failed
recovery sessions for retry with captured-session validation. Forced close holds
workers, grants and child replies through actual drain. The
[source contract](IMPORT-PATCH-PARITY.md)
separates `git am` from recorded-base patch review and records the deliberate
failed-abort close adaptation. The Debug app, twelve distinct focused Core methods
with system and bundled Git, and six native case/engine checks passed.
[Evidence](qa/import-patch-safety-family-2026-10-20.json) records the one derived
object timestamp repair, corrupt-state keep-close correction with only the two
affected native cases repeated, actual scope and owned cleanup. Physical, signed and
complete upstream dialog acceptance remain open.


### Classic WMF/EMF Boolean raster family — October 20, 2026

The connected implementation batch adds full ROP2/ROP3 truth-table evaluation,
white destination playback, independent coverage and the related WMF DIB/PATBLT
and EMF bitmap-transfer records. Saved DCs, source crop, brush selection,
transforms and clipping belong to the same operation contract. The bounded native
raster bridge retains private helper cancellation and original source bytes.
The [source scope and limits](METAFILE-RASTER-PARITY.md) distinguish evaluator
coverage from unsupported masks, transfer geometry, device-dependent formats and
EMF+ compositing. The [grouped evidence](qa/metafile-raster-family-2026-10-20.json)
records 13 distinct focused Core methods, the initial failures and three-method
repair pass, and four passing native case/engine combinations with owned receivers
reaped. Local scoped passes do not establish full hosted, Windows visual, Intel
execution or signed distribution acceptance.


### Log Statistics author identity — October 20, 2026

The connected author family carries exact decoded-name identity through summary
counts, interval measurements, activity/authorship ranking, slider omission and
graph projection. Native chart grouping and color scales use graph positions so
canonically equivalent display strings and a real author named like synthetic
Others retain independent groups. The summary, tooltips, legend and captured
export preserve original display names. [Source scope and remaining acceptance](LOG-STATISTICS-PARITY.md)
record this behavior and its decoded-input/locale limits. The [grouped evidence](qa/statistics-author-family-2026-10-20.json)
records 19 passing focused Core methods plus the new actual-Git bundled check,
and passing native groups with both Git engines. Two pixel-fixture assumptions
were corrected from retained output; no extra app/Core rebuild was needed.
Physical, full hosted, signed and complete dialog acceptance remain open.


### First-use Finder repository workflow Services — October 20, 2026

Thirteen additional selected-item Services connect transport, branch/tag,
Switch, Merge/Rebase and the four stash actions to existing native workflows.
The typed request retains source cardinality and literal selection; discovery
checks live source eligibility before dispatch, with owned repository access and
independent child lifetimes. Multi-root Pull/Fetch/Push keeps selected-root order,
waits for each actual dialog and worker drain, skips invalid roots and continues
after per-dialog cancellation. Owner closure cancels the remaining queue while
retaining live operation/grant accounting. Explicit Stash Apply/Pop retain source execution
semantics. The [scope and remaining acceptance](FINDER-SERVICES.md) and
[batch evidence](qa/finder-service-workflows-family-2026-10-20.json) distinguish
local checks from physical registration, signed grants and complete Finder parity.

The focused checkpoint passed eleven Core methods, the existing provider check,
and expanded provider/routing checks with both Git engines. The multi-root Fetch
case passed with both engines after a PID-publication fixture race was repaired.
A trapped receiver exposed a private held-helper cleanup gap; the owned wrapper
was stopped and a dedicated Python cleanup probe passed. The final app build
passed after an explicit main-actor annotation repair; Core was not rerun for
native-only changes. Evidence records exact scope and separate CLI,
physical/signed and unverified Pull/Push multi-root acceptance limits.


### First-use Finder selected-file workflow Services — October 20, 2026

Thirteen additional Services complete the selected-file Add/Revert, Resolve,
Blame/previous-version/conflict-editor and four Ignore routes, for thirty-two
Service declarations. Live source predicates retain cardinality, literal paths
and repository ownership; asynchronous preparation carries its originating
Services context into actual child windows. Add selected files and quick Resolve
retain their real Git effects; folder Add, Revert, Ignore and other review dialogs
retain their native controls and questions. Multiple Edit Conflict paths consume
the first captured path, matching upstream. Ignore mask menus and rules retain
upstream dotfile/trailing-dot suffixes and multi-selection behavior; directory
leaves are skipped and symlinks remain Git leaves.

[Source scope and remaining acceptance](FINDER-SERVICES.md) and the
[batch evidence](qa/finder-file-services-family-2026-10-20.json) distinguish focused
local checks from physical menu registration, signed sandbox access, full hosted
integration and complete TortoiseGit dialog parity. The separate CLI transport
batch gap remains open.


The focused checkpoint passed twenty-three Core methods, the app build, the
actual Finder menu builder and five distinct Services provider/path/conflict
case/engine combinations. Initial compilation exposed a Core reference to an
app-only helper; the equivalent enum gate repaired the layer boundary. Native
fixtures needed Git check-ignore flag, Open-readiness and source-menu adaptation
projection corrections. Only affected scopes repeated; Core/app were not rebuilt
for fixture repairs. All nine recorded receiver PIDs, including failed attempts,
are absent. These scoped passes do not certify current hosted CI or signed
Finder/App Store deployment.


### Ordered command transport and connected result workflows — October 20, 2026

The Fetch/Pull/Push command family now retains original path-list count, order
and duplicate roots through direct arguments and authorized pathfile decoding.
Each original multi-root entry uses strict working-tree/bare-root preparation;
invalid entries are skipped, and individual dialog Cancel or operation failure
continues to later roots. Fetch remote and Push branch presets remain editable
captured input in each actual form.

Native transport ownership spans options, actual Git operations and result
windows plus source-modal Reset, Switch, Rebase, Stash, Request Pull and mail
follow-ups. Independent source-process commands remain separate windows. Saved
primary grants can cover roots independently; missing batch authority uses an
owned asynchronous folder chooser. Workspace retirement/adoption and Quit cancel
the current owned chain and remaining queue, while exact workers and detached
sheets retain their access and accounting until drainage. The same lifetime
mechanism covers Finder Services without replacing its distinct source-menu
eligibility rules.

[Command-line behavior](COMMAND-LINE.md),
[transport presentation](TRANSPORT-PRESENTATION.md) and
[batch evidence](qa/command-transport-batch-family-2026-10-20.json) distinguish
this connected source scope from current full hosted integration, physical
interaction, signed sandbox grants and App Store distribution acceptance.


The checkpoint passed four focused Core parser methods, the final app build and
ten distinct native case/engine combinations: six CLI dialog/effect/lifetime
combinations with both Git engines, plus related Services, retained network,
Request Pull and Format Patch groups with system Git. The recorded failures
exposed an explicit-self compile error, directory-hint URL enrollment mismatch
and an overbroad CLI bare-Pull guard; affected app/native checks passed after
repair. The older network fixture also needed its optional reader-hook fallback.
All fourteen recorded receiver PIDs are independently absent. No complete Core
rerun followed native-only repairs, and no complete hosted, installed signed or
whole-port claim follows from this scoped checkpoint.

### Classic EMF masked and transparent transfer family — October 20, 2026

The image comparison decoder now implements MASKBLT foreground/background ROP4
truth tables, PLGBLT parallelograms and repeating monochrome masks,
TRANSPARENTBLT exact RGB color keys, and ALPHABLEND constant and premultiplied
per-pixel alpha. Mask selection follows bitmap bits independently of palette
colors. Destination clipping, saved state, source crops and original repository
bytes remain part of the contract. Unsupported or malformed required operands
refuse the whole conversion rather than expose a partially painted image.

The same native compositor and bounded helper serve comparison panes and binary
conflict review; accepted conflict choices must write the original metafile
bytes. The connected painting review also identified a hosted regression:
raster background-state interception bypassed positioned text state, while
opaque text rectangles used the selected brush instead of the background color.
That shared state repair belongs to this painting batch.

[Source semantics and limits](METAFILE-RASTER-PARITY.md) distinguish these classic
EMF records from device-dependent WMF payloads, separate EMF+ compositing,
remaining Windows font/edge compatibility and signed distribution acceptance.
The checkpoint passed twelve distinct focused Core methods cumulatively, the
universal helper and app builds, and four native comparison/conflict case/engine
combinations with system and bundled Git. Initial checks found duplicate
antialias coverage on skewed image operands and an invalid transparent-canvas
fixture expectation. Bounded inverse-mapped operand planes, half-open crop
clamping and exact white-DC assertions repaired those cases; only the six affected
transfer methods repeated. The previously failing hosted positioned-text method
passed locally. Native fixture entry discovery and Swift expression complexity
needed preparation repairs before launching; their assertions remain intact.
All four native receivers are independently absent. [Batch evidence](qa/metafile-masked-transfers-family-2026-10-20.json)
records failures and scope; this is not a complete hosted, visual or signed
distribution pass.

### Native issue-provider callbacks and credential workflows — October 20, 2026

The provider registry now supports the retained offline catalog and an embedded
HTTP/JSON tracker adapter. Settings association selection, validated options,
credential drafts, Apply/Cancel, picker loading/Refresh/filtering, message/issue
selection, pre-staging validation and post-success completion form one connected
workflow. Bearer tokens stay in the exact endpoint's app-private Keychain entry;
failed or retired Settings publication rolls back credential changes.

An enabled exact-root local association authorizes remote requests. A shared
project fallback alone cannot send drafts or paths to a server. Requests are
bounded, ephemeral, redirect-free and cancellable, retaining ownership through
URLSession invalidation. Native picker close fences late results and waits for
network/sheet drainage; Commit and application Quit preserve pending ownership.
Successful Git operations capture their revision within the repository actor
before provider completion can suspend. Completion warnings/failures retain Git
success and cannot retry the commit or substitute a later HEAD.

[The user/protocol guide](ISSUE-PROVIDERS.md),
[source comparison](NATIVE-ISSUE-PROVIDER-PARITY.md) and
[privacy disclosure](PRIVACY.md) distinguish this data adapter from Windows COM
binary execution, vendor-specific options/discovery and installed signed/App Store
acceptance. The checkpoint passed nine distinct focused Core methods
cumulatively, the app build and six native case/engine combinations with system
and bundled Git. Compilation needed a provider initializer repair. Core fixtures
needed bounded process reaping and startup receipt handling; the sampled hung
test process was terminated only after its helper had exited. Native fixture
isolation/readiness repairs retained the actual sheet, Git and ownership
assertions. Only affected or previously unrun checks repeated. All seven native
receivers, including the failed attempt, and the terminated owned Core process
are independently absent. [Batch evidence](qa/native-issue-provider-family-2026-10-20.json)
records the actual scope and failures. No complete hosted, installed physical or
signed distribution claim follows from these local checks.

### First-use Finder filesystem Services — October 20, 2026

Rename, Delete, Delete (keep local) and Cleanup now join the registered macOS
Services family. These entries connect existing native forms and Git operations
after repository discovery, access authorization and the pinned shell's live
eligibility rules. Rename retains singleton selection; both Delete modes retain
ordered paths and distinct index/disk effects; Cleanup keeps folder scopes through
its options-to-progress handoff. Ordinary repository-root exclusions and the
registered-submodule exceptions remain command-specific. Selected symlink leaves
retain their literal identity.

Forms keep the repository captured at dispatch while the workspace can open
another repository. Forced close retires panels/questions, cancels work and
fences late replies; final callbacks and access release wait for actual workers
and child-sheet detachment. Application Quit observes open children and detached
retirement. Retired Rename/Delete forms cannot be reused before drainage.

The [Services guide](FINDER-SERVICES.md) records registration, source rules and
remaining physical Finder/signed sandbox acceptance. The grouped checkpoint and
actual failures are recorded in [batch evidence](qa/finder-filesystem-services-family-2026-10-20.json).
The checkpoint passed sixteen distinct focused Core methods cumulatively, the
app build and five native case/engine combinations: provider registration once,
plus effects and ownership with system and bundled Git. New fixture assertions
needed corrections for the committed registration order and URL directory hints;
only failed or previously unrun scopes repeated. All seven native receiver PIDs,
including failed attempts, are independently absent. Generated localization/Help
checks passed and the final Help wording received a bundle resource refresh.
This expansion does not establish all Finder commands, installed extension
acceptance, complete upstream dialog parity or App Store readiness.

### First-use Finder Worktree and Submodule Services — October 20, 2026

Six linked-repository Services connect native Worktree List/Create, Submodule
Add/Update/Sync and parent-folder history. Source predicates and literal ordered
scope survive repository discovery and native successor windows. Worktree List
uses an explicit singleton macOS boundary; New Worktree adapts the upstream
right-drag source root into a native destination chooser. Update/Sync selected
gitlink roots and parent Log retain the containing superproject. Parent-history
eligibility is evaluated against the selected child's live registration metadata.
Actual parent primary grants remain distinct from retained metadata grants.

Submodule forms and progress now retain workers, grants, SSH prompts and native
children through forced close and late responses. Worktree List owns its Create
child until its worker/picker retirement completes; creation destination replies
settle exactly once and cannot approve a retired owner. Application Quit observes
open native children and detached retirement. Services registration preserves the
previous thirty-six entries in order and appends six folder entries, forty-two
total. Existing source artwork, control layouts, histories and operation options
remain shared with the application commands.

The [Services guide](FINDER-SERVICES.md) documents adaptations and remaining gaps;
[batch evidence](qa/finder-linked-services-family-2026-10-20.json) records actual
validation. Twenty focused Core methods passed, followed by the app build and
seven distinct native case/engine combinations cumulatively. The first native
submodule case found parent Log missing its Services presentation enrollment;
the affected app build and submodule case, plus previously unrun Worktree and
ownership cases, passed after that connection was repaired. Passed provider and
Core checks were not repeated. All eight native receivers, including the failed
attempt, are independently absent. Generated localization/Help checks passed and
the built Help bytes match the generated guide. Installed Finder Services
activation, signed sandbox operation, minimum-OS/keyboard/VoiceOver/visual
acceptance, complete upstream parity and App Store distribution remain unproven.

### Paused older/external Rebase action recovery — October 20, 2026

Recognized older and externally created paused sessions now feed the durable
Pick/Edit/Squash/Skip workflow. A read-only projection retains full occurrence
history and the current draft identity. The first explicit future-action change
publishes the adopted command skeleton and requested action with captured
identity/message metadata. Completed Git commands and current HEAD/index/worktree
remain untouched. Structural labels, reset/merge and reference-update commands
retain their original meaning rather than being regenerated under new names.

The existing native window, action menus/icons, keys, saved drafts and cancellation
ownership remain connected through save, reopen and actual Continue. Unsupported
custom commands are refused without discarding their todo. Checked journal
publication retains rollback/roll-forward at the todo commit point and the older
journal compatibility boundary. [Source comparison](REBASE-SESSION-ADOPTION-PARITY.md)
and [batch evidence](qa/rebase-session-adoption-family-2026-10-20.json) distinguish
this accepted family from arbitrary custom conversion, physical/visual/minimum-OS
acceptance, complete upstream parity and signed/App Store distribution.

The checkpoint passed twenty distinct focused Core methods cumulatively and six
native case/engine combinations with system and bundled Git. Initial static
review repaired repeated-hash identity in the remaining reader before Core
validation. Native preparation needed an entry annotation correction; structural
QA then needed a valid earlier Skip target rather than the source-refused merge
first parent. The passed groups stayed intact. A confirmed Current Skip display
bookkeeping gap received its affected app refresh and one additional actual
Skip/reopen/future-edit/Continue regression, without rerunning passed suites.
All seven native receivers, including the failed runtime attempt, are
independently absent. Generated localization/Help checks passed. These local
results do not certify complete hosted, physical, signed or whole-port parity.


### Shared native graph scenes and enhanced-metafile output — October 21, 2026

Statistics and Revision Graph now export genuine enhanced EMF using the source
`.wmf` suffix or explicit `.emf` alias. Native drawing and graphical exports share
ordered geometry, source palettes and captured fonts. Statistics restores its
source Pictures default and retains five native chart styles with hover and
accessibility geometry; Revision Graph retains arrows, selection markers and Base
captions. SVG/EMF shape native text into glyph paths, with bounded label-local
color-font images; SVG editable text remains an explicit source difference.
PDF keeps native text. Interactive Revision Save now captures immutable scenes
before its panel and retains a cancellable staged writer until actual completion.

The [contract and limits](GRAPH-METAFILE-EXPORT-PARITY.md) and
[dated evidence](qa/graph-metafile-family-2026-10-21.json) record 31 distinct Core
methods and 24 native case/engine combinations passing across focused repairs.
The initial test compile literals, app actor/accessibility calls, thin-stroke
pixel oracle, dynamic edge alpha and older fixture compile ambiguities are
recorded. Only affected failed/unrun groups repeated. Two new complete Statistics
chart captures were reviewed and updated; all 25 receiver attempts are absent.
Complete Windows geometry/font identity, physical/signed and minimum-version
acceptance, current full hosted CI, whole-port parity and App Store distribution
remain open.


### First-use Finder history and reference Services — October 21, 2026

Five Services connect RefLog, Browse References, Repo-browser, Revision Graph and
Daemon to previously unmonitored selections. The original forty-two declarations
remain unchanged and the five append in order, forty-seven total. Fresh source
folder/bare/tracked/added predicates apply after actual access and discovery.
A confirmed folder aggregation defect now follows GitStatus::AdjustFolderStatus:
added/deleted children mark containing folders modified while literal leaf and
exact overlay states remain separate. Added-file exclusion is retained.

Accepted preferences are captured before permission/discovery and travel with the
repository and primary access through native windows and later history actions.
Closing controllers cannot be reused, late callbacks cannot clear replacements,
and actual reads, mutations, Save writers and owned child sheets remain accounted
for until completion. Graph Filter/Find, reference pickers/remote settings,
historical browser Save and Daemon questions/worker retirement share those fences.
The native dialogs, icons, histories and operation choices remain the existing
source-backed workflows; Services keeps macOS's system placement and icon limits.

[Source contract and limits](FINDER-HISTORY-SERVICES-PARITY.md) and
[dated evidence](qa/finder-history-services-family-2026-10-21.json) record 67 distinct
Core methods and eight native scenarios passing across focused repairs. The
initial app accessor, confirmed folder classification and fixture compile/helper
repairs are recorded. Passed unrelated groups were not repeated. All ten receiver
attempts are independently absent. No new capture or installed activation was
performed. Physical Services, signed grants, minimum-OS/Intel, keyboard/VoiceOver,
complete source/layout parity, hosted CI and App Store distribution remain open.

## Main dialog controls continuation

The connected Commit, Log and Settings continuation addresses source form
commands and metadata ownership, revision-list column fitting and owned header
questions, and direct Colors appearance transactions with compact native groups.
[Scope and remaining work](PRIMARY-DIALOG-CONTROLS-PARITY.md) distinguish these
changes from complete dialog parity. The
[grouped checkpoint record](qa/primary-dialog-controls-2026-10-21.json) reports
actual validation scope and failures after implementation freezes.

## Compare/Merge panes and patch application continuation

The [pane presentation family](MERGE-PANE-PRESENTATION-PARITY.md) connects compact
source-colored headers, literal identities, dirty/active state and focused caret
and marked-word status across Compare and Merge. The
[patch policy family](PATCH-SAVE-APPLICATION-POLICY-PARITY.md) connects captured
AutoAdd, per-file progress/results, readonly automatic actions and explicit
Backup/Keep/Delete decisions. Automatic PatchSave retains its separate source
empty-result policy. The [dated checkpoint](qa/merge-patch-family-2026-10-21.json)
records actual checks and failures. The
[source text-patch adapter gap](MERGE-PATCH-TEXT-ADAPTER-GAPS.md) remains explicit;
this continuation does not claim complete patch or editor parity.

## Decoded source text-patch workflow

The [Unicode/source patch family](SOURCE-TEXT-PATCH-PARITY.md) connects decoded
UTF-16/UTF-32 and GNU/SVN headers to existing target discovery, Review, original
byte Copy/Save, per-file comparison and checked application. Parsing and pure
simulation retain source hunk, keyword, BOM and automatic-EOL semantics. The Git
engine remains authoritative for successful ordinary patches and opaque binary
or special-file records. Accepted encoding policy crosses native preparation and
preview; mode, rename/copy and input state remain part of the Core receipt.
The family guide and its dated evidence distinguish implemented behavior from
actual grouped verification and remaining acceptance.

The October 23 Statistics interaction continuation unifies native/export hit
geometry with source tooltip priority, virtual averages, first-series group
selection, sparse line rectangles, integer bar borders and tiny-pie endpoints.
Chart callbacks now capture form and projection receipts and respect actual
save/error sheets, held exports, Quit and retirement. Six native case/engine
pairs pass after one fixture-only average-band collision repair; no Core
production changed or Core suite was repeated. See the
[parity scope](LOG-STATISTICS-PARITY.md#shared-scene-and-native-interaction-ownership--october-23-2026)
and [dated checkpoint](qa/statistics-interaction-family-2026-10-23.json).


The October 23 [viewport navigation family](VIEWPORT-NAVIGATION-PARITY.md) connects Graph zoom-origin preservation, focused source key distances, Escape/cursors and current-press gesture ownership with explicit all-pane Compare/Merge scroll commands. The editor submenu is a documented native discovery adaptation; text/caret shortcuts and editing history retain their contracts. Its [dated checkpoint](qa/viewport-navigation-family-2026-10-23.json) records grouped native validation and remaining physical/signed/full-port work.


The October 23 [Synchronization transfer-result family](SYNC-TRANSFER-NOTIFICATIONS-PARITY.md) connects actual selected libgit2 Fetch notifications to the inline Action/Path Log and workspace child-Log routing. Command presentation follows post-checkout execution, typed buffers drain before completion, and original endpoint/copy semantics survive partial results, warnings and retirement. The [dated checkpoint](qa/sync-transfer-notifications-2026-10-23.json) records actual grouped validation and captures; this does not certify the whole Synchronization dialog or application.


The October 23 [source-selected Fetch lifecycle continuation](SYNC-TRANSFER-NOTIFICATIONS-PARITY.md#source-fetch-configuration-lifecycle--october-23-2026)
implements load-remote → append requested spec → fetch-same-object ordering in
the optional helper, connected to Sync and standalone Fetch/Rebase. It replaces
the prior concrete per-operation-spec configuration gap. The current invocation
uses loaded specs; later loads see appended duplicates. CLI behavior is unchanged.
The [new checkpoint](qa/source-fetch-lifecycle-2026-10-23.json) separates its
validation from the preceding notification-log pass. All Remotes remains a Mac
named-remote iteration adaptation; pinned libgit2 can swallow config-write errors
while returning zero. Those boundaries, public/signed/physical and complete
source-resource acceptance remain explicit; this does not complete Sync or the
application.


## Commit report-row continuation — October 25, 2026

[The Commit report-row family](COMMIT-REPORT-ROWS-PARITY.md) implements compact
single-line file and group captions, regular/bold configured-font sizing, full
value help and exact native geometry ownership/restoration. The original
AppKit row-span recursion is captured separately from the source layout defect;
its affected-workload checkpoint is recorded without attributing an unproven
cause to the shared selection decorator.


## Configured expression failure family — October 25, 2026

[Configured issue-regex semantics](ISSUE-REGEX-FAILURE-PARITY.md) separates
HasBugID from extracted ranges, preserves a valid first expression when the
second is invalid, and routes Commit/history/shared consumers through caught
configuration syntax behavior. The explicit tester stays strict. The family
also separates syntax fallback from actual helper/protocol/cancellation failures
and documents the fresh-property snapshot boundary. Its grouped checkpoint is
recorded separately from full dialog, signed and hosted acceptance.


## Metafile locale-digit family — October 26, 2026

[Formatted metafile text](METAFILE-TEXT-PARITY.md) now carries recorded digit
substitution through the decoder into native outline layout. National and
Traditional use distinct locale-default/native-decimal policies, while None and
the documented implementation-defined User policy preserve ASCII digits.
Substitution precedes hotkeys, wrapping, vertical layout and brush paint; original
semantic text, measured-range metadata and repository/conflict bytes are retained.
The native locale data profile is explicit: exact Windows NLS table identity,
DisplayFormatControl and complete Windows font parity remain open.
The [batch checkpoint](qa/metafile-digits-2026-10-26.json) records grouped Core,
both helper architectures and both native consumer/Git pairs, including the
failed patch attempt and affected repairs. The installed signed app remains
build12; no signed consolidation or full hosted pass is implied.


## Formatted text Windows interoperability — October 26, 2026

The [format-control family](METAFILE-TEXT-PARITY.md) adds native zero-advance
control outlines through real Windows-recorded metafiles, shaped layouts and
image consumers. Windows reference runs established direct/serialized behavior
for layout controls and numeric modes. They disproved the preceding locale-digit
section's ICU substitution policy; current drawing retains literal numeric code
points. The same batch normalizes real Windows LANGID storage and aligns the
handwritten formatted-text font/DrawString payload sizes. The earlier native
locale policy and its passing local expectations are historical, not current
Windows parity evidence.

[The dated checkpoint](qa/metafile-format-controls-2026-10-26.json) preserves
reference failures and actual validation scope. Full font/version/locale
compatibility, physical signed image acceptance and complete hosted integration
remain open; installed build12 predates this source.


## Blame toolbar customization — October 26, 2026

The [toolbar workflow family](BLAME-TOOLBAR-PARITY.md) adds the source default
commands, native palette and overflow, saved standard layouts, multiple named
custom bars and View menu management. Bar edits include command order, visibility,
icon/text mode, rename, delete and reset. Controllers retain their own targets
and retire them during document replacement or closure. Source menu/encoding
commands remain available without the toolbar. See the
[dated checkpoint](qa/blame-toolbar-customization-2026-10-26.json) for actual
validation and remaining platform acceptance; installed build12 predates this
source batch.


## Blame docked/floating toolbar workflow — October 26, 2026

The [connected placement family](BLAME-TOOLBAR-PLACEMENT-PARITY.md) supplies
standard and named bar placement on all four edges, floating utility panels,
remembered dock return, saved bounded frames/order, native drag handles and
placement menus. Quick Option-drag relocation keeps command transfers within
their document; cancelled, stale and invalid drops preserve composition.
Floating controls retain source-document menu/Find/Copy ownership and retire
with replacement/close. [The dated checkpoint](qa/blame-toolbar-placement-2026-10-26.json)
records actual validation and remaining physical/signed/full-port acceptance.
The owner's next delivery remains a local test build, with App Store
distribution deferred until after testing the finished app.


## Illustrated manual and installed preview — October 27, 2026

The [build14 consolidation](qa/signed-consolidation-build14-2026-10-27.json)
packages the Unified Diff gutter, whole-line and column-editing families into a
current universal Apple Development preview. Eight actual native light/dark Log,
classic/staging Commit and standalone patch images now illustrate the README,
homepage, Getting Started, dialog guide and offline Help. Source captures,
browser review, measured signed inputs, grouped sandbox checks and actual
installed native acceptance have separate evidence and scope in that receipt.
The previous installed build is recoverable. All acceptance-owned apps are closed;
Finder was not restarted. Remaining inherited shared message-editor line/zoom
usability, full dialog/layout/VoiceOver, physical Finder, full hosted integration,
Intel/minimum macOS and distribution acceptance are not marked complete.


## Shared message line editing and temporary zoom — October 27, 2026

The [message-editor workflow family](MESSAGE-EDITOR-COMMANDS-PARITY.md) connects
inherited SciEdit line Copy/Cut/Delete/Duplicate/Transpose and transient zoom
across Commit, Merge, Rebase, Notes and branch-description controls. Focused
native menus use source icons, ownership-bound actions and one-step Undo that
includes configured hard wrapping. Font styling resolves temporary zoom against
the configured base, including delayed parsing. Input and replay-message document replacement retire prior menu/Undo sessions
even with identical text; cosmetic Rebase form-context refreshes invalidate
retained actions while preserving draft Undo and zoom.
The [dated checkpoint](qa/message-editor-commands-family-2026-10-27.json) records
actual validation, failures and remaining physical/signed/full-source acceptance.
The installed build14 remains the separately measured earlier source snapshot.


## Command diagnostics and Blame artwork — October 31, 2026

Advanced Debug/DebugOutputString now have native informational-preview and local
Console consumers, with captured command ownership, shared sanitized arguments,
separate Merge startup scope and live Apply/reset. Blame now uses its exact
pinned toolbar tiles, source menu order and text-only command policy while
retaining TurtleGit About branding, saved toolbar layouts and owner-bound actions.
The [grouped checkpoint](qa/command-diagnostics-blame-artwork-2026-10-31.json)
records focused Core, Debug and private native passes, actual repairs and visual
limits. User guide, Privacy and bundled Help describe the settings. Installed
build43 remains unchanged; this source batch is not a signed deployment or whole
port certification. New failures from an older still-running hosted build remain
[separately recorded](qa/hosted-native-failures-2026-10-31.json).


## Hosted ownership/background fixtures and manual refresh — October 31, 2026

The [grouped repair](qa/ci-native-ownership-background-2026-10-31.json) resolves
three concrete hosted failures: Branch/Tag error acknowledgment and owner
retirement, Merge encoding's mounted-control lifetime, and positioned EMF
background-edge contracts. Production guards, renderer behavior and original
metafile wires remain unchanged; focused Core and all five native case/engine
checks pass after the retained handoff fixture repair. This is not full hosted CI.

Four [current Commit compositor captures](qa/manual-commit-captures-2026-10-31.json)
were individually viewed and now illustrate both layouts/appearances in the
homepage, Getting Started, Dialog Guide and offline Help. They use synthetic
Harbor data and current Debug objects; they are not store screenshot approval
or a signed build43 acceptance claim. All capture/test receivers were reaped.


## Blame metadata authority and image owner controls — October 31, 2026

Blame File Open and Recent Files now retain the complete linked-worktree, common
Git directory and alternate object-store permissions. Exact folder choices occur
before Git discovery; old recent entries can repair missing metadata grants
without replacing a readable document or partially publishing its archive.
Initial chooser, root chooser, metadata chooser and queued preparation preserve
continuous cancellation and Close/Quit ownership through real sheet detachment.
The [authority checkpoint](qa/blame-linked-authority-2026-10-31.json) records the
scoped implementation and validation.

Conflict and standalone image selection now propagate parent loading, peer-drop
and sheet availability to frame/playback controls without a publication loop.
Sheets stop playback; completed operations restore controls at retained frames
without automatically restarting players. Preview drops retain the original
source-selection bytes, and resolution confirmation retains ownership until
its actual native sheet detaches. The [combined checkpoint](qa/editor-authority-ownership-2026-10-31.json)
records the Debug build and six native case/engine passes, including the retained
fixture-only compilation repair. No Core suite or passing native scope was
repeated. Installed build46 is unchanged; signed, physical, complete hosted and
whole-port acceptance remain separate.


## Connected Reflog, image loading and update downloads — October 31, 2026

Browse References now configures its nested Reflog through the same captured
revision-command wiring as standalone Reflog. Log, Browser, Compare, Reset,
Export, creation and the other existing revision workflows retain their
requesting repository, executable, lease and preferences. Actual child release
refills the parent reference catalog; late callbacks cannot launch new work after
retirement.

Load Images retains historical inputs as immutable private files with original
source identity. Cancellable reads happen away from the UI actor, and exact
accepted bytes transfer through all three entry routes before native view
attachment can start the first load. Reload retains live-file behavior while
protecting historical copies. Open preserves image view modes and appearance,
with fixed feedback geometry and owned read/chooser/close drainage.

Updates now presents a bordered alternating file list and stable feedback and
operation bands. Its native destination chooser retains exact-once ownership
through physical detachment; Abort, stale progress, forced close and a fresh
request remain independent. Help/F1 opens the new bundled [update guide](RELEASE-UPDATES.md).

The [combined checkpoint](qa/utility-workflow-batch-2026-10-31.json) records
cumulative native passes, actual source and fixture repairs, precise source
boundaries and all 13 receiver cleanups. Reflog passes both engines. Image Open
passes system Git before the final native presentation attachment and bundled Git
after it; the complete final-source two-engine matrix was not repeated locally.
Updates source/lifetime pass with actual native geometry; its prohibited
receiver exposes no SwiftUI semantic accessibility tree, so toggle gestures,
labels/IDs and VoiceOver remain unverified. No Core code changed or Core suite
ran. Local validation is closed. Installed build46 is unchanged; full hosted,
signed/physical and complete-port acceptance remain separate.

The older hosted Distribution failure is an [Intel fixture compilation timeout](qa/hosted-distribution-compile-timeout-2026-10-31.json),
before any Cherry Pick/Rebase receiver ran. It does not establish a current
recovery workflow defect.


## Hosted native compilation boundary — October 31, 2026

The older Intel Distribution failure occurred while compiling the complete
Cherry Pick/Rebase receiver, before launching a recovery test. Its runner now
partitions the unchanged 2,940-line source into ten cohesive primary files and
checks exact byte reassembly, declaration order and its sole entry point. The
shared native helper supports an opt-in per-file mode capped at two compiler
workers; other fixture modes and the full default runtime order remain intact.
Exact compilation flags enter the cache key. Compiler processes use the existing
owned group cleanup with distinct compiler receipts.

The [focused checkpoint](qa/native-receiver-compilation-boundary-2026-10-31.json)
records ten helper contracts, a complete arm64 compile-only pass within the
existing limit, and both Git engines passing the focused Log workflow while
reusing that executable. App code/Core did not change and their passing checks
were not repeated. Older Intel compiler timing and full release-source hosted
integration remain open; this is not a full local recovery-suite pass.


## Signed local consolidation47 — October 31, 2026

[Build47](qa/signed-consolidation-build47-2026-10-31.json) is installed from
frozen clean `a4e0a323` and left closed. It consolidates the Blame permission/MRU,
image owner/loading, nested Reflog and update-download families without repeating
their passing native suites. One universal signed build, measured inputs,
complete seals/architecture/resource/package inventories and the focused signed
Core/bundled-Git sandbox probe pass. All probe processes exited. Build46 is
retained for rollback; no user app was running or terminated.

No shipping GUI or physical Finder check was added, and no public binary upload,
notarization or Store submission occurred. The [next demonstrated text Open
transaction gap](qa/text-open-ownership-review-2026-10-31.json), complete hosted
integration, broader physical/platform/source acceptance and distribution terms
remain open. The source archive and runtime reconstruction inputs accompany the
local package; its receipt preserves their exact hashes and build identity.


## Continuous text Open transaction — October 31, 2026

Comparison, three-pane merge and patch-review Open now retain one transaction
through the native Save question, Save, Open, nested Browse and actual sheet
detachment. Rejected acceptance restores the same form and keeps the original
document. Cancelled, duplicate and retired replies cannot adopt another editor.
The original registry and standalone command retain workers, grants and temporary
inputs until real retirement, including patch target choices before parsing.

Checked patch preparation releases its hosted view after work drains. Its adopted
review independently retains all permission roles, including auxiliary metadata,
and forwards them through later Open/conflict transitions. This avoids both a
preparation retention cycle and premature access release.

The [checkpoint](qa/text-open-transaction-2026-10-31.json) records cumulative
source/Open, replacement and two-engine Scene passes plus the final affected
patch pass and Debug build. Existing passes were not repeated after patch-only
repairs; no Core suite ran. All owned receivers were reaped and independently
absent. The [source record](MERGE-OPEN-PARITY.md#continuous-native-open-transaction--october-31-2026)
and user guide describe the behavior and remaining physical/signed/layout gates.
Installed build47 is unchanged and predates this family.


## Native image menu family — October 31, 2026

Image comparison, standalone selection and repository conflict windows now
contribute the source File/View recipes to the macOS menu bar. The toolbar
menus share their command order, localized captions, artwork and state. Selection
omits comparison-only commands; existing native Close/Quit/Help remain intact.

Localized native roots are discovered by role, rather than an English caption.
Main-menu, toolbar overflow and image key dispatch recheck the current window,
command readiness and sheet ownership. Stale retained entries cannot act after
a window switch or retirement. Loading keeps the menu shape stable while
disabling competing actions. The image guide and bundled Help describe these
commands. The [grouped checkpoint](qa/image-main-menu-2026-10-31.json) records
actual validation and its physical/signed/full-source limits. Installed build47
predates this family.

The final production Debug build and grouped image-toolbar case pass with system
and bundled Git, covering all three window modes. The system pass is retained
across the final fixture-only private menu/target lifetime repair. The checkpoint
records native shortcut-priority, disabled-key and owner-gate discoveries,
remaining physical/OS-key-ordering limits and each failed attempt. All recorded
receivers are reaped and independently absent; validation is closed for this
family without repeating unrelated image or Core suites.


## Native text command selection — October 31, 2026

Classic three-way Merge now routes selected ordinary, resolved and gap rows
through the same captured aligned edit from toolbar, Edit, source shortcuts,
footer and context commands. Half-open selections exclude the next row. Exact
row identity is retained across source gaps and both-order edits, with native
history and save provenance unchanged. Unsupported Base/P4 selections refuse
an unrelated conflict fallback; the existing no-selection conflict path remains.

Compare, Merge and patch-review menu captions use the localization catalog while
user filter names remain literal. Semantic filter identifiers replace caption
lookups. A shared image/text shortcut receipt preserves native actions and
conditionally restores their bindings when the editor leaves; busy Open stays
scoped and native text editing remains available.

The [batch record](qa/text-command-selection-2026-10-31.json) keeps the grouped
checkpoint and remaining physical, translated-app, signed and full-source limits
separate. Existing Core producers supply these edits; no Core rewrite was added
from superseded historical gap statements. Installed build47 predates this batch.

The Debug build and five existing native cases pass on the first grouped run.
The source identifier wrapper needed one compile repair before checks began.
All five owned receivers were reaped and independently absent. Native validation
used system Git; Core/Git implementations and unrelated suites were not repeated.
Localization and bundled Help write/check pass. The checkpoint preserves the
exact private-menu/fallback scope and remaining physical/signed/full-port gates.


## Blame caret search and navigation ownership — October 31, 2026

Blame Find now starts from the actual code caret and retains the accepted
whole-line selection end for repeated searches. Manual movement and Go To clear
that receipt. Initial cursor normalization stays silent; real traversal wrapping
flashes the Find panel, including before a failed search's Not Found message.
The cursor API preserves source start rules while bounding unsafe terminal
traversal, and independent prior-hit callers retain their existing API.

Find reuse and current-document rebinding remain modeless. Closed controls and
stale binding callbacks retire. Go To and feedback own their captured model,
parent and sheet until actual detachment; accepted Go To follows that boundary.
Root closure and Quit retain pending requests through drain, with old model flags
cleared without mutating a replacement. Static history/source/header captions
consume the catalog while authors, hashes, paths and copied data remain literal.

The [batch record](qa/blame-caret-navigation-2026-10-31.json) separates focused
Core/native proof, the bounded terminal adaptation and remaining physical,
translated-app, signed and full-port acceptance. Installed build47 predates
this continuation.

The grouped checkpoint passes 12 focused Core methods and five native case/engine
pairs. An initial consecutive-F3 failure led to synchronous native caret receipt
consumption and manual-movement cancellation; only affected native checks were
repeated. All recorded owned runtime/compiler processes are independently absent.
Core and resource checks were retained after the native-only repair.


## History and reference caption consumers — October 31, 2026

Log, Browse References and RefLog now translate their native context/column
menus and headers together with runtime filter, ordering and choice captions.
Raw references, hashes, paths, metadata, action payloads and persisted identifiers
remain literal. Shared parent captions and native named-field templates insert
metadata only after validating the translated field set, without C format strings
or recursive replacement. German and French native adaptations cover the new
composed captions; other unsafe or missing source entries retain English.

The [language guide](LANGUAGES.md#history-and-reference-menus) describes the
scope. The [grouped checkpoint](qa/history-languages-2026-10-31.json) passes all four
German/French and system/bundled Git combinations after one fixture-framing repair.
The app build passes after a property/action name collision repair. All recorded
owned processes are independently absent. No Core suite was needed or repeated.
Core-produced information prose, shared deletion-message prose, complete
physical/VoiceOver and signed translated-app acceptance remain separate.


## Hosted Sync tag and LFS continuation — October 31, 2026

Two actual hosted failures were reviewed together: a real Sync tag receipt/actor
mismatch across mutation/refill and an LFS fixture bypassing Commit's deliberate
column ownership guard. The source repair retains captured actor authority and
explicit accepted backend policy through local/remote tag operations; foreign
receipts still fail. The LFS receiver now uses the existing native layout
transaction and retains its exact width/persistence and original workflow checks.
The [repair checkpoint](qa/hosted-history-lfs-repair-2026-10-31.json) passes
four focused Core methods, LFS and remote-reference workflows with both engines.
Only affected native remote-reference cases followed the final caller-root fence;
Core/LFS passes were retained. All recorded owned processes are absent. The [bounded hosted snapshot](qa/hosted-history-lfs-2026-10-31.json)
keeps the current source queue and successful Pages deployment distinct from
older running/failed macOS jobs. The final signed48 consolidation will include
the production fix; its superseded earlier assembly was cancelled with caches
retained. No unrelated Core or SMTP suites are planned for these changes.
