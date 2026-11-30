#!/usr/bin/env python3
"""Native Cherry Pick/replay assertions with cached Debug app objects.

The full default suite still requires its SwiftPM editor. Most focused Log families and compile-only mode use no editor. The complete
Log integration family exercises paused replay and requires the SwiftPM editor. Receivers use private repositories/preferences and hidden owners;
this does not establish physical keyboard, accessibility or signed acceptance.
"""
import argparse
import ast
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import tempfile
import time
from native_receiver import build_receiver,run_receiver

def native_git_invocation(git):
    # Finalized bundles keep a logical Git/bin/git symlink to relocated Mach-O
    # code under Contents/MacOS. Production derives helper/template paths from
    # the logical URL; resolving here would erase that runtime context.
    return str(git.absolute())


parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--git',type=Path,action='append',help='Git to test; may be repeated (default: /usr/bin/git).')
parser.add_argument('--compile-only',action='store_true',help='Compile/link the complete partitioned receiver without launching it or requiring the unused SwiftPM editor.')
focus=parser.add_mutually_exclusive_group()
focus.add_argument('--references-only',action='store_true',help='Run only native Rebase reference-update fixtures.')
focus.add_argument('--menus-only',action='store_true',help='Run only native Rebase revision-menu fixtures.')
focus.add_argument('--commit-selection-only',action='store_true',help='Run only native Commit visible-selection and full-index fixtures.')
focus.add_argument('--log-paths-only',action='store_true',help='Run only native Log path/filter/status-color fixtures.')
focus.add_argument('--only',choices=['rebase-menus','replay-selection','rebase-list','log-deferred-refresh','log-submodule','log-add-modes','log-history-labels','log-revert-flags','log-integration'],help='Run one complete native Rebase or Log workflow family.')
args=parser.parse_args()
root=Path(__file__).resolve().parent.parent
products=root/'build/Build/Products/Debug'
editor=root/'.build/debug/TurtleGitMac'
if not (products/'TurtleGitCore.framework').is_dir() or (not args.compile_only and args.only in (None,'log-integration','replay-selection','rebase-menus') and not editor.is_file()):
    parser.error('Build the unsigned Debug Xcode product and, for the full/default modes, the SwiftPM editor first.')
gits=args.git or [Path('/usr/bin/git')]
for git in gits:
    if not git.resolve().is_file():parser.error('Git executable does not exist.')
# Reuse the existing exact-executable plus open-private-resource cleanup policy.
cleanup_tree=ast.parse((root/'scripts/test-log-file-drags.py').read_text())
cleanup=next(item for item in cleanup_tree.body if isinstance(item,ast.FunctionDef) and item.name=='retire_owned_helpers')
namespace=dict(os=os,signal=signal,time=time,subprocess=subprocess,Path=Path)
exec(compile(ast.Module(body=[cleanup],type_ignores=[]),'<owned native Cherry Pick/Log helper cleanup>','exec'),namespace)
retire_owned_helpers=namespace['retire_owned_helpers']
generated=root/'build/qa/cherry-pick-native-sources';generated.mkdir(parents=True,exist_ok=True)
# The complete receiver used to be one 2,940-line WMO primary file. Hosted
# Intel swiftc exhausted its 300-second fixture compile budget before launching
# any tests. Preserve the exact source bodies and one runtime entry point, but
# give the non-WMO driver bounded, cohesive primary files. This does not select
# or omit assertions based on the requested runtime focus.
fixture=root/'docs/qa/cherry-pick-native-receiver-2026-10-06.swift'
source=fixture.read_bytes().decode('utf-8')
boundaries=[
    ('ReplayRecovery','verifyNativeSplit'),
    ('RebaseInteractions','verifyLogIntegration'),
    ('LogFileCommands','verifyNativeLogRevertFlags'),
    ('CommitPresentation','verifyNativeCommitVisibleSelection'),
    ('LogNavigation','verifyNativeLogHistoryWalk'),
    ('LogComparisons','verifyNativeLogParentWorkingComparison'),
    ('LogConflicts','verifyNativeLogWorkingConflicts'),
    ('Bisect','verifyNativeBisect'),
    ('Main','verify'),
]
starts=[('Shared',0)]
for name,function in boundaries:
    matches=list(re.finditer(r'^@MainActor func '+re.escape(function)+r'\(',source,re.MULTILINE))
    if len(matches)!=1:raise RuntimeError('Expected exactly one fixture partition boundary: '+function)
    starts.append((name,matches[0].start()))
if [offset for _,offset in starts]!=sorted(set(offset for _,offset in starts)):
    raise RuntimeError('Fixture partition boundaries changed order or overlap.')
imports=source[:source.index('@MainActor func settle(')]
parts=[];partition_sources=[];partition_receipts=[]
for index,(name,start) in enumerate(starts):
    end=starts[index+1][1] if index+1<len(starts) else len(source)
    body=source[start:end];parts.append(body)
    line=source.count('\n',0,start)+1
    path=generated/('CherryPick'+name+'.swift')
    text=(imports if index else '')+'#sourceLocation(file: '+json.dumps(str(fixture))+', line: '+str(line)+')\n'+body
    path.write_bytes(text.encode('utf-8'));partition_sources.append(path)
    partition_receipts.append(dict(name=name,source=str(path.relative_to(root)),original_line=line,
                                   lines=body.count('\n'),body_sha256=hashlib.sha256(body.encode('utf-8')).hexdigest(),
                                   generated_sha256=hashlib.sha256(text.encode('utf-8')).hexdigest()))
reassembled=''.join(parts)
source_hash=hashlib.sha256(source.encode('utf-8')).hexdigest()
declarations=re.findall(r'^@MainActor func (\w+)\(',source,re.MULTILINE)
partition_declarations=[name for part in parts for name in re.findall(r'^@MainActor func (\w+)\(',part,re.MULTILINE)]
if reassembled!=source or partition_declarations!=declarations or reassembled.count('@main struct Receiver')!=1:
    raise RuntimeError('Partitioned fixture did not preserve every original byte, declaration and sole entry point.')
compilation_receipt=dict(source=str(fixture.relative_to(root)),source_sha256=source_hash,
                         reassembled_sha256=hashlib.sha256(reassembled.encode('utf-8')).hexdigest(),
                         exact_reassembly=True,source_lines=source.count('\n'),partition_count=len(parts),
                         declaration_count=len(declarations),entry_point_count=1,
                         ordered_declarations=declarations,partitions=partition_receipts,
                         fixture_mode='per-file',fixture_compile_timeout=600,compile_only=args.compile_only,receiver_launched=False,compiled=False)
receipt_path=root/'build/qa/cherry-pick-native-compilation.json'
receipt_path.write_text(json.dumps(compilation_receipt,indent=2)+'\n')
receiver=build_receiver(root,partition_sources,generated,fixture_mode='per-file',fixture_compile_timeout=600)
compilation_receipt.update(compiled=True,receiver=str(receiver))
receipt_path.write_text(json.dumps(compilation_receipt,indent=2)+'\n')
if args.compile_only:
    print('PASS: complete Cherry Pick receiver compiled/linked from exact source-preserving partitions; no receiver launched.',flush=True)
    raise SystemExit(0)
# Do not replace the formerly unbounded full suite with the receiver helper's
# five-minute default. Its complete assertion set has a separate three-hour cap.
timeout=3*60*60 if args.only in (None,'replay-selection') else 240
results=[]
for index,git in enumerate(gits):
    git=git.absolute()
    with tempfile.TemporaryDirectory(prefix='turtlegit-cherry-pick-check-') as temporary:
        directory=Path(temporary)
        for name in ['home','preferences','temporary','xdg']:(directory/name).mkdir(mode=0o700)
        config=directory/'global.config';config.write_text('')
        environment={key:value for key,value in os.environ.items() if not key.startswith('GIT_') and not key.startswith('TURTLEGIT_NATIVE_')}
        environment.update(DYLD_FRAMEWORK_PATH=str(products),HOME=str(directory/'home'),CFFIXED_USER_HOME=str(directory/'preferences'),
                           TMPDIR=str(directory/'temporary')+'/',XDG_CONFIG_HOME=str(directory/'xdg'),GIT_CONFIG_GLOBAL=str(config),
                           GIT_CONFIG_NOSYSTEM='1',GIT_CONFIG_COUNT='0',TURTLEGIT_TEST_GIT=native_git_invocation(git))
        flags={'TURTLEGIT_NATIVE_REBASE_MENUS_ONLY':args.only=='rebase-menus','TURTLEGIT_NATIVE_REPLAY_SELECTION_ONLY':args.only=='replay-selection','TURTLEGIT_NATIVE_REBASE_LIST_ONLY':args.only=='rebase-list','TURTLEGIT_NATIVE_REFERENCE_ONLY':args.references_only,'TURTLEGIT_NATIVE_MENUS_ONLY':args.menus_only,
               'TURTLEGIT_NATIVE_COMMIT_SELECTION_ONLY':args.commit_selection_only,'TURTLEGIT_NATIVE_LOG_PATHS_ONLY':args.log_paths_only,
               'TURTLEGIT_NATIVE_LOG_DEFERRED_REFRESH_ONLY':args.only=='log-deferred-refresh',
               'TURTLEGIT_NATIVE_LOG_SUBMODULE_ONLY':args.only=='log-submodule',
               'TURTLEGIT_NATIVE_LOG_ADD_MODES_ONLY':args.only=='log-add-modes',
               'TURTLEGIT_NATIVE_LOG_HISTORY_LABELS_ONLY':args.only=='log-history-labels',
               'TURTLEGIT_NATIVE_LOG_REVERT_FLAGS_ONLY':args.only=='log-revert-flags',
               'TURTLEGIT_NATIVE_LOG_INTEGRATION_ONLY':args.only=='log-integration'}
        environment.update({key:'1' if enabled else '0' for key,enabled in flags.items()})
        if args.only:environment['TURTLEGIT_NATIVE_DEFERRED_ROOT']=str(directory/'repository')
        approved={str(git.resolve()),str(Path('/usr/bin/git').resolve())}
        selected=subprocess.run(['/usr/bin/xcrun','--find','git'],capture_output=True,text=True,timeout=10)
        if selected.returncode==0:approved.add(str(Path(selected.stdout.strip()).resolve()))
        if editor.is_file():approved.add(str(editor.resolve()))
        passed=False
        print('Checking native '+(args.only or 'Cherry Pick/replay selection')+' with '+str(git),flush=True)
        try:
            compilation_receipt['receiver_launched']=True
            receipt_path.write_text(json.dumps(compilation_receipt,indent=2)+'\n')
            result=run_receiver([str(receiver)],cwd=root,env=environment,capture_output=True,text=True,timeout=timeout,timeout_sample=directory/'timeout.sample.txt')
            (directory/'receiver.stdout.log').write_text(result.stdout);(directory/'receiver.stderr.log').write_text(result.stderr)
            print(result.stdout,end='');print(result.stderr,end='')
            result.check_returncode()
            focused_markers={'rebase-menus':'PASS: Rebase revision menus, captured references and completion family','replay-selection':'PASS: Cherry Pick selection, mainline, draft Add and replay recovery family','rebase-list':'PASS: Rebase list actions and Preserve family','log-deferred-refresh':'PASS: Log deferred refresh family','log-submodule':'PASS: Log submodule history family','log-add-modes':'PASS: Log Add modes family','log-history-labels':'PASS: Log history labels and native projections family','log-revert-flags':'PASS: Log working-file Revert and flags family','log-integration':'PASS: Log integration source targets, moved-ref refresh and ownership family'}
            passed=args.only is None or focused_markers[args.only] in result.stdout
            if not passed:raise RuntimeError('Focused native receiver exited before final assertions/cleanup')
            results.append(dict(case=args.only or 'default',git=str(git),returncode=result.returncode,passed=True,timeout_seconds=timeout))
            (root/'build/qa/cherry-pick-native-results.json').write_text(json.dumps(results,indent=2)+'\n')
        except BaseException:
            failures=root/'build/qa/native-cherry-pick-failures';failures.mkdir(parents=True,exist_ok=True)
            evidence=Path(tempfile.mkdtemp(prefix=(args.only or 'default')+'-'+str(index)+'-',dir=failures))
            shutil.copytree(directory,evidence,dirs_exist_ok=True,symlinks=True)
            print('Retained private native Cherry Pick/Log evidence: '+str(evidence),flush=True)
            raise
        finally:
            retired=retire_owned_helpers(directory,approved)
            print('Native Cherry Pick/Log owned helper cleanup verified; receiver reaping reported by native_receiver.',flush=True)
            if passed and retired:raise RuntimeError('Native receiver left owned helpers after successful assertions')
