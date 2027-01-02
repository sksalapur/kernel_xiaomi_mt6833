# FLUX 6.6 Kernel for Xiaomi MT6833 (`camellia` / `camellian`)

Linux `6.6.30` (`android15-6.6`) kernel for Redmi Note 10 5G / Redmi Note 10T 5G / POCO M3 Pro 5G (`camellia` / `camellian`, MT6833).

[![Telegram](https://img.shields.io/badge/Telegram-Camellia_Lab-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/camellia_builds_by_sks)

Downstream fork of [SantiPT007/kernel_xiaomi_mt6833](https://github.com/SantiPT007/kernel_xiaomi_mt6833) (`camellia-6.6`, base tag `camellia-6.6-r2.0`, `12ed2c55f`), with full upstream history preserved.

## Variants

| Variant | Kernel String | Notes |
| --- | --- | --- |
| `FLUX-base` | `6.6.30-Flux-v1.4-g<sha>` | Unrooted. Works with Magisk or APatch (`CONFIG_KALLSYMS_ALL=y`). |
| `FLUX-KSU` | `6.6.30-Flux-KSU-v1.4-g<sha>` | Built-in official [tiann/KernelSU](https://github.com/tiann/KernelSU) (`v3.3.2`). |
| `FLUX-SukiSU` | `6.6.30-Flux-SukiSU-v1.4-g<sha>` | Built-in SukiSU Ultra + SUSFS `v2.4.0` (inline hooks, log disabled). |

- Flash the **AnyKernel3 zip** in recovery — it keeps your ROM's recovery intact (`camellia` uses recovery-as-boot).
- Do not patch `boot.img` with KernelSU / KSU-Next / ReSukiSU Manager apps (non-GKI kernel with `CONFIG_MODVERSIONS=y`).
- The GKI testing-mode notice inside KernelSU Manager `v3.3.2` is expected and harmless.

## What's in `v1.4` (since `v1.3`)

- Added `FLUX-SukiSU` variant with SUSFS `v2.4.0` (FUSE `statfs` guards, `susfs_has_sus_path` static key, log-off stubs).
- Enabled `CONFIG_DEBUG_INFO_BTF=y` (`/sys/kernel/btf/vmlinux`, verified with Big Brother `v0.8.2` CO-RE eBPF).
- Scheduler & compiler tuning:
  - `CONFIG_HZ=300`, EEVDF, `MTK_SCHED_VIP_TASK` enabled on `EAS_5_5_1` (+ `vip_cfs_tick` guard).
  - `KCFLAGS="-march=armv8.2-a+lse -mtune=cortex-a76"` (default `LTO_NONE`; `FLUX_LTO=thin` fixed and builds clean).
  - `CONFIG_ARM64_HW_AFDBM=y` (`lru_gen=0x0003`).
  - `CONFIG_RCU_LAZY=y` + `CONFIG_RCU_NOCB_CPU_DEFAULT_ALL=y` (`rcu_nocbs=0-7`).
  - `transparent_hugepage=madvise` (overrides `never` in `mt6833.dts`).
- Battery & GPU:
  - `mtk_battery`: fallback to profile `0` (`COSMX 68K`, ~`4893 mAh`) instead of dummy profile `3` (`1984 mAh`), fixed `sw_uisoc_timer_work_handler` `container_of` typo, guarded divisions, clamped `fg_c_soc` `[0, 10000]`, raised `lt_gap` floor `0.1% -> 0.4%`, removed double `ui_soc/soc` scaling. Also guarded kernel-mode algo against incompatible `fuelgauged` netlink commands, fixed `get_charger_vbat()` `/10` scaling and `charger_dev_get_adc()` error handling, assigned `qmax_t_0ma*` clamps, initialized `bat_tmp_c_ht/lt`, ignored non-discharge `int2_l` deltas, wrote `gm->algo.ui_soc` in `fgr_dlpt_sd_handler()`, guarded `profile_p[-1]` (`high <= 0`) in `fg_compensate_battery_voltage_from_low()`, and guarded `car <= 0` in `coulomb_interrupt_lt_set()`. *(Possible fix for reported heavy-load drops to `1%`; untested on affected devices.)*
  - `gpufreq`: hardened `/proc/gpufreqv2/fix_custom_freq_volt` (NULL-deref, `390..1068 MHz` / `550..875 mV` clamps, signed deltas for mixed OC+UV/UC+OV, dropped unimplemented dual-buck call, returns `EINVAL` with `MFGPLL_CON1`/`fmeter` log instead of `BUG_ON(1)` on mismatch). Platform caps `MFGPLL` output at `978 MHz`.
  - Added `/proc/gpufreqv2/vgpu_offset` (`-6250..+2500`, step `625`, keeps DVFS active) and `/proc/gpufreqv2/gpu_max_freq` (`0` or `390000..978000` kHz, optional `978 MHz` top OPP) for use with [FLUX GPU Tuner](https://github.com/sksalapur/flux-gpu-tuner). **Default GPU configuration is completely stock** (`955 MHz` max, `0 mV` offset, standard DVFS down to `390 MHz`) — overclocking, underclocking, and undervolting are strictly opt-in.
- Hardware & driver fixes:
  - SD card `ocr-voltage 0x001f0000` + `GPIO4` CD pinmux; `MSDC0`/`MSDC1` renamed to `bootdevice`/`externdevice`.
  - Added `camera_mem.ko` for DMA-BUF camera HAL.
  - `musb`: dropped legacy HNP `otg_port` on Type-C dual-role host.
  - `camellia_ft8722`: enabled `FTS_PATCH_COMERR_PM` for `s2idle` wake; bootargs copy/key-match fixes.
  - `camellia_nt36672c` / `spi-mt65xx`: paired `irq_wake`, scoped `IRQF_FORCE_RESUME|IRQF_NO_SUSPEND` to `spi4@11018000`.
  - `CCU` `ccu_mva` bounds check, `WPE` CMDQ/clk guards.
  - `sdcardfs`: fixed `-EEXIST` return leaving parent locked and creds overridden in `sdcardfs_create()`, plus unhashed negative lookups (from `AstraCore-Kernel`).
  - `mtk_sec_heap`, `ti-lmu-backlight-core`, `mtk_cooler_camellia`, `camellia_vcodec` (`svp_unexp_cnt` per ctx), `dvfsrc-helper` fixes.
- Config & module trims (`281 -> 278` modules):
  - Disabled unused ARM64 features (`PTR_AUTH_KERNEL`, `SVE`, `SME`, `MTE`), `KFENCE`, `PAGE_PINNER`/`PAGE_EXTENSION`, watchdogs, `KVM`/`MTK_PKVM_*`, `FUSE_TRACER`, `PERF_TRACKER`, unused drivers/LPM SoCs, `mali_dmabuf_test`, dead Mali PM callbacks, `gen4m` debug defaults, and 3 unused debug modules (`mtk-extbuck-debug`, `mtk-lpm-dbg-mt6833-legacy`, `mtk_printk_ctrl`).
  - Deduplicated static config into `camellia/flux.config`; fixed `-dirty`/`+` in `kernel.release`.
  - Fixed ThinLTO `__weak` GOT relocs in `wmt_lib.c` and `legacy_wmt.c`.

## Earlier Releases

- **`v1.3`** (`d936539dd`): Widevine L1 (`SVP_ON_MTEE`) hardware playback fix (`mtk_sec_heap`, `iommu_gz_sec`/`iommu_secure`, `trusted_mem`, `camellia_ion`, `camellia_vcodec`, `mtk_disp_sec`, `cmdq-sec-mailbox`).
- **`v1.2`** (`0dabf60ef`): SD card CD polarity fix (`sdcard-hlact = <0>`, `GPIO_ACTIVE_HIGH`).
- **`v1.1`** (`a6cd0da90`): AAL backlight dimming fix (`mtk_disp_aal`), `mtk_rndis` USB tethering modules, `s2idle` wakeup fix, `host-suspend-disable` OTG fix, QC2/`charge_enabled`/`fast_charge` parity, `schedutil` default, `BBR`+`FQ` default, ZRAM `lz4`/`zstd` multi-comp + MGLRU.

## Hardware Support

| Subsystem | Support |
| --- | --- |
| SoC / Security | MT6833, `6.6.30`, `CFI_CLANG`, `SHADOW_CALL_STACK`, `BTI`, `KALLSYMS_ALL`, SELinux Enforcing, `BBR`/`FQ`/`CAKE`/WireGuard |
| Display / Touch | `FT8722` Tianma, `NT36672C` Tianma/Truly/Truly2, `NT36672D` Tianma (90 Hz), `KTD3136`/`LM3697` HBM, recovery touch |
| GPU | Mali-G57 MC2 (`mali_kbase_mt6833_r49.ko`, Avalon `r49p1`), `ged`, `mtk_gpufreq_mt6833` |
| Camera (`ISP6S`) | `ov48b` (Qtech/AAC), `ov8856` (Ofilm/AAC), `gc02m1b`, `hi259h`, `ov02b10`, `camellia_main_lens` |
| Audio | `MT6359P` codec/accdet, `FS1815` / `AW87559` / `RT5509` |
| Connectivity / I/O | `wmt_drv`, `wlan_drv_gen4m_6833`, `bt_drv_connac1x`, `gps_drv`, `fmradio_drv_mt6631_6635`, `ST21NFC`, Goodix FP, IR PWM |

## Build

```bash
export CLANG_BIN=/path/to/clang-r547379/bin
export PAHOLE_BIN=/path/to/kernel-build-tools/bin
export FLUX_VARIANT=base   # base | ksu | sukisu
export JOBS=8
bash camellia/build.sh
```

Packaging notes:
- Merge `mt6833.dtb` + `camellia.dtbo` with `fdtoverlay` from `out/kernel/scripts/dtc/` (not `ufdt_apply_overlay`, which drops root-level overlay nodes).
- Stage all `278` modules listed in [`camellia/ramdisk-modules.txt`](camellia/ramdisk-modules.txt).
- Bundle all 5 panel touch firmware `.bin` files under `/lib/firmware/` for recovery touch before `/vendor` mounts.
- ROMs with `target-level="7"` (`compatibility_matrix.7.xml`) need a `6.6` kernel entry to avoid the VINTF mismatch dialog on boot.
- `camellia.dts` sets `mt-tcpc,disable-pe;` (favors QC2 `9V` over USB-PD).

## Credits

- [SantiPT007](https://github.com/SantiPT007/kernel_xiaomi_mt6833) — MT6833 `6.6` bring-up, `SUSFS v2.4.0` integration, `EXTRA_CONFIG`, and upstream driver fixes.
- [_aLpHa](https://github.com/aLpHa-Git-69/kernel_xiaomi_mt6833_66) — OTG deferral, `mt6360` boost, `AW87559` preset loader, `camera_mem`, SD card `mmc1`, `FTS_PATCH_COMERR_PM`, and BPF/config fixes.
- [ChenXingHai / AstraCore-Kernel](https://github.com/chenggenh01-create/AstraCore-Kernel) — `sdcardfs` `sdcardfs_create()` unlock/cred fix (`b5232e5a8f`).
- [cristidclxvi](https://github.com/cristidclxvi) — Reference `camellia` device/kernel bring-up.
- [Wmakes](https://github.com/Wmakes) — Linux `6.6` SD card compatibility report ([`SantiPT007/kernel_xiaomi_mt6833#1`](https://github.com/SantiPT007/kernel_xiaomi_mt6833/issues/1)).
- [dm700-devs](https://github.com/dm700-devs) — MT6833 development.
- Google (`android15-6.6`), Linux Kernel, MediaTek, Xiaomi MiCode.
- [osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3), [tiann/KernelSU](https://github.com/tiann/KernelSU), [SukiSU-Ultra](https://github.com/SukiSU-Ultra/SukiSU-Ultra), `simonpunk` (`SUSFS v2.4.0`).

## License

GPL-2.0-only ([`COPYING`](COPYING)).
