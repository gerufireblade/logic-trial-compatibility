#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p 'build/Logic Auto OK.app/Contents/MacOS'
cp Info.plist 'build/Logic Auto OK.app/Contents/Info.plist'
xcrun swiftc -module-cache-path /private/tmp/logic-auto-ok-modules -target arm64-apple-macos13.0 -sdk "$(xcrun --sdk macosx --show-sdk-path)" -framework AppKit -framework ApplicationServices main.swift -o 'build/Logic Auto OK.app/Contents/MacOS/LogicAutoOK'
codesign --force --sign - 'build/Logic Auto OK.app'
codesign --verify --strict 'build/Logic Auto OK.app'
'build/Logic Auto OK.app/Contents/MacOS/LogicAutoOK' --self-test
mkdir -p 'build/Open Logic Pro.app/Contents/MacOS' 'build/Open Logic Pro.app/Contents/Resources'
python3 - <<'PY'
from pathlib import Path
import plistlib, shutil
p = Path('build/Open Logic Pro.app/Contents')
metadata = {'CFBundleIdentifier':'local.gian.OpenLogicPro','CFBundleName':'Open Logic Pro','CFBundleDisplayName':'Open Logic Pro','CFBundleExecutable':'OpenLogic','CFBundlePackageType':'APPL','CFBundleVersion':'1','CFBundleShortVersionString':'1.0.0','LSUIElement':True,'LSMinimumSystemVersion':'13.0'}
icon = Path('/Applications/Logic Pro.app/Contents/Resources/AppIcon.icns')
if icon.exists():
    shutil.copy2(icon, p / 'Resources/AppIcon.icns')
    metadata['CFBundleIconFile'] = 'AppIcon.icns'
(p / 'Info.plist').write_bytes(plistlib.dumps(metadata))
PY
xcrun swiftc -module-cache-path /private/tmp/logic-auto-ok-modules -target arm64-apple-macos13.0 -sdk "$(xcrun --sdk macosx --show-sdk-path)" -framework AppKit OpenLogic.swift -o 'build/Open Logic Pro.app/Contents/MacOS/OpenLogic'
codesign --force --sign - 'build/Open Logic Pro.app'
codesign --verify --strict 'build/Open Logic Pro.app'
