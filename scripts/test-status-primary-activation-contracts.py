#!/usr/bin/env python3
"""Offline selection/ownership contracts for the selected-activation runner."""
import contextlib
import io
import json
from pathlib import Path
import runpy
import shutil
import subprocess
import sys
import tempfile
import types
import unittest
from unittest.mock import patch

ROOT=Path(__file__).resolve().parent.parent


class SelectedActivationContracts(unittest.TestCase):
    def exercise(self,arguments,fail_at=None,unknown_cleanup=False):
        builds,calls,events=[],[],[]
        with tempfile.TemporaryDirectory(prefix='selected-activation-contract-') as temporary:
            root=Path(temporary);scripts=root/'scripts';scripts.mkdir()
            for name in ['test-status-primary-activation.py','test-log-file-drags.py']:
                shutil.copy2(ROOT/'scripts'/name,scripts/name)
            driver=scripts/'test-status-primary-activation.py'
            def build(_,sources,folder):
                builds.append([source.name for source in sources]);return folder/'offline-receiver'
            def receive(command,**kwargs):
                env=kwargs['env'];context=Path(command[1]).parent
                selected=env['TURTLEGIT_STATUS_PRIMARY_ONLY'];form=env.get('TURTLEGIT_STATUS_PRIMARY_REPLAY_FORM')
                self.assertEqual(Path(command[1]).name,'repository')
                for key in ['HOME','CFFIXED_USER_HOME','TMPDIR','XDG_CONFIG_HOME']:
                    path=Path(env[key]);self.assertEqual(path.parent,context);self.assertEqual(path.stat().st_mode&0o777,0o700)
                self.assertTrue(env['TMPDIR'].endswith('/'));self.assertEqual(Path(env['GIT_CONFIG_GLOBAL']).parent,context)
                self.assertEqual(env['GIT_CONFIG_NOSYSTEM'],'1');self.assertEqual(env['GIT_CONFIG_COUNT'],'0')
                self.assertNotIn('GIT_UNRELATED_INHERITED',env)
                self.assertEqual(kwargs['timeout'],180);self.assertTrue(kwargs['capture_output'] and kwargs['text'])
                self.assertEqual(Path(kwargs['timeout_sample']).parent,context)
                phase=Path(env['TURTLEGIT_STATUS_PRIMARY_PHASE_LOG']);self.assertEqual(phase.parent,context)
                phase.write_text('actual native phase\n')
                calls.append((command[2],selected,form,str(context)));events.append(('receive',str(context)))
                if len(calls)==fail_at:raise subprocess.TimeoutExpired(command,180,output=b'complete native stdout',stderr=b'complete native stderr')
                return subprocess.CompletedProcess(command,0,'PASS: Source status primary activation\n','')
            def process(command,**kwargs):
                if command[:3]==['/usr/bin/xcrun','--find','git']:
                    return subprocess.CompletedProcess(command,0,'/fake/system\n','')
                if command[:3]==['/usr/sbin/lsof','-t','+D']:
                    events.append(('cleanup',command[-1]))
                    return subprocess.CompletedProcess(command,2 if unknown_cleanup else 1,'','')
                raise AssertionError('Unexpected offline process: '+str(command))
            native=types.ModuleType('native_receiver');native.build_receiver=build;native.run_receiver=receive
            failure=None
            with patch.dict(sys.modules,{'native_receiver':native}),patch.object(sys,'argv',[str(driver)]+arguments),patch.object(subprocess,'run',side_effect=process),patch.dict('os.environ',{'GIT_UNRELATED_INHERITED':'ignored','TURTLEGIT_STATUS_PRIMARY_REPLAY_FORM':'inherited-invalid'}),contextlib.redirect_stdout(io.StringIO()):
                try:runpy.run_path(str(driver),run_name='__main__')
                except Exception as error:failure=error
            evidence=[]
            for path in (root/'build/qa').glob('status-primary-activation-*-failed-*'):
                evidence.append({'failure':json.loads((path/'failure.json').read_text()),'stdout':(path/'stdout.log').read_text(),'stderr':(path/'stderr.log').read_text(),'phase':(path/'phase.log').read_text(),'repository':(path/'repository').is_dir()})
            return builds,calls,events,failure,evidence

    def test_reported_family_preserves_each_form_both_engines_and_cleanup(self):
        builds,calls,events,error,_=self.exercise(['--only','sync','--only','replay','--git','/fake/system','--git','/fake/bundled'])
        self.assertIsNone(error);self.assertEqual(len(builds),1);self.assertEqual(len(builds[0]),6)
        expected=[(git,selected,form) for git in ['/fake/system','/fake/bundled'] for selected,form in [('sync',None),('replay','rebase'),('replay','cherry-pick')]]
        self.assertEqual([row[:3] for row in calls],expected)
        self.assertEqual(len({row[3] for row in calls}),6)
        # The ownership helper may inspect a drained context repeatedly. Each
        # receiver must still be followed by its own cleanup before the next.
        boundaries=[event for index,event in enumerate(events) if index==0 or event!=events[index-1]]
        self.assertEqual(boundaries,[event for row in calls for event in [('receive',row[3]),('cleanup',row[3])]])

    def test_default_retains_connected_primary_family_before_sync_and_replay(self):
        builds,calls,_,error,_=self.exercise(['--git','/fake/system','--git','/fake/bundled'])
        self.assertIsNone(error);self.assertEqual(len(builds),1)
        self.assertEqual([row[:3] for row in calls],[(git,selected,form) for git in ['/fake/system','/fake/bundled'] for selected,form in [('legacy,status,log,add-resolve',None),('sync',None),('replay','rebase'),('replay','cherry-pick')]])

    def test_reordered_duplicate_selectors_keep_original_order_without_extra_forms(self):
        _,calls,_,error,_=self.exercise(['--only','replay','--only','sync','--only','replay','--git','/fake/system'])
        self.assertIsNone(error);self.assertEqual([row[1:3] for row in calls],[('sync',None),('replay','rebase'),('replay','cherry-pick')])
        _,calls,_,error,_=self.exercise(['--only','status','--only','legacy','--only','add-resolve','--git','/fake/system'])
        self.assertIsNone(error);self.assertEqual([row[1:3] for row in calls],[('legacy,status,add-resolve',None)])

    def test_timeout_retains_complete_cohort_evidence_and_stops_after_cleanup(self):
        _,calls,events,error,evidence=self.exercise(['--only','sync','--only','replay','--git','/fake/system','--git','/fake/bundled'],fail_at=2)
        self.assertIsInstance(error,subprocess.TimeoutExpired);self.assertEqual(len(calls),2)
        self.assertEqual(events[-1],('cleanup',calls[-1][3]));self.assertEqual(len(evidence),1)
        receipt=evidence[0];self.assertEqual(receipt['failure']['cohort'],'rebase');self.assertEqual(receipt['failure']['receiver_timeout_seconds'],180)
        self.assertEqual(receipt['stdout'],'complete native stdout');self.assertEqual(receipt['stderr'],'complete native stderr')
        self.assertEqual(receipt['phase'],'actual native phase\n');self.assertTrue(receipt['repository'])

    def test_unknown_cleanup_refuses_continuation(self):
        _,calls,events,error,_=self.exercise(['--only','sync','--only','replay','--git','/fake/system'],unknown_cleanup=True)
        self.assertIsInstance(error,RuntimeError);self.assertEqual(len(calls),1)
        self.assertEqual(events[-1],('cleanup',calls[0][3]))


if __name__=='__main__':unittest.main()
