#!/usr/bin/env python3
"""Build a verified, unsigned local .pkg around an Apple Development-signed app."""
import argparse
import ctypes
from datetime import datetime, timezone
from html import escape
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import stat
import subprocess
import tarfile
import tempfile
from xml.etree import ElementTree

from bundle_architectures import audit_application_architectures
from distribution_archive import file_inventory
from distribution_identity import application_identity
from distribution_provenance import digest_file

BUNDLE = "org.turtlegit.macos"
APP_NAME = "TurtleGit for Mac.app"
PACKAGE_ID = BUNDLE + ".installer"
COMPONENT = "TurtleGitApplication.pkg"
SOURCE_PREFIX = "TurtleGit-for-Mac-source"
GUIDE = "https://jfk-solutions.github.io/turtle-git-mac/manual/GETTING-STARTED.html#enable-finder-after-installation"


def run(*arguments):
    return subprocess.run(arguments, check=True, capture_output=True, text=True)


def inventory(root):
    modes = {path.relative_to(root).as_posix(): stat.S_IMODE(path.lstat().st_mode)
             for path in [root, *root.rglob("*")] if path.is_symlink() or path.is_dir()}
    return modes, file_inventory(root)


def publish_package(staged, output):
    system = ctypes.CDLL("/usr/lib/libSystem.B.dylib", use_errno=True)
    rename = system.renamex_np
    rename.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_uint]
    rename.restype = ctypes.c_int
    rename_exclusive = 4  # RENAME_EXCL
    if rename(os.fsencode(staged), os.fsencode(output), rename_exclusive):
        error = ctypes.get_errno()
        raise OSError(error, os.strerror(error), str(output))


def verify_app_seal(app):
    run("/usr/bin/codesign", "--verify", "--deep", "--strict", app)


def verify_local_signatures(app):
    teams = set()
    for peer in (app, app / "Contents/PlugIns/TurtleGitFinder.appex",
                 app / "Contents/Library/LaunchServices/TurtleGitCache.app"):
        signature = run("/usr/bin/codesign", "-dv", "--verbose=4", peer).stderr.splitlines()
        team = next((line.removeprefix("TeamIdentifier=") for line in signature
                     if line.startswith("TeamIdentifier=")), "")
        if not re.fullmatch(r"[A-Z0-9]{10}", team) or not any(
                line.startswith("Authority=Apple Development:") for line in signature):
            raise ValueError(f"{peer.name} needs an Apple Development signature.")
        rights = plistlib.loads(run("/usr/bin/codesign", "-d", "--entitlements", ":-", peer).stdout.encode())
        if rights.get("com.apple.security.app-sandbox") is not True or rights.get(
                "com.apple.security.application-groups") != [f"{team}.{BUNDLE}"]:
            raise ValueError(f"{peer.name} has an unexpected sandbox or Finder App Group.")
        teams.add(team)
    if len(teams) != 1:
        raise ValueError("The app, Finder extension and cache service must use the same signing team.")
    return teams.pop()


def verify_source_archive(archive, commit, app):
    with tarfile.open(archive, "r:gz") as source:
        if source.pax_headers.get("comment") != commit:
            raise ValueError("The archive commit differs from the requested source commit.")
        members = source.getmembers()
        names = {member.name for member in members}
        if len(names) != len(members) or any(
                Path(name).is_absolute() or ".." in Path(name).parts or
                name.partition("/")[0] != SOURCE_PREFIX for name in names):
            raise ValueError("The source archive contains invalid member paths.")
        for name in ("LICENSE", "NOTICE"):
            member = source.getmember(f"{SOURCE_PREFIX}/{name}")
            if not member.isfile() or member.size > 2**20:
                raise ValueError(f"The source archive has an invalid {name}.")
            with source.extractfile(member) as content:
                if content.read() != (app / "Contents/Resources" / name).read_bytes():
                    raise ValueError(f"The signed application and source archive differ in {name}.")


def write_installer_pages(folder, version, build, minimum, archive):
    german = folder / "de.lproj"
    german.mkdir(parents=True)
    for locale, welcome, conclusion in (
        (folder, f"""<h1>TurtleGit for Mac {escape(version)} ({escape(build)})</h1>
<p>Installs TurtleGit for Mac in Applications. Close TurtleGit before updating.</p>
<p>Local testing requires macOS {escape(minimum)} or later.</p>
<p>The matching source is provided in <code>{escape(archive)}</code>.</p>""",
         f"""<h1>Enable Finder integration</h1>
<ol>
<li>Open <b>TurtleGit for Mac</b> from Applications.</li>
<li>In the first-start wizard choose <b>Manage Finder Extension…</b>.
You can also find it under <b>Settings → Icon Overlays</b>.</li>
<li>Enable <b>TurtleGit for Mac</b> for Finder in macOS Settings.</li>
<li>In Finder, right-click a repository and choose <b>TurtleGit → Add to TurtleGit…</b>.
Allow access if asked.</li>
</ol>
<p><a href="{GUIDE}">Illustrated Finder setup guide</a></p>"""),
        (german, f"""<h1>TurtleGit for Mac {escape(version)} ({escape(build)})</h1>
<p>Installiert TurtleGit for Mac im Ordner „Programme“. Beende TurtleGit vor dem Update.</p>
<p>Für lokale Tests ab macOS {escape(minimum)}.</p>
<p>Das Archiv <code>{escape(archive)}</code> enthält den zugehörigen Quellcode.</p>""",
         f"""<h1>Finder-Erweiterung aktivieren</h1>
<ol>
<li>Öffne <b>TurtleGit for Mac</b> im Ordner „Programme“.</li>
<li>Wähle im Einrichtungsassistenten <b>Manage Finder Extension…</b>.
Du findest die Schaltfläche auch in den Einstellungen unter <b>Überlagerte Symbole</b>.</li>
<li>Aktiviere <b>TurtleGit for Mac</b> für den Finder in den macOS-Systemeinstellungen.</li>
<li>Klicke im Finder mit der rechten Maustaste auf ein Repository und wähle
<b>TurtleGit → Add to TurtleGit…</b>. Erlaube den Zugriff, falls macOS danach fragt.</li>
</ol>
<p><a href="{GUIDE}">Finder-Anleitung mit Bildern</a></p>"""),
    ):
        for name, body in (("Welcome", welcome), ("Conclusion", conclusion)):
            page = '<!doctype html><html><head><meta charset="utf-8"></head><body>' + body + "</body></html>\n"
            (locale / (name + ".html")).write_text(page, encoding="utf-8")


def write_distribution(path, minimum):
    path.write_text(f"""<?xml version="1.0" encoding="UTF-8"?>
<installer-gui-script minSpecVersion="2">
  <title>TurtleGit for Mac</title>
  <options customize="never" require-scripts="false" hostArchitectures="arm64,x86_64"/>
  <domains enable_anywhere="false" enable_currentUserHome="false" enable_localSystem="true"/>
  <volume-check script="true"><allowed-os-versions><os-version min="{minimum}"/></allowed-os-versions></volume-check>
  <welcome file="Welcome.html" mime-type="text/html"/>
  <conclusion file="Conclusion.html" mime-type="text/html"/>
  <choices-outline><line choice="application"/></choices-outline>
  <choice id="application" title="TurtleGit for Mac" visible="false" selected="true">
    <pkg-ref id="{PACKAGE_ID}"/>
  </choice>
  <pkg-ref id="{PACKAGE_ID}">{COMPONENT}</pkg-ref>
  <pkg-ref id="{PACKAGE_ID}"><must-close><app id="{BUNDLE}"/></must-close></pkg-ref>
</installer-gui-script>
""", encoding="utf-8")


def check_package(package, work, expected, build):
    expanded = work / "expanded"
    run("/usr/sbin/pkgutil", "--expand-full", package, expanded)
    metadata = ElementTree.parse(expanded / COMPONENT / "PackageInfo").getroot()
    if (metadata.get("identifier"), metadata.get("version"), metadata.get("install-location")) != (
            PACKAGE_ID, build, "/Applications") or metadata.find("scripts") is not None:
        raise ValueError("Unexpected installer component or install script.")
    payload = expanded / COMPONENT / "Payload"
    app = payload / APP_NAME
    if list(payload.iterdir()) != [app] or inventory(app) != expected:
        raise ValueError("Expanding the installer changed the app or included another payload.")
    verify_app_seal(app)
    distribution = ElementTree.parse(expanded / "Distribution").getroot()
    if (distribution.find("conclusion").get("file") != "Conclusion.html" or
            distribution.find(".//must-close/app").get("id") != BUNDLE):
        raise ValueError("The Finder setup page or the application close requirement is missing.")
    for locale in ("", "de.lproj"):
        page = expanded / "Resources" / locale / "Conclusion.html"
        if GUIDE not in page.read_text(encoding="utf-8"):
            raise ValueError("An installer localization is missing the Finder setup link.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app", type=Path, required=True, help="Signed, universal TurtleGit application.")
    parser.add_argument("--source-archive", type=Path, required=True, help="Matching Git source tar.gz.")
    parser.add_argument("--source-commit", required=True, help="Full Git commit of the signed candidate.")
    parser.add_argument("--output", type=Path, required=True, help="New directory for package, source and checksums.")
    args = parser.parse_args()
    app = args.app.resolve(strict=True)
    archive = args.source_archive.resolve(strict=True)
    output = args.output.absolute()
    if output.exists() or output.is_symlink() or output.resolve().is_relative_to(app):
        parser.error("Choose a new output directory outside the application bundle.")
    if not re.fullmatch(r"[0-9a-f]{40}", args.source_commit):
        parser.error("Use a full Git commit SHA.")
    verify_app_seal(app)
    identity = application_identity(app)
    version, build = identity["marketing_version"], identity["build_number"]
    minimum = plistlib.loads((app / "Contents/Info.plist").read_bytes())["LSMinimumSystemVersion"]
    if identity["bundle_identifier"] != BUNDLE or any(
            not re.fullmatch(r"[0-9]+(?:\.[0-9]+){0,2}", value) for value in (version, minimum)):
        parser.error("Unexpected TurtleGit version, bundle identifier or macOS requirement.")
    team = verify_local_signatures(app)
    architectures = audit_application_architectures(app)
    verify_source_archive(archive, args.source_commit, app)
    source_hash = digest_file(archive)
    expected = inventory(app)
    archive_name = f"{SOURCE_PREFIX}-{args.source_commit}.tar.gz"
    name = f"TurtleGit-for-Mac-{version}-build{build}.pkg"
    output.parent.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory(prefix=".turtlegit-installer-", dir=output.parent) as temp:
        work = Path(temp)
        result = work / "result"
        payload = work / "staging"
        result.mkdir()
        payload.mkdir()
        run("/usr/bin/ditto", app, payload / APP_NAME)
        spec = work / "components.plist"
        run("/usr/bin/pkgbuild", "--analyze", "--root", payload, spec)
        components = plistlib.loads(spec.read_bytes())
        if len(components) != 1 or components[0]["RootRelativeBundlePath"] != APP_NAME:
            raise ValueError("Expected exactly one top-level application bundle.")
        components[0].update(BundleIsRelocatable=False, BundleIsVersionChecked=True,
                             BundleHasStrictIdentifier=True, BundleOverwriteAction="upgrade")
        spec.write_bytes(plistlib.dumps(components))
        run("/usr/bin/pkgbuild", "--root", payload, "--component-plist", spec,
            "--identifier", PACKAGE_ID, "--version", build, "--install-location", "/Applications",
            "--ownership", "recommended", work / COMPONENT)
        resources = work / "resources"
        write_installer_pages(resources, version, build, minimum, archive_name)
        distribution = work / "Distribution.xml"
        write_distribution(distribution, minimum)
        package = result / name
        run("/usr/bin/productbuild", "--distribution", distribution, "--package-path", work,
            "--resources", resources, package)
        check_package(package, work, expected, build)
        shutil.copyfile(archive, result / archive_name)
        if digest_file(result / archive_name) != source_hash:
            raise ValueError("Source archive changed during packaging.")
        receipt = {
            "verified_utc": datetime.now(timezone.utc).isoformat(),
            "identity": identity,
            "app_signature": f"Apple Development, team {team}",
            "installer_signature": "unsigned local installer",
            "source_commit": args.source_commit,
            "source_archive": {"name": archive_name, "sha256": source_hash},
            "package": name,
            "sha256": digest_file(package),
            "architectures": architectures,
            "install_location": "/Applications",
            "requires_macos": minimum,
            "installer_conclusion_languages": ["en", "de"],
            "roundtrip_strict_signature_and_complete_inventory": True,
        }
        (result / "manifest.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
        (result / "SHA256SUMS").write_text("".join(
            f"{digest_file(result / filename)}  {filename}\n" for filename in (name, archive_name, "manifest.json")
        ), encoding="utf-8")
        publish_package(result, output)
    print(output / name)


if __name__ == "__main__":
    main()
