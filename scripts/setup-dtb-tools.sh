#!/usr/bin/env bash
# Prepare Qualcomm DTC tools, AOSP libufdt overlay helper, mkdtboimg.py,
# and the camera CPAS binding header required by Saroj's Sapphire DTS sources.
set -euo pipefail

: "${WORK_DIR:=${GITHUB_WORKSPACE:?}}"
: "${KERNEL_SRC:?KERNEL_SRC is required}"

PREBUILT="${WORK_DIR}/prebuilts/dtb"
SRC="${WORK_DIR}/sources"
DTC_SRC="${SRC}/android_external_dtc"
UFDT_SRC="${SRC}/system_libufdt"
CAMERA_INCLUDE="${PREBUILT}/camera/include"

mkdir -p "$PREBUILT" "$SRC" "$CAMERA_INCLUDE/dt-bindings"

echo "[DT] Install Qualcomm-compatible DTC fork"
if [[ ! -d "$DTC_SRC/.git" ]]; then
  git clone --depth=1 --branch lineage-23.2 \
    https://github.com/LineageOS/android_external_dtc.git "$DTC_SRC"
fi

make -C "$DTC_SRC" -j"$(nproc)" NO_PYTHON=1

for tool in dtc fdtoverlay fdtoverlaymerge fdtget fdtput; do
  [[ -x "$DTC_SRC/$tool" ]] || {
    echo "[ERROR] DTC build did not produce $tool" >&2
    exit 1
  }
done

echo "[DT] Build AOSP ufdt_apply_overlay and obtain mkdtboimg.py"
if [[ ! -d "$UFDT_SRC/.git" ]]; then
  git clone --depth=1 --branch main-kernel \
    https://android.googlesource.com/platform/system/libufdt "$UFDT_SRC"
fi

[[ -f "$UFDT_SRC/utils/src/mkdtboimg.py" ]] || {
  echo "[ERROR] AOSP mkdtboimg.py not found" >&2
  exit 1
}

gcc -O2 -Wno-unused-parameter \
  -I"$UFDT_SRC" \
  -I"$UFDT_SRC/include" \
  -I"$UFDT_SRC/sysdeps/include" \
  -I"$UFDT_SRC/tests/src" \
  -I"$DTC_SRC/libfdt" \
  -o "$PREBUILT/ufdt_apply_overlay" \
  "$UFDT_SRC/tests/src/ufdt_overlay_test_app.c" \
  "$UFDT_SRC/tests/src/util.c" \
  "$UFDT_SRC"/ufdt_*.c \
  "$UFDT_SRC/sysdeps/libufdt_sysdeps_posix.c" \
  "$DTC_SRC"/libfdt/fdt*.c

[[ -x "$PREBUILT/ufdt_apply_overlay" ]] || {
  echo "[ERROR] ufdt_apply_overlay build failed" >&2
  exit 1
}

# Hhh does not export dt-bindings/msm-camera.h at its kernel include root.
# Saroj's khaje-camera.dtsi uses the CPAS path identifiers below. Keep this
# compatibility header isolated from the kernel source tree.
cat > "$CAMERA_INCLUDE/dt-bindings/msm-camera.h" <<'EOF'
/* SPDX-License-Identifier: GPL-2.0-only */
/* Sapphire SM6225 camera DT compatibility bindings. */
#ifndef __SAPPHIRE_MSM_CAMERA_H
#define __SAPPHIRE_MSM_CAMERA_H

#define CAM_CPAS_PATH_DATA_IFE_START_OFFSET 0
#define CAM_CPAS_PATH_DATA_IFE_VID (CAM_CPAS_PATH_DATA_IFE_START_OFFSET + 1)
#define CAM_CPAS_PATH_DATA_IFE_DISP (CAM_CPAS_PATH_DATA_IFE_START_OFFSET + 2)
#define CAM_CPAS_PATH_DATA_IFE_STATS (CAM_CPAS_PATH_DATA_IFE_START_OFFSET + 3)
#define CAM_CPAS_PATH_DATA_IFE_RDI0 (CAM_CPAS_PATH_DATA_IFE_START_OFFSET + 4)
#define CAM_CPAS_PATH_DATA_IFE_RDI1 (CAM_CPAS_PATH_DATA_IFE_START_OFFSET + 5)
#define CAM_CPAS_PATH_DATA_IFE_RDI2 (CAM_CPAS_PATH_DATA_IFE_START_OFFSET + 6)
#define CAM_CPAS_PATH_DATA_IFE_RDI3 (CAM_CPAS_PATH_DATA_IFE_START_OFFSET + 7)

#define CAM_CPAS_PATH_DATA_OPE_START_OFFSET 32
#define CAM_CPAS_PATH_DATA_OPE_RD_IN (CAM_CPAS_PATH_DATA_OPE_START_OFFSET + 0)
#define CAM_CPAS_PATH_DATA_OPE_RD_REF (CAM_CPAS_PATH_DATA_OPE_START_OFFSET + 1)
#define CAM_CPAS_PATH_DATA_OPE_WR_VID (CAM_CPAS_PATH_DATA_OPE_START_OFFSET + 2)
#define CAM_CPAS_PATH_DATA_OPE_WR_DISP (CAM_CPAS_PATH_DATA_OPE_START_OFFSET + 3)
#define CAM_CPAS_PATH_DATA_OPE_WR_REF (CAM_CPAS_PATH_DATA_OPE_START_OFFSET + 4)

#define CAM_CPAS_PATH_DATA_ALL 256
#define CAM_CPAS_TRANSACTION_READ 0
#define CAM_CPAS_TRANSACTION_WRITE 1
#define CAM_CPAS_TRAFFIC_MERGE_SUM 0
#define CAM_CPAS_TRAFFIC_MERGE_SUM_INTERLEAVE 1

#endif
EOF

echo "DTC_DIR=$DTC_SRC" >> "${GITHUB_ENV:-/dev/null}"
echo "QDTC=$DTC_SRC" >> "${GITHUB_ENV:-/dev/null}"
echo "UFDT_APPLY_OVERLAY=$PREBUILT/ufdt_apply_overlay" >> "${GITHUB_ENV:-/dev/null}"
echo "MKDTBOIMG=$UFDT_SRC/utils/src/mkdtboimg.py" >> "${GITHUB_ENV:-/dev/null}"
echo "CAMERA_KERNEL_DIR=$CAMERA_INCLUDE" >> "${GITHUB_ENV:-/dev/null}"

echo "[OK] DTC, fdtoverlaymerge, ufdt_apply_overlay and mkdtboimg.py ready"
