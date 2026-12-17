# Local macOS installer

Create a macOS Installer `.pkg` from an existing immutable signed local candidate:

```sh
python3 scripts/build-local-installer.py \
  --candidate build/local-testing/TurtleGit-for-Mac-0.1.0-build56-signed \
  --output build/local-testing/TurtleGit-for-Mac-0.1.0-build56-installer
```

The output contains the installer, exact source companion, candidate manifest,
installer receipt, license notices, installation notes and SHA-256 checksums.
Existing output directories are never overwritten. The candidate's recorded
bundle inventory and source archive hash must match before packaging. The script
preserves the signed app rather than rebuilding uncommitted workspace changes.

Open the `.pkg` to install into `/Applications/TurtleGit for Mac.app`. Quit the
app first. Installer requires administrator authorization and upgrades an older
copy at that exact location. Relocation is disabled, and bundle version checking
is enabled. The payload contains only the application; repository files and
preferences are outside it. No install scripts launch the app, change login items
or activate Finder integration. Approve the Finder extension separately through
System Settings when needed.

The package requires macOS 13 or newer and supports Apple Silicon and Intel.
The app retains its Apple Development signature. The installer itself is unsigned
and unnotarized, intended for local testing, and macOS may require approval.
It is not a public Developer ID release or an App Store export.

Verification expands the finished product without installing it and compares
every application file's bytes, modes and symlink targets with the candidate
manifest. Deep strict code signature checks run before packaging and on the
extracted payload. This verifies packaging integrity; actual installation,
Installer UI, physical Finder integration and full port acceptance remain open.
There is no need to rebuild the app or rerun the Core suite to wrap this unchanged
candidate. Keep the source companion and license notices with any shared copy.

## Build 56 packaging check — November 25, 2026

The local installer was created at
`build/local-testing/TurtleGit-for-Mac-0.1.0-build56-installer/` from the existing
signed build56 candidate. Candidate/source checks, product expansion, exact
payload inventory comparison and both deep strict signature checks passed.
The first attempt stopped before package assembly because macOS Python 3.9 lacks
`hashlib.file_digest`; the script now uses streaming SHA-256 compatible with that
Python. The repaired packaging run passed. No application rebuild, Core tests,
installation or GUI/Finder acceptance was performed for this packaging change.
