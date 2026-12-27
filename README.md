# Linux Kernel 6.6 (`android15-6.6`) for Xiaomi MT6833 (`camellia` / `camellian`)

Linux **`6.6.30`** (`android15-6.6` GKI) kernel tree for **Redmi Note 10 5G / Redmi Note 10T 5G / POCO M3 Pro 5G** (`camellia` / `camellian`, MediaTek Dimensity 700 / `MT6833`).

[![Telegram Support](https://img.shields.io/badge/Telegram_Support-Camellia_Lab-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/camellia_builds_by_sks)

> **Upstream Provenance:** This repository is a **transparent downstream fork** of **[SantiPT007/kernel_xiaomi_mt6833](https://github.com/SantiPT007/kernel_xiaomi_mt6833)** (`camellia-6.6`, base tag `camellia-6.6-r2.0`, commit `12ed2c55f`), preserving full git commit history and original author attribution. All core 6.6 GKI bring-up and MT6833 driver fixes belong to **SantiPT007** and upstream contributors (see [Credits](#credits)); this fork carries targeted downstream fixes for **VoltageOS 17**, **Clang 18–20 (`clang-r547379`)** compatibility, **recovery touchscreen support**, and the **`FLUX`** production configuration (`6.6.30-Flux-v1.3` / `6.6.30-Flux-KSU-v1.3`).

---

## Why Upgrade from Linux 4.14 to `FLUX` 6.6? (Plain-English Summary)

Moving from the original **Linux 4.14** kernel (launched in 2017) to **`FLUX` (Linux 6.6)** isn't just a higher version number — almost every part of how your phone schedules apps, manages RAM, renders graphics, and handles mobile data is modernized:

- **Noticeably smoother everyday scrolling & animations:** The new Linux 6.6 **EEVDF** scheduler, faster timer tick (`300 Hz` vs `250 Hz`), tuned **`schedutil`** default (won 2-pass A/B benchmark; MediaTek `cpufreq_sugov_ext.ko` bundled optional), and live **ADPF (`AdpfMtkBridge`)** let Android raise CPU speed specifically for the app/UI thread you're touching before a frame drops — then drop back down when idle.
- **Big jump in graphics driver maturity (`Mali r32p1` → `r49p1`):** Your Mali-G57 MC2 GPU gets a 17-release newer Valhall driver (`mali_kbase_mt6833_r49.ko`), improving rendering stability, Vulkan compatibility, and frame pacing.
- **Better multitasking on 6 GB RAM:** **MGLRU** smarter memory reclamation plus **two-stage ZRAM compression** (`lz4` for instant speed, `zstd` to shrink idle background apps harder) keeps more apps alive in memory without stuttering.
- **Snappier 5G / Wi-Fi & lower latency:** Defaults to Google's **BBR** congestion control and **FQ** packet pacing (with `CAKE` available), plus native **WireGuard**, cutting lag spikes on cellular/Wi-Fi.
- **Modern storage, security & power features:** Native **exFAT** and compressed **F2FS/EROFS**, **`io_uring`**, hardware **ARMv8 LSE atomics**, **kCFI / BTI / Shadow Call Stack / MTE** hardening, **Charging Control** (`charge_enabled` bypass & `fast_charge`), and working **`dvfsrc_req_ddr_opp`** DRAM bandwidth scaling on camellia's legacy firmware.
- **Leaner production build:** Factory `userdebug` debuggers/sanitizers (`UBSAN`, `KASAN`, `DEBUG_KMEMLEAK`, subsystem loggers) are stripped while preserving crash diagnostics (`pstore`/`ramoops`, `logcat`, `dmesg`, `/proc/config.gz`, `KALLSYMS_ALL`).

### 6.6 `FLUX` vs. Legacy 4.14 (`camellian_gl_defconfig`)

| Area | Legacy `4.14.357` (`-perf`) | **`FLUX` `6.6.30` (`-Flux`)** | What You Feel |
| --- | --- | --- | --- |
| **Scheduler & Boost** | CFS + `SCHED_HMP` + `schedtune` | **EEVDF** (`750µs` slice) + **`uclamp`** (`/dev/cpuctl`) + `MTK_SCHED_VIP_TASK` + **`AdpfMtkBridge`** | Less stutter when scrolling, switching apps, or opening Quick Settings |
| **Timer Resolution** | `250 Hz` | **`300 Hz`** | More responsive touch-to-frame scheduling |
| **GPU Driver** | Mali Valhall `r32p1` | Mali Valhall **`r49p1`** | Fewer GPU stalls, newer Vulkan/OpenGL fixes |
| **RAM & ZRAM** | Classic LRU + single-algo `zram` | **MGLRU** (`0x0001`) + **`zsmalloc` + `lz4` / idle `zstd`** multi-comp + writeback | Better background app retention on 6 GB RAM |
| **5G / Wi-Fi Stack** | `cubic` + `pfifo_fast` | **`BBR`** default + **`FQ`** pacing + `CAKE` + **WireGuard** | Smoother browsing/streaming & lower ping spikes |
| **Storage & FS** | Basic `f2fs` / `erofs` | `erofs` (`ZIP` + `HIPRI`), `f2fs` compression, native **`exFAT`**, `io_uring`, `BFQ`/`Kyber` | Faster app loads & modern USB/SD support |
| **Security & Atomics** | `LTO_CLANG`, no `CFI`/`BTI`/`MTE` | **`CFI_CLANG`**, `SHADOW_CALL_STACK`, `ARM64_LSE_ATOMICS`, `BTI`, `PAN`, `PTR_AUTH`, `MTE`, `RCU_BOOST`, `KALLSYMS_ALL` | Stronger exploit resistance + faster atomic ops |
| **Charging & Recovery** | 4.14 `battery` path, no `fastbootd` | `battery-manager` `charge_enabled` + `charger` `fast_charge` + **`fastbootd`** + fixed `dvfsrc-helper` | Working Charging Control, safe `fastbootd`, active DRAM opp requests |

### Measured Results on Device (`M2103K19I`, VoltageOS 6.4)

> Apples-to-apples SystemUI `gfxinfo` runs were measured on **slot `_a`** (`1,752` vs `1,715` frames) comparing MediaTek's factory `6.6.30-4k` (`userdebug.config`, `272` modules) against **`FLUX-base` (`6.6.30-Flux`, `276` modules in `v1.0`)** — *so the real gain over older `4.14` builds is even larger due to the architectural upgrades above*.

| Metric | Baseline `6.6.30-4k` | **`FLUX-base` (`6.6.30-Flux`)** | Improvement |
| --- | --- | --- | --- |
| Uncompressed `Image` / `Image.gz` | `31M` / `13M` | **`29M` / `12M`** (`-1.4 MB` / `-923 KB`) | **-4.5% / -6.9% smaller** |
| **SystemUI Janky frames** | `276` (**`15.75%`**) | `89` (**`5.19%`**) | **-67.0% (3.0× fewer)** |
| **SystemUI Janky frames (legacy)** | `638` (`36.42%`) | `257` (`14.99%`) | **-58.8% (2.4× fewer)** |
| Frame time **p50 / p90 / p95 / p99** | `14ms / 38ms / 57ms / 97ms` | **`10ms / 31ms / 34ms / 81ms`** | **-28.6% p50 / -40.4% p95** |
| Missed Vsync | `63` | **`32`** | **-49.2%** |
| Slow UI thread | `221` | **`66`** | **-70.1%** |
| Slow draw commands | `176` | **`43`** | **-75.6%** |
| GPU `4950ms` fence timeouts | `102` | **`52`** *(down to `18` post-flash)* | **-49.0% (up to -82.4%)** |
| Settings cold launch (`am start -W`) | `497ms` | **`431–475ms`** (avg `453–454ms`) | **~9% faster** |
| Crashes / ANRs | `0` | **`0`** | Clean |

> **Full end-to-end verification (VoltageOS 6.4 `20261222-0746`, `Enforcing`):** `0` `dvfsrc_req_ddr_opp fd: -1` errors, `0` `sched_setattr` / `setsched` / `sys_nice` errors (`hal_power_default` `mlstrustedsubject`), `0` `LineageHealth` charging control errors, `0` `hal_health_default` AVCs, `0` `/dev/stune` errors (real `/dev/cpuctl/*` `uclamp` active with `top-app/cpu.uclamp.min` ramping `40.00 ↔ 0.00`), and `AdpfMtkBridge` verified live.

---

## Root Options (`FLUX-base` vs. `FLUX-KSU`)

| Option | How to Install | Best For |
| --- | --- | --- |
| **`FLUX-base`** (default in ROM) | Included in VoltageOS 6.4 ROM zip (or `FLUX-camellia-6.6-base-AnyKernel3.zip`) | Unrooted users, **Magisk**, or **APatch** (`CONFIG_KALLSYMS_ALL=y` enabled — patch `boot.img` directly) |
| **`FLUX-KSU`** (opt-in root) | Flash **`FLUX-camellia-6.6-ksu-AnyKernel3.zip`** in recovery (after being on a `FLUX` 6.6 ROM) + install **official KernelSU Manager (`me.weishu.kernelsu` v3.3.2)** | Native kernel-level root using unmodified upstream `tiann/KernelSU` (`v3.3.2-9-gdc48a9d7`) |

> **Important rooting & recovery-as-boot notes:**
> - **Users on non-VoltageOS ROMs:** Always flash the **`AnyKernel3` zip** (`FLUX-camellia-6.6-{base,ksu}-AnyKernel3.zip`) rather than standalone `boot-camellia-6.6-flux-*.img` files. `camellia` uses recovery-as-boot: the standalone `.img` files bundle **VoltageOS 6.4's recovery ramdisk** and will replace another ROM's recovery UI/OTA signature, whereas AnyKernel3 preserves your current ROM's recovery untouched.
> - **Do NOT patch `boot.img` using KernelSU, KernelSU-Next, or ReSukiSU Manager apps.** `6.6.30-Flux` is a custom non-GKI kernel with `CONFIG_MODVERSIONS=y` and MTK modules; GKI images will not boot and prebuilt LKM modules will fail vermagic checks.
> - Inside official **KernelSU Manager (`v3.3.2`)**, you may see an informational notice stating *"Starting from v3.0.0, the GKI work mode will be used only in testing environments..."*. **This is harmless** — upstream simply stopped shipping prebuilt GKI images; `FLUX-KSU` is compiled directly from source against `kernel_camellia_6.6` and works cleanly (`uid=0`).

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
- **`FLUX` (`6.6.30-Flux-v1.1-gfb59084c4438` / `6.6.30-Flux-KSU-v1.1-gfb59084c4438-dirty`) — Production Tuning, Charging Control, EAS/ADPF & KernelSU Variants**
  - **`camellia/flux.config` & `camellia/build.sh`:** Replaces factory `userdebug.config` (strips `UBSAN`, `KASAN`, `DEBUG_KMEMLEAK`, `DEBUG_PREEMPT`, `DEBUG_ATOMIC_SLEEP`, `DEBUG_OBJECTS_TIMERS`, `MTK_PANIC_ON_WARN`, and subsystem debug loggers) while preserving `logcat`, `dmesg`, `pstore`/`ramoops`, `KALLSYMS_ALL`, `/proc/config.gz`, `MAGIC_SYSRQ`, `DEBUG_FS`, `MTK_IRQ_MONITOR=m`, and runtime MTK flags (`MEDIATEK_ERRATUM_690001`, `MTK_SERROR_HOOK`, `MTK_ORIGIN_CHANGE`, `MTK_GZ_IDLE`, `MODULE_SIG_PROTECT=n`, `MTK_WIFI_PRODUCT=n`, `SLAB_FREELIST_HARDENED=n`, `LTO_NONE=y` — **do NOT enable `FLUX_LTO=thin` or `FLUX_SLAB_HARDENED=y`**, as that combination causes a confirmed bootloop on `camellia`).
  - **Scheduler & Timer:** `CONFIG_HZ=300` over Linux 6.6 native **EEVDF**, adds `cpufreq_sugov_ext.ko`, `scheduler.ko`, `powerhal_cpu_ctrl.ko`, and `mtk_ioctl_powerhal.ko` (`279` modules total in `camellia/ramdisk-modules.txt` as of `v1.1`; `276` in `v1.0`), and sets `&eas_info { version = <551>; };` in `camellia.dts`.
  - **Network & Memory:** `bbr` default TCP congestion control + `fq` default qdisc (`CAKE` compiled); `zsmalloc` + `lz4` primary + `zstd` idle multi-comp ZRAM (`ZRAM_MEMORY_TRACKING`, `ZRAM_WRITEBACK`, `CRYPTO_ZSTD`) + **MGLRU** (`LRU_GEN_ENABLED=y`).
  - **Charging Control:** Exposes RW `/sys/devices/platform/charger/fast_charge` (`mtk_charger.c`) and RW bypass `/sys/devices/platform/battery-manager/power_supply/battery/charge_enabled` (`mtk-battery-manager.c`).
  - **ADPF Safety Fixes:** Fixes 3x `kcalloc(n, n * sizeof(...))` multiplication bugs and caps `work_duration_size <= ADPF_MAX_THREAD` (`32`) with NULL checks in `ioctl_powerhal.c` and `powerhal_cpu_ctrl.c`.
  - **Two Variants:** **`FLUX-base`** (`-Flux`, unrooted default) and **`FLUX-KSU`** (`-Flux-KSU`, opt-in upstream [`tiann/KernelSU`](https://github.com/tiann/KernelSU) `v3.3.2-9-gdc48a9d7`, `CONFIG_KSU_DEBUG=n`, wired dynamically via `FLUX_VARIANT=ksu` so `drivers/kernelsu` stays untracked).
  - **Compile fix:** Guards unused `refill_order_callback` in `mtk_dmabuf_monitor.c` when `CONFIG_MTK_IOMMU_DEBUG` is disabled.

- **`23b5d69a5` — `dvfsrc: add MT6833 legacy ATF fallback for opp/fw type and OPP table`**
  - Root cause confirmed on `M2103K19I`: camellia's legacy ATF exposes only `0x226` SPM vcorefs (`MTK_SIP_VCOREFS_CONTROL` returns `-1`), causing `mtk-dvfsrc-helper` to abort at `get opp type fails` and leaving `/sys/kernel/helio-dvfsrc/dvfsrc_req_ddr_opp` absent (`libperfmgr` `fd: -1` spam every 500 ms).
  - Adds an MT6833-scoped `SMCCC_RET_NOT_SUPPORTED` fallback (`opp_type=0`, `fw_type=0`, stock `vopp_uv = {550000, 600000, 650000, 725000}`, and `mtk_dramc_get_steps_freq()` for all 8 LPDDR4X steps `400–4266` Mbps).
  - Verified live: `probe of 10012000.dvfsrc:dvfsrc-helper returned 0 after 1515 usecs`, writing `0` → `SW_BW_0~6 = 102` (10.2 GB/s peak), writing `8` → `0`, and **`0` `dvfsrc_req_ddr_opp fd: -1` errors** in `logcat`.

- **`5c0b99bfb` (ships in `flux-6.6-v1.1`; standalone `flux-6.6-v1.0.1` yanked) — `camellia: fix AAL backlight dimming and add mtk_rndis USB tethering modules`**
  - **Release status:** The `flux-6.6-v1.0.1` binary release was **yanked** (bootloop caused by mistakenly building with `CONFIG_LTO_CLANG_THIN=y` + `CONFIG_SLAB_FREELIST_HARDENED=y`, not this commit). Both fixes ship verified in **`flux-6.6-v1.1`**.
  - **Display brightness dimming & fluctuation fix (`mtk_disp_aal.c`):** Because `CONFIG_LEDS_MTK=m` routed backlight updates through `AALService` (`FinalBacklight`) even though `mt6833.dts` sets `mtk-cabc-no-support = <1>`, hardware KTD3136 backlight dimmed down to `0.48×–0.725×` based on screen content with no compensating CABC pixel gain. Reading `backlight_notified` directly when `mtk_cabc_no_support` is set restores exact bit-for-bit KTD3136 output (`569 → 0x2c6`, `1024 → 0x2e6`, `2047 → 0x7ff`).
  - **USB tethering fix (`camellia/ramdisk-modules.txt`):** Adds `mtk_u_ether.ko` and `mtk_usb_f_rndis.ko` so `init.mt6833.usb.rc`'s `mtk_rndis.gs4` configfs gadget function initializes cleanly (verified live with `0%` packet loss).

- **`flux-6.6-v1.1` (`4c9980a1d` → `a6cd0da90`) — Parity Fixes, `s2idle`, QC2 Control, Option A Trim & OTG USB Fix**
  - **Build Config (Proven Booting):** `CONFIG_LOCALVERSION="-Flux-v1.1"` (`FLUX_VERSION=v1.1` in `camellia/build.sh` so Settings displays `v1.1` directly), `CONFIG_LTO_NONE=y`, `CONFIG_SLAB_FREELIST_HARDENED=n`, `CONFIG_NR_CPUS=8`, `CONFIG_SERIAL_8250_NR_UARTS=4`, `CONFIG_RCU_CPU_STALL_TIMEOUT=60`, `CONFIG_PANIC_TIMEOUT=1`, and Option A debug/test trim (`KUNIT`, `DMABUF_LEGACY_TEST`, `MTK_APUSYS_DEBUG`, `MTK_APUSYS_VPU_DEBUG`, `COMMON_CLK_MTK_FREQ_HOPPING_DEBUG`, `DEBUG_STACK_USAGE` disabled; includes `mdw_{ap,rv}_tag` stub fix in `ac19612c8`). Keeps `pstore`/`ramoops`, `logcat`, `dmesg`, `KALLSYMS_ALL`, `DEBUG_FS`, and `/proc/config.gz`.
  - **Charging & QC 2.0 Parity:** Fixed `CHARGE_COUNTER` (`~4.90 Ah` from `quse_tb1`, matching `CHARGE_FULL`), true VBUS bypass via `CHG_EN=0`/`FSLP=0` (`-3.6 mA` idle at `9 V`), `fast_charge=0` gating `mt6360_set_hvdcp_disable` (`9.05 V HVDCP → 4.86 V USB_DCP`), `is_typec_adapter()` QC2 guard, `temp_neg_10_thres` sign fix (`-10°C`), and `ac/VOLTAGE_MAX=9000000` on `HVDCP` (`5000000` on DCP). Verified live on Stuffcool 102W C-to-C charger (`ICHG=3200 mA`, `AICR=2050 mA`).
  - **Deep `s2idle` Sleep & OTG Host USB Fix:** Removed bogus `pm_system_wakeup()` from `lpm_plat_suspend.c` (`2,312+` real `s2idle` suspends, `~0.23–0.34%/hr` idle drain), and added `host-suspend-disable;` to `&usb` in `camellia.dts` (`a6cd0da90`) — MT6833 has no `mt_usb_wakeup_init` support (`uwk_vers=0`), so host-mode `s2idle` previously froze `musb-hdrc` `IRQ 377` (`error -110`). Verified fixed across two locked-screen OTG fan cycles (`0e8d:201c` enumerates instantly).
  - **Hardware & Driver Parity:** Added `ccci_fsm_scp.ko` (`279` modules total), `3.0 V` vibrator parity (`min/max-volt = <3000000>`), Goodix IRQ edge parity (`IRQ_TYPE_EDGE_RISING`, verified live), `mtk_cooler_camellia` `Num_of_GPU_OPP` bounds guard (`cur=0/33`), `gpufreq_mt6833.h` power/throttling parity, `mali_kbase_config_mt6833.c` suspend/resume callback fix, `ktd3136_bl.c` / `ti-lmu-backlight-core.c` safety fixes, `ft8722`/`nt36672c` fixes, removed `initcall_debug=1` from `mt6833.dts`, `CONFIG_USB_GADGET_VBUS_DRAW=500`, `CONFIG_SYN_COOKIES=y`, and `CONFIG_WQ_POWER_EFFICIENT_DEFAULT=y`.
  - **2-Pass Governor A/B Benchmark (`schedutil` vs. `sugov_ext`, reverse-order controlled):** **`schedutil`** won decisively across both passes (SystemUI jank **`6.16%` vs `7.89%`**, legacy **`16.51%` vs `21.23%`**, p90 **`22.0` vs `30.5 ms`**, p99 **`49.5` vs `67.0 ms`**, slow draw **`20` vs `31`**). `cpufreq_sugov_ext.ko` remains bundled for optional root switching.

- **`flux-6.6-v1.2` — SD Card Initialization Fix (`camellia.dts`)**
  - **Root cause verified live on `M2103K19I`:** `gpio-516` (`GPIO 4`, card-detect) reads **`lo` when ejected** and **`hi` when inserted**. `cust_mt6833_msdc.dtsi:55` wrongly configured `cd-gpios = <&pio 4 GPIO_ACTIVE_LOW>`, so Linux treated inserted cards as absent (`power mode: 0`, `clock: 0 Hz`) and treated ejecting an empty tray as card insertion (`msdc1 power off at clk 100000hz set block_bad_card = 1`). Upstream commit `a63765310` also flipped `sdcard-hlact` from `0` to `1` (`regmap 5-0034` `0x20c: 81`), inverting MT6360's hardware SD power-off detector relative to stock `4.14`.
  - **Fix (`camellia.dts`):** Set `sdcard-hlact = <0>;` (`0x20c: 01`) and `&mmc1 { cd-gpios = <&pio 4 GPIO_ACTIVE_HIGH>; };`.
  - **Verified live on `M2103K19I` (256 GB SDXC card):** `mmc0: new ultra high speed SDR104 SDXC card at address aaaa`, `sclk: 191999939` (`192 MHz`), `msdc tune pass (maxlen:42 final:14)`, `mmcblk0: mmc0:aaaa SD256 238 GiB` (`p1`/`p2` detected). *(Pair with ROM `fstab.mt6833` matching `/devices/platform/11240000.mmc*` alongside `externdevice*` so Android `vold` exposes the card.)*
  - **Build config:** `FLUX_VERSION=v1.2`, `CONFIG_LOCALVERSION="-Flux-v1.2"`, `CONFIG_LTO_NONE=y`, `CONFIG_SLAB_FREELIST_HARDENED=n`, `CONFIG_NR_CPUS=8`.

- **`flux-6.6-v1.3` (`e7a5ce910`) — Widevine L1 (`SVP_ON_MTEE`) Hardware Playback Fix**
  - Single atomic commit covering `mtk_sec_heap`, `iommu_gz_sec` / `iommu_pseudo`, `iommu_secure` (legacy `0xC20002B0` secure bank backup/restore `0x750`/`0x850`), `trusted_mem` (`mtee_ops`), `camellia_ion`, `camellia_vcodec`, `mtk_disp_sec` (`280` modules total in `camellia/ramdisk-modules.txt`), and `cmdq-sec-mailbox` for stock MIUI 14 firmware (`V14.0.6.0.TKSMIXM`, GenieZone `SVP_ON_MTEE`).
  - **Verified live on `M2103K19I` (VoltageOS 6.4):**
    - **JioHotstar (`in.startv.hotstar`) *Avengers: Endgame*:** `c2.mtk.avc.decoder.secure`, `1280x720`, `crypto=1`, `1493/1481` frames, including clean playback after 15–22s screen-lock/unlock cycles (`0` `M4U_L4_VDEC_VLD_EXT` faults).
    - **Chrome (`HW_SECURE_ALL`):** AVC & VP9 (`768x576`, `crypto=1`, `0` dropped).
    - **Standalone `SurfaceView` (`HW_SECURE_ALL`):** `25.00 fps` locked, `0` dropped, `0` OVL0 `EMI_MPU` faults.
    - **MIUI 14 Camera:** photo and video verified unaffected.
  - **Build config:** `FLUX_VERSION=v1.3`, `CONFIG_LOCALVERSION="-Flux-v1.3"`, `CONFIG_LTO_NONE=y`, `CONFIG_SLAB_FREELIST_HARDENED=n`, `CONFIG_NR_CPUS=8`.

*(See the [plain-English comparison & verified metrics table](#measured-results-on-device-m2103k19i-voltageos-64) at the top of this README.)*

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
2. **Stage all 280 canonical modules:** Use [`camellia/ramdisk-modules.txt`](camellia/ramdisk-modules.txt) (`280` modules — upstream's `272` including `mali_kbase_mt6833_r49.ko`, `mtu3.ko`, `pwm-mtk-disp.ko`, `xhci-mtk-hcd-v2.ko`, `mt635x-auxadc.ko`, `musb_boost.ko`, `usb_boost.ko`, `mtk-dvfsrc-helper.ko`, `gzvm.ko`, plus `FLUX`'s `cpufreq_sugov_ext.ko`, `scheduler.ko`, `powerhal_cpu_ctrl.ko`, `mtk_ioctl_powerhal.ko`, `mtk_u_ether.ko`, `mtk_usb_f_rndis.ko`, `ccci_fsm_scp.ko`, and `mtk_disp_sec.ko` for Widevine L1). Note that `camellia/tools/select-ramdisk-modules.py` omits several of these on current DTBs.
3. **Recovery touch firmware in ramdisk:** Bundle all 5 panel touch firmwares under `/lib/firmware/` in the ramdisk / AnyKernel3 module overlay so touch works in recovery before `/vendor` mounts:
   - `focaltech_ts_fw_tianma.bin`
   - `nt36672c_tm_01_ts_fw.bin`
   - `nt36672c_tr_02_ts_fw.bin`
   - `nt36672c_tr_02_kn_ts_fw.bin`
   - `nt36672d_tm_03_ts_fw.bin`

### Known Compatibility Caveats
- **VINTF Kernel Version Warning:** ROM trees with `target-level="7"` (`compatibility_matrix.7.xml`) do not list `<kernel version="6.6">`, causing an *"There's an internal problem with your device"* boot dialog until the device manifest / framework compatibility matrix is updated (`202404+`).
- **AnyKernel3 Guard:** `camellia/anykernel/anykernel.sh` aborts installation on non-`6.6.*` kernels so 4.14 users do not accidentally mismatch vendor modules.
- **Charging (`mt-tcpc,disable-pe`):** Upstream DT sets `mt-tcpc,disable-pe;` under `mt6360_typec` (`camellia.dts`), favoring QC2 `9V` over USB-PD negotiation (`5V` on PD-only bricks).
- **Rooting:** `gki_defconfig` enables `CONFIG_CFI_CLANG=y` alongside `CONFIG_KALLSYMS_ALL=y`. Use **Magisk / APatch** on `FLUX-base` `boot.img`, or flash the standalone **`FLUX-KSU`** AnyKernel3 zip (official `tiann/KernelSU` `v3.3.2`). Do not patch `boot.img` using KernelSU/KSU-Next/ReSukiSU Manager apps (non-GKI kernel).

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
- **[Wmakes](https://github.com/Wmakes)** — Linux 6.6 compatibility report surfacing the SD card initialization issue ([`SantiPT007/kernel_xiaomi_mt6833#1`](https://github.com/SantiPT007/kernel_xiaomi_mt6833/issues/1)).
- **[dm700-devs](https://github.com/dm700-devs)** (`rio004`, `bengris32`, `SahilSonar`, et al.) — Early open-source `camellia` MT6833 kernel and device bring-up.
- **Google (AOSP `android15-6.6`), Linux Kernel, MediaTek & Xiaomi MiCode** — Base GKI `6.6.30` kernel, MediaTek `kernel_device_modules-6.6`, Mali Avalon `r49p1`, connectivity drivers, and stock Xiaomi peripheral drivers.
- **[osm0sis](https://github.com/osm0sis)** — [AnyKernel3](https://github.com/osm0sis/AnyKernel3) installer framework used for recovery-flashable kernel packages.
- **[tiann & KernelSU contributors](https://github.com/tiann/KernelSU)** — Official upstream KernelSU (`v3.3.2`) integrated optionally in the `FLUX-KSU` build variant (`FLUX_VARIANT=ksu`).

---

## License

Licensed under **GPL-2.0-only** matching upstream Linux kernel ([`COPYING`](COPYING)). All upstream commit authors, copyright headers, and licensing notices remain preserved intact.
