# Alpine mkimage profiles for LineOS Super Lite
# Drop this file into aports/scripts/ and reference its profiles via:
#   ./mkimage.sh --profile lineos_super_lite_core|gui|rescue

# shellcheck shell=sh disable=SC2034

_lineos_super_lite_core_pkgs="
	alpine-base
	alpine-conf
	alpine-release
	busybox
	busybox-suid
	busybox-mdev-openrc
	musl-utils
	apk-tools
	openrc
	mkinitfs
	linux-lts
	linux-firmware-none
	syslinux
	dosfstools
	e2fsprogs
	chrony
	openssh
	openssh-server
	wpa_supplicant
	dhcpcd
	iproute2-minimal
	wireless-tools
	iputils
	tzdata
	ca-certificates
	nano
	tmux
	htop
	curl
	wget
	rsync
	unzip
"

_lineos_super_lite_gui_pkgs="$_lineos_super_lite_core_pkgs
	xorg-server
	xf86-input-libinput
	xf86-video-fbdev
	xf86-video-vesa
	xinit
	jwm
	xterm
	pcmanfm
	feh
	scrot
	netsurf
	mesa-dri-gallium
	ttf-dejavu
"

_lineos_super_lite_rescue_pkgs="$_lineos_super_lite_core_pkgs
	f2fs-tools
	btrfs-progs
	xfsprogs
	ntfs-3g
	exfatprogs
	parted
	gdisk
	sfdisk
	testdisk
	ddrescue
	cryptsetup
	smartmontools
	hdparm
	nvme-cli
	lsblk
"

profile_lineos_super_lite_core() {
	profile_base
	title="LineOS Super Lite (core)"
	desc="Text-mode base image, ~90 MB. Runs from 32 MB RAM."
	profile_abbrev="lineos-core"
	image_ext="iso"
	arch="x86_64 x86 aarch64 armv7"
	kernel_flavors="lts"
	kernel_cmdline="unionfs_size=512M console=tty0 console=ttyS0,115200"
	syslinux_serial="0 115200"
	initfs_features="ata base cdrom ext4 keymap kms mmc nvme raid scsi squashfs usb virtio"
	apkovl="genapkovl-lineos.sh"
	apks="$_lineos_super_lite_core_pkgs"
	modloop_sign="no"
	hostname="lineos"
}

profile_lineos_super_lite_gui() {
	profile_lineos_super_lite_core
	title="LineOS Super Lite (gui)"
	desc="JWM window manager + minimal apps, ~150 MB. Runs from ~96 MB RAM."
	profile_abbrev="lineos-gui"
	kernel_cmdline="unionfs_size=1G console=tty0"
	initfs_features="$initfs_features drm"
	apks="$_lineos_super_lite_gui_pkgs"
}

profile_lineos_super_lite_rescue() {
	profile_lineos_super_lite_core
	title="LineOS Super Lite (rescue)"
	desc="Rescue tools: testdisk, parted, ddrescue. ~120 MB."
	profile_abbrev="lineos-rescue"
	apks="$_lineos_super_lite_rescue_pkgs"
}
