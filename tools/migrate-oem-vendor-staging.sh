#!/bin/bash
# One-time transition from the old monolithic Grover build in the native out.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../../../.."
out=$(realpath -e out)
product=$(realpath -e "$out/target/product/grover")
if [[ "$out" != "$PWD/out" || "$product" != "$out/target/product/grover" ||
      "$(realpath -e "$product/root")" != "$product/root" ||
      "$(realpath -e "$product/system")" != "$product/system" ]]; then
  echo 'Unexpected output staging paths; no changes made.' >&2
  exit 1
fi
if pgrep -af '(^|/)ninja |soong_ui --make-mode|(^|/)ckati '; then
  echo 'Stop or finish current Android builds before migrating staging.' >&2
  exit 1
fi
old="$product/system/vendor"
link="$product/root/vendor"
if [[ -L "$link" && $(readlink "$link") != /system/vendor ]]; then
  echo "Unexpected link at $link; no changes made." >&2
  exit 1
fi
if [[ -d "$old" && ! -L "$old" ]]; then
  backup=$(mktemp -d "$out/grover-pre-oem.XXXXXX")
  mv -T -- "$old" "$backup/system-vendor"
  printf 'Saved old vendor staging: %s\n' "$backup/system-vendor"
fi
if [[ -L "$link" ]]; then
  unlink "$link"
fi
mkdir -p "$link"
