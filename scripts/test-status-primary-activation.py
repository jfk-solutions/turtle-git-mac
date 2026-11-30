#!/usr/bin/env python3
"""Grouped SwiftUI/native status-list pointer and selected-Return activation family."""
import argparse
import ast
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import tempfile
import time
from native_receiver import build_receiver, run_receiver

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--git', type=Path, action='append')
parser.add_argument('--only', action='append', choices=['legacy', 'status', 'log', 'add-resolve', 'sync', 'replay'], help='Run only affected native cohorts after a focused repair; default runs all assertions.')
args = parser.parse_args()


def execution_plan(selected):
    wanted = set(selected or ['legacy', 'status', 'log', 'add-resolve', 'sync', 'replay'])
    # Preserve the original connected primary family and all its cross-owner
    # assertions. Sync and each complete replay form already own independent
    # repositories/controllers and verify their own worker/sheet drainage.
    primary = [name for name in ['legacy', 'status', 'log', 'add-resolve'] if name in wanted]
    plan = [('primary', primary, None)] if primary else []
    if 'sync' in wanted:
        plan.append(('sync', ['sync'], None))
    if 'replay' in wanted:
        plan.extend([('rebase', ['replay'], 'rebase'), ('cherry-pick', ['replay'], 'cherry-pick')])
    return plan


root = Path(__file__).resolve().parent.parent
cleanup_tree = ast.parse((root/'scripts/test-log-file-drags.py').read_text())
cleanup = next(item for item in cleanup_tree.body if isinstance(item, ast.FunctionDef) and item.name == 'retire_owned_helpers')
namespace = dict(os=os, signal=signal, time=time, subprocess=subprocess, Path=Path)
exec(compile(ast.Module(body=[cleanup], type_ignores=[]), '<owned Status primary activation helper cleanup>', 'exec'), namespace)
retire_owned_helpers = namespace['retire_owned_helpers']
generated = root/'build/qa/status-primary-activation-native-sources'
generated.mkdir(parents=True, exist_ok=True)
receiver = build_receiver(root, [root/'docs/qa/status-primary-activation-native-2026-10-30.swift', root/'docs/qa/status-primary-selection-native-2026-11-23.swift', root/'docs/qa/log-working-row-affordances-native-2026-11-23.swift', root/'docs/qa/add-resolve-primary-native-2026-11-23.swift', root/'docs/qa/sync-primary-activation-native-2026-11-23.swift', root/'docs/qa/replay-recovery-primary-native-2026-11-23.swift'], generated)
results = []
for index, git in enumerate(args.git or [Path('/usr/bin/git'), root/'build/git-runtime/Git/bin/git']):
    git = git.absolute()
    for cohort, selected, replay_form in execution_plan(args.only):
        with tempfile.TemporaryDirectory(prefix='turtlegit-status-primary-'+cohort+'-') as temporary:
            folder = Path(temporary)
            for name in ('repository', 'preferences', 'home', 'temporary', 'xdg'):
                (folder/name).mkdir(mode=0o700)
            config = folder/'global.config'; config.write_text('')
            environment = {key: value for key, value in os.environ.items() if not key.startswith('GIT_')}
            environment.update(DYLD_FRAMEWORK_PATH=str(root/'build/Build/Products/Debug'),
                               GIT_CONFIG_GLOBAL=str(config), GIT_CONFIG_NOSYSTEM='1', GIT_CONFIG_COUNT='0',
                               TURTLEGIT_STATUS_PRIMARY_ONLY=','.join(selected),
                               HOME=str(folder/'home'), CFFIXED_USER_HOME=str(folder/'preferences'),
                               TMPDIR=str(folder/'temporary')+'/', XDG_CONFIG_HOME=str(folder/'xdg'))
            environment.pop('TURTLEGIT_STATUS_PRIMARY_REPLAY_FORM', None)
            if replay_form:
                environment['TURTLEGIT_STATUS_PRIMARY_REPLAY_FORM'] = replay_form
            approved = {str(git.resolve())}
            system_git = subprocess.run(['/usr/bin/xcrun', '--find', 'git'], capture_output=True, text=True, timeout=10)
            if system_git.returncode == 0:
                approved.add(str(Path(system_git.stdout.strip()).resolve()))
            phase_log=folder/'phase.log';phase_log.write_text('')
            environment['TURTLEGIT_STATUS_PRIMARY_PHASE_LOG']=str(phase_log)
            passed = False
            print('Checking native source status primary activation '+cohort+' with '+str(git), flush=True)
            result = None
            started = time.monotonic()
            try:
                result = run_receiver([str(receiver), str(folder/'repository'), str(git)], cwd=root, env=environment,
                                      capture_output=True, text=True, timeout=180, timeout_sample=folder/'timeout.sample.txt')
                print(result.stdout, end=''); print(result.stderr, end='')
                passed = result.returncode == 0 and 'PASS: Source status primary activation' in result.stdout
                results.append(dict(git=str(git), cohort=cohort, replay_form=replay_form, returncode=result.returncode, passed=passed, cohorts=selected, elapsed_seconds=time.monotonic()-started))
                (root/'build/qa/status-primary-activation-native-results.json').write_text(json.dumps(results, indent=2)+'\n')
                result.check_returncode()
                if not passed:
                    raise RuntimeError('Status primary activation receiver exited without its final behavioral/cleanup assertion')
            except BaseException as error:
                if phase_log.is_file():
                    print('Private selected-activation phase witnesses (last 16384 characters):\n'+phase_log.read_text(errors='replace')[-16384:],flush=True)
                evidence = Path(tempfile.mkdtemp(prefix='status-primary-activation-'+cohort+'-failed-'+str(index)+'-', dir=root/'build/qa'))
                shutil.copytree(folder, evidence, dirs_exist_ok=True)
                def decoded(value):
                    return value.decode('utf-8', errors='replace') if isinstance(value, bytes) else value or ''
                stdout = result.stdout if result is not None else getattr(error, 'stdout', getattr(error, 'output', ''))
                stderr = result.stderr if result is not None else getattr(error, 'stderr', '')
                (evidence/'stdout.log').write_text(decoded(stdout))
                (evidence/'stderr.log').write_text(decoded(stderr))
                (evidence/'failure.json').write_text(json.dumps(dict(git=str(git), cohort=cohort, cohorts=selected,
                    replay_form=replay_form, error=repr(error), elapsed_seconds=time.monotonic()-started,
                    receiver_timeout_seconds=180, phase_log='phase.log', context=str(folder)), indent=2)+'\n')
                print('Private failed Status primary activation evidence: '+str(evidence), flush=True)
                raise
            finally:
                retired = retire_owned_helpers(folder, approved)
                print('Status primary activation owned helper cleanup verified; receiver reaping reported by native_receiver.', flush=True)
                if results and results[-1]['git'] == str(git) and results[-1]['cohort'] == cohort:
                    results[-1].update(helper_cleanup_verified=True, helper_cleanup_needed=bool(retired))
                    (root/'build/qa/status-primary-activation-native-results.json').write_text(json.dumps(results, indent=2)+'\n')
                if passed and retired:
                    raise RuntimeError('Receiver left owned Git helpers for runner cleanup')
