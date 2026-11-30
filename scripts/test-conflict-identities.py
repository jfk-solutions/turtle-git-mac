#!/usr/bin/env python3
"""Owned native conflict identities; optional light/dark native-view captures."""
import argparse
import os
from pathlib import Path
import shutil
import tempfile
from native_receiver import build_receiver, run_receiver

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--git', type=Path, action='append')
parser.add_argument('--captures', type=Path)
args = parser.parse_args()
root = Path(__file__).resolve().parent.parent
if args.captures:
    args.captures = args.captures.absolute()
    args.captures.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory(prefix='TurtleGitConflictIdentities-') as temporary:
    directory = Path(temporary)
    support = directory / 'TwoPaneSupport.swift'
    support.write_text((root / 'docs/qa/two-pane-engine-native-2026-10-12.swift').read_text().replace('@main struct', 'struct', 1))
    executable = build_receiver(root, [root / 'docs/qa/conflict-identities-native-2026-10-15.swift', support, root / 'docs/qa/merge-wrapping-native-2026-10-12.swift'], directory)
    for index, git in enumerate(args.git or [Path('/usr/bin/git')]):
        context=directory/str(index);context.mkdir(mode=0o700)
        for name in ('repository','home','preferences','temporary','xdg'):
            (context/name).mkdir(mode=0o700)
        fixture=context/'repository';config=context/'global.config';config.write_text('')
        environment={key:value for key,value in os.environ.items() if not key.startswith('GIT_')}
        environment.update(DYLD_FRAMEWORK_PATH=str(root/'build/Build/Products/Debug'),
                           HOME=str(context/'home'),CFFIXED_USER_HOME=str(context/'preferences'),
                           TMPDIR=str(context/'temporary')+'/',XDG_CONFIG_HOME=str(context/'xdg'),
                           GIT_CONFIG_GLOBAL=str(config),GIT_CONFIG_NOSYSTEM='1',GIT_CONFIG_COUNT='0')
        print('Checking conflict identities with ' + str(git.absolute()), flush=True)
        try:
            run_receiver([str(executable), str(fixture), str(git.absolute()), *([str(args.captures)] if args.captures and index == 0 else [])], cwd=root, env=environment, check=True)
        except BaseException:
            evidence=Path(tempfile.mkdtemp(prefix='conflict-identities-failed-'+str(index)+'-',dir=root/'build/qa'))
            shutil.copytree(context,evidence,dirs_exist_ok=True,symlinks=True)
            print('Private conflict identity evidence: '+str(evidence),flush=True)
            raise
        finally:
            print('Conflict identity owned receiver cleanup completed; reaping reported by native_receiver.',flush=True)
