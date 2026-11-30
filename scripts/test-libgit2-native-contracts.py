#!/usr/bin/env python3
"""Exercise bounded libgit2 failure retention without launching native UI."""
import ast
import contextlib
import hashlib
import io
import json
import os
import runpy
import sys
from types import SimpleNamespace
from unittest.mock import Mock, patch
from pathlib import Path
import stat
import subprocess
import tempfile
import unittest

DRIVER = Path(__file__).with_name('test-libgit2-native.py')
TREE = ast.parse(DRIVER.read_text())
SCOPE = dict(Path=Path, tempfile=tempfile, hashlib=hashlib, json=json)
exec(compile(ast.Module(body=[node for node in TREE.body
                             if isinstance(node, ast.FunctionDef) and node.name == 'retain_libgit2_failure'],
                        type_ignores=[]), str(DRIVER), 'exec'), SCOPE)
retain = SCOPE['retain_libgit2_failure']


class Libgit2FailureRetention(unittest.TestCase):
    def fixture(self, root):
        for relative in ['scripts/test-libgit2-native.py', 'docs/qa/libgit2-native-2026-10-19.swift',
                         'Sources/TurtleGitGitAskpass/SVNPromptWindow.swift']:
            path = root / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text('owned contract source ' + relative)

    def test_timeout_retains_only_bounded_diagnostics_after_private_directory_disappears(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary); self.fixture(root)
            with tempfile.TemporaryDirectory(dir=root) as private:
                folder = Path(private)
                (folder / 'home').mkdir(); (folder / 'home/secret').write_text('DO NOT COPY HOME')
                sample = b'stack-start' + b'x' * (2 * 1024 * 1024) + b'stack-end'
                (folder / 'timeout.sample.txt').write_bytes(sample)
                stdout = b'Libgit2 native panel action entered: OK\n' + b'y' * 700000 + b'\nLibgit2 last owned phase\n'
                error = subprocess.TimeoutExpired(['owned'], 300, output=stdout, stderr=b'owned stderr')
                with contextlib.redirect_stdout(io.StringIO()):
                    destination = retain(root, folder, error, Path('/owned/receiver'), Path('/owned/git'), Path('/owned/helper'))
            self.assertFalse(folder.exists())
            self.assertEqual({path.name for path in destination.iterdir()},
                             {'stdout.txt', 'stderr.txt', 'timeout.sample.txt', 'context.json'})
            self.assertEqual(stat.S_IMODE(destination.stat().st_mode), 0o700)
            for path in destination.iterdir():
                self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o600)
            context = json.loads((destination / 'context.json').read_text())
            self.assertEqual(context['timeout'], 300)
            self.assertEqual(context['last_phase'], 'Libgit2 last owned phase')
            self.assertEqual(context['files']['timeout.sample.txt']['original_bytes'], len(sample))
            total = 0
            for name, receipt in context['files'].items():
                data = (destination / name).read_bytes(); total += len(data)
                self.assertLessEqual(len(data), context['per_file_byte_cap'])
                self.assertEqual(receipt['sha256'], hashlib.sha256(data).hexdigest())
            self.assertLessEqual(total, context['total_payload_byte_cap'])
            self.assertLessEqual((destination / 'context.json').stat().st_size, 32768)
            self.assertTrue((destination / 'timeout.sample.txt').read_bytes().startswith(b'stack-start'))
            self.assertTrue((destination / 'timeout.sample.txt').read_bytes().endswith(b'stack-end'))
            self.assertTrue((destination / 'stdout.txt').read_bytes().startswith(b'Libgit2 native panel action entered: OK'))
            self.assertTrue((destination / 'stdout.txt').read_bytes().endswith(b'Libgit2 last owned phase\n'))

    def test_nonzero_receiver_preserves_exact_small_streams_and_rejects_sample_symlink(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary); self.fixture(root)
            folder = root / 'private'; folder.mkdir()
            secret = root / 'unrelated'; secret.write_bytes(b'UNRELATED FILE')
            (folder / 'timeout.sample.txt').symlink_to(secret)
            error = subprocess.CalledProcessError(7, ['owned'], output='phase stdout\n', stderr='failure stderr\n')
            with contextlib.redirect_stdout(io.StringIO()):
                destination = retain(root, folder, error, Path('/owned/receiver'), Path('/owned/git'), Path('/owned/helper'))
            self.assertEqual((destination / 'stdout.txt').read_text(), 'phase stdout\n')
            self.assertEqual((destination / 'stderr.txt').read_text(), 'failure stderr\n')
            self.assertFalse((destination / 'timeout.sample.txt').exists())
            context = json.loads((destination / 'context.json').read_text())
            self.assertEqual(context['returncode'], 7)
            self.assertIsNone(context['timeout'])
            self.assertEqual(secret.read_bytes(), b'UNRELATED FILE')

    def exercise_driver(self, selection=None, fail_mode=None):
        with tempfile.TemporaryDirectory() as temporary:
            root=Path(temporary);self.fixture(root)
            script=root/'scripts/test-libgit2-native.py';script.write_text(DRIVER.read_text())
            modes=[];homes=[];folders=[]
            compiler=Mock(return_value=root/'owned-receiver')
            def receiver(command,**options):
                mode=command[-1];folder=Path(command[1]);environment=options['env']
                self.assertIn(mode,('native-cancel','backend-prompts'))
                self.assertEqual(options['timeout'],300)
                self.assertEqual(command[2:4],['/owned/git','/owned/helper'])
                self.assertTrue(Path(environment['HOME']).is_dir())
                self.assertTrue(Path(environment['CFFIXED_USER_HOME']).is_dir())
                self.assertTrue(Path(environment['TMPDIR']).is_dir())
                self.assertEqual(environment['GIT_CONFIG_GLOBAL'],str(folder/'global.config'))
                self.assertEqual(options['timeout_sample'],folder/'timeout.sample.txt')
                homes.append(environment['HOME']);folders.append(folder);modes.append(mode)
                code=1 if mode==fail_mode else 0
                output='owned failure' if code else 'PASS libgit2 native mode: '+mode+'\n'
                return subprocess.CompletedProcess(command,code,output,'owned stderr')
            argv=[str(script),'--git','/owned/git','--helper','/owned/helper']
            if selection:argv+=['--only',selection]
            with patch.dict(sys.modules,{'native_receiver':SimpleNamespace(build_receiver=compiler,run_receiver=receiver)}), \
                    patch.object(sys,'argv',argv),contextlib.redirect_stdout(io.StringIO()):
                if fail_mode:
                    with self.assertRaises(subprocess.CalledProcessError):runpy.run_path(str(script),run_name='__main__')
                else:runpy.run_path(str(script),run_name='__main__')
            compiler.assert_called_once()
            self.assertEqual(len(homes),len(set(homes)),'Each mode owns a different HOME')
            self.assertTrue(all(not folder.exists() for folder in folders),'Mode temporary directories retire')
            if fail_mode:
                contexts=list((root/'build/qa/native-libgit2-failures').glob('*/context.json'))
                self.assertEqual(len(contexts),1)
                context=json.loads(contexts[0].read_text())
                self.assertEqual(context['mode'],fail_mode)
                self.assertEqual(context['returncode'],1)
            return modes

    def test_modes_compile_once_and_have_private_resources_and_complete_receipts(self):
        self.assertEqual(self.exercise_driver(),['native-cancel','backend-prompts'])
        self.assertEqual(self.exercise_driver(selection='backend-prompts'),['backend-prompts'])

    def test_native_cancel_failure_preserves_mode_and_stops_before_remaining_workflow(self):
        self.assertEqual(self.exercise_driver(fail_mode='native-cancel'),['native-cancel'])

    def test_supported_policy_native_actions_and_original_bounded_execution_are_retained(self):
        driver = DRIVER.read_text()
        self.assertIn('setActivationPolicy(.accessory)', driver)
        self.assertIn('accepted && NSApp.activationPolicy() == .accessory', driver)
        self.assertIn('setFrameOrigin(NSPoint(x:-20000,y:-20000))', driver)
        calls = [node for node in ast.walk(TREE) if isinstance(node, ast.Call)
                 and isinstance(node.func, ast.Name) and node.func.id == 'run_receiver']
        self.assertEqual(len(calls), 1)
        timeout = next(keyword.value for keyword in calls[0].keywords if keyword.arg == 'timeout')
        self.assertEqual(ast.literal_eval(timeout), 300)
        # Production source remains a linked input, not a modified fixture variant.
        self.assertIn("root/'Sources/TurtleGitGitAskpass/SVNPromptWindow.swift').read_text()", driver)


if __name__ == '__main__':
    unittest.main()
