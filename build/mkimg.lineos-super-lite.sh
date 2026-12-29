# Alpine mkimage profiles for LineOS Super Lite
# Drop this file into aports/scripts/ and reference its profiles
# via: ./mkimage.sh --profile lineos_super_lite_<variant>

# shellcheck shell=sh disable=SC2034

profile_lineos_super_lite_core() {
	profile_base
	title="LineOS Super Lite (core)"
	desc="Text-mode base image, ~90 MB. Runs from 32 MB RAM."
	profile_abbrev="core"
	image_ext="iso"
	arch="x86_64 x86 aarch64 armv7"
	kernel_flavors="lts"
	kernel_cmdline="unionfs_size=512M console=tty0 console=ttyS0,115200"
	syslinux_serial="0 115200"
	initfs_features="ata base cdrom ext4 keymap kms mmc nvme raid scsi squashfs usb virtio"
	apkovl="genapkovl-lineos.sh"
	apks="$(cat $(dirname "$0")/../build/profiles/core.list)"
}

profile_lineos_super_lite_gui() {
	profile_lineos_super_lite_core
	title="LineOS Super Lite (gui)"
	desc="JWM window manager + minimal apps, ~150 MB. Runs from ~96 MB RAM."
	profile_abbrev="gui"
	kernel_cmdline="unionfs_size=1G console=tty0"
	initfs_features="$initfs_features drm"
	apks="$(cat $(dirname "$0")/../build/profiles/gui.list)"
}

profile_lineos_super_lite_rescue() {
	profile_lineos_super_lite_core
	title="LineOS Super Lite (rescue)"
	desc="Rescue tools: testdisk, parted, ddrescue. ~120 MB."
	profile_abbrev="rescue"
	apks="$(cat $(dirname "$0")/../build/profiles/rescue.list)"
}
