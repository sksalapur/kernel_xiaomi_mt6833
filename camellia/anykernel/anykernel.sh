### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers

properties() { '
kernel.string=__KERNEL_STRING__
do.devicecheck=1
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=1
device.name1=camellia
device.name2=camellian
device.name3=camelliap
device.name4=camellianp
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; }

boot_attributes() {
set_perm_recursive 0 0 755 644 $RAMDISK/*;
set_perm_recursive 0 0 750 750 $RAMDISK/init* $RAMDISK/sbin;
}

BLOCK=boot;
IS_SLOT_DEVICE=1;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

. tools/ak3-core.sh;

case "$(uname -r)" in
  6.6.*) ;;
  *)
    abort "ERROR: FLUX 6.6 requires a 6.6 ROM (found $(uname -r)). Flash the full VoltageOS 6.4 (v6.4-20261222-0746+) ROM first!";
    ;;
esac;

ui_print "Flashing __UI_LABEL__ for camellia...";
cp -f $AKHOME/base/Image.gz $AKHOME/base/dtb $AKHOME/;

dump_boot;

rm -rf $RAMDISK/lib/modules;
mkdir -p $RAMDISK/lib/firmware;
cp -af $AKHOME/base/lib/modules $RAMDISK/lib/;
cp -af $AKHOME/base/lib/firmware/* $RAMDISK/lib/firmware/;

patch_cmdline firmware_class.path firmware_class.path=/vendor/firmware;
patch_cmdline log_buf_len log_buf_len=2M;

write_boot;
