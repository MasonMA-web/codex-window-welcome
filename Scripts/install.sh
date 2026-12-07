#!/bin/bash
set -euo pipefail
project_dir="$(cd "$(dirname "$0")/.." && pwd)"
label="local.mason.welcome"
app="$HOME/Applications/Mason Welcome.app"
agent="$HOME/Library/LaunchAgents/$label.plist"
if ! /usr/bin/mdfind 'kMDItemCFBundleIdentifier == "com.openai.codex"' | /usr/bin/head -1 | /usr/bin/grep -q .; then
  printf 'Note: install the Codex/ChatGPT desktop app (com.openai.codex) before testing.\n'
fi
bash "$project_dir/Scripts/build.sh"
mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
staging="$(mktemp -d "${TMPDIR:-/tmp}/mason-install.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
ditto -x -k "$project_dir/dist/Mason-Welcome-$(uname -m).zip" "$staging"
codesign --verify --deep --strict "$staging/Mason Welcome.app"
launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
# Replace the complete bundle so obsolete files cannot break its signature.
if [[ -e "$app" ]]; then mv "$app" "$staging/previous.app"; fi
if ! { ditto --norsrc "$staging/Mason Welcome.app" "$app" && codesign --verify --deep --strict "$app"; }; then
  rm -rf "$app"
  if [[ -d "$staging/previous.app" ]]; then mv "$staging/previous.app" "$app"; fi
  if [[ -f "$agent" ]]; then launchctl bootstrap "gui/$(id -u)" "$agent" 2>/dev/null || true; fi
  printf 'Update failed; the previous app was restored.\n' >&2
  exit 1
fi
/usr/bin/plutil -create xml1 "$agent" 2>/dev/null || true
/usr/libexec/PlistBuddy -c Clear "$agent"
/usr/libexec/PlistBuddy -c "Add :Label string $label" "$agent"
/usr/libexec/PlistBuddy -c 'Add :ProgramArguments array' "$agent"
/usr/libexec/PlistBuddy -c "Add :ProgramArguments:0 string $app/Contents/MacOS/MasonWelcome" "$agent"
/usr/libexec/PlistBuddy -c 'Add :RunAtLoad bool true' "$agent"
/usr/libexec/PlistBuddy -c 'Add :KeepAlive bool false' "$agent"
/usr/libexec/PlistBuddy -c 'Add :LimitLoadToSessionType string Aqua' "$agent"
/usr/libexec/PlistBuddy -c 'Add :ProcessType string Interactive' "$agent"
plutil -lint "$agent"
# launchd can briefly retain the prior registration during an in-place update.
if ! launchctl bootstrap "gui/$(id -u)" "$agent"; then
  sleep 1
  launchctl bootstrap "gui/$(id -u)" "$agent"
fi
printf '\nInstalled. Completely quit ChatGPT/Codex with Command-Q, then use its original icon.\nMenu bar M: preview, stop animation, or quit monitoring.\n'
