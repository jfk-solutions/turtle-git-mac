#!/usr/bin/env python3
"""Exercise native QA subprocess ownership and content-key invalidation."""
import contextlib
import io
from pathlib import Path
import os
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from unittest.mock import Mock, patch

from native_receiver import (build_receiver, close_receiver, emit_compiler_sample, fingerprint, receiver_group_live,
                             run_receiver, sample_receiver, signal_receiver_group)


class ReceiverContracts(unittest.TestCase):
    def test_timeout_sample_targets_only_owned_pid_and_is_bounded(self):
        with tempfile.TemporaryDirectory() as temporary, patch('native_receiver.subprocess.run', return_value=subprocess.CompletedProcess([], 0, '', '')) as sample, contextlib.redirect_stdout(io.StringIO()):
            path = Path(temporary) / 'stacks' / 'owned.txt'
            sample_receiver(12345, path)
            sample.assert_called_once_with(['/usr/bin/sample', '12345', '2', '10', '-file', str(path.resolve())], capture_output=True, text=True, timeout=10)
            self.assertTrue(path.parent.is_dir())

    def test_sample_failure_does_not_replace_receiver_failure(self):
        for error in [OSError('sampling unavailable'), subprocess.TimeoutExpired('sample', 10)]:
            with tempfile.TemporaryDirectory() as temporary, patch('native_receiver.subprocess.run', side_effect=error), contextlib.redirect_stdout(io.StringIO()) as output:
                sample_receiver(12345, Path(temporary) / 'owned.txt')
                self.assertIn('stack sample unavailable', output.getvalue())

    def run_owned(self, script, **kwargs):
        with contextlib.redirect_stdout(io.StringIO()):
            return run_receiver([sys.executable, '-c', script], **kwargs)

    def test_stdout_stderr_input_and_checked_failure(self):
        result = self.run_owned('import sys; print(sys.stdin.read()); print("diagnostic", file=sys.stderr)',
                                input='fixture', capture_output=True, text=True, check=True)
        self.assertEqual(result.stdout, 'fixture\n')
        self.assertEqual(result.stderr, 'diagnostic\n')
        with self.assertRaises(subprocess.CalledProcessError) as caught:
            self.run_owned('import sys; print("failed"); sys.exit(7)', capture_output=True, text=True, check=True)
        self.assertEqual(caught.exception.returncode, 7)
        self.assertEqual(caught.exception.stdout, 'failed\n')

    def test_timeout_preserves_phase_tails_and_original_exception(self):
        output = io.StringIO()
        script = 'import sys,time; print("owned stdout marker",flush=True); print("folding phase: layout",file=sys.stderr,flush=True); time.sleep(60)'
        with contextlib.redirect_stdout(output), self.assertRaises(subprocess.TimeoutExpired) as caught:
            run_receiver([sys.executable, '-c', script], timeout=1, capture_output=True, text=True)
        self.assertIn('owned stdout marker', output.getvalue())
        self.assertIn('folding phase: layout', output.getvalue())
        self.assertIn(b'owned stdout marker', caught.exception.stdout)
        self.assertIn(b'folding phase: layout', caught.exception.stderr)
        self.assertIn('Owned receiver reaped:', output.getvalue())
        pid = int(output.getvalue().split('Owned receiver reaped: ')[-1].strip())
        with self.assertRaises(ProcessLookupError): os.kill(pid, 0)
        with self.assertRaises(ChildProcessError): os.waitpid(pid, os.WNOHANG)

    def test_timeout_reaps_exact_owned_process(self):
        with tempfile.TemporaryDirectory() as temporary:
            pidfile = Path(temporary) / 'pid'
            script = 'import os,time; from pathlib import Path; Path(' + repr(str(pidfile)) + ').write_text(str(os.getpid())); time.sleep(60)'
            with self.assertRaises(subprocess.TimeoutExpired):
                self.run_owned(script, timeout=1)
            pid = int(pidfile.read_text())
            with self.assertRaises(ProcessLookupError):
                os.kill(pid, 0)
            with self.assertRaises(ChildProcessError):
                os.waitpid(pid, os.WNOHANG)

    def test_compiler_timeout_retains_failure_and_reaps_owned_driver(self):
        output=io.StringIO()
        with contextlib.redirect_stdout(output), self.assertRaises(subprocess.TimeoutExpired):
            run_receiver([sys.executable,'-c','import time; time.sleep(60)'],timeout=1,process_role='compiler')
        self.assertNotIn('Owned receiver reaped:',output.getvalue())
        pid=int(output.getvalue().split('Owned compiler reaped: ')[-1].splitlines()[0])
        with self.assertRaises(ProcessLookupError):os.kill(pid,0)
        with self.assertRaises(ChildProcessError):os.waitpid(pid,os.WNOHANG)

    def test_success_terminates_owned_descendant(self):
        with tempfile.TemporaryDirectory() as temporary:
            pidfile = Path(temporary) / 'pid'
            # A successful leader leaves a helper that cleanup must stop.
            script = '''import os,signal,time
from pathlib import Path
child=os.fork()
if child == 0:
    signal.signal(signal.SIGTERM, lambda *_: os._exit(0))
    Path(PIDFILE).write_text(str(os.getpid()))
    while True: time.sleep(1)
while not Path(PIDFILE).exists(): time.sleep(.01)
'''.replace('PIDFILE', repr(str(pidfile)))
            self.run_owned(script, check=True)
            pid = int(pidfile.read_text())
            deadline = time.monotonic() + 3
            while time.monotonic() < deadline:
                try:
                    os.kill(pid, 0)
                except ProcessLookupError:
                    break
                # An orphan may briefly remain a zombie until launchd reaps it.
                state = subprocess.run(['ps', '-o', 'stat=', '-p', str(pid)], capture_output=True, text=True).stdout.strip()
                if state.startswith('Z'):
                    break
                time.sleep(.05)
            else:
                self.fail('Owned descendant remained alive after receiver success')

    def test_darwin_permission_probe_accepts_only_empty_or_zombie_group(self):
        for output in ['8 S\n', '123 Z\n123 Zs\n8 S\n']:
            with self.subTest(table=output), patch('native_receiver.os.killpg', side_effect=PermissionError(1, 'Operation not permitted')) as send, patch('native_receiver.subprocess.run', return_value=subprocess.CompletedProcess([], 0, output, '')):
                self.assertFalse(signal_receiver_group(123, 0))
                send.assert_called_once_with(123, 0)

    def test_permission_error_for_live_group_or_unreadable_state_is_preserved(self):
        for status, output in [(0, '123 S\n123 Z\n'), (1, ''), (0, ''), (0, 'invalid row\n')]:
            with self.subTest(status=status, table=output), patch('native_receiver.os.killpg', side_effect=PermissionError(1, 'Operation not permitted')), patch('native_receiver.subprocess.run', return_value=subprocess.CompletedProcess([], status, output, '')):
                with self.assertRaises(PermissionError):
                    signal_receiver_group(123, signal.SIGTERM)

    def test_compiler_timeout_samples_only_owned_leader_then_drains(self):
        with tempfile.TemporaryDirectory() as temporary, \
                patch('native_receiver.sample_receiver') as sample, \
                contextlib.redirect_stdout(io.StringIO()) as output:
            destination = Path(temporary) / 'compiler.sample.txt'
            with self.assertRaises(subprocess.TimeoutExpired):
                run_receiver([sys.executable, '-c', 'import time; time.sleep(60)'],
                             timeout=1, process_role='compiler', timeout_sample=destination)
            pid = int(output.getvalue().split('Owned compiler reaped: ')[-1].splitlines()[0])
            sample.assert_called_once_with(pid, destination)
            with self.assertRaises(ProcessLookupError): os.kill(pid, 0)

    def test_damaged_compiler_sample_still_has_a_bounded_utf8_payload(self):
        with tempfile.TemporaryDirectory() as temporary:
            destination = Path(temporary) / 'owned.sample.txt'
            destination.write_bytes(b'\xff' * 80000)
            with contextlib.redirect_stdout(io.StringIO()) as output:
                emit_compiler_sample(destination)
            payload = output.getvalue().split('bytes):\n')[1].removesuffix('\n')
            self.assertLessEqual(len(payload.encode('utf-8')), 65536)

    def test_only_compiler_sample_tail_is_retained_in_step_stream(self):
        for role in ['compiler', 'receiver']:
            with self.subTest(role=role), tempfile.TemporaryDirectory() as temporary:
                destination = Path(temporary) / 'owned.sample.txt'
                def sample_owned(pid, target):
                    self.assertEqual(target, destination)
                    destination.write_bytes(b'OMITTED_SAMPLE_PREFIX' + b'x' * 70000 + b'COMPILER_SAMPLE_TAIL')
                    return True
                with patch('native_receiver.sample_receiver', side_effect=sample_owned), \
                        contextlib.redirect_stdout(io.StringIO()) as output, \
                        self.assertRaises(subprocess.TimeoutExpired):
                    run_receiver([sys.executable, '-c', 'import time; time.sleep(60)'], timeout=1,
                                 process_role=role, timeout_sample=destination)
                self.assertNotIn('OMITTED_SAMPLE_PREFIX', output.getvalue())
                if role == 'compiler':
                    self.assertIn('COMPILER_SAMPLE_TAIL', output.getvalue())
                    sample = output.getvalue().split('Owned compiler stack sample (last <=65536 bytes):\n')[1]
                    self.assertEqual(len(sample.split('\nNative compiler execution:')[0].rstrip('\n')), 65536)
                else:
                    self.assertNotIn('COMPILER_SAMPLE_TAIL', output.getvalue())
                    self.assertNotIn('Owned compiler stack sample (last', output.getvalue())

    def test_successful_probe_treats_zombie_only_group_as_drained(self):
        for table, expected in [('123 Z\n8 S\n', False), ('8 S\n', False), ('123 S\n123 Z\n', True)]:
            with self.subTest(table=table), patch('native_receiver.os.killpg'), patch(
                    'native_receiver.subprocess.run', return_value=subprocess.CompletedProcess([], 0, table, '')):
                self.assertEqual(signal_receiver_group(123, 0), expected)

    def test_final_kill_is_followed_by_drain_verification(self):
        receiver = Mock(pid=123)
        with patch('native_receiver.signal_receiver_group') as send, patch(
                'native_receiver.wait_receiver_group', side_effect=[False, True]) as drain:
            close_receiver(receiver)
        self.assertEqual([call.args for call in send.call_args_list],
                         [(123, signal.SIGTERM), (123, signal.SIGKILL)])
        self.assertEqual([call.args for call in drain.call_args_list], [(123, 5), (123, 5)])
        receiver.wait.assert_called_once_with(timeout=5)

    def test_live_group_after_final_kill_and_unreadable_state_fail_closed(self):
        for outcome in [False, PermissionError('unreadable group'), subprocess.TimeoutExpired('ps', 5)]:
            with self.subTest(outcome=outcome), patch('native_receiver.signal_receiver_group'), patch(
                    'native_receiver.wait_receiver_group', side_effect=[False, outcome]):
                with self.assertRaises((RuntimeError, PermissionError, subprocess.TimeoutExpired)):
                    close_receiver(Mock(pid=123))

    def test_cleanup_failure_never_reports_reaped(self):
        output = io.StringIO()
        with patch('native_receiver.close_receiver', side_effect=RuntimeError('live group')), \
                contextlib.redirect_stdout(output), self.assertRaisesRegex(RuntimeError, 'live group'):
            run_receiver([sys.executable, '-c', 'pass'], process_role='compiler', check=True)
        self.assertIn('Owned compiler cleanup incomplete:', output.getvalue())
        self.assertNotIn('Owned compiler reaped:', output.getvalue())

    def test_compiler_timeout_drains_stubborn_same_session_child(self):
        with tempfile.TemporaryDirectory() as temporary:
            pidfile = Path(temporary) / 'child'
            ownerfile = Path(temporary) / 'owner'
            script = '''import os,signal,time
from pathlib import Path
Path(OWNERFILE).write_text(str(os.getpid()))
child=os.fork()
if child == 0:
    signal.signal(signal.SIGTERM, signal.SIG_IGN)
    Path(PIDFILE).write_text(str(os.getpid()))
    while True: time.sleep(1)
while not Path(PIDFILE).exists(): time.sleep(.01)
while True: time.sleep(1)
'''.replace('PIDFILE', repr(str(pidfile))).replace('OWNERFILE', repr(str(ownerfile)))
            output = io.StringIO()
            try:
                with contextlib.redirect_stdout(output), self.assertRaises(subprocess.TimeoutExpired):
                    run_receiver([sys.executable, '-c', script], timeout=1, process_role='compiler')
                child = int(pidfile.read_text())
                # Inspect only this fixture-owned child; orphan zombies have no work.
                state = subprocess.run(['ps', '-o', 'stat=', '-p', str(child)], capture_output=True, text=True)
                self.assertTrue(not state.stdout.strip() or state.stdout.strip().startswith('Z'), state.stdout)
                leader = int(output.getvalue().split('Owned compiler reaped: ')[-1].splitlines()[0])
                self.assertEqual(leader, int(ownerfile.read_text()))
                self.assertFalse(receiver_group_live(leader))
                with self.assertRaises(ChildProcessError): os.waitpid(leader, os.WNOHANG)
            finally:
                # A cleanup regression must fail above but cannot leave this test's
                # deliberately stubborn helper alive. Never scan/kill by name.
                if ownerfile.exists():
                    owner = int(ownerfile.read_text())
                    # Darwin may reject a zombie-only group with EPERM even
                    # after the verified live work has drained. Use the same
                    # exact-owner, readable-state policy as the helper itself.
                    signal_receiver_group(owner, signal.SIGKILL)
                    try:
                        os.waitpid(owner, 0)
                    except ChildProcessError:
                        pass

    def compiler_fixture(self, root):
        source = root / 'Sources/TurtleGitMac/App.swift'
        source.parent.mkdir(parents=True); source.write_text('// actual app input')
        import platform
        obj = root / ('build/Build/Intermediates.noindex/TurtleGitMac.build/Debug/'
                      'TurtleGitMac.build/Objects-normal') / platform.machine() / 'App.o'
        obj.parent.mkdir(parents=True); obj.write_bytes(b'object')
        os.utime(obj, ns=(source.stat().st_mtime_ns + 1, source.stat().st_mtime_ns + 1))
        products = root / 'build/Build/Products/Debug'
        for name in ['TurtleGitMac.swiftmodule/module', 'TurtleGitCore.framework/Core',
                     'TurtleGitSMTP.framework/SMTP']:
            path = products / name; path.parent.mkdir(parents=True, exist_ok=True); path.write_bytes(b'module')
        fixture = root / 'Fixture.swift'
        fixture.write_text('@main struct Receiver { static func main() {} }')
        staging = root / 'staging'; staging.mkdir()
        return fixture, staging

    def test_cold_compile_default_explicit_large_override_and_completed_cache(self):
        for timeout in [300, 600]:
            with self.subTest(timeout=timeout), tempfile.TemporaryDirectory() as temporary:
                root = Path(temporary)
                fixture, staging = self.compiler_fixture(root)
                calls = []
                def compile_owned(command, **kwargs):
                    calls.append((command, kwargs))
                    Path(command[command.index('-o') + 1]).write_bytes(b'complete executable')
                kwargs = {} if timeout == 300 else dict(fixture_compile_timeout=timeout, fixture_mode='per-file')
                with patch('native_receiver.subprocess.check_output', return_value=b'pinned-toolchain'), \
                        patch('native_receiver.run_receiver', side_effect=compile_owned), \
                        contextlib.redirect_stdout(io.StringIO()) as output:
                    first = build_receiver(root, [fixture], staging, **kwargs)
                    self.assertEqual(len(calls), 2)
                    self.assertEqual([item[1]['timeout'] for item in calls], [300, timeout])
                    self.assertTrue(all(item[1]['process_role'] == 'compiler' for item in calls))
                    self.assertEqual([item[1]['timeout_sample'].name for item in calls],
                                     ['shared-link-timeout.sample.txt', 'fixture-compiler-timeout.sample.txt'])
                    self.assertEqual(build_receiver(root, [fixture], staging, **kwargs), first)
                    self.assertEqual(len(calls), 2, 'Completed unchanged output must reuse both compilation stages')
                for marker in ['stage=shared-link cache=cold', 'stage=fixture cache=cold',
                               'stage=shared-link cache=reused', 'stage=fixture cache=reused',
                               'inputs=', 'bytes=', 'elapsed=', 'timeout=' + str(timeout)]:
                    self.assertIn(marker, output.getvalue())

    def test_failed_compilation_never_publishes_or_reuses_partial_output(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary); fixture, staging = self.compiler_fixture(root)
            calls = []
            def compile_owned(command, **kwargs):
                calls.append(command)
                Path(command[command.index('-o') + 1]).write_bytes(b'partial')
                if '-emit-library' not in command:
                    raise subprocess.TimeoutExpired(command, kwargs['timeout'])
            with patch('native_receiver.subprocess.check_output', return_value=b'pinned-toolchain'), \
                    patch('native_receiver.run_receiver', side_effect=compile_owned), \
                    contextlib.redirect_stdout(io.StringIO()):
                for _ in range(2):
                    with self.assertRaises(subprocess.TimeoutExpired):
                        build_receiver(root, [fixture], staging, fixture_compile_timeout=600)
            self.assertEqual(len(calls), 3, 'Shared link may reuse; failed fixture compile must run again')
            self.assertEqual(list((root / 'build/qa/native-receivers/linked').glob('*/receiver-*')), [])

    def test_compile_override_rejects_unbounded_or_invalid_values(self):
        for timeout in [None, 0, -1, 601, float('inf'), float('nan'), True, '600', 600.5]:
            with self.subTest(timeout=timeout), self.assertRaises(ValueError):
                build_receiver(Path('/unused'), [], Path('/unused'), fixture_compile_timeout=timeout)

    def test_content_and_recipe_changes_invalidate_cache(self):
        with tempfile.TemporaryDirectory() as temporary:
            base = Path(temporary)
            inputs = []
            for name in ['App.o', 'App.swift', 'App.swiftmodule', 'Core', 'SMTP', 'helper.py', 'Fixture.swift']:
                file = base / name; file.write_bytes(b'original'); inputs.append(file)
            settings = dict(compiler='swift-A', sdk='sdk-A', architecture='arm64', flags=['Onone'])
            original = fingerprint(inputs, settings)
            for file in inputs:
                file.write_bytes(b'changed')
                self.assertNotEqual(fingerprint(inputs, settings), original, file.name)
                file.write_bytes(b'original')
            for key in settings:
                self.assertNotEqual(fingerprint(inputs, {**settings, key: 'different'}), original, key)
            self.assertEqual(fingerprint(inputs[::-1], settings), original)
            other = base / 'scratch'; other.mkdir()
            copies = []
            for file in inputs:
                copy = other / file.name; copy.write_bytes(file.read_bytes()); copies.append(copy)
            self.assertEqual(fingerprint(inputs, settings, relative_to=base),
                             fingerprint(copies, settings, relative_to=other))


if __name__ == '__main__':
    unittest.main()
