# CI runtime reuse

## Native application preparation

Every macOS validation lane still builds the Debug Xcode app and the embedded
Finder extension. The readiness step checks that the Xcode app executable is
present before any native consumers run. Lanes that run only native or bundled
product fixtures reuse that app and its testable framework.

The extra `swift build --product TurtleGitMac` runs in Core, Commit/repository,
Replay/transport and Distribution. This preserves the SwiftPM product build and
the editor executable used by the existing unbundled Commit and replay fixtures.
Editors, History/references, Settings/Finder and Images/documents no longer
compile that second product. All original native and Core test commands retain
their lane, readiness and failure-collection conditions. In the previous
[hosted run](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46692867571),
the removed preparation took about 31 runner minutes across Editors,
History/references and Settings/Finder. Images/documents was still queued at
measurement.

The workflow contract executes the actual readiness shell across all eight
lanes and checks unusable app executables, unknown lanes and SwiftPM
build failure propagation. Hosted timing and full acceptance still require the
updated workflow to run on GitHub.

The reference runner defaults to six cases per Swift compiler group. The
workflow keeps the original runner invocation recorded in the immutable step
inventory. The default-plan contract reads the runner's actual CLI output and
checks the complete run order, compile-only inventory and helper dependencies.

Locally, all 59 workflow contracts and 18 reference grouping contracts passed.
In the same batch, four representative native cases passed with the SwiftPM
app executable temporarily absent: the two- and three-way comparison editor,
Log source commands, Settings scope handoff and native image toolbar. The
original SwiftPM executable was restored after the checks.

The macOS workflow now restores exact prepared runtime packages for Git/LFS/SVN,
OpenSSH, EditorConfig, IssueRegex and MergeDiff. Existing graph and ARM SVN
component caching remains in place. This removes unchanged dependency compilation
from subsequent port batches; it does not skip the full Core suite, native
receivers, embedding/signing checks, real SVN workflows or deployment audits.

`Configuration/CIRuntimeCaches.json` declares each package, its complete builder/
reconstruction inputs and its validator. `scripts/ci-runtime-cache-key.py` hashes
those bytes, the selected recipe, its own implementation, runner architecture and
the recorded compiler/Xcode/SDK/CMake fingerprint. Missing inputs fail rather than
producing an empty dependency hash. Ordinary native Swift edits do not invalidate
unchanged helper builds.

Git's key also hashes the transferred ARM-job SVN component manifest, whose
inventory covers the built component files. MergeDiff's key hashes the installed
SVN manifest and the actual APR/Subversion headers its builder consumes. Changed
transitive binaries/toolchains therefore cannot reuse an unrelated package merely
because the top-level C adapter stayed unchanged.

Each workflow group uses exact restore → build on miss → unconditional validate
→ save on miss. There are no prefix/partial restore keys. Prepared packages include
their source archives, licenses and reconstruction scripts; cache paths do not
include installed apps, signing credentials, test repositories or user preferences.
The cache holds raw helpers; downstream app embedding and signing still run.

Explicit save runs before the long application checks, so a successfully built and
validated runtime can be reused even if a later app test fails. This follows
GitHub's [separate restore/save actions](https://github.com/actions/cache/blob/main/restore/README.md).
A cache miss builds normally. A restored package that fails validation is not used.
Keys are content-addressed; cache availability/eviction is an optimization, not
proof of application correctness.

## Evidence

Five focused contract tests passed: stable keys; toolchain/runner changes; every
declared input's dependent-key invalidation; missing transitive manifest/header
refusal; unchanged helpers across native app edits; and workflow ordering, exact
paths and unconditional validation. Both workflow jobs also parsed as YAML.

All five actual local prepared runtime validators passed as one grouped audit,
including architecture/deployment/linkage and source/license provenance. Git/LFS
local workflows, OpenSSH private-agent loading/removal, EditorConfig inherited
rules and IssueRegex offsets/extraction also ran. MergeDiff's validator audits
its adapter; the Git/SVN audit covers the shared dynamic libraries.
No app window was launched and no runtime was rebuilt during this audit.
See [the validation record](qa/ci-runtime-caches-2026-10-12.json).

Actual hosted restore/save hits, total CI timing improvements and full hosted
workflow success remain unverified until new runs exercise this workflow. Signed
Finder/App Store and complete application parity remain separate open gates.

## Pinned source download recovery — 2026-10-13

Git, git-svn, OpenSSH/OpenSSL, EditorConfig/PCRE2, OGDF/license and Lexilla
builders share `scripts/pinned_download.py`. Downloads use unique temporary
files and publish them only after validating the configured checksum. Cached
archives are also checked and are never silently replaced after corruption.

The default limit is three attempts, with a 30-second network timeout and short
backoff. DNS/network/timeouts, truncated bodies and selected transient HTTP
statuses retry. Permanent HTTP errors and checksum mismatches stop immediately.
This does not weaken TLS or change pins. Interrupted downloads leave no archive
and remove their temporary file.

The shared module is included in each affected reconstruction kit and cache
recipe. Four download recovery tests and five cache invalidation checks passed;
all six builder sources compile and declare the reconstruction dependency. The
full native toolchains were not rebuilt for this Python-only change. Current
hosted network and complete reconstruction acceptance remain separate.

## Historical source recovery — November 22, 2026

The f2c4 and 369beb01 SVN producers failed with HTTP 404 during source fetching,
before app validation. The latter trace is retained in the
[recovery record](qa/runtime-source-recovery-2026-11-22.json). Its URL was omitted;
current probes identify APR-util's old rolling URL as missing, so that specific
input attribution remains an inference. Four Apache source/checksum locations
now use official historical archives. Versions and digests are unchanged.

The reconstruction entry now names each source and cached-file error, retaining
the underlying HTTP/checksum cause. Its `--fetch-only` mode validates all eight
inputs without extraction, toolchain probes, compilation or output replacement.
Eight downloader/entry tests and six cache tests passed; independent remote
archive downloads and actual fetch-only receipts retain every original digest.
Existing hosted downloader checks include the new entry cases. Cache keys still
include the full pin/recipe bytes, so this change cannot silently reuse a previous
runtime package. No app or native runtime was rebuilt for this Python-only batch.
Corrected-source hosted compilation and complete app validation remain open.

## Collect independent native failures — 2026-11-03

After the runtime, Debug app and SwiftPM editor preparation succeed, independent
native checks continue even when an earlier check in their lane fails. Explicit
`!cancelled()` conditions override GitHub's implicit success condition while
stopping new checks after cancellation. See GitHub's
[status check documentation](https://docs.github.com/en/actions/reference/workflows-and-actions/expressions#status-check-functions).
Failed checks still fail their lane and the required aggregate status; no check
uses `continue-on-error`. Core keeps its existing execution policy.

Consumers of the universal Store candidate additionally require its successful
build. Cross-version replay checks also require their older Git runtime build.
The immutable pre-split inventory still verifies every command, environment,
action, argument and ordering; the reviewed scheduling exceptions cannot excuse
a missing or altered check. Eight lanes, four concurrent jobs and existing
timeouts remain unchanged.

Thirty focused workflow contract tests and the immutable-baseline check passed.
An independent producer-dependency assertion was then strengthened and passed its
focused recheck. No application build, Core suite or native receiver ran for this
workflow-only batch. See the [validation record](qa/ci-native-failure-collection-2026-11-03.json).

Hosted acceptance of these new conditions remains pending. A grouped command can
still stop at its first internal failure, and a lane can reach its existing
timeout; this collects more independent failures rather than guaranteeing an
exhaustive report or application parity.

## Synchronization held-process handoff

The [Build 70 transport job](https://github.com/jfk-solutions/turtle-git-mac/actions/runs/46692867571/job/142809409042)
failed at step 401 in the Apple Git Sync Stash fixture. The assertion at
`synchronization-native-2026-10-11.swift:1333` could read an empty PID marker
after the shell created it and before it wrote the PID. The bundled Git pass
finished all phases in the same job.

The fixture now publishes a complete PID record by an atomic same-directory
rename. Its waits require a valid PID and, for the affected child checks, the
expected sheet or progress controller. The same handoff is used for held
Fetch, Compare Tags, Push, Submodule, branch-picker and Remote settings
processes. Failure cleanup can identify the exact additional private wrappers
by script path and command arguments. The command, sheet, late-result and
process-drain assertions remain in place.

One complete patched native Sync pass on Apple Git and one patched Stash pass
on bundled Git succeeded locally. Both receivers and their owned helpers exited.
