#!/bin/zsh
# Builds Brim.app. Usage: ./build.sh [install]   (install copies to /Applications and launches it)
set -euo pipefail
cd "${0:A:h}"
APP=build/Brim.app
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/"
clang -O2 -fobjc-arc -dynamiclib -framework Foundation -framework AppKit \
  -mmacosx-version-min=14.0 Adapter/MediaAdapter.m -o "$APP/Contents/Resources/MediaAdapter.dylib"
swiftc -O -swift-version 5 -target arm64-apple-macos14.0 Sources/*.swift \
  -framework ServiceManagement -framework EventKit -framework IOKit -o "$APP/Contents/MacOS/Brim"
[[ -f AppIcon.icns ]] && cp AppIcon.icns "$APP/Contents/Resources/"
codesign --force --deep --sign - "$APP" >/dev/null
echo "Built $APP ($(du -sh $APP | cut -f1))"
if [[ "${1:-}" == install ]]; then
  pkill -x Brim 2>/dev/null || true; sleep 0.3
  rm -rf /Applications/Brim.app && cp -R "$APP" /Applications/
  open /Applications/Brim.app && echo "Installed and launched /Applications/Brim.app"
fi
