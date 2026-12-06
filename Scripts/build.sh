#!/bin/bash
set -euo pipefail
project_dir="$(cd "$(dirname "$0")/.." && pwd)"
build_dir="$(mktemp -d "${TMPDIR:-/tmp}/mason-welcome.XXXXXX")"
trap 'rm -rf "$build_dir"' EXIT
app="$build_dir/Mason Welcome.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$project_dir/dist"
xcrun swiftc -target "$(uname -m)-apple-macosx14.0" -module-cache-path "$build_dir/cache" \
  "$project_dir/Sources/Welcome.swift" -o "$app/Contents/MacOS/MasonWelcome" \
  -framework AppKit -framework AVFoundation
cp "$project_dir/Resources/intro.mp4" "$project_dir/Resources/shape.json" "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>MasonWelcome</string>
<key>CFBundleIdentifier</key><string>local.mason.welcome</string>
<key>CFBundleName</key><string>Mason Welcome</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
xattr -cr "$app"
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
"$app/Contents/MacOS/MasonWelcome" --self-test
# Package in a temporary directory first, avoiding cloud-folder metadata.
ditto -c -k --norsrc --keepParent "$app" "$build_dir/Mason-Welcome-$(uname -m).zip"
cp "$build_dir/Mason-Welcome-$(uname -m).zip" "$project_dir/dist/"
printf 'Built: %s\n' "$project_dir/dist/Mason-Welcome-$(uname -m).zip"
