#!/usr/bin/env python3
"""Grouped native optional backend snapshots and owned Git transport prompts."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import tempfile
from native_receiver import build_receiver, run_receiver


def retain_libgit2_failure(root, folder, error, receiver, git, helper, *, mode="unspecified"):
    """Preserve only bounded owned diagnostic files before private HOME removal."""
    parent = root / 'build/qa/native-libgit2-failures'
    parent.mkdir(parents=True, exist_ok=True)
    destination = Path(tempfile.mkdtemp(prefix='libgit2-', dir=parent))
    destination.chmod(0o700)
    limit = 512 * 1024
    records = {}
    def keep(name, payload):
        if isinstance(payload, str):
            payload = payload.encode('utf-8', errors='replace')
        payload = payload or b''
        original_size = len(payload)
        if original_size > limit:
            marker = b'\n[owned diagnostic middle omitted]\n'
            half = (limit - len(marker)) // 2
            payload = payload[:half] + marker + payload[-half:]
        target = destination / name
        target.write_bytes(payload); target.chmod(0o600)
        records[name] = dict(original_bytes=original_size, retained_bytes=len(payload),
                             sha256=hashlib.sha256(payload).hexdigest())
    keep('stdout.txt', getattr(error, 'stdout', None))
    keep('stderr.txt', getattr(error, 'stderr', None))
    sample = folder / 'timeout.sample.txt'
    # No directory traversal, symlink following or private preferences/repositories.
    if sample.is_file() and not sample.is_symlink():
        with sample.open('rb') as source:
            size = sample.stat().st_size
            head = source.read(limit)
            if size > limit:
                source.seek(max(0, size - limit))
                head += source.read(limit)
        keep('timeout.sample.txt', head)
        records['timeout.sample.txt']['original_bytes'] = size
    captured = getattr(error, 'stdout', None) or b''
    if isinstance(captured, bytes):
        captured = captured.decode('utf-8', errors='replace')
    last_phase = next((line[-2048:] for line in reversed(captured.splitlines()) if line.startswith('Libgit2 ')), None)
    context = dict(mode=mode, last_phase=last_phase, error_type=type(error).__name__, timeout=getattr(error, 'timeout', None),
                   returncode=getattr(error, 'returncode', None), receiver=str(receiver),
                   git=str(git), helper=str(helper), files=records,
                   per_file_byte_cap=limit, total_payload_byte_cap=3 * limit,
                   sources={str(path.relative_to(root)): hashlib.sha256(path.read_bytes()).hexdigest()
                            for path in [root / 'scripts/test-libgit2-native.py',
                                         root / 'docs/qa/libgit2-native-2026-10-19.swift',
                                         root / 'Sources/TurtleGitGitAskpass/SVNPromptWindow.swift']})
    metadata = destination / 'context.json'
    serialized = (json.dumps(context, indent=2) + '\n').encode('utf-8')
    if len(serialized) > 32768:
        raise RuntimeError('Owned libgit2 failure metadata exceeds its 32768-byte cap')
    metadata.write_bytes(serialized); metadata.chmod(0o600)
    print('Owned libgit2 failure diagnostics retained: ' + str(destination), flush=True)
    return destination

CASES = ('native-cancel', 'backend-prompts')

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--git', type=Path, default=Path('/usr/bin/git'))
parser.add_argument('--helper', type=Path)
parser.add_argument('--capture-directory', type=Path)
parser.add_argument('--only', choices=CASES, action='append')
args = parser.parse_args()
root = Path(__file__).resolve().parent.parent
helper = (args.helper or root/'build/libgit2-runtime/LibGit2/bin/turtlegit-libgit2').absolute()
sources = root/'build/qa/libgit2-native-sources'
sources.mkdir(parents=True, exist_ok=True)
bridge = sources/'SVNPromptWindow.swift'
contents = 'import TurtleGitCore\n'+(root/'Sources/TurtleGitGitAskpass/SVNPromptWindow.swift').read_text()
if not bridge.exists() or bridge.read_text() != contents:
    bridge.write_text(contents)
fixture = sources/'LibGit2NativeVerification.swift'
contents = (root/'docs/qa/libgit2-native-2026-10-19.swift').read_text().replace('@main ', '', 1)
if not fixture.exists() or fixture.read_text() != contents:
    fixture.write_text(contents)
main = sources/'LibGit2NativeFamilyMain.swift'
contents = r'''import AppKit
import ObjectiveC
import TurtleGitCore
private extension NSWindow {
 @objc func turtleGitLibgit2Order(_ place:NSWindow.OrderingMode,relativeTo number:Int) {
  alphaValue=0;setFrameOrigin(NSPoint(x:-20000,y:-20000));turtleGitLibgit2Order(place,relativeTo:number)
 }
}
@main struct LibGit2NativeFamilyMain {
 @MainActor static func main()async throws {
  // NSRunningApplication.h permits UI for .accessory; .prohibited may not
  // create windows. Do not activate this receiver; all windows stay offscreen.
  let accepted=NSApplication.shared.setActivationPolicy(.accessory)
  print("Libgit2 activation policy: accepted=\(accepted),actual=\(NSApp.activationPolicy().rawValue)");fflush(stdout)
  try GitLibGit2NativeVerification.require(accepted && NSApp.activationPolicy() == .accessory,"Native panel receiver activation policy was not accepted")
  let suite="TurtleGit.Libgit2.Geometry."+UUID().uuidString,prefs=UserDefaults(suiteName:suite)!
  DialogGeometry.install(preferences:prefs)
  defer{DialogGeometry.install(preferences:.standard);prefs.removePersistentDomain(forName:suite)}
  let normal=class_getInstanceMethod(NSWindow.self,#selector(NSWindow.order(_:relativeTo:)))!
  let hidden=class_getInstanceMethod(NSWindow.self,#selector(NSWindow.turtleGitLibgit2Order(_:relativeTo:)))!
  method_exchangeImplementations(normal,hidden);defer{method_exchangeImplementations(normal,hidden)}
  do{try await GitLibGit2NativeVerification.main()}
  catch{
   fputs("Libgit2 failure before driver cleanup: \(GitLibGit2NativeVerification.ownershipState())\n",stderr)
   NativeOwnedWindowCleanup.close(NSApp.windows,returnCode:.abort)
   for _ in 0..<3000 {
    if GitLibGit2NativeVerification.drained() {break}
    try? await Task.sleep(nanoseconds:10_000_000)
   }
   fputs("Libgit2 driver cleanup drained=\(GitLibGit2NativeVerification.drained()): \(GitLibGit2NativeVerification.ownershipState())\n",stderr)
   throw error
  }
 }
}
'''
if not main.exists() or main.read_text() != contents:
    main.write_text(contents)
receiver = build_receiver(root, [bridge, fixture, main], sources)
for mode in args.only or CASES:
    with tempfile.TemporaryDirectory(prefix='turtlegit-libgit2-native-') as temporary:
        folder = Path(temporary)
        private_temporary = folder/'temporary'; private_temporary.mkdir(mode=0o700)
        home=folder/'home';(home/'Library/Preferences').mkdir(parents=True,mode=0o700)
        config = folder/'global.config'
        config.write_text('')
        environment = {key:value for key,value in os.environ.items() if not key.startswith('GIT_')}
        environment.update(HOME=str(home),CFFIXED_USER_HOME=str(home), TMPDIR=str(private_temporary)+'/', DYLD_FRAMEWORK_PATH=str(root/'build/Build/Products/Debug'), GIT_CONFIG_GLOBAL=str(config), GIT_CONFIG_NOSYSTEM='1', GIT_CONFIG_COUNT='0', XDG_CONFIG_HOME=str(folder/'xdg'), TURTLEGIT_CERTIFICATE_FIXTURE=str(root/'Tests/TurtleGitCoreTests/Fixtures/Certificates/server.der'))
        if args.capture_directory:
            environment['TURTLEGIT_LIBGIT2_CAPTURE'] = str(args.capture_directory.absolute())
        else:
            environment.pop('TURTLEGIT_LIBGIT2_CAPTURE', None)
        for key in ['GIT_CONFIG_PARAMETERS', 'GIT_AUTHOR_NAME', 'GIT_AUTHOR_EMAIL', 'GIT_AUTHOR_DATE', 'GIT_COMMITTER_NAME', 'GIT_COMMITTER_EMAIL', 'GIT_COMMITTER_DATE']:
            environment.pop(key, None)
        print('Checking libgit2 native mode ' + mode + ' with ' + str(args.git.absolute()), flush=True)
        try:
            result = run_receiver([str(receiver), str(folder), str(args.git.absolute()), str(helper), mode], cwd=root, env=environment, capture_output=True, text=True, timeout=300, timeout_sample=folder/'timeout.sample.txt')
            print(result.stdout, end='')
            print(result.stderr, end='')
            result.check_returncode()
            if 'PASS libgit2 native mode: ' + mode not in result.stdout:
                raise RuntimeError('Libgit2 receiver exited before its global mode drain: ' + mode)
        except BaseException as error:
            try:
                retain_libgit2_failure(root, folder, error, receiver, args.git.absolute(), helper, mode=mode)
            except Exception as diagnostic_error:
                print('Owned libgit2 failure diagnostics unavailable: ' + str(diagnostic_error), flush=True)
            raise
