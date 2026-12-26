#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/dist/小狗光标.app"
pkill -f "^$app/Contents/MacOS/FetchPup( |$)" || true
swift build -c release
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/FetchPup" "$app/Contents/MacOS/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.fetchpup.cursor</string>
<key>CFBundleName</key><string>小狗光标</string>
<key>CFBundleExecutable</key><string>FetchPup</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleIconFile</key><string>Puppy</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
if [[ -f Puppy.icns ]]; then cp Puppy.icns "$app/Contents/Resources/"; fi
codesign --force --sign - "$app"
if [[ ${1:-} == --verify ]]; then
    : > dist/check.txt
    /usr/bin/open -n "$app" --args --verify
    sleep 2
    pgrep -x FetchPup
    cat dist/check.txt
    test -s dist/check.txt
else
    /usr/bin/open -n "$app"
fi
