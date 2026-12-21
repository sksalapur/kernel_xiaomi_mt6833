# Linux Kernel 6.6.30 (`android15-6.6`) for Xiaomi `camellia` (VoltageOS 17)

Forked from [SantiPT007/kernel_xiaomi_mt6833](https://github.com/SantiPT007/kernel_xiaomi_mt6833) (`camellia-6.6`, base release `camellia-6.6-r2.0` at `12ed2c55f`, Linux `6.6.30` / `android15-6.6` GKI) for Redmi Note 10 5G / Redmi Note 10T 5G / POCO M3 Pro 5G (`camellia` / `camellian`, MediaTek MT6833).

*(Kept in `README.camellia.md` alongside upstream `README` so upstream syncs remain conflict-free.)*

## Upstream Base (`SantiPT007/kernel_xiaomi_mt6833` — `camellia-6.6-r2.0`)

- `android15-6.6` (`6.6.30`) GKI base with MediaTek MT6833 device modules (`kernel_device_modules-6.6`), Mali `r49p1` KMD (`mali_kbase_mt6833_r49.ko`), and connectivity drivers (`wmt_drv`, `wlan_drv_gen4m_6833`, `bt_drv_connac1x`, `gps_drv`).
- Android 15–17 BPF/netd `getsockopt` fixes (`1203f245b`, `12ed2c55f`), `mtk_fb_hbm` (`7205fc8d8`), `/proc/ppm/policy/userlimit_cpu_freq`, in-kernel `mtk_battery` 100% full fix (`263b84ab1`), `AW87559` preset loader (`9d508a371`), and `FT8722`/Novatek probe fixes (`742ad78bd`, `1fde96128`).
- `CONFIG_KALLSYMS_ALL=y` and `CONFIG_CFI_CLANG=y` enabled in `gki_defconfig`.

## VoltageOS 17 (`sksalapur`) Additions (`camellia-6.6`)

- `c4f935356` — `camellia: enable touch support in recovery for NT36672C/D and FT8722 panels`:
  - Adds `camellia_is_recovery_boot()` in `kernel_device_modules-6.6/include/linux/camellia_sym.h` checking DT `/chosen/bootargs` (`!androidboot.force_normal_boot=1 && !androidboot.mode=charger`).
  - Updates `nt36xxx.h`, `nt36xxx.c`, and `nt36xxx_fw_update.c` with `nvt_is_recovery_boot()`, `nvt_probed` suspend/resume guards, a `2000ms` recovery probe delay, and `bTouchIsAwake = 1` post-update initialization.
  - Updates the 5 MT6833 DSI panel drivers (`ft8722-tianma`, `nt36672c-tianma`, `nt36672c-truly`, `nt36672c-truly2`, `nt36672d-tianma`) to keep touch rails/ESD awake during recovery boot.
  - Note: When packing `boot.img` / AnyKernel3 for recovery touch on all display variants, include all 5 touch firmwares (`focaltech_ts_fw_tianma.bin`, `nt36672c_tm_01_ts_fw.bin`, `nt36672c_tr_02_ts_fw.bin`, `nt36672c_tr_02_kn_ts_fw.bin`, `nt36672d_tm_03_ts_fw.bin`) under ramdisk `/lib/firmware/`.

## Syncing Future Upstream (`SantiPT007`) Releases

Remotes layout:
- `origin` -> `https://github.com/sksalapur/kernel_xiaomi_mt6833.git`
- `upstream` -> `https://github.com/SantiPT007/kernel_xiaomi_mt6833.git`

Recommended update flows when `SantiPT007` pushes minor fixes or a new release tag:

```bash
# Option A: Cherry-pick specific upstream bugfixes onto our fork
git fetch upstream
git cherry-pick <upstream-commit-sha>
git push origin camellia-6.6

# Option B: Rebase/replay all our downstream commits cleanly onto a new upstream release
git fetch upstream --tags
git rebase --onto upstream/camellia-6.6 <last-synced-upstream-sha> camellia-6.6
git push --force-with-lease origin camellia-6.6

# Option C: Non-rewriting merge (preserves exact commit SHAs for ROM manifests)
git fetch upstream
git merge upstream/camellia-6.6
git push origin camellia-6.6
```

## Credits

- **[SantiPT007](https://github.com/SantiPT007)** — Original [`kernel_xiaomi_mt6833`](https://github.com/SantiPT007/kernel_xiaomi_mt6833) (`camellia-6.6`) bring-up, port, and ongoing fixes.
- **Google (AOSP `android15-6.6`), Linux Kernel, MediaTek & Xiaomi MiCode** — Base GKI kernel and MT6833 BSP/device modules.
- **[dm700-devs](https://github.com/dm700-devs)** & **[cristidclxvi](https://github.com/cristidclxvi)** — Prior `camellia` kernel bring-up (`4.14` reference fixes & HBM/panel behavior).
- **[sksalapur](https://github.com/sksalapur)** — Recovery touch port for Novatek `NT36672C`/`NT36672D` and FocalTech `FT8722` panels on VoltageOS 17.
