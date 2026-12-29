# Alpine mkimage profiles for LineOS Super Lite.
# Target sizes: core ISO ~70 MB, desktop ISO ~250 MB, rescue ISO ~120 MB.
# Built to compete with SliTaz / Puppy / TinyCore for size while keeping
# the Alpine package ecosystem available on demand.

# shellcheck shell=sh disable=SC2034

# ---- common firmware: only what's needed for the most common NICs ----
_lineos_firmware_core="
	linux-firmware-rtl_nic
	intel-ucode
	amd-ucode
"

# ---- extra firmware for the desktop (common WiFi + GPU) ----
_lineos_firmware_desktop="
	$_lineos_firmware_core
	linux-firmware-rtlwifi
	linux-firmware-brcm
	linux-firmware-ath9k_htc
	linux-firmware-i915
"

# ---- core (text-only, super minimal) ----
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
	$_lineos_firmware_core
	syslinux
	e2fsprogs
	dhcpcd
	wpa_supplicant
	iproute2-minimal
	iputils
	tzdata
	ca-certificates
	nano
	wget
	openssh-client
"

# ---- desktop (XFCE, super minimal — aggressive trim) ----
_lineos_super_lite_desktop_pkgs="$_lineos_super_lite_core_pkgs
	$_lineos_firmware_desktop
	xorg-server
	xinit
	xauth
	xf86-input-libinput
	xf86-video-vesa
	xf86-video-fbdev
	mesa-dri-gallium
	mesa-gl
	xfce4-session
	xfwm4
	xfce4-panel
	xfdesktop
	xfce4-settings
	xfce4-appfinder
	xfconf
	xfce4-terminal
	thunar
	mousepad
	ristretto
	mpv
	xarchiver
	lightdm
	lightdm-gtk-greeter
	networkmanager
	networkmanager-openrc
	wpa_supplicant-openrc
	dbus-x11
	polkit
	alsa-utils
	alsa-ucm-conf
	ttf-dejavu
	xdg-utils
"

# ---- rescue (partition/recovery tools) ----
_lineos_super_lite_rescue_pkgs="$_lineos_super_lite_core_pkgs
	e2fsprogs-extra
	f2fs-tools
	btrfs-progs
	xfsprogs
	ntfs-3g-progs
	exfatprogs
	parted
	sfdisk
	gptfdisk
	testdisk
	ddrescue
	cryptsetup
	lvm2
	mdadm
	smartmontools
	hdparm
	nvme-cli
	rsync
	bash
"

profile_lineos_super_lite_core() {
	profile_base
	title="LineOS Super Lite (core)"
	desc="Text-mode. ~70 MB ISO. Runs on Pentium II / 64 MB RAM."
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

profile_lineos_super_lite_desktop() {
	profile_lineos_super_lite_core
	title="LineOS Super Lite (desktop)"
	desc="Minimal XFCE. ~250 MB ISO. Runs on Pentium III / 256 MB RAM."
	profile_abbrev="lineos-desktop"
	kernel_cmdline="unionfs_size=1G console=tty0"
	initfs_features="$initfs_features drm"
	apks="$_lineos_super_lite_desktop_pkgs"
}

profile_lineos_super_lite_rescue() {
	profile_lineos_super_lite_core
	title="LineOS Super Lite (rescue)"
	desc="Rescue: testdisk, parted, ddrescue, LVM, RAID, SMART. ~120 MB."
	profile_abbrev="lineos-rescue"
	apks="$_lineos_super_lite_rescue_pkgs"
}
