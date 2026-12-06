#!/bin/bash
set -euo pipefail
label="local.mason.welcome"
launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$label.plist"
rm -rf "$HOME/Applications/Mason Welcome.app"
printf 'Removed Mason Welcome and its login agent. The official app is unchanged.\n'
