# Sapphire GKI 5.15 Kernel Builder

GitHub Actions builder for Xiaomi Redmi Note 13 4G (Sapphire / Sapphiren, Qualcomm SM6225).

## Sources

| Component | Repository | Branch |
|---|---|---|
| Kernel | `mobxprjkt/Hhh` | `lineage-23.2` |
| Device Tree | `saroj-nokia/kernel_xiaomi_sapphire-devicetrees` | `lineage-23.2` |
| DTC tools | `LineageOS/android_external_dtc` | `lineage-23.2` |
| AOSP libufdt | `platform/system/libufdt` | `main-kernel` |

Kernel version is validated as Linux 5.15 and the builder requires
`arch/arm64/configs/vendor/sapphire_defconfig`.

## Build outputs

The workflow produces:

- `out/dist/Image` — kernel Image.
- `out/dist/dtb.img` — concatenated base DTBs for the vendor_boot DTB section.
- `out/dist/dtbo.img` — DTBO image containing the board/reference overlays.
- `Sapphire-GKI-5.15-SukiSU-Nova-*-flashable.zip` — AnyKernel3 installer containing the kernel Image.

DTB and DTBO are uploaded as separate Release assets and included in the
`Sapphire-GKI-5.15-Flashable` Actions artifact. They are deliberately not
inserted into the AnyKernel3 ZIP because their target partitions and flashing
method must match the device's boot image layout.

## Device Tree build

The workflow clones the complete Sapphire device-tree repository, builds
the Qualcomm-compatible DTC utilities (including `fdtoverlaymerge`), builds
AOSP `ufdt_apply_overlay`, and uses AOSP `mkdtboimg.py`.

The kernel source does not provide the legacy include path
`dt-bindings/msm-camera.h` expected by the device-tree sources. The workflow
therefore creates an isolated compatibility header under
`prebuilts/dtb/camera/include/dt-bindings/msm-camera.h` containing the CPAS
identifiers referenced by `camera/khaje-camera.dtsi`. It does not modify the
kernel source tree or its exported headers.

## Root features

- SukiSU-Nova
- SUSFS
- KPM
- AVC Log Spoofing integration (feature ID 10003)

These are build-time integrations; runtime support still requires testing on
the target device.

## Run

1. Push this builder repository to GitHub.
2. Open **Actions**.
3. Select **Sapphire GKI 5.15 Kernel Build**.
4. Select **Run workflow**.
5. Download `Sapphire-GKI-5.15-Flashable` or the files from the GitHub Release.

## Flashing warning

Do not flash the DTB or DTBO blindly. Confirm the exact partition layout and
firmware compatibility first. Keep a known-good boot/vendor_boot/dtbo backup
and a recovery path. The AnyKernel3 ZIP contains only `Image`; DTB and DTBO
are separate assets.
