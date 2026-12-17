#!/usr/bin/env python3
"""Wrap an immutable signed local candidate in an unsigned macOS Installer package."""
import argparse
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET

from distribution_archive import file_inventory


def run(*args):
    subprocess.run([str(arg) for arg in args], check=True)


def digest(path):
    value = hashlib.sha256()
    with path.open('rb') as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b''):
            value.update(chunk)
    return value.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--candidate', required=True, type=Path,
                        help='Signed local package directory containing manifest.json.')
    parser.add_argument('--output', required=True, type=Path,
                        help='Fresh output directory; existing artifacts are never replaced.')
    args = parser.parse_args()
    candidate = args.candidate.resolve(strict=True)
    output = args.output.absolute()
    if output.exists() or output.is_symlink():
        raise SystemExit('Choose a fresh output directory.')
    manifest = json.loads((candidate / 'manifest.json').read_text())
    if manifest.get('kind') != 'TurtleGitSignedLocalCandidatePackage':
        raise SystemExit('Expected a signed local candidate manifest.')
    app_name = manifest['app']
    if Path(app_name).name != app_name or not app_name.endswith('.app'):
        raise SystemExit('Invalid candidate application name.')
    app = candidate / app_name
    info = plistlib.loads((app / 'Contents/Info.plist').read_bytes())
    version, build = info['CFBundleShortVersionString'], info['CFBundleVersion']
    if (version, build) != (manifest['version'], manifest['build']):
        raise SystemExit('Candidate identity differs from its manifest.')
    if not re.fullmatch(r'\d+(?:\.\d+)*', version) or not re.fullmatch(r'\d+', build):
        raise SystemExit('Expected numeric version/build.')
    expected = manifest['bundle_files']
    if file_inventory(app) != expected:
        raise SystemExit('Candidate bundle differs from its sealed inventory.')
    run('/usr/bin/codesign', '--verify', '--deep', '--strict', app)
    source_record = manifest['source_archive']
    source = candidate / source_record['name']
    if source.parent != candidate or digest(source) != source_record['sha256']:
        raise SystemExit('Matching source companion missing or changed.')
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.turtlegit-installer-', dir=output.parent) as temporary:
        work = Path(temporary)
        result = work / 'result'
        result.mkdir()
        root = work / 'root'
        root.mkdir()
        run('/usr/bin/ditto', app, root / app_name)
        components = work / 'components.plist'
        run('/usr/bin/pkgbuild', '--analyze', '--root', root, components)
        entries = plistlib.loads(components.read_bytes())
        if len(entries) != 1 or entries[0]['RootRelativeBundlePath'] != app_name:
            raise SystemExit('Expected exactly one top-level application.')
        entries[0].update(BundleIsRelocatable=False, BundleIsVersionChecked=True,
                          BundleOverwriteAction='upgrade', BundleHasStrictIdentifier=True)
        components.write_bytes(plistlib.dumps(entries))
        identifier = info['CFBundleIdentifier'] + '.local-installer'
        component = work / 'application.pkg'
        run('/usr/bin/pkgbuild', '--root', root, '--component-plist', components,
            '--install-location', '/Applications', '--identifier', identifier,
            '--version', version + '.' + build, '--ownership', 'recommended', component)
        resources = work / 'resources'
        resources.mkdir()
        welcome = (
            f'TurtleGit for Mac {version} (build {build}) — local testing\n\n'
            f'Installs /Applications/{app_name}. Quit TurtleGit before continuing. '
            'An older copy at that location will be replaced. Repository files and '
            'preferences are not part of the installer payload.\n\n'
            'The app is Apple Development signed. This installer is unsigned and '
            'not notarized; it is for local testing. macOS may require approval. '
            'The complete TortoiseGit port and physical Finder acceptance remain open.\n')
        conclusion = (
            f'Open /Applications/{app_name} and choose a repository folder.\n\n'
            'This package has no install scripts and does not launch the app, enable '
            'Finder extensions or configure login items. Finder integration requires '
            'separate user approval in System Settings.\n\n'
            'Keep the source archive, LICENSE, NOTICE and installer-manifest.json '
            'beside this package for provenance and license information.\n')
        (resources / 'welcome.txt').write_text(welcome)
        (resources / 'conclusion.txt').write_text(conclusion)
        shutil.copy2(candidate / 'LICENSE', resources / 'LICENSE')
        distribution = ET.Element('installer-gui-script', {'minSpecVersion': '2'})
        ET.SubElement(distribution, 'title').text = f'TurtleGit for Mac {version} ({build})'
        ET.SubElement(distribution, 'options', {'customize': 'never', 'require-scripts': 'false',
                                             'hostArchitectures': 'arm64,x86_64'})
        ET.SubElement(distribution, 'domains', {'enable_localSystem': 'true',
                                             'enable_currentUserHome': 'false', 'enable_anywhere': 'false'})
        allowed = ET.SubElement(distribution, 'volume-check')
        ET.SubElement(ET.SubElement(allowed, 'allowed-os-versions'), 'os-version',
                      {'min': info['LSMinimumSystemVersion']})
        for tag, name in [('welcome', 'welcome.txt'), ('conclusion', 'conclusion.txt'), ('license', 'LICENSE')]:
            ET.SubElement(distribution, tag, {'file': name, 'mime-type': 'text/plain'})
        outline = ET.SubElement(distribution, 'choices-outline')
        ET.SubElement(outline, 'line', {'choice': 'app'})
        choice = ET.SubElement(distribution, 'choice', {'id': 'app', 'visible': 'false', 'title': 'TurtleGit for Mac'})
        ET.SubElement(choice, 'pkg-ref', {'id': identifier})
        ET.SubElement(distribution, 'pkg-ref', {'id': identifier, 'version': version + '.' + build,
                                              'onConclusion': 'none'}).text = 'application.pkg'
        xml = work / 'Distribution.xml'
        ET.ElementTree(distribution).write(xml, encoding='utf-8', xml_declaration=True)
        package = result / f'TurtleGit-for-Mac-{version}-build{build}-local-installer.pkg'
        run('/usr/bin/productbuild', '--distribution', xml, '--resources', resources,
            '--package-path', work, package)
        expanded = work / 'expanded'
        run('/usr/sbin/pkgutil', '--expand-full', package, expanded)
        extracted = expanded / 'application.pkg/Payload' / app_name
        if file_inventory(extracted) != expected:
            raise SystemExit('Installer round trip changed bundle bytes, modes or symlinks.')
        run('/usr/bin/codesign', '--verify', '--deep', '--strict', extracted)
        if file_inventory(app) != expected:
            raise SystemExit('Original candidate changed during packaging.')
        for name in ['LICENSE', 'NOTICE', 'manifest.json']:
            shutil.copy2(candidate / name, result / ('candidate-manifest.json' if name == 'manifest.json' else name))
        shutil.copy2(source, result / source.name)
        (result / 'START-HERE.txt').write_text(welcome + '\n' + conclusion)
        record = {
            'kind': 'TurtleGitLocalInstaller', 'created_utc': datetime.now(timezone.utc).isoformat(),
            'version': version, 'build': build, 'source_commit': manifest['source_commit'],
            'candidate_manifest_sha256': digest(candidate / 'manifest.json'),
            'package': package.name, 'sha256': digest(package),
            'install_location': '/Applications/' + app_name,
            'source_archive': source_record, 'installer_signature': 'unsigned',
            'app_signature': 'preserved; deep strict verification passed before and after extraction',
            'payload_inventory_roundtrip': 'exact bytes, file modes and symlinks match candidate',
            'installation_and_gui_acceptance': 'not performed', 'notarization_and_publication': 'not performed',
        }
        (result / 'installer-manifest.json').write_text(json.dumps(record, indent=2) + '\n')
        (result / 'SHA256SUMS').write_text(''.join(
            f'{digest(path)}  {path.name}\n' for path in sorted(result.iterdir()) if path.is_file()))
        result.rename(output)
    print('Installer and matching source:', output)
    print('No installation, app launch, extension activation or publication performed.')


if __name__ == '__main__':
    main()
