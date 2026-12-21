# Linux Kernel 6.6 (`android15-6.6`) for Xiaomi MT6833 (`camellia` / `camellian`)

Linux **`6.6.30`** (`android15-6.6` GKI) kernel tree for **Redmi Note 10 5G / Redmi Note 10T 5G / POCO M3 Pro 5G** (`camellia` / `camellian`, MediaTek Dimensity 700 / `MT6833`).

> **Upstream Provenance:** This repository is a **transparent downstream fork** of **[SantiPT007/kernel_xiaomi_mt6833](https://github.com/SantiPT007/kernel_xiaomi_mt6833)** (`camellia-6.6`, base tag `camellia-6.6-r2.0`, commit `12ed2c55f`), preserving full git commit history and original author attribution. All core 6.6 GKI bring-up and MT6833 driver fixes belong to **SantiPT007** and upstream contributors (see [Credits](#credits)); this fork carries only targeted downstream fixes for **VoltageOS 17**, **Clang 18–20 (`clang-r547379`)** compatibility, and **recovery touchscreen support** across all panel variants.

---

## Hardware & Subsystem Summary (Upstream `r2.0` Base)

| Subsystem | Implementation / Variants Supported |
|---|---|
| **SoC & Base** | MediaTek `MT6833`, `android15-6.6` GKI (`6.6.30`), `CONFIG_CFI_CLANG=y`, `CONFIG_KALLSYMS_ALL=y`, `SELinux Enforcing`, `zram` (`lz4`) |
| **Display Panels** | `FT8722` Tianma, `NT36672C` Tianma, `NT36672C` Truly / Truly2, `NT36672D` Tianma (90 Hz DSI video mode, stock panel timings & `camellia-lcm-bias` `hw_info/lcm`) |
| **Touchscreen** | FocalTech (`camellia_ft8722`) & Novatek (`camellia_nt36672c`) with `camellia_xiaomi_touch` (hooks registered post-probe to prevent multi-variant probe panics) |
| **Backlight & HBM** | `KTD3136`/`KTD3137` (`bklic=24`) and `LM3697` (`bklic=1`) with `mtk_fb_hbm` (`1–3`) exposed on `14000000.dispsys_config` for LineageOS/VoltageOS SunlightEnhancement |
| **GPU** | ARM Mali (`mali_kbase_mt6833_r49.ko`, Avalon `r49p1`) + `ged`, `mtk_gpu_qos`, `mtk_gpufreq_mt6833` |
| **Camera (`ISP6S`)** | `ov48b` (Qtech/AAC main), `ov8856` (Ofilm/AAC front), `gc02m1b` (Qtech/AAC depth), `hi259h` (Qtech/AAC macro), `ov02b10` (AAC macro), custom camellia lens (`camellia_main_lens`) |
| **Audio** | `MT6359P` PMIC codec/accdet + `FS1815` / `AW87559` (preset loader) / `RT5509` speaker amps |
| **Power & Charging** | `MT6360` PMU charger with stock `camellia` SW JEITA table, QC2 / soft-HVDCP2 (`9V`), OTG boost register fix, and in-kernel `mtk_battery` 100% full-charge graduation |
| **Connectivity & I/O** | `wmt_drv`, `wlan_drv_gen4m_6833`, `bt_drv_connac1x`, `gps_drv`, `fmradio_drv_mt6631_6635`, `connfem`, `ST21NFC`, Goodix SPI fingerprint (`camellia_goodix_fp`), IR TX PWM, active-low `MT6360` SD card detect |
| **Android 15–17 Networking** | Native 6.6 eBPF + `getsockopt` `-EPERM` fallback fix (`1203f245b`, `12ed2c55f`) so both 5.10 (`ro.bpf.kver_override=5.10.239`) and 6.1+ `netd` BPF programs boot cleanly |

---

## Downstream Additions (`sksalapur/kernel_xiaomi_mt6833`)

- **`c4f935356` — `camellia: enable touch support in recovery for NT36672C/D and FT8722 panels`**
  - Adds `camellia_is_recovery_boot()` in [`camellia_sym.h`](kernel_device_modules-6.6/include/linux/camellia_sym.h) checking `/chosen/bootargs` (`!androidboot.force_normal_boot=1 && !androidboot.mode=charger`).
  - Updates `camellia_nt36672c` ([`nt36xxx.h`](kernel_device_modules-6.6/drivers/input/touchscreen/camellia_nt36672c/nt36xxx.h), [`nt36xxx.c`](kernel_device_modules-6.6/drivers/input/touchscreen/camellia_nt36672c/nt36xxx.c), [`nt36xxx_fw_update.c`](kernel_device_modules-6.6/drivers/input/touchscreen/camellia_nt36672c/nt36xxx_fw_update.c)) with `nvt_is_recovery_boot()`, `nvt_probed` suspend/resume guards, a `2000ms` recovery probe delay, and `RESET_STATE_REK` + `bTouchIsAwake = 1` initialization after firmware load.
  - Updates all 5 DSI panel drivers (`ft8722-tianma`, `nt36672c-tianma`, `nt36672c-truly`, `nt36672c-truly2`, `nt36672d-tianma`) to keep touch rails/ESD awake during recovery boot.
- **`7781ec18e` — `compiler_attributes.h: disable __counted_by for 6.6.30 under Clang >= 18 + UBSAN_TRAP`**
  - GKI `android15-6.6` (`build.config.constants`) targeted Clang 17 (`r510928`), where `__has_attribute(__counted_by__)` is false. Linux `6.6.30` contains un-audited flexible arrays (such as `nl80211_trigger_scan` indexing `request->channels[n_channels]` before assigning `request->n_channels`) that trap on `brk #0x5512` (`UBSAN: array index out of bounds`) when compiled with AOSP Clang 18–20+ (`clang-r547379`) under `CONFIG_UBSAN_TRAP=y`.
  - Disables `__counted_by(member)` in [`include/linux/compiler_attributes.h`](include/linux/compiler_attributes.h) to match `r510928` behavior across all 33 flexible-array annotations while keeping full static `UBSAN_ARRAY_BOUNDS` and `UBSAN_LOCAL_BOUNDS` trapping intact.
- **`FLUX` (`6.6.30-Flux` / `6.6.30-Flux-KSU`) — Production Tuning, Charging Control, EAS/ADPF & KernelSU Variants**
  - **`camellia/flux.config` & `camellia/build.sh`:** Replaces factory `userdebug.config` (strips `UBSAN`, `KASAN`, `DEBUG_KMEMLEAK`, `DEBUG_PREEMPT`, `DEBUG_ATOMIC_SLEEP`, `DEBUG_OBJECTS_TIMERS`, `MTK_PANIC_ON_WARN`, and subsystem debug loggers) while preserving `logcat`, `dmesg`, `pstore`/`ramoops`, `KALLSYMS_ALL`, `/proc/config.gz`, `MAGIC_SYSRQ`, `DEBUG_FS`, `MTK_IRQ_MONITOR=m`, and runtime MTK flags (`MEDIATEK_ERRATUM_690001`, `MTK_SERROR_HOOK`, `MTK_ORIGIN_CHANGE`, `MTK_GZ_IDLE`, `MODULE_SIG_PROTECT=n`, `MTK_WIFI_PRODUCT=n`, `SLAB_FREELIST_HARDENED=n`, `LTO_NONE=y` with optional `FLUX_LTO=thin` / `FLUX_SLAB_HARDENED=y` toggles).
  - **Scheduler & Timer:** `CONFIG_HZ=300` over Linux 6.6 native **EEVDF**, adds `cpufreq_sugov_ext.ko`, `scheduler.ko`, `powerhal_cpu_ctrl.ko`, and `mtk_ioctl_powerhal.ko` (`276` modules total in `camellia/ramdisk-modules.txt`), and sets `&eas_info { version = <551>; };` in `camellia.dts`.
  - **Network & Memory:** `bbr` default TCP congestion control + `fq` default qdisc (`CAKE` compiled); `zsmalloc` + `lz4` primary + `zstd` idle multi-comp ZRAM (`ZRAM_MEMORY_TRACKING`, `ZRAM_WRITEBACK`, `CRYPTO_ZSTD`) + **MGLRU** (`LRU_GEN_ENABLED=y`).
  - **Charging Control:** Exposes RW `/sys/devices/platform/charger/fast_charge` (`mtk_charger.c`) and RW bypass `/sys/devices/platform/battery-manager/power_supply/battery/charge_enabled` (`mtk-battery-manager.c`).
  - **ADPF Safety Fixes:** Fixes 3x `kcalloc(n, n * sizeof(...))` multiplication bugs and caps `work_duration_size <= ADPF_MAX_THREAD` (`32`) with NULL checks in `ioctl_powerhal.c` and `powerhal_cpu_ctrl.c`.
  - **Two Variants:** **`FLUX-base`** (`-Flux`, unrooted default) and **`FLUX-KSU`** (`-Flux-KSU`, opt-in upstream [`tiann/KernelSU`](https://github.com/tiann/KernelSU) `v3.3.2-9-gdc48a9d7`, `CONFIG_KSU_DEBUG=n`, wired dynamically via `FLUX_VARIANT=ksu` so `drivers/kernelsu` stays untracked).
  - **Compile fix:** Guards unused `refill_order_callback` in `mtk_dmabuf_monitor.c` when `CONFIG_MTK_IOMMU_DEBUG` is disabled.

### Verified `FLUX-base` Metrics vs. Baseline `6.6.30-4k` (VoltageOS 17 `M2103K19I`)
- Kernel size: `Image` `31M` → **`29M`** (`29,673,984 B`), `Image.gz` `13M` → **`12M`** (`12,503,942 B`, `-6.9%`)
- SystemUI `gfxinfo` (`1,752` vs `1,715` frames): Janky frames **`15.75%` → `5.19%`**, legacy **`36.42%` → `14.99%`**, p50 **`14ms` → `10ms`**, p95 **`57ms` → `34ms`**, Missed Vsync **`63` → `32`**, Slow UI **`221` → `66`**, Slow draw **`176` → `43`**, GPU `4950ms` stalls **`102` → `52`**
- Runtime: `bbr`/`fq`, `HZ=300`, `sugov_ext` + `scheduler`/`powerhal_cpu_ctrl`/`mtk_ioctl_powerhal`, `LRU_GEN=0x0001`, `fast_charge` & `charge_enabled` (`sysfs_charge_control`), `/proc/perfmgr_powerhal/ioctl_powerhal_adpf`, `0` crashes.

---

## Building & Packaging Notes

### Compile Kernel & Out-of-Tree Modules
```bash
export CLANG_BIN=/path/to/aosp/prebuilts/clang/host/linux-x86/clang-r547379/bin # or r510928
export JOBS=4
bash camellia/build.sh
```
Outputs are written under `out/kernel/`:
- `out/kernel/arch/arm64/boot/Image`
- `out/kernel/kernel_device_modules-6.6/`, `out/kernel/vendor/mediatek/kernel_modules/gpu/`, and `connectivity/` `.ko` modules.

### Packaging (`boot.img` / AnyKernel3) Gotchas
1. **Use `fdtoverlay` (NOT AOSP `ufdt_apply_overlay`):** Build and use `out/kernel/scripts/dtc/dtc` + `out/kernel/scripts/dtc/fdtoverlay` when merging `mt6833.dtb` and `camellia.dtbo`. `ufdt_apply_overlay` drops root-level overlay nodes (`mt_charger`, `xiaomi_touch`, `disp_leds`, `soter-shared-mem`).
2. **Stage all 272 canonical modules:** Use [`camellia/ramdisk-modules.txt`](camellia/ramdisk-modules.txt) (`272` modules, including `mali_kbase_mt6833_r49.ko`, `mtu3.ko`, `pwm-mtk-disp.ko`, `xhci-mtk-hcd-v2.ko`, `mt635x-auxadc.ko`, `musb_boost.ko`, `usb_boost.ko`, `mtk-dvfsrc-helper.ko`, `gzvm.ko`). Note that `camellia/tools/select-ramdisk-modules.py` omits those 9 modules on current DTBs.
3. **Recovery touch firmware in ramdisk:** Bundle all 5 panel touch firmwares under `/lib/firmware/` in the ramdisk / AnyKernel3 module overlay so touch works in recovery before `/vendor` mounts:
   - `focaltech_ts_fw_tianma.bin`
   - `nt36672c_tm_01_ts_fw.bin`
   - `nt36672c_tr_02_ts_fw.bin`
   - `nt36672c_tr_02_kn_ts_fw.bin`
   - `nt36672d_tm_03_ts_fw.bin`

### Known Compatibility Caveats
- **VINTF Kernel Version Warning:** ROM trees with `target-level="7"` (`compatibility_matrix.7.xml`) do not list `<kernel version="6.6">`, causing an *"There's an internal problem with your device"* boot dialog until the device manifest / framework compatibility matrix is updated (`202404+`).
- **Charging (`mt-tcpc,disable-pe`):** Upstream DT sets `mt-tcpc,disable-pe;` under `mt6360_typec` (`camellia.dts`), favoring QC2 `9V` over USB-PD negotiation (`5V` on PD-only bricks).
- **Rooting:** `gki_defconfig` enables `CONFIG_CFI_CLANG=y` alongside `CONFIG_KALLSYMS_ALL=y`; upstream recommends `SukiSU-Ultra` over unpatched LKM hooks sensitive to kCFI.

---

## Syncing Upstream Updates (`SantiPT007`)

Configured remotes:
- `origin` -> `https://github.com/sksalapur/kernel_xiaomi_mt6833.git`
- `upstream` -> `https://github.com/SantiPT007/kernel_xiaomi_mt6833.git`

```bash
# Cherry-pick individual upstream fixes onto this fork
git fetch upstream
git cherry-pick <upstream-commit-sha>
git push origin camellia-6.6

# Or merge a new upstream release without rewriting fork history
git fetch upstream --tags
git merge camellia-6.6-rX.Y
git push origin camellia-6.6

# Or replay fork commits cleanly on top of a new upstream release
git fetch upstream --tags
git rebase --onto camellia-6.6-rX.Y <previous-upstream-tag-or-sha> camellia-6.6
git push --force-with-lease origin camellia-6.6
```

---

## Credits & Attribution

All credit for bringing Linux 6.6 (`android15-6.6`) to `camellia` belongs to upstream authors; this fork tracks exact commit provenance:

- **[SantiPT007](https://github.com/SantiPT007)** — Primary author of [`SantiPT007/kernel_xiaomi_mt6833`](https://github.com/SantiPT007/kernel_xiaomi_mt6833) (`camellia-6.6` through `camellia-6.6-r2.0`): MT6833 6.6 GKI port, `mtk_battery` 100% kernel-gauge finish (`263b84ab1`), `mtk_fb_hbm` SunlightEnhancement support (`7205fc8d8`), `camellia-lcm-bias` `hw_info/lcm` restore (`13342963c`), Novatek/FT8722 probe hook safety (`742ad78bd`), FT8722 C-PHY timings (`1fde96128`), `mt6359p-accdet` & SGEN crash fixes (`d385becfb`, `3ff3f8010`, `698db864c`, `23adb447b`), `MT6360` JEITA/QC2/SD-CD fixes (`4c4f055a1`, `9e2cf4b6a`, `a63765310`), Android 15–17 BPF `getsockopt` `-EPERM` fallback (`1203f245b`, `12ed2c55f`), `AW87559` integration (`4dac06578`, `c222b4f23`), and `camellia/` build & boot packaging scripts (`61f082ec7`).
- **[_aLpHa](https://github.com/aLpHa-Git-69/kernel_xiaomi_mt6833_66)** — USB OTG deferral fix (`extcon-mtk-usb`, `99abf8909`), `mt6360_pmu_chg` OTG boost register fix (`e2464fa4e`), `AW87559` preset loader (`9d508a371`), BPF LPM trie flexible-array fix (`ea2a8de76`), and BPF port compatibility references credited in `r2.0`.
- **[cristidclxvi](https://github.com/cristidclxvi)** — [`android_device_xiaomi_camellia`](https://github.com/cristidclxvi/android_device_xiaomi_camellia) (`lineage-23.2` / `lineage-24.0`) supported by `r2.0`, and [`android_kernel_xiaomi_camellia`](https://github.com/cristidclxvi/android_kernel_xiaomi_camellia) (`4.14.357`) reference work for HBM and `camellia` panel/touch behavior.
- **[dm700-devs](https://github.com/dm700-devs)** (`rio004`, `bengris32`, `SahilSonar`, et al.) — Early open-source `camellia` MT6833 kernel and device bring-up.
- **Google (AOSP `android15-6.6`), Linux Kernel, MediaTek & Xiaomi MiCode** — Base GKI `6.6.30` kernel, MediaTek `kernel_device_modules-6.6`, Mali Avalon `r49p1`, connectivity drivers, and stock Xiaomi peripheral drivers.
- **[osm0sis](https://github.com/osm0sis)** — [AnyKernel3](https://github.com/osm0sis/AnyKernel3) installer framework used for recovery-flashable kernel packages.
- **[tiann & KernelSU contributors](https://github.com/tiann/KernelSU)** — Official upstream KernelSU (`v3.3.2`) integrated optionally in the `FLUX-KSU` build variant (`FLUX_VARIANT=ksu`).
- **[sksalapur](https://github.com/sksalapur)** — Downstream additions in this fork: recovery touch port (`c4f935356`), Clang `18–20` `__counted_by`/`UBSAN_TRAP` fix (`7781ec18e`), `gen4m` STA/SAP/regulatory fixes (`c6666882b`), and the `FLUX` (`6.6.30-Flux` / `6.6.30-Flux-KSU`) config, charging control, EAS/ADPF safety fixes, and VoltageOS 17 packaging & metrics.

---

## License

Licensed under **GPL-2.0-only** matching upstream Linux kernel ([`COPYING`](COPYING)). All upstream commit authors, copyright headers, and licensing notices remain preserved intact.
