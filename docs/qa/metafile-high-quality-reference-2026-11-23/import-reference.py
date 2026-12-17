#!/usr/bin/env python3
"""Import independent Windows bytes without rendering or modifying any pixels."""
import argparse
import hashlib
import json
import re
from pathlib import Path, PureWindowsPath
import struct

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--capture', type=Path, default=HERE/'windows-capture')
parser.add_argument('--output', type=Path, default=ROOT/'Tests/TurtleGitCoreTests/Fixtures/Metafile/Interpolation/HighQuality')
parser.add_argument('--check', action='store_true')
args = parser.parse_args()

def sha(data): return hashlib.sha256(data).hexdigest()
def read_json(path): return json.loads(path.read_text(encoding='utf-8-sig'))
ledger = read_json(args.capture/'sha256.json')
hashes = {}
for entry in ledger:
    name = PureWindowsPath(entry['Path']).name
    assert name not in hashes, 'Ambiguous captured leaf: '+name
    hashes[name] = entry['Hash'].lower()
def verified(name):
    assert Path(name).name == name and '\\' not in name, name
    data = (args.capture/'output'/name).read_bytes()
    assert sha(data) == hashes[name], 'Captured hash mismatch: '+name
    return data

observations = json.loads(verified('observations.json').decode('utf-8-sig'))
assert observations['schema'] == 1
cases = observations['cases']
assert observations['completedCaseCount'] == len(cases) and cases
original_report = json.loads(verified('original-observations.json').decode('utf-8-sig'))
original_cases = original_report['cases']
assert len(original_cases) == 8
cases = cases + original_cases
names = [case['name'] for case in cases]
assert len(set(names)) == len(names)
manifest = dict(schema=1,
    source='Independent Windows GDI+ recording and Metafile/Picture playback; raw captured straight RGBA, no TurtleGit renderer or reference pixel changes',
    pixel_format='Complete top-down straight RGBA including zero-alpha RGB. Picture and natural playback remain separate.',
    platform=read_json(args.capture/'environment.json'),
    runtime_versions=read_json(args.capture/'runtime-versions.json'),
    capture_sha256=hashes,
    capture_recovery=observations.get('recovery'),
    continuation_provenance=(args.capture/'continuation-provenance.txt').read_text(encoding='utf-8-sig'),
    observations_sha256=hashes['observations.json'],original_observations_sha256=hashes['original-observations.json'],
    completedCaseCount=len(cases),cases=[])
outputs = {}
originals = set()
for case in cases:
    name = case['name']
    assert name and Path(name).name == name and '\\' not in name, name
    width = int(case.get('width',observations.get('width',0)))
    height = int(case.get('height',observations.get('height',0)))
    assert width > 0 and height > 0
    wire = verified(name+'.emf')
    assert len(wire) >= 88 and struct.unpack_from('<I',wire)[0] == 1
    def consumer_status(consumer):
        if 'consumers' not in case:
            return 0  # Main capture checked every playback operation.
        result = case['consumers'][consumer]
        if result['status'] == 'success':
            assert 'rgba' in result
            return 0
        assert result['status'] == 'failure' and 'rgba' not in result
        match = re.search(r'status=(\d+)$',result['diagnostic'])
        assert match, 'Missing exact checked GpStatus diagnostic: '+name
        return int(match.group(1))
    natural_status,picture_status = consumer_status('natural'),consumer_status('picture')
    item = dict(case,width=width,height=height,file=name+'.emf',emf_sha256=sha(wire),
        naturalStatus=natural_status,pictureStatus=picture_status,
        header_bounds=list(struct.unpack_from('<4i',wire,8)),
        header_frame_100mm=list(struct.unpack_from('<4i',wire,24)),
        header_device_pixels=list(struct.unpack_from('<2i',wire,72)),
        header_device_mm=list(struct.unpack_from('<2i',wire,80)))
    for consumer,status in [('natural',natural_status),('picture',picture_status)]:
        captured_name = case.get('consumers',{}).get(consumer,{}).get('rgba',name+'-'+consumer+'.rgba')
        field = consumer.capitalize()
        if status == 0:
            rgba = verified(captured_name)
            assert len(rgba) == width*height*4, name
            item['expected'+field] = name+'.'+consumer+'.rgba'
            item[consumer+'_sha256'] = sha(rgba)
            outputs[item['expected'+field]] = rgba
        else:
            assert captured_name not in hashes, 'Failed consumer must not supply successful-looking pixels: '+name
    if case['kind'] == 'original-copy':
        mode = int(case['mode']);assert mode in [2,4,6,7]
        historical = ROOT/f'Tests/TurtleGitCoreTests/Fixtures/Metafile/Interpolation/refused-mode-{mode}.emf'
        assert wire == historical.read_bytes(), 'Historical source changed: '+name
        assert (width,height) == (97,65)
        item['historicalFixture'] = '../'+historical.name
        originals.add(mode)
    if case['kind'] == 'original-mode0-control':
        original = (ROOT/case['originalFixture']).read_bytes()
        assert len(wire) == len(original)
        changed = [offset for offset,(before,after) in enumerate(zip(original,wire)) if before != after]
        assert len(changed) == 1 and changed == case['changedOffsets']
        assert case['changedBytes'] == case['propertyCount'] == 1
        assert original[changed[0]] == case['sourceMode'] and wire[changed[0]] == 0
    manifest['cases'].append(item)
    outputs[item['file']] = wire
assert originals == {2,4,6,7}, 'Keep all four original valid-mode inputs and actual consumer statuses unchanged'
roles = observations.get('nativeRoles')
if roles:
    assert set(roles) == {'compare','replacement','conflictBase','conflictTheirs','conflictMine'}
    assert all(value in names for value in roles.values())
    indexed = {case['name']:case for case in manifest['cases']}
    roles = dict(roles)
    if roles['conflictBase'] == 'original-mode2':
        manifest['nativeRoleAmendment'] = dict(field='conflictBase',recorded='original-mode2',selected='opaque-p0-integer-api2',reason='The planned synthetic input did not produce successful independent Windows Picture pixels; use a successful native recorded input. No wire or pixel reference changed.')
        roles['conflictBase'] = 'opaque-p0-integer-api2'
    assert all(indexed[value]['pictureStatus'] == 0 for value in roles.values()), 'Native roles need actual successful Picture bytes'
    manifest['nativeRoles'] = roles
consumer_cases = observations.get('consumerCases')
if consumer_cases:
    assert len(set(consumer_cases)) == len(consumer_cases) and all(name in names for name in consumer_cases)
    manifest['consumerCases'] = consumer_cases
outputs['manifest.json'] = (json.dumps(manifest,indent=2)+'\n').encode()
for name,data in outputs.items():
    target = args.output/name
    if args.check or target.exists():
        assert target.read_bytes() == data, 'Refuse overwritten imported bytes: '+str(target)
    else:
        target.parent.mkdir(parents=True,exist_ok=True)
        target.write_bytes(data)
print(('Checked' if args.check else 'Imported')+' '+str(len(cases))+' independent Windows high-quality cases; source and pixels unchanged.')
