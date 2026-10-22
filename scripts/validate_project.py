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
print(f'PASS: {len(paths)} Swift project references, object references, property lists, shared scheme and local package paths')
print('This is structural validation, not Swift compilation or iPhone testing.')
