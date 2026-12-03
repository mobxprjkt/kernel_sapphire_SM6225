#!/usr/bin/env bash
# Build Sapphire / Sapphiren vendor_boot DTB and DTBO images.
set -euo pipefail

: "${WORK_DIR:?WORK_DIR is required}"
: "${KERNEL_SRC:?KERNEL_SRC is required}"
: "${QDTC:?QDTC is required}"
: "${UFDT_APPLY_OVERLAY:?UFDT_APPLY_OVERLAY is required}"
: "${MKDTBOIMG:?MKDTBOIMG is required}"
: "${CAMERA_KERNEL_DIR:?CAMERA_KERNEL_DIR is required}"

DT_DIR="${WORK_DIR}/device-trees"
DT_OUT="${WORK_DIR}/out/device-trees"
DIST_DIR="${WORK_DIR}/out/dist"

die() {
  echo "[ERROR] $*" >&2
  exit 1
}

[[ -f "$DT_DIR/build.sh" ]] || die "Device-tree build.sh missing"
[[ -f "$DT_DIR/reference/ENTRIES" ]] || die "Device-tree reference/ENTRIES missing"
[[ -d "$KERNEL_SRC/scripts/dtc/include-prefixes" ]] || die "Kernel DTC include-prefixes missing"
[[ -f "$CAMERA_KERNEL_DIR/dt-bindings/msm-camera.h" ]] || die "Camera CPAS binding header missing"

for header in \
  "clock/qcom,gcc-khaje.h" \
  "interrupt-controller/arm-gic.h" \
  "regulator/qcom,rpmh-regulator-levels.h" \
  "interconnect/qcom,bengal.h" \
  "iio/qti_power_supply_iio.h"; do
  [[ -f "$KERNEL_SRC/include/dt-bindings/$header" ]] ||
    die "Kernel DT binding missing: include/dt-bindings/$header"
done

for tool in dtc fdtoverlay fdtoverlaymerge fdtget fdtput; do
  [[ -x "$QDTC/$tool" ]] || die "Missing $tool in $QDTC"
done
[[ -x "$UFDT_APPLY_OVERLAY" ]] || die "ufdt_apply_overlay is not executable"
[[ -f "$MKDTBOIMG" ]] || die "mkdtboimg.py missing"

mkdir -p "$DT_OUT" "$DIST_DIR"

echo "[DT] Build Qualcomm Sapphire device trees"
(
  cd "$DT_DIR"
  KERNEL_DIR="$KERNEL_SRC" \
  CAMERA_KERNEL_DIR="$CAMERA_KERNEL_DIR" \
  QDTC="$QDTC" \
  DTC="$QDTC/dtc" \
  FDTOVERLAY="$QDTC/fdtoverlay" \
  FDTOVERLAYMERGE="$QDTC/fdtoverlaymerge" \
  FDTGET="$QDTC/fdtget" \
  FDTPUT="$QDTC/fdtput" \
  UFDT_APPLY_OVERLAY="$UFDT_APPLY_OVERLAY" \
  MKDTBOIMG="$MKDTBOIMG" \
  OUT="$DT_OUT" \
  bash ./build.sh
)

[[ -s "$DT_OUT/dtb.img" ]] || die "dtb.img was not generated"
[[ -s "$DT_OUT/dtbo.img" ]] || die "dtbo.img was not generated"

install -m 0644 "$DT_OUT/dtb.img" "$DIST_DIR/dtb.img"
install -m 0644 "$DT_OUT/dtbo.img" "$DIST_DIR/dtbo.img"

echo "[OK] Sapphire DTB/DTBO copied to $DIST_DIR"
ls -lh "$DIST_DIR/dtb.img" "$DIST_DIR/dtbo.img"
