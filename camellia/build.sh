#!/bin/bash
TC="${CLANG_BIN:?set CLANG_BIN to the bin/ of Android clang r510928 (CLANG_VERSION in build.config.constants)}"
export PATH="$TC${PAHOLE_BIN:+:$PAHOLE_BIN}:$PATH"
JOBS="${JOBS:-$(nproc)}"
[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || { echo "JOBS must be a positive integer" >&2; exit 1; }
R="$(cd "$(dirname "$0")/.." && pwd)"
K=$R; DM=$R/kernel_device_modules-6.6
FLUX_VARIANT="${FLUX_VARIANT:-base}"
FLUX_VERSION="${FLUX_VERSION:-v1.4}"
[[ "$FLUX_VARIANT" == "base" || "$FLUX_VARIANT" == "ksu" || "$FLUX_VARIANT" == "sukisu" ]] || { echo "FLUX_VARIANT must be base, ksu, or sukisu" >&2; exit 1; }
O="${OUT:-$R/out-flux-$FLUX_VARIANT}/kernel"
A=(-C "$K" O="$O" ARCH=arm64 LLVM=1 LLVM_IAS=1 KCONFIG_EXT_PREFIX="kernel_device_modules-6.6/")
KSU_DIR="${KSU_DIR:-$R/../KernelSU}"
SUKISU_DIR="${SUKISU_DIR:-$R/../SukiSU-Ultra}"
ADDED_KSU_KCONFIG=0
ADDED_KSU_LINK=0
cleanup_ksu() {
  if [ "$ADDED_KSU_KCONFIG" = 1 ]; then
    sed -i '\|source "drivers/kernelsu/Kconfig"|d' "$K/drivers/Kconfig"
  fi
  if [ "$ADDED_KSU_LINK" = 1 ]; then
    rm -f "$K/drivers/kernelsu"
  fi
}
trap cleanup_ksu EXIT
if [ "$FLUX_VARIANT" = "ksu" ] || [ "$FLUX_VARIANT" = "sukisu" ]; then
  if [ "$FLUX_VARIANT" = "sukisu" ]; then
    ROOT_SRC="$SUKISU_DIR"
  else
    ROOT_SRC="$KSU_DIR"
  fi
  [ -f "$ROOT_SRC/kernel/Kconfig" ] || { echo "Root source not found at $ROOT_SRC" >&2; exit 1; }
  if [ -L "$K/drivers/kernelsu" ]; then
    rm -f "$K/drivers/kernelsu"
  fi
  if [ ! -e "$K/drivers/kernelsu" ]; then
    ln -s "$ROOT_SRC/kernel" "$K/drivers/kernelsu"
    ADDED_KSU_LINK=1
  fi
  if ! grep -q 'drivers/kernelsu/Kconfig' "$K/drivers/Kconfig"; then
    sed -i '/^endmenu$/i source "drivers/kernelsu/Kconfig"' "$K/drivers/Kconfig"
    ADDED_KSU_KCONFIG=1
  fi
fi
if [ "$1" != mtk-only ]; then
mkdir -p "$O"; : > "$O/.config"
( cd "$O" && make "${A[@]}" gki_defconfig > config.log 2>&1 && \
  bash "$K/scripts/kconfig/merge_config.sh" -m .config "$DM/arch/arm64/configs/mgk_64_k66_defconfig" \
     "$DM/kernel/configs/mt6833_overlay.config" "$DM/kernel/configs/sign.config" "$K/camellia/flux.config" >> config.log 2>&1 )
"$K/scripts/config" --file "$O/.config" -d WERROR -e DEBUG_INFO -e DEBUG_INFO_DWARF5 -e DEBUG_INFO_COMPRESSED_ZSTD -e DEBUG_INFO_BTF -d DEBUG_INFO_REDUCED -d MMC_DW -d MODULE_SIG_FORCE -d TRIM_UNUSED_KSYMS -d DEBUG_DRIVER --set-str MICROTRUST_TEE_VERSION 400 --set-str MODULE_SIG_KEY certs/signing_key.pem -d MTK_CROSS_SCHEDULER -d CSA37F71_SENSOR_NDT -d CHARGER_MT6379 -m MTK_IMGSENSOR_ISP6S_MON -e MACH_CAMERA_MT6833 --set-str CUSTOM_KERNEL_IMGSENSOR "ov48b_qtech_main_mipi_raw ov48b_aac_main_mipi_raw ov8856_ofilm_front_mipi_raw ov8856_aac_front_mipi_raw gc02m1b_qtech_depth_mipi_mono gc02m1b_aac_depth_mipi_mono hi259h_qtech_macro_mipi_raw hi259h_aac_macro_mipi_raw ov02b10_aac_macro_mipi_raw" -d DEVICE_MODULES_CHARGER_MT6370 -m CUSTOM_KERNEL_SENSORHUB -d CAMERA_PMIC_ENABLE -d MTK_LENS -d SND_SOC_SIA91XX_V3_1_0 -d DEVICE_MODULES_SND_SOC_MT6991 -m DRM_PANEL_CAMELLIA -m NFC_ST21NFC
if [ "$FLUX_VARIANT" = "sukisu" ]; then
  "$K/scripts/config" --file "$O/.config" --set-str LOCALVERSION "-Flux-SukiSU-${FLUX_VERSION}" -e KSU -d KSU_DEBUG -d KPM -e KSU_SUSFS -e KSU_SUSFS_INLINE_HOOK
elif [ "$FLUX_VARIANT" = "ksu" ]; then
  "$K/scripts/config" --file "$O/.config" --set-str LOCALVERSION "-Flux-KSU-${FLUX_VERSION}" -e KSU -d KSU_DEBUG
else
  "$K/scripts/config" --file "$O/.config" --set-str LOCALVERSION "-Flux-${FLUX_VERSION}" -d KSU -d KSU_SUSFS
fi
make "${A[@]}" olddefconfig >> "$O/config.log" 2>&1
"$K/scripts/config" --file "$O/.config" -e SDCARD_FS -e PSTORE -e PSTORE_RAM -e PSTORE_CONSOLE -e PSTORE_PMSG -d PSTORE_FTRACE \
  -e SERIAL_8250 -e SERIAL_8250_CONSOLE -e SERIAL_8250_MT6577 -e SERIAL_EARLYCON \
  --set-str CMDLINE "stack_depot_disable=on cgroup_disable=pressure bootconfig mem_sleep_default=s2idle"
"$K/scripts/config" --file "$O/.config" -e FB -e FB_DEVICE -e DRM_FBDEV_EMULATION -d FRAMEBUFFER_CONSOLE
"$K/scripts/config" --file "$O/.config" -m ZSMALLOC -m ZRAM -d ZRAM_DEF_COMP_LZORLE -e ZRAM_DEF_COMP_LZ4 --set-str ZRAM_DEF_COMP lz4 -e ZRAM_WRITEBACK -e ZRAM_MEMORY_TRACKING -e ZRAM_MULTI_COMP -e CRYPTO_ZSTD
"$K/scripts/config" --file "$O/.config" -e TCP_CONG_ADVANCED -e TCP_CONG_BBR -e TCP_CONG_CUBIC -e DEFAULT_BBR --set-str DEFAULT_TCP_CONG bbr -e NET_SCH_DEFAULT -e DEFAULT_FQ -e NET_SCH_CAKE -e SYN_COOKIES -e WQ_POWER_EFFICIENT_DEFAULT -e USB_CONFIGFS_RNDIS -e USB_F_RNDIS --set-val USB_GADGET_VBUS_DRAW 500
"$K/scripts/config" --file "$O/.config" -d HZ_250 -e HZ_300 --set-val HZ 300
FLUX_LTO="${FLUX_LTO:-none}"
FLUX_SLAB_HARDENED="${FLUX_SLAB_HARDENED:-n}"
if [ "$FLUX_LTO" = "thin" ]; then
  "$K/scripts/config" --file "$O/.config" -d LTO_NONE -e LTO_CLANG_THIN
else
  "$K/scripts/config" --file "$O/.config" -e LTO_NONE -d LTO_CLANG_THIN
fi
if [ "$FLUX_SLAB_HARDENED" = "y" ]; then
  "$K/scripts/config" --file "$O/.config" -e SLAB_FREELIST_HARDENED
else
  "$K/scripts/config" --file "$O/.config" -d SLAB_FREELIST_HARDENED
fi
"$K/scripts/config" --file "$O/.config" -d MODULE_SIG_PROTECT -e MEDIATEK_ERRATUM_690001 -e MTK_SERROR_HOOK -e MTK_ORIGIN_CHANGE -d MTK_WIFI_PRODUCT -e MTK_GZ_IDLE \
  -d UBSAN -d UBSAN_TRAP -d UBSAN_SANITIZE_ALL -d KASAN -d KASAN_HW_TAGS -d KASAN_VMALLOC -d DEBUG_OBJECTS -d DEBUG_OBJECTS_TIMERS -d DEBUG_PREEMPT -d DEBUG_ATOMIC_SLEEP -d DEBUG_KMEMLEAK -d MTK_PANIC_ON_WARN \
  -d KUNIT -d DMABUF_LEGACY_TEST -d MTK_APUSYS_DEBUG -d MTK_APUSYS_VPU_DEBUG -d COMMON_CLK_MTK_FREQ_HOPPING_DEBUG -d DEBUG_STACK_USAGE \
  -d PAGE_OWNER -d SLUB_DEBUG -d SCHEDSTATS -d SCHED_DEBUG --set-val CONSOLE_LOGLEVEL_DEFAULT 4 \
  --set-val NR_CPUS 8 --set-val SERIAL_8250_NR_UARTS 4 --set-val RCU_CPU_STALL_TIMEOUT 60 --set-val PANIC_TIMEOUT 1
[ -z "${EXTRA_CONFIG:-}" ] || "$K/scripts/config" --file "$O/.config" $EXTRA_CONFIG
make "${A[@]}" olddefconfig >> "$O/config.log" 2>&1
fi
start=$(date +%s)
[ "$1" = mtk-only ] || make "${A[@]}" -k -j"$JOBS" Image modules > "$O/build-kernel.log" 2>&1; echo "kernel exit $?" >> "$O/build-kernel.log"
REL=kernel_device_modules-6.6
mkdir -p "$O/$REL" "$O/vendor"
for d in "$REL" vendor; do [ -L "$O/../$d" ] || ln -s "kernel/$d" "$O/../$d"; done
MTK=(DEVICE_MODULES_REL_DIR="$REL" DEVICE_MODULES_PATH="$DM" DEVCIE_MODULES_INCLUDE="-I$DM/include")
[ "$1" = mtk-only ] || true
make "${A[@]}" "${MTK[@]}" -k -j"$JOBS" M="$REL" modules > "$O/build-mtk.log" 2>&1; rc=$?; echo "mtk exit $rc" >> "$O/build-mtk.log"
make "${A[@]}" "${MTK[@]}" -k -j"$JOBS" M=vendor/mediatek/kernel_modules/gpu BUILD_RULE=OOT \
  CONFIG_MALI_MEMORY_GROUP_MANAGER=y CONFIG_MALI_PROTECTED_MEMORY_ALLOCATOR=y CONFIG_DMA_SHARED_BUFFER_TEST_EXPORTER=y \
  KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers" modules > "$O/build-gpu.log" 2>&1 || rc=$?
CN=vendor/mediatek/kernel_modules/connectivity; CO="$O/../vendor/mediatek/kernel_modules/connectivity"
conn() { local d=$1; shift; make "${A[@]}" "${MTK[@]}" TOP="$R" -j"$JOBS" M=$CN/$d "$@" modules > "$O/build-conn-${d//\//_}.log" 2>&1 || rc=$?; }
conn common KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers"
conn wlan/adaptor/build/connac1x KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers $CO/common/Module.symvers"
conn wlan/core/gen4m MODULE_NAME=wlan_drv_gen4m_6833 SEGMENT=SP \
  KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers $CO/common/Module.symvers $CO/wlan/adaptor/build/connac1x/Module.symvers"
conn bt/mt66xx/wmt BT_PLATFORM=connac1x LOG_TAG="[BT_Drv][wmt]" KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers $CO/common/Module.symvers"
conn gps/gps_stp MODULE_NAME=gps_drv KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers $CO/common/Module.symvers"
conn fmradio/Build/mt6631_6635 KCFLAGS=-DMT6631_FM KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers $CO/common/Module.symvers"
echo "total $(( $(date +%s) - start ))s" >> "$O/build-mtk.log"
if [ "$1" != mtk-only ] && ! grep -q "^kernel exit 0$" "$O/build-kernel.log"; then grep -m5 "error:" "$O/build-kernel.log" >&2; echo "kernel build failed" >&2; exit 1; fi
if [ "$rc" != 0 ]; then grep -m5 "error:" "$O/build-mtk.log" "$O/build-gpu.log" >&2; echo "mtk module build failed" >&2; exit 1; fi
