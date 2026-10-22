"""Verify checked-in project paths and XML using Python stdlib. Not an iOS build."""
from pathlib import Path
import plistlib
import re
import xml.etree.ElementTree as ET
root=Path(__file__).resolve().parents[1]
project=(root/'ios/Momentum.xcodeproj/project.pbxproj').read_text()
objects=set(re.findall(r'^([A-F0-9]{24}) = ',project,re.M))
refs=set(re.findall(r'\b[A-F0-9]{24}\b',project))
assert refs<=objects, f'Dangling Xcode object IDs: {refs-objects}'
paths=re.findall(r'lastKnownFileType = sourcecode.swift; path = "([^"]+)";',project)
assert paths, 'No Swift files in project'
for path in paths:assert (root/'ios'/path).is_file(),path
app_sources={p.relative_to(root/'ios').as_posix() for p in (root/'ios/Momentum').rglob('*.swift')}
assert app_sources<=set(paths),'App sources missing from project'
for pattern in ['*.plist','*.entitlements','*.xcprivacy']:
 for p in (root/'ios').rglob(pattern):plistlib.loads(p.read_bytes())
for p in (root/'ios').rglob('*.xcscheme'):ET.parse(p)
assert (root/'Core/Package.swift').is_file()
shared_sources={'../'+p.relative_to(root).as_posix() for p in (root/'Core/Sources/FitnessCore').rglob('*.swift')}
assert shared_sources<=set(paths),'Shared calculation source missing from app project'
assert 'XCSwiftPackageProductDependency' not in project,'App must compile core directly, not load a separate module'
app_target=re.search(r'isa = PBXSourcesBuildPhase;.*?files = \((.*?)\);',project).group(1)
for path in shared_sources:
 file_id=re.search(r'^([A-F0-9]{24}) = \{ isa = PBXFileReference;[^\n]*path = "'+re.escape(path)+r'";',project,re.M).group(1)
 build_id=re.search(r'^([A-F0-9]{24}) = \{ isa = PBXBuildFile; fileRef = '+file_id+r';',project,re.M).group(1)
 assert build_id in app_target,'Shared source is referenced but not compiled by the app'
for p in (root/'ios').rglob('*.swift'):
 assert not re.search(r'^import FitnessCore$',p.read_text(),re.M),f'Stale module import: {p}'
assert 'MOMENTUM_APP_TESTS' in project,'Shared tests must import the app module in Xcode'

print(f'PASS: {len(paths)} Swift project references, object references, property lists, shared scheme and shared calculation source membership')
print('This is structural validation, not Swift compilation or iPhone testing.')
