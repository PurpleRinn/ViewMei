import json
import plistlib
from pathlib import Path
app = Path('build/ViewMei.app/Contents')
identity='dev.viewmei.reader'
markdown='net.daringfireball.markdown'
version=json.loads(Path('package.json').read_text())['version']
def save(to, data):
    to.write_bytes(plistlib.dumps(data))
def common(name,kind,suffix=''):
    return dict(CFBundleName=name,CFBundleExecutable=name,CFBundleDisplayName=name,
        CFBundleIdentifier=identity+suffix,CFBundleInfoDictionaryVersion='6.0',CFBundlePackageType=kind,
        CFBundleVersion='10',CFBundleShortVersionString=version,LSMinimumSystemVersion='14.0',
        CFBundleDevelopmentRegion='ko',CFBundleLocalizations=['ko','en'])
save(app/'Info.plist',dict(**common('ViewMei','APPL'),NSPrincipalClass='NSApplication',
    SUPublicEDKey='xn6SQWhsJl7RLrNm5bF+QvSe08u+30HOjS6gd6e0UUI=',
    SUEnableInstallerLauncherService=True, SUVerifyUpdateBeforeExtraction=True,
    SURequireSignedFeed=True, SUAllowsKeyRotationBeforeExtraction=False,
    SUEnableAutomaticChecks=False, SUAutomaticallyUpdate=False, SUAllowsAutomaticUpdates=False,
    SUShowReleaseNotes=False,
    CFBundleIconFile='ViewMei.icns', NSHighResolutionCapable=True, NSAppTransportSecurity={'NSAllowsArbitraryLoads':False},
    CFBundleDocumentTypes=[dict(CFBundleTypeName='Markdown',CFBundleTypeRole='Viewer',LSHandlerRank='Alternate',LSItemContentTypes=[markdown])],
    UTImportedTypeDeclarations=[dict(UTTypeIdentifier=markdown,UTTypeDescription='Markdown',UTTypeConformsTo=['public.plain-text'],
        UTTypeTagSpecification={'public.filename-extension':['md','markdown'],'public.mime-type':'text/markdown'})]))
save(app/'PlugIns/ViewMeiPreview.appex/Contents/Info.plist',dict(**common('ViewMeiPreview','XPC!','.preview'),
    NSExtension=dict(NSExtensionPointIdentifier='com.apple.quicklook.preview',
        NSExtensionPrincipalClass='ViewMeiPreview.PreviewProvider',
        NSExtensionAttributes=dict(QLIsDataBasedPreview=True,QLSupportsSearchableItems=False,QLSupportedContentTypes=[markdown]))))
save(Path('build/reader.entitlements'),{'com.apple.security.app-sandbox':True,'com.apple.security.files.user-selected.read-only':True})
# WKWebView requires the client entitlement even when the document CSP blocks all requests.
save(Path('build/app.entitlements'),{'com.apple.security.app-sandbox':True,'com.apple.security.files.user-selected.read-only':True,'com.apple.security.network.client':True,
    'com.apple.security.temporary-exception.mach-lookup.global-name':[identity+'-spks',identity+'-spki']})
