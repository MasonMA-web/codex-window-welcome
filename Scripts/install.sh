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
launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
# ditto updates this app bundle only; no change to the official client.
ditto -x -k "$project_dir/dist/Mason-Welcome-$(uname -m).zip" "$HOME/Applications"
codesign --verify --deep --strict "$app"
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
launchctl bootstrap "gui/$(id -u)" "$agent"
printf '\nInstalled. Completely quit ChatGPT/Codex with Command-Q, then use its original icon.\nMenu bar M: preview, stop animation, or quit monitoring.\n'
