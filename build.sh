#!/bin/zsh
# Builds Brim.app (universal: Apple silicon + Intel).
#   ./build.sh           → build/Brim.app
#   ./build.sh install   → also copy to /Applications and launch
#   ./build.sh release   → also make build/Brim-<version>.dmg and .zip
set -euo pipefail
cd "${0:A:h}"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Info.plist)
APP=build/Brim.app
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/obj
cp Info.plist "$APP/Contents/"
cp AppIcon.icns "$APP/Contents/Resources/"

clang -O2 -fobjc-arc -dynamiclib -arch arm64 -arch x86_64 -mmacosx-version-min=14.0 \
  -framework Foundation -framework AppKit \
  Adapter/MediaAdapter.m -o "$APP/Contents/Resources/MediaAdapter.dylib"


PIDS=()
rm -rf build/obj && mkdir -p build/obj
for ARCH in arm64 x86_64; do
  swiftc -O -swift-version 5 -target $ARCH-apple-macos14.0 Sources/*.swift Shared/*.swift \
    -framework ServiceManagement -framework EventKit -framework IOKit \
    -o build/obj/Brim-$ARCH &
  PIDS+=($!)
done
for P in $PIDS; do wait $P || { echo "Build failed"; exit 1; }; done
lipo -create build/obj/Brim-arm64 build/obj/Brim-x86_64 -output "$APP/Contents/MacOS/Brim"

codesign --force --deep --sign - "$APP" >/dev/null
echo "Built $APP v$VERSION ($(du -sh $APP | cut -f1), $(lipo -archs $APP/Contents/MacOS/Brim))"

case "${1:-}" in
  install)
    pkill -x Brim 2>/dev/null || true; sleep 0.3
    rm -rf /Applications/Brim.app && cp -R "$APP" /Applications/
    open /Applications/Brim.app && echo "Installed and launched /Applications/Brim.app" ;;
  release)
    STAGE=build/dmg; rm -rf $STAGE; mkdir -p $STAGE
    cp -R "$APP" $STAGE/ && ln -s /Applications $STAGE/Applications
    rm -f build/Brim-$VERSION.dmg build/Brim-$VERSION.zip
    hdiutil create -volname "Brim $VERSION" -srcfolder $STAGE -ov -format UDZO build/Brim-$VERSION.dmg >/dev/null
    (cd build && ditto -c -k --keepParent Brim.app Brim-$VERSION.zip)
    rm -rf $STAGE
    shasum -a 256 build/Brim-$VERSION.dmg build/Brim-$VERSION.zip ;;
esac
