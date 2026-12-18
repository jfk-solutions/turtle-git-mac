#!/usr/bin/env python3
"""Exercise the actual provider over private XPC without starting either UI."""
import os
from pathlib import Path
import platform
import subprocess
import tempfile
from native_receiver import fingerprint

root = Path(__file__).resolve().parents[1]
products = root / 'build/Build/Products/Debug'
sources = [root / 'FinderSync/FinderSync.swift', *sorted((root / 'RustyFiles').glob('*.swift')),
           root / 'docs/qa/rustyfiles-session.swift']
sdk = subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-path'], text=True).strip()
flags = ['-sdk', sdk, '-swift-version', '5', '-parse-as-library', '-DPROVIDER_TEST', '-target',
         platform.machine() + '-apple-macos26.0', '-F', str(products), '-framework', 'TurtleGitCore',
         '-Xlinker', '-rpath', '-Xlinker', str(products)]
inputs = sources + [Path(__file__)]
for framework in ['TurtleGitCore', 'TurtleGitSMTP']:
    inputs += [p for p in (products / (framework + '.framework')).rglob('*') if p.is_file() and not p.is_symlink()]
key = fingerprint(inputs, [flags, subprocess.check_output(['xcrun', 'swiftc', '--version']).decode(),
                           subprocess.check_output(['xcrun', '--sdk', 'macosx', '--show-sdk-build-version']).decode()])
folder = root / 'build/qa/native-receivers/rustyfiles' / key
folder.mkdir(parents=True, exist_ok=True)
binary = folder / 'session'
if not binary.exists():
    with tempfile.TemporaryDirectory(dir=folder) as temp:
        output = Path(temp) / 'session'
        subprocess.run(['xcrun', 'swiftc', *flags, *sources, '-o', output], check=True, timeout=300)
        output.replace(binary)
with tempfile.TemporaryDirectory() as home:
    subprocess.run([binary, home, '-AppleLanguages', '(en)'], env=dict(os.environ, HOME=home,
                   CFFIXED_USER_HOME=home), check=True, timeout=30)
