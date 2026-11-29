#!/usr/bin/env python3
"""Grouped native Add/Revert exact path, checkbox, menu and refresh checks."""
import argparse,os,tempfile
from pathlib import Path
from native_receiver import build_receiver,run_receiver
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--git',type=Path,action='append');parser.add_argument('--captures',type=Path)
args=parser.parse_args();root=Path(__file__).resolve().parent.parent
with tempfile.TemporaryDirectory(prefix='tg-add-revert-identities-') as temporary:
    directory=Path(temporary);receiver=build_receiver(root,[root/'docs/qa/add-revert-identities-native-2026-10-17.swift'],directory)
    for index,git in enumerate(args.git or [Path('/usr/bin/git')]):
        context=directory/str(index);context.mkdir()
        fixture=context/'repository';fixture.mkdir()
        preferences=context/'preferences';preferences.mkdir()
        xdg=context/'xdg';xdg.mkdir();scratch=context/'temporary';scratch.mkdir()
        config=context/'global.config';config.write_text('')
        env={key:value for key,value in os.environ.items() if not key.startswith('GIT_')}
        env.update(HOME=str(preferences),CFFIXED_USER_HOME=str(preferences),XDG_CONFIG_HOME=str(xdg),TMPDIR=str(scratch)+'/',DYLD_FRAMEWORK_PATH=str(root/'build/Build/Products/Debug'),GIT_CONFIG_GLOBAL=str(config),GIT_CONFIG_NOSYSTEM='1',GIT_CONFIG_COUNT='0')
        env.pop('TURTLEGIT_ADD_REVERT_IDENTITY_CAPTURE',None)
        if args.captures and index==0:
            args.captures.mkdir(parents=True,exist_ok=True);env['TURTLEGIT_ADD_REVERT_IDENTITY_CAPTURE']=str(args.captures.resolve())
        print('Checking Add/Revert identities '+str(git),flush=True)
        result=run_receiver([str(receiver),str(fixture),str(git.absolute())],cwd=root,env=env,capture_output=True,text=True)
        print(result.stdout,end='');print(result.stderr,end='');result.check_returncode()
        if 'PASS Add/Revert identities:' not in result.stdout:raise SystemExit('Receiver exited before completion')
