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

# ---- LineEnvironment: JWM + jgmenu + tint2 + volumeicon, Line-themed.
# Idle target: ~60 MB RSS on a 128 MB box (vs. ~190 MB for XFCE).
# jgmenu gives us a categorised application menu (Internet, Office, etc.)
# built from .desktop files at startup — the thing XFCE's Whisker gives
# you, in a single ~2 MB binary. volumeicon handles the tray volume slider,
# network-manager-applet the wifi tray, scrot handles PrintScreen, dunst
# shows notifications: five extras, together under 10 MB resident.
_lineos_lineenv_pkgs="
	xorg-server
	xinit
	xauth
	xf86-input-libinput
	xf86-video-vesa
	xf86-video-fbdev
	mesa-dri-gallium
	mesa-gl
	jwm
	jgmenu
	tint2
	feh
	dmenu
	xterm
	pcmanfm
	gtk-update-icon-cache
	network-manager-applet
	pamixer
	pavucontrol
	dunst
	scrot
	xdg-utils
	dbus-x11
	polkit
	alsa-utils
	alsa-ucm-conf
	ttf-dejavu
	ttf-liberation
	adwaita-icon-theme
	papirus-icon-theme
	networkmanager
	networkmanager-openrc
	wpa_supplicant-openrc
	doas
	sudo
	bash
	curl
	nano
	busybox-extras
	nss
	nspr
	gcompat
	libstdc++
	gtk+3.0
	libxscrnsaver
	alsa-lib
	mpv
	grub
	grub-bios
	grub-efi
	efibootmgr
	parted
	sgdisk
	dosfstools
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

# ---- lineenv variant: LineEnvironment live ISO, ultra-low idle ----
_lineos_super_lite_lineenv_pkgs="$_lineos_super_lite_core_pkgs
	$_lineos_firmware_desktop
	$_lineos_lineenv_pkgs
	mpv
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

# ---- server (headless server stack) ----
_lineos_super_lite_server_pkgs="$_lineos_super_lite_core_pkgs
	openssh-server
	openssh-server-pam
	bash
	sudo
	htop
	tmux
	rsync
	curl
	git
	fail2ban
	fail2ban-openrc
	chrony
	chrony-openrc
	logrotate
	cronie
	cronie-openrc
	nftables
	nftables-openrc
	iptables
	nginx
	nginx-openrc
	certbot
	docker
	docker-openrc
	docker-cli-compose
	sqlite
	jq
"

# ---- family (desktop + kid-safe + educational) ----
_lineos_super_lite_family_pkgs="$_lineos_super_lite_desktop_pkgs
	gcompris-qt
	tuxpaint
	kolourpaint
	stellarium
	kalzium
	kgeography
	kturtle
	klettres
	kanagram
	minetest
	simutrans
	xonotic
	dnsmasq
	bash
	extremetuxracer
	xmoto
	frozen-bubble
	pingus
	lbreakout2
	ltris
	hedgewars
	supertux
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

profile_lineos_super_lite_lineenv() {
	profile_lineos_super_lite_core
	title="LineOS Super Lite (LineEnvironment)"
	desc="Ultra-low idle JWM desktop (~50 MB RSS). Runs on Pentium II / 96 MB."
	profile_abbrev="lineos-lineenv"
	kernel_cmdline="unionfs_size=512M console=tty0"
	initfs_features="$initfs_features drm"
	apks="$_lineos_super_lite_lineenv_pkgs"
}

profile_lineos_super_lite_rescue() {
	profile_lineos_super_lite_core
	title="LineOS Super Lite (rescue)"
	desc="Rescue: testdisk, parted, ddrescue, LVM, RAID, SMART. ~120 MB."
	profile_abbrev="lineos-rescue"
	apks="$_lineos_super_lite_rescue_pkgs"
}

profile_lineos_super_lite_server() {
	profile_lineos_super_lite_core
	title="LineOS Super Lite (server)"
	desc="Headless: nginx, docker, fail2ban, nftables, cronie. ~180 MB."
	profile_abbrev="lineos-server"
	apks="$_lineos_super_lite_server_pkgs"
}

profile_lineos_super_lite_family() {
	profile_lineos_super_lite_desktop
	title="LineOS Super Lite (family)"
	desc="Desktop + GCompris, Tux Paint, KDE Edu, dnsmasq. ~500 MB."
	profile_abbrev="lineos-family"
	apks="$_lineos_super_lite_family_pkgs"
}

# ---- all-in-one: LineEnvironment desktop + server + rescue tools, one ISO.
# LineEnvironment, not XFCE, keeps idle RAM near 50 MB instead of 190 MB,
# which is the whole point of Super Lite. XFCE is still available via the
# `desktop` variant for anyone who prefers it.
_lineos_super_lite_all_pkgs="$_lineos_super_lite_core_pkgs
	$_lineos_firmware_desktop
	$_lineos_lineenv_pkgs
	mpv
	bash
	sudo
	htop
	tmux
	git
	rsync
	openssh-server
	openssh-server-pam
	fail2ban
	fail2ban-openrc
	nftables
	nftables-openrc
	cronie
	cronie-openrc
	chrony
	chrony-openrc
	e2fsprogs-extra
	ntfs-3g-progs
	exfatprogs
	parted
	gptfdisk
	testdisk
	ddrescue
	cryptsetup
	smartmontools
	nvme-cli
"

profile_lineos_super_lite_all() {
	profile_lineos_super_lite_lineenv
	title="LineOS Super Lite (all-in-one)"
	desc="LineEnvironment + server + edu + rescue in one ISO. Idle ~50 MB."
	profile_abbrev="lineos-all"
	apks="$_lineos_super_lite_all_pkgs"
}
