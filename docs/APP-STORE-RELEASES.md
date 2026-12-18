# Mac App Store release history

Record each uploaded App Store build with an annotated Git tag named
`app-store/v<version>-build.<build>`. Use the marketing version and build number
from the archived app and the commit used to build it. Include the version and
build number in the annotation and push the tag to the canonical repository.
If review requires a replacement build, create a new tag for that build.

When a version is released, create the annotated `app-store/v<version>` tag at
its shipped build's commit. For each update, review the changes from the previous
released version tag to the build being submitted. For example, an update from
1.0 to 1.1 at build 82 would use:

```sh
git log --oneline app-store/v1.0..app-store/v1.1-build.82
git diff --stat app-store/v1.0 app-store/v1.1-build.82
```

Write the user-visible changes below in English (U.S.) and German. Use those
notes in both App Store Connect **What's New in This Version** fields before
submitting the update. If a replacement build changes user-visible behavior,
update the notes and the build reference before resubmitting.

## Version 1.0

The first App Store upload accepted for processing was build 77 on 2 December
2026. Its source is tagged [`app-store/v1.0-build.77`](https://github.com/jfk-solutions/turtle-git-mac/tree/app-store/v1.0-build.77)
at `f6f9c8ca62055bf43847979ce8fca47f0cadd7ca`. This entry records the baseline
for future updates. Apple rejected the build with ITMS-91061 for the Serf
library used by Git SVN. The replacement packages the pinned Apache Serf and
statically linked OpenSSL for each architecture as a signed macOS framework
with a [privacy manifest](../Configuration/Serf-PrivacyInfo.xcprivacy). The
manifest covers file metadata for the app's local files and user-selected
files. The transport sends repository data only to the server selected by the
user. The release packaging audits the manifest, framework signature and
relocated runtime dependencies before export.

App Store Connect accepted the replacement upload on 17 December 2026 as
[build 78](https://github.com/jfk-solutions/turtle-git-mac/tree/app-store/v1.0-build.78).
It uses the original version 1.0 code with the packaging correction described
above. The tagged source is the exact build source.

Apple flagged a private Darwin symbol in build 78 and requested details on
incoming connections. [Build 79](https://github.com/jfk-solutions/turtle-git-mac/tree/app-store/v1.0-build.79)
uses OpenSSH's portable program name fallback in all five SSH tools on Intel
and Apple Silicon. The runtime validator rejects binaries containing
`___progname`. The user-facing features and release notes are unchanged.

The server entitlement supports the **Daemon** sidebar action. For review,
open the supplied sample repository on a trusted network, choose **Daemon**
and confirm the warning. Run `git ls-remote git://127.0.0.1/` on the same Mac,
then choose **Cancel** and confirm. The server accepts connections on TCP
port 9418 without authentication or encryption while active. Use only
non-sensitive test data.

### English (U.S.)

Initial Mac App Store version of TurtleGit for Mac. Browse Git history with a
commit graph, prepare commits with the classic dialog or staging view, and compare
and merge text files in native macOS windows. Enable the Finder extension to see
Git status badges and open repository commands from Finder.

### Deutsch

Erste Mac-App-Store-Version von TurtleGit für Mac. Sieh dir den Git-Verlauf im
Commit-Graphen an, bereite Commits im klassischen Dialog oder in der Staging-Ansicht
vor und vergleiche oder führe Textdateien in nativen macOS-Fenstern zusammen. Mit
der Finder-Erweiterung siehst du Git-Statussymbole und öffnest Repository-Befehle
im Finder.
