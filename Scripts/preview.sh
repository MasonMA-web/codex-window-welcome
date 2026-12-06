#!/bin/bash
set -euo pipefail
app="$HOME/Applications/Mason Welcome.app/Contents/MacOS/MasonWelcome"
if [[ ! -x "$app" ]]; then printf 'Install first: bash Scripts/install.sh\n' >&2; exit 1; fi
if ! launchctl print "gui/$(id -u)/local.mason.welcome" >/dev/null 2>&1; then
  printf 'Monitor is stopped. Log in again, or run bash Scripts/install.sh.\n' >&2; exit 1
fi
"$app" --preview
