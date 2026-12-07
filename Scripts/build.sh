#!/bin/bash
set -euo pipefail
project_dir="$(cd "$(dirname "$0")/.." && pwd)"
build_dir="$(mktemp -d "${TMPDIR:-/tmp}/mason-welcome.XXXXXX")"
trap 'rm -rf "$build_dir"' EXIT
app="$build_dir/Mason Welcome.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$project_dir/dist"
xcrun swiftc -O -target "$(uname -m)-apple-macosx14.0" -module-cache-path "${MASON_SWIFT_MODULE_CACHE:-$build_dir/cache}" \
  "$project_dir"/Sources/*.swift -o "$app/Contents/MacOS/MasonWelcome" \
  -framework AppKit -framework AVFoundation -framework SwiftUI -framework CoreImage -framework CoreText
cp "$project_dir/Resources/intro-template.mp4" "$project_dir/Resources/glass-template.mp4" "$project_dir/Resources/classic-clean-poster.jpg" "$project_dir/Resources/glass-clean-poster.jpg" "$project_dir/Resources/intro.mp4" "$project_dir/Resources/shape.json" "$project_dir/Resources/glass.mp4" "$project_dir/Resources/glass-poster.jpg" "$project_dir/Resources/classic-poster.jpg" "$project_dir/Resources/glass-backdrop.jpg" "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>MasonWelcome</string>
<key>CFBundleIdentifier</key><string>local.mason.welcome</string>
<key>CFBundleName</key><string>Mason Welcome</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>5</string>
<key>CFBundleShortVersionString</key><string>1.3.1</string>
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
