"""Generate the checked-in project deterministically; no third-party generator needed."""
from pathlib import Path
import hashlib
root=Path(__file__).resolve().parents[1]
def uid(s):return hashlib.sha256(s.encode()).hexdigest()[:24].upper()
def ref(s):return uid(s)
objects=[]
def obj(k,s):objects.append(f'{ref(k)} = {{ {s} }};')
def ids(keys):return '('+','.join(ref(k) for k in keys)+',)'
def quoted(s):return '"'+str(s).replace('\\','\\\\').replace('"','\\"')+'"'
sources=sorted(p.relative_to(root/'ios').as_posix() for p in (root/'ios/Momentum').rglob('*.swift'))
tests=sorted(p.relative_to(root/'ios').as_posix() for p in (root/'ios/MomentumTests').rglob('*.swift'))
# Core package tests also run in the iOS XCTest target, avoiding reliance on a separate scheme.
core_tests=sorted('../'+p.relative_to(root).as_posix() for p in (root/'Core/Tests').rglob('*.swift'))
for path in sources+tests+core_tests:
 obj('file:'+path,f'isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {quoted(path)}; sourceTree = "<group>";')
 obj('build:'+path,f'isa = PBXBuildFile; fileRef = {ref("file:"+path)};')
for name,kind in [('Momentum.app','wrapper.application'),('MomentumTests.xctest','wrapper.cfbundle')]:obj(name,f'isa = PBXFileReference; explicitFileType = {kind}; path = {quoted(name)}; sourceTree = BUILT_PRODUCTS_DIR;')
obj('privacy','isa = PBXFileReference; lastKnownFileType = text.xml; path = Momentum/Resources/PrivacyInfo.xcprivacy; sourceTree = "<group>";')
obj('privacyBuild',f'isa = PBXBuildFile; fileRef = {ref("privacy")};')
obj('products',f'isa = PBXGroup; children = {ids(["Momentum.app","MomentumTests.xctest"])}; name = Products; sourceTree = "<group>";')
obj('main',f'isa = PBXGroup; children = {ids(["file:"+p for p in sources+tests+core_tests]+["privacy","products"])}; sourceTree = "<group>";')
obj('package','isa = XCLocalSwiftPackageReference; relativePath = ../Core;')
for target,paths in [('app',sources),('tests',tests+core_tests)]:
 obj(target+'Core',f'isa = XCSwiftPackageProductDependency; package = {ref("package")}; productName = FitnessCore;')
 obj(target+'CoreBuild',f'isa = PBXBuildFile; productRef = {ref(target+"Core")};')
 obj(target+'Sources',f'isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = {ids(["build:"+p for p in paths])}; runOnlyForDeploymentPostprocessing = 0;')
 obj(target+'Frameworks',f'isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = {ids([target+"CoreBuild"])}; runOnlyForDeploymentPostprocessing = 0;')
 obj(target+'Resources',f'isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = '+(ids(['privacyBuild']) if target=='app' else '()')+'; runOnlyForDeploymentPostprocessing = 0;')
obj('proxy',f'isa = PBXContainerItemProxy; containerPortal = {ref("project")}; proxyType = 1; remoteGlobalIDString = {ref("appTarget")}; remoteInfo = Momentum;')
obj('dependency',f'isa = PBXTargetDependency; target = {ref("appTarget")}; targetProxy = {ref("proxy")};')
for target,name,product in [('app','Momentum','Momentum.app'),('tests','MomentumTests','MomentumTests.xctest')]:
 deps=ids(['dependency']) if target=='tests' else '()'
 obj(target+'Target',f'isa = PBXNativeTarget; buildConfigurationList = {ref(target+"Config")}; buildPhases = {ids([target+"Sources",target+"Frameworks",target+"Resources"])}; buildRules = (); dependencies = {deps}; name = {name}; packageProductDependencies = {ids([target+"Core"])}; productName = {name}; productReference = {ref(product)}; productType = '+quoted('com.apple.product-type.bundle.unit-test' if target=='tests' else 'com.apple.product-type.application')+';')
for scope in ['project','app','tests']:
 for mode in ['Debug','Release']:
  settings={'SWIFT_VERSION':'5.0','IPHONEOS_DEPLOYMENT_TARGET':'17.0','SDKROOT':'iphoneos','CLANG_ENABLE_MODULES':'YES','CODE_SIGN_STYLE':'Automatic','TARGETED_DEVICE_FAMILY':'1'}
  if scope=='project':settings.update({'SWIFT_OPTIMIZATION_LEVEL':'-Onone' if mode=='Debug' else '-O','DEBUG_INFORMATION_FORMAT':'dwarf' if mode=='Debug' else 'dwarf-with-dsym','ENABLE_TESTABILITY':'YES' if mode=='Debug' else 'NO','SWIFT_ACTIVE_COMPILATION_CONDITIONS':'DEBUG' if mode=='Debug' else ''})
  else:
   settings.update({'PRODUCT_NAME':'$(TARGET_NAME)','PRODUCT_BUNDLE_IDENTIFIER':'com.personal.momentum'+('.tests' if scope=='tests' else ''),'SUPPORTED_PLATFORMS':'iphoneos iphonesimulator','SUPPORTS_MACCATALYST':'NO','SWIFT_EMIT_LOC_STRINGS':'YES','LD_RUNPATH_SEARCH_PATHS':'$(inherited) @executable_path/Frameworks'})
   if scope=='app':settings.update({'INFOPLIST_FILE':'Momentum/Resources/Info.plist','CODE_SIGN_ENTITLEMENTS':'Momentum/Resources/Momentum.entitlements','GENERATE_INFOPLIST_FILE':'NO'})
   else:settings.update({'GENERATE_INFOPLIST_FILE':'YES','TEST_HOST':'$(BUILT_PRODUCTS_DIR)/Momentum.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Momentum','BUNDLE_LOADER':'$(TEST_HOST)'})
  values=' '.join(f'{k} = {quoted(v)};' for k,v in settings.items())
  obj(scope+mode,f'isa = XCBuildConfiguration; buildSettings = {{ {values} }}; name = {mode};')
 obj(scope+'Config',f'isa = XCConfigurationList; buildConfigurations = {ids([scope+"Debug",scope+"Release"])}; defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;')
obj('project',f'isa = PBXProject; attributes = {{ BuildIndependentTargetsInParallel = YES; LastUpgradeCheck = 1600; TargetAttributes = {{ {ref("appTarget")} = {{ CreatedOnToolsVersion = 16.0; SystemCapabilities = {{ com.apple.HealthKit = {{ enabled = 1; }}; }}; }}; {ref("testsTarget")} = {{ CreatedOnToolsVersion = 16.0; TestTargetID = {ref("appTarget")}; }}; }}; }}; buildConfigurationList = {ref("projectConfig")}; compatibilityVersion = "Xcode 14.0"; developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en,Base); mainGroup = {ref("main")}; productRefGroup = {ref("products")}; projectDirPath = ""; projectRoot = ""; packageReferences = {ids(["package"])}; targets = {ids(["appTarget","testsTarget"])};')
out='// !$*UTF8*$!\n{ archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n'+'\n'.join(objects)+f'\n}}; rootObject = {ref("project")}; }}\n'
(root/'ios/Momentum.xcodeproj/project.pbxproj').write_text(out)
scheme=f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{ref('appTarget')}" BuildableName="Momentum.app" BlueprintName="Momentum" ReferencedContainer="container:Momentum.xcodeproj"/></BuildActionEntry></BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables><TestableReference skipped="NO"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{ref('testsTarget')}" BuildableName="MomentumTests.xctest" BlueprintName="MomentumTests" ReferencedContainer="container:Momentum.xcodeproj"/></TestableReference></Testables></TestAction>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugServiceExtension="internal" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{ref('appTarget')}" BuildableName="Momentum.app" BlueprintName="Momentum" ReferencedContainer="container:Momentum.xcodeproj"/></BuildableProductRunnable></LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugServiceExtension="internal"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{ref('appTarget')}" BuildableName="Momentum.app" BlueprintName="Momentum" ReferencedContainer="container:Momentum.xcodeproj"/></BuildableProductRunnable></ProfileAction>
<AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>'''
folder=root/'ios/Momentum.xcodeproj/xcshareddata/xcschemes';folder.mkdir(parents=True,exist_ok=True);(folder/'Momentum.xcscheme').write_text(scheme)
print('Generated Xcode project with',len(sources),'app files and',len(tests+core_tests),'test files')
