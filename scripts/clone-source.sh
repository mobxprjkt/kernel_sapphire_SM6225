#!/usr/bin/env bash
set -euo pipefail

: "${WORK_DIR:=${GITHUB_WORKSPACE:?}}"
: "${KERNEL_SRC:=${WORK_DIR}/kernel_src}"

KERNEL_REPO="https://github.com/mobxprjkt/Hhh.git"
KERNEL_BRANCH="lineage-23.2"

rm -rf "$KERNEL_SRC"
mkdir -p "$(dirname "$KERNEL_SRC")"

echo "[KERNEL] Cloning $KERNEL_REPO ($KERNEL_BRANCH)"
git clone --depth=1 --branch "$KERNEL_BRANCH" "$KERNEL_REPO" "$KERNEL_SRC"

[[ -f "$KERNEL_SRC/Makefile" ]] || {
  echo "[ERROR] Kernel Makefile missing" >&2
  exit 1
}

VERSION_LINE=$(awk '/^VERSION /{v=$3} /^PATCHLEVEL /{p=$3} END{if(v && p) print v "." p}' "$KERNEL_SRC/Makefile")
[[ "$VERSION_LINE" == "5.15" ]] || {
  echo "[ERROR] Expected Linux 5.15, found ${VERSION_LINE:-unknown}" >&2
  exit 1
}

[[ -f "$KERNEL_SRC/arch/arm64/configs/vendor/sapphire_defconfig" ]] || {
  echo "[ERROR] vendor/sapphire_defconfig missing from kernel source" >&2
  exit 1
}

echo "[OK] Kernel source validated: $KERNEL_REPO @ $KERNEL_BRANCH (Linux $VERSION_LINE)"
