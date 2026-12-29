# Alpine mkimage profiles for LineOS Super Lite
# Drop this file into aports/scripts/ and reference its profiles via:
#   ./mkimage.sh --profile lineos_super_lite_core|desktop|rescue

# shellcheck shell=sh disable=SC2034

# ---- common firmware for widely used hardware ----
_lineos_firmware_common="
	linux-firmware-rtl_nic
	linux-firmware-rtlwifi
	linux-firmware-rtw88
	linux-firmware-rtw89
	linux-firmware-intel
	linux-firmware-i915
	linux-firmware-brcm
	linux-firmware-ath9k_htc
	linux-firmware-ath10k
	linux-firmware-ath11k
	linux-firmware-mediatek
	linux-firmware-cirrus
	intel-ucode
	amd-ucode
"

# ---- core (text-only, with drivers) ----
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
	$_lineos_firmware_common
	syslinux
	dosfstools
	e2fsprogs
	chrony
	openssh
	openssh-server
	wpa_supplicant
	dhcpcd
	networkmanager
	networkmanager-cli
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
	bash
	less
	file
	findutils
	grep
	sed
	gawk
	coreutils
	procps-ng
	lsof
	strace
	usbutils
	pciutils
	hwdata-pci
	hwdata-usb
	acpi
	lshw
	bluez
	linux-firmware-bluetooth
"

# ---- desktop (XFCE + apps, no bundled browser) ----
_lineos_super_lite_desktop_pkgs="$_lineos_super_lite_core_pkgs
	xorg-server
	xorg-server-common
	xinit
	xauth
	xf86-input-libinput
	xf86-input-evdev
	xf86-video-vesa
	xf86-video-fbdev
	xf86-video-intel
	xf86-video-amdgpu
	xf86-video-ati
	xf86-video-nouveau
	xf86-video-qxl
	xf86-video-vmware
	mesa
	mesa-dri-gallium
	mesa-gl
	mesa-egl
	mesa-gles
	mesa-va-gallium
	mesa-vdpau-gallium
	xfce4
	xfce4-terminal
	xfce4-screensaver
	xfce4-notifyd
	xfce4-pulseaudio-plugin
	xfce4-power-manager
	xfce4-whiskermenu-plugin
	xfce4-screenshooter
	xfce4-taskmanager
	xfce4-clipman-plugin
	xfce4-settings
	thunar
	thunar-archive-plugin
	thunar-volman
	xarchiver
	mousepad
	ristretto
	parole
	galculator
	lightdm
	lightdm-gtk-greeter
	networkmanager-openrc
	network-manager-applet
	wpa_supplicant-openrc
	bluez-openrc
	blueman
	dbus-x11
	polkit
	polkit-gnome
	gvfs
	gvfs-fuse
	gvfs-smb
	gvfs-mtp
	gvfs-gphoto2
	udisks2
	pipewire
	pipewire-pulse
	pipewire-alsa
	wireplumber
	alsa-utils
	alsa-ucm-conf
	pavucontrol
	pamixer
	vlc
	audacious
	audacious-plugins
	gimp
	inkscape
	geany
	zathura
	zathura-pdf-poppler
	gparted
	baobab
	cups
	cups-openrc
	cups-client
	cups-filters
	cups-pdf
	hplip
	system-config-printer
	sane
	simple-scan
	tlp
	tlp-openrc
	acpid
	acpid-openrc
	fcitx5
	fcitx5-gtk
	ttf-dejavu
	ttf-liberation
	ttf-dejavu-emoji
	font-noto
	font-noto-emoji
	gtk-murrine-engine
	gnome-themes-extra
	papirus-icon-theme
	zenity
	xdg-utils
	xdg-user-dirs
	nautilus-sendto
"

# ---- rescue (core + disk tools) ----
_lineos_super_lite_rescue_pkgs="$_lineos_super_lite_core_pkgs
	f2fs-tools
	btrfs-progs
	xfsprogs
	ntfs-3g
	ntfs-3g-progs
	exfatprogs
	parted
	gdisk
	sfdisk
	testdisk
	ddrescue
	cryptsetup
	lvm2
	mdadm
	smartmontools
	hdparm
	nvme-cli
	rsync
	gptfdisk
	fio
	stress-ng
	memtester
"

profile_lineos_super_lite_core() {
	profile_base
	title="LineOS Super Lite (core)"
	desc="Text-mode with full drivers. For servers, SBCs, rescue."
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
	desc="XFCE desktop + Firefox + LineBrowser + apps. CD-sized."
	profile_abbrev="lineos-desktop"
	kernel_cmdline="unionfs_size=2G console=tty0"
	initfs_features="$initfs_features drm"
	apks="$_lineos_super_lite_desktop_pkgs"
}

profile_lineos_super_lite_rescue() {
	profile_lineos_super_lite_core
	title="LineOS Super Lite (rescue)"
	desc="Rescue: testdisk, parted, ddrescue, LVM, RAID, SMART."
	profile_abbrev="lineos-rescue"
	apks="$_lineos_super_lite_rescue_pkgs"
}
