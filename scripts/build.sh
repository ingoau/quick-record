#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

build_flags=(-c release --arch arm64 --arch x86_64)
swift build "${build_flags[@]}" --product QuickRecord
bin="$(swift build "${build_flags[@]}" --show-bin-path)/QuickRecord"
archs="$(lipo -archs "$bin")"
[[ "$archs" == *arm64* && "$archs" == *x86_64* ]] || { echo "Missing architecture in $archs" >&2; exit 1; }

mkdir -p dist
stage="$(mktemp -d "$PWD/.build/package.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
app="$stage/image/Quick Record.app"
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources" "$stage/App.iconset"
cp "$bin" "$contents/MacOS/QuickRecord"
cp Resources/Info.plist "$contents/Info.plist"
# Use the numeric prefix of release tags (e.g. v1.2.3-beta) for the bundle.
if [[ ${1:-} =~ ^[vV]?([0-9]+(\.[0-9]+){0,2}) ]]; then
    plutil -replace CFBundleShortVersionString -string "${BASH_REMATCH[1]}" "$contents/Info.plist"
fi
plutil -replace CFBundleVersion -string "${GITHUB_RUN_NUMBER:-1}" "$contents/Info.plist"
swift scripts/icon.swift "$stage/App.iconset"
iconutil -c icns "$stage/App.iconset" -o "$contents/Resources/QuickRecord.icns"
codesign --force --sign - "$app"
codesign --verify --strict --verbose "$app"
ln -s /Applications "$stage/image/Applications"
hdiutil create -quiet -ov -volname "Quick Record" -srcfolder "$stage/image" -format UDZO dist/Quick-Record.dmg
hdiutil verify -quiet dist/Quick-Record.dmg
ditto "$app" "dist/Quick Record.app"
echo "Built dist/Quick Record.app and dist/Quick-Record.dmg"
