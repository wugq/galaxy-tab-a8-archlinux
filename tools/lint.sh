#!/bin/bash
# Check the style of the scripts and PKGBUILDs: shellcheck, shfmt, and namcap.
set -euo pipefail
cd "$(dirname "$0")/.."

scripts=(tools/*.sh packages/device-samsung-gta8/{gta8-mkbootimg,usb-network}
  packages/gta8-mode-switch/{gta8-session,gta8-switch-mode})
pkgbuilds=(packages/*/PKGBUILD)

shellcheck -x "${scripts[@]}"
# makepkg uses the variables, sets others, and stops when cd fails.
shellcheck -s bash -e SC2034,SC2154,SC2164 "${pkgbuilds[@]}"
shfmt -i 2 -ci -d "${scripts[@]}" "${pkgbuilds[@]}"

# namcap reports findings only in its output.
findings=$(for file in "${pkgbuilds[@]}"; do namcap "$file"; done)
if [[ -n $findings ]]; then
  echo "$findings" >&2
  exit 1
fi
