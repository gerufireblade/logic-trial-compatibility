#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p 'build/Logic Auto OK.app/Contents/MacOS'
cp Info.plist 'build/Logic Auto OK.app/Contents/Info.plist'
xcrun swiftc -module-cache-path /private/tmp/logic-auto-ok-modules -target arm64-apple-macos13.0 -sdk "$(xcrun --sdk macosx --show-sdk-path)" -framework AppKit -framework ApplicationServices main.swift -o 'build/Logic Auto OK.app/Contents/MacOS/LogicAutoOK'
codesign --force --sign - 'build/Logic Auto OK.app'
codesign --verify --strict 'build/Logic Auto OK.app'
'build/Logic Auto OK.app/Contents/MacOS/LogicAutoOK' --self-test
