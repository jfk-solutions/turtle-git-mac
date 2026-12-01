# Commit refresh cost — October 26, 2026

Commit’s change scan previously requested ignored files, collected metadata for
those hidden rows, and then loaded the complete Working Tree inventory solely to
obtain index flags. A clean large checkout could therefore pay for tens of
thousands of ignored records, tracked-file attributes and locale-aware sorting
before displaying an empty list.

The Commit status collector now omits ignored paths. The general status API keeps
its existing ignored-file default for Finder and Working Tree consumers. Both
normal and parent-Amend lists preserve actual changes, untracked paths, renames
and conflict entries. This follows the pinned CommitDlg’s nonignored status list
(`CommitDlg.cpp:1412–1418`); no ignored-file action was removed from Commit.

Commit reload reads index flags for its captured change entries in one index
read, without another status scan, file attributes or all-file sort. A clean list
returns without starting Git. Metadata collection excludes ignored candidates,
including injected/native recovery snapshots. Full Working Tree inventory and
its metadata remain available to that dialog.

All reads retain the existing reload cancellation/owner checks and publish one
coherent result. Stage/unstage refresh still reads current index/worktree state;
its untracked/conflict lookup also omits unused ignored records. No status or
index data is reused across distinct reloads, and no automatic staging or commit
is added.

The [grouped checkpoint](qa/commit-refresh-2026-10-26.json) records 11 affected
Core checks, a Debug build and four offscreen native case/engine pairs passing.
Native checks retain changed/staged/rename/untracked rows, exact index flags,
Classic/Git Gui F5 and selections, partial staging, cancellation and retirement.
The first build’s optional-owner compile error was repaired; Core was not rerun.

Read-only collection on the reported clean large checkout fell from 18.76 seconds
to 0.44 seconds. The old path collected 27,819 ignored metadata rows and a
62,122-row Working Tree inventory; the new path collected zero rows for this
clean Commit. These are one warm-filesystem sample per configuration (old release,
new Debug), covering status/metadata/flags rather than complete dialog startup.
They are not a fixed performance guarantee. Signed installation and complete
hosted CI remain separate from these focused checks.

## Recreated staged-deletion copies

The later working-file Revert validation exposed a metadata regression in the
initial optimization: an ignored local copy of a staged deletion no longer
received `hasUnversionedCopy`, because its duplicate porcelain `!!` record was
absent. Rebase's shared versioned list consequently disabled Add/Delete for
that copy.

The collector now checks only existing staged-deletion candidates using safe
literal-path validation and `lstat`. Regular files and symlinks, including broken
symlinks, retain the local-copy flag without enumerating ignored trees or adding
ignored rows. Missing files and ignored directories do not acquire that flag.
The ordinary and parent-Amend projections retain the enriched metadata. Four
focused refresh methods pass; the [connected Revert checkpoint](qa/working-file-revert-disposition-2026-10-26.json)
records the discovered failure and affected native recheck separately from the
earlier performance measurements. No new large-checkout timing is claimed.

## Shared display read — October 27, 2026

A normal reload still requested three independent formats for each of its
working, staged and unstaged comparisons: nine diff invocations. Parent-Amend
also rebuilt two of those inventories while projecting its status entries. The
connected continuation shares those facts within one display-read lifetime. Each
comparison requests raw and numstat output together; names and rename pairs come
from raw records because Git's name-status option disables the other formats.
One tagged staged index inventory supplies both gitlink names and index flags.

The captured result retains normal, staging, parent-Amend, parentless and unborn
behavior, including index-only rows canceled out by working files, binary/mode
changes, conflict stages and exact unusual path spellings. It remains display
data: mutation preflight and raw index witnesses are read freshly. Nothing is
cached across reloads or used to authorize a write.

Native owner/cancellation checks still surround the read and final atomic
publication. Metadata, message/provider loading, Start-Commit hooks, missing
staged-file recovery and row restoration retain their existing order. Injected
status readers retain their complete legacy path for existing callers; the new
native check counts actual Git commands on the default shipping path instead
of replacing that reader.

Recovery separates read ownership from permission to present a question. A pending
Cancel confirmation allows an otherwise valid read with no missing files to
finish; declining Cancel retains that result. If staged files really are missing,
recovery waits for the answer and sheet detachment before asking or changing the
index. Accepting Cancel or closing the window still cancels and drains the read.

The [shared-read checkpoint](qa/commit-shared-display-read-2026-10-27.json) records
implementation and grouped verification separately. Reduced process counts do
not establish complete installed Commit startup timing. Signed Finder activity,
first-launch grants, external hooks/providers and minimum-version/Intel
acceptance remain separate from this change. No dialog layout or source option
is removed.


## Supplementary file-list read — October 27, 2026

The shared comparison reader did not remove all supplementary work. Commit still
requested file attributes for every candidate, including when the date and size
columns were hidden, and revalidated every persisted changelist assignment.
This read family limits filesystem metadata to the columns used by the list
and its active sort. Commit still reads per-row directory facts for extension
copy and ignore actions even when the Extension column is hidden; this does not
eliminate every per-candidate filesystem call. Revealing a metadata column
loads its values through an owned supplementary request, without repeating
status, hooks, provider calls or message seeding. Layout changes reuse an adequate
in-flight request; hiding an unneeded column, refreshing, closing or quitting
cancels obsolete requests, and owner/epoch checks reject late results. Hidden
data is not reused as a mutation witness.

Metadata and changelist display collection share parent containment checks only
within one synchronous repository read. Every later read and every mutation starts
with fresh validation. Persisted assignments outside the candidate list retain
lexical validation and contribute to the changelist menu's full name catalog;
filesystem containment is checked for displayed assignments. The complete
changelist read and mutation APIs retain their full validation. Exact Unicode
spellings remain distinct, and invalid persisted names or paths remain errors.

Repository operation markers, rebase state and LFS presence are captured with
worktree and common Git directories in the same display lifetime. Each directory
is read separately so a literal newline in a repository path cannot split a
multi-path response. Mutation preflight continues to inspect current state.

The [supplementary-read checkpoint](qa/commit-supplementary-read-2026-10-27.json)
records 51 distinct affected Core methods passing cumulatively and native
checks on Git 2.39.5 and bundled 2.55.0. It retains the initial fixture failures
and the contradictory Debug-build diagnostic recheck. This reduces unused work;
it does not establish a fixed startup time or completion of the whole port.

## Ladybird loading observation — October 28, 2026

The user's existing Ladybird checkout was inspected read-only on its current
branch. Its warm clean status read took about 0.39 seconds with Apple Git and
0.40 seconds with bundled Git. Each remaining combined diff took at most 0.07
seconds; the 4.22 MiB/34,303-record index inventory took about 0.02 seconds.
The actual Debug Core display reader took about 0.85 seconds; the complete measured
serial read/config/template path took about 1.3 seconds. Index bytes remained
unchanged. No file contents or pathname inventory were printed, and no hook or
credential was executed/read. Project provider and Start Commit hook configuration
were absent in this checkout at measurement time.

[The numeric profile](qa/ladybird-commit-loading-2026-10-28.json) retains the
individual timings and limits. These are warm diagnostic measurements, not a
before/after speedup or complete installed UI latency. They do not include cold
filesystem state, signed sandbox startup, local global hooks, remote association
credentials or native layout/publication. There was no measured justification to
remove full index, amend, submodule or statistics semantics from the Core reader.

The connected GUI presentation separates active loading, unknown counts,
accepted clean results and failures/cancellation. It also permits cancellation
and replacement of a read-only preview while keeping real hunk writes exclusive.
Empty selection now retires a blank preview. The former reader already produced
empty data without running Git for that selection; this is not a new large-diff
optimization. Further slow installed loading needs an actual phase/timing
observation rather than a speculative claim that the warm Core read was slow.


## Installed Finder publication bottleneck — October 30, 2026

A later [installed build39 observation](qa/installed39-startup-commit-2026-10-30.json)
found a different delay: opening a private three-file repository remained busy
for over a minute behind publication of an 83 MB Finder warm archive. The main
thread was idle; a sampled worker spent most observations sorting long shared
path prefixes for snapshot encoding. Other cache writers, including the new
repository's pre-collection publication reservation, waited behind that work.
This does not contradict the earlier warm Git display-read timings.

Byte-exact encoding now prepares UTF-8 path bytes once per ordering and compares
contiguous buffers. Each exact-record/legacy-map pair shares that ordering,
then releases temporary records before the next map. Store encoding releases
Foundation temporaries before writing. The wire format, canonical-collision
projection, synchronous persistence warnings and cross-process publication
fences are retained. The [grouped checkpoint](qa/commit-columns-cache-scale-2026-10-30.json)
passes 53 targeted Core checks and preserves identical initial 85.1 MB wires in
the paired framework comparison. With matching optimized configurations, a
single private measurement reduced encoding from 3.57 to 1.99 seconds and the
complete publication phase from 7.30 to 5.80 seconds. Startup and unchanged
retirement did not show a comparable improvement. Sequential sampling and OS
cache/CPU state limit the comparison. Publication remains synchronous; these
results do not prove that installed repository/Commit startup is fixed.

## Installed shared-cache continuation — November 3, 2026

The [build51 installed checkpoint](qa/signed-consolidation-build51-2026-11-03.json)
separates actual shipping startup from the hidden native probe. In a synthetic
34,304-path private repository, workspace rows appeared before the global busy
state cleared. Commands were still disabled at 12.7 seconds; the next ready observation
was 76.1 seconds, so the actual completion lies within the recorded observation interval.
A process sample during the wait shows one writer encoding a full Finder snapshot
while other begin/publish requests wait for the local writer lock. The encoding
stack spends its samples sorting JSON keys through Foundation-backed path strings.
The shared live projection was 77.6 MB and warm archive 83.4 MB at that observation.

The earlier exact-record ordering optimization remains present. This is additional
Foundation object-key ordering during serialization and foreground ownership of
optional publication, rather than proof that the earlier optimization was absent.
The connected source continuation removes Foundation object-key sorting from
large volatile snapshots and immutable contribution bodies. Exact UTF-8 records,
legacy collision projections, control-header ordering and atomic/lease checks
remain. Ordinary workspace readiness uses repository facts before waiting on the
shared store. A separately owned publication worker begins its ticket before its
full authoritative collection, preserves nested watch directories and refuses
obsolete root/request results. Selected-file Services retain their required exact
foreground snapshot; Add registration still requires successful publication.
Directional cancellation lets the parent retire the worker without allowing a
replaced optional worker to cancel its parent Git command. Quit continues to own
drainage rather than treating a usable workspace as completed background work.
The [grouped checkpoint](qa/finder-readiness-publication-2026-11-03.json) passes
69 focused Core checks, the Debug build and all eight native case/engine pairs.
The actual held-store case retains usable workspace/Commit controls; queued
replacement and an uninterruptible injected writer remain owned through real
drainage, without late notifications. Existing monitor, cancellation and scope
cases also pass. This is behavioral isolation, not a matched encoding speedup or
signed large-cache latency result; those physical acceptance limits remain open.

Build51 itself contains neither continuation. Its Classic Commit read was ready
at the first successful 4.95-second native observation; action/observation overhead and a
recently created filesystem cache limit that measurement. No cold Finder result
or universal startup guarantee follows from it.

The subsequent [signed build52 check](qa/signed-consolidation-build52-2026-11-03.json)
uses the same private repository with unchanged HEAD/index/status and an existing
106.6 MB warm archive. Workspace commands and both changed rows are ready at the
first 1.225s observation, while the footer separately reports Finder publication
in progress. Commit is then ready at the first successful 5.569s observation;
before normal Quit the workspace reports that publication completed. The app's
owned windows close and its main executable is independently absent. This proves
usable foreground state during that real publication workload. It is not a
matched encoding benchmark, an isolated Commit speedup, a cold-disk guarantee or
physical Finder grant/badge/cold-command proof. Test app preferences/repository
records are restored or removed; optional historical warm metadata may remain.

## Native large-checkout timing — November 3, 2026

The [native timing checkpoint](qa/commit-native-scale-2026-11-03.json) uses a
private local checkout of the reported Ladybird repository with 34,303 tracked
paths. Classic and staging modes run with both Git engines, first clean and then
with one private tracked-file edit. Each new receiver measures controller
construction, actual native table/header readiness and one owned refresh.

The first system-Git Classic load took **10.56 seconds**. The other seven initial
loads took **2.23–2.39 seconds**; all refreshes took **1.65–1.77 seconds**. Controller
construction itself took 0.13–0.19 seconds. All eight cases retained private
HEAD/index and exact row counts, closed their owners and drained their work.
The original checkout's HEAD/index were unchanged and the private copy was removed.

The first receiver's existing phase trace reaches identity readiness at 0.19
seconds, settings/change-data readiness at 10.02, and accepted rows at 10.32.
The interval includes preferences and captured Git reads; individual command cost
and the slow first-load cause are not yet isolated. The first-load gate stays
open. Faster later samples do not establish a product speedup or erase this result.

Filesystem caches were not controlled. Project hooks/providers were rejected and
private configuration excluded user global settings. This measures the hidden
Debug native dialog, rather than full cold Finder launch, signed sandbox IPC or
the installed application. No additional app/Core build or full suite ran.

## First-read diagnosis — November 3, 2026

The [focused diagnosis](qa/commit-first-read-diagnosis-2026-11-03.json) reproduced
the slow hidden-native first load and isolated an 8.84-second Git status child.
A later Trace2 observation places most of its slower status interval in index
refresh, with no content scans. Direct fresh-checkout status took 0.59 seconds;
forcing TurtleGit's C locale still took only 0.66 seconds. No locale or native
layout rewrite is justified by these results.

A scoped user-initiated activity control reduced the observed native first load
to 3.72 seconds, but the separate checkout also had different index-stat counts.
This is a scheduling hypothesis, not a proven App Nap cause or production speedup.
The hidden probe bypasses application-main Git permission preparation. Current
signed application/Finder delivery must be measured before changing shipping
performance policy. The earlier 10.56-second sample and first-load gate remain.

## Accepted optional lookup feedback — November 4–5, 2026

Visible LFS lock lookup remains optional: fresh file rows can be accepted while
ownership stays unknown. Its warning now belongs to that accepted snapshot,
alongside independently identified message-seed warnings. The existing fixed-height
status area keeps the warning after modal acknowledgement, with full details
available, and uses warning coloring. This adds no Git query or periodic refresh.
Pending, failed and cancelled reads retain the accepted warning. A healthy accepted
read or hiding/resetting the lock column retires only its own notice and ownership;
unrelated action errors and template warnings remain separate.

The [grouped record](qa/commit-file-actions-feedback-2026-11-04.json) passes actual
mounted Commit table/header identity and internal geometry checks, complete refresh
and list-position workflows with both Git engines, plus connected menus/regex
consumers. The initial assertion compared an invisible parent's screen origin;
diagnostics proved unchanged internal controls while AppKit repositioned that
parent for its alert. The repaired assertion retains exact internal geometry and
window size. Physical screen placement and complete hosted acceptance remain open.

## Initial load and repeated row projection

Ordinary whole-project Commit uses the captured porcelain status to skip
versioned diff scans when only unversioned paths appear. A staged-only or
unstaged-only list also skips the empty side's scan. The working comparison
still calculates statistics for visible tracked changes. Scoped reads, Amend,
conflicts and ongoing merge, cherry-pick or revert keep their full comparison
reads. Each refresh reads Git again, and the Commit action still runs its own
preflight.

When status reports a bounded set of plain modifications, the follow-up diffs
use those exact paths. Structural changes such as additions, deletions and
renames keep the full comparison so matching can look across file names.
On the private Ladybird checkout, five paired Git runs for one modified file
returned identical raw and line-count bytes. The median working comparison
fell from 0.77 to 0.04 seconds, and the median unstaged comparison fell from
0.80 to 0.04 seconds. The initial whole-tree status scan remained variable
and took up to 9.18 seconds in those runs.

The dialog holds a user-initiated activity while loading changes and releases it
when the read finishes or drains after cancellation. Both layouts reuse the
accepted visible file projection while you type or select rows. File changes,
scope and unversioned filters invalidate the projection. Staging refresh
invalidates the staged and unstaged split.

The final Debug measurement used a private Ladybird checkout with 47,961
tracked files. Each row is the median of three new dialog openings and their
subsequent refreshes.

| Checkout state | Classic open / refresh | Git GUI staging open / refresh |
| --- | ---: | ---: |
| Clean | 1.63 s / 1.09 s | 1.61 s / 0.89 s |
| One modified file | 1.64 s / 1.07 s | 1.72 s / 1.93 s |
| One modified file in a selected folder | 1.05 s / 0.69 s | 1.15 s / 0.43 s |

Window construction took 0.16–0.21 seconds. The slowest final opening took
5.89 seconds and the slowest refresh took 5.77 seconds. These timings include
the native file list and headers once the window opens in the offscreen harness.
Classic used Apple Git and staging used bundled Git. Filesystem caches were
uncontrolled. Finder launch and signed sandbox behavior were outside the
measurement. HEAD and index bytes stayed unchanged and all receivers exited.

## Show the initial file list before preparation completes

On the first open, Classic and Git GUI staging can show read-only rows from the
current Git scan while statistics and the Commit form are prepared. Whole-project
reads can show the status immediately. Scoped, Amend and operation reads wait for
the projected paths, including staged files outside the selected folder. The
dialog enables file actions and checkboxes when the complete read is accepted.
An initial error clears preliminary rows. Refresh keeps the previous accepted list
visible until its replacement is ready.

## Build 72 source: time to the first changed row

This offscreen native measurement used a fresh private Ladybird checkout with
47,961 tracked files and one modified file. The receiver used the Build 72 app
sources and existing Debug objects. Timings start at window construction after
fixture safety preflight. The first changed row includes native table layout and
header readiness. Every sample showed the real row while write actions were
still disabled.

| Layout and Git | First changed row | File actions ready | Refresh ready |
| --- | ---: | ---: | ---: |
| Classic, Apple Git, first sample | 4.97 s | 5.53 s | 1.32 s |
| Git GUI, Apple Git | 1.66 s | 2.20 s | 1.45 s |
| Git GUI, bundled Git | 1.57 s | 2.05 s | 1.51 s |
| Classic, bundled Git | 1.69 s | 2.26 s | 1.51 s |

The first sample spent 4.43 seconds between identity readiness and publication of
the preview from the Git status path. In the later samples that interval was
1.12–1.22 seconds. The preview reached the table 0.48–0.58 seconds before full
action readiness. This separates initial repository scanning and form preparation
from the table’s window construction and layout.

These are consecutive runs on one fixture with uncontrolled filesystem caches.
They do not rank the two layouts or Git executables. Signed Finder startup
remains a separate observation. HEAD and index checksums were preserved in the
original and private repositories, and all four test receivers exited.

## Multiple selected files and directories

When started for several disjoint selected paths, Classic and Git GUI Commit
can collect ordinary status, working and unstaged display data in one Git
invocation per read. The results are returned in selection order, with
untracked paths included and the global staged inventory handled as before.
Path names remain literal and the read is still cancellable and read-only.

A combined result containing a structural action or an unrecognized path uses
the existing separate source queries. The same applies to overlapping selections,
Amend, active repository operations and an unborn branch. This preserves
per-selection rename and copy detection and commit action preflight.

On a private Ladybird checkout with 24 selected modified files, the three
affected Git commands took about 1.22 seconds as separate queries and
0.08 seconds in direct combined-query samples. This comparison measures those
Git invocations and excludes the rest of Commit dialog startup.

The grouped Core check passed 42 tests. The new cases compare the exact
status and comparison rows with separate literal invocations, including a
directory, an untracked file, a staged file outside the selection, a cross-scope
rename and overlapping paths. In a separate offscreen native run on the same
size of checkout, the 24 selected rows and their controls were ready in
1.65 seconds for Classic with Apple Git and 1.25 seconds for staging with bundled
Git. Refresh took 0.63 and 0.61 seconds respectively. There was one sample per
pair. HEAD and index checksums were preserved, and both test windows and
processes closed.
