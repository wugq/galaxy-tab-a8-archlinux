#!/bin/bash
# Refresh sha256sums= in a PKGBUILD after changing its source files.
# usage: update-checksums.sh package...
set -euo pipefail
top=$(cd "$(dirname "$0")/.." && pwd)
export SRCDEST=$top/dl GTA8_FIRMWARE=$top/firmware
for pkg in "$@"; do
  cd "$top/packages/$pkg"
  sums=$(makepkg --config "$top/tools/makepkg-aarch64.conf" -g 2>/dev/null)
  python3 - "$sums" <<'PY'
import re, sys
sums = re.findall(r"[0-9a-f]{64}", sys.argv[1])
text = open("PKGBUILD").read()
new = "sha256sums=(\n" + "".join(f"  {s}\n" for s in sums) + ")"
open("PKGBUILD", "w").write(re.sub(r"sha256sums=\([^)]*\)", new, text, count=1))
PY
done
