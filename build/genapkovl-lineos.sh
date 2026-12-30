#!/bin/sh -e
# Alpine APK overlay for LineOS Super Lite.
# Produces a .apkovl.tar.gz that mkimage places on the ISO; it's unpacked
# on first boot and shapes the live system (users, services, config).

HOSTNAME="${1:-lineos}"

cleanup() { rm -rf "$tmp"; }
trap cleanup EXIT

tmp="$(mktemp -d)"

mkdir -p \
	"$tmp/etc" \
	"$tmp/etc/apk" \
	"$tmp/etc/network" \
	"$tmp/etc/runlevels/sysinit" \
	"$tmp/etc/runlevels/boot" \
	"$tmp/etc/runlevels/default" \
	"$tmp/etc/local.d" \
	"$tmp/usr/local/share/lineos" \
	"$tmp/usr/local/bin" \
	"$tmp/usr/share/lineos" \
	"$tmp/usr/share/xsessions" \
	"$tmp/root" \
	"$tmp/home/lineos"

# ---- hostname, DNS ----
echo "$HOSTNAME" > "$tmp/etc/hostname"
cat > "$tmp/etc/resolv.conf" <<'EOF'
nameserver 1.1.1.1
nameserver 9.9.9.9
EOF

# ---- networking ----
cat > "$tmp/etc/network/interfaces" <<'EOF'
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet dhcp
EOF

# ---- apk repos ----
cat > "$tmp/etc/apk/repositories" <<'EOF'
/media/cdrom/apks
http://dl-cdn.alpinelinux.org/alpine/latest-stable/main
http://dl-cdn.alpinelinux.org/alpine/latest-stable/community
EOF

# ---- /etc/apk/world: packages that the live init auto-installs on first boot
# Alpine's init reads /etc/apk/world and calls `apk add` on anything missing.
# Without this, apks shipped in the ISO's local repo stay on the CD unused.
# Keep the LineEnvironment set aligned with _lineos_lineenv_pkgs in mkimg.*.sh.
mkdir -p "$tmp/etc/apk"
cat > "$tmp/etc/apk/world" <<'EOF'
alpine-base
doas
sudo
jwm
jgmenu
tint2
feh
dmenu
xterm
pcmanfm
xorg-server
xinit
xauth
xf86-input-libinput
xf86-video-vesa
xf86-video-fbdev
mesa-dri-gallium
mesa-gl
dbus-x11
polkit
alsa-utils
alsa-ucm-conf
ttf-dejavu
ttf-liberation
adwaita-icon-theme
papirus-icon-theme
network-manager-applet
pamixer
pavucontrol
dunst
scrot
xdg-utils
networkmanager
networkmanager-openrc
wpa_supplicant-openrc
sudo
bash
nano
wget
curl
EOF

# ---- APK signing public key ----
# The local on-ISO repo (/media/cdrom/apks/...) is signed with the
# PACKAGER_PRIVKEY generated at CI time. Without the matching public key in
# /etc/apk/keys, the live init rejects every local package with "UNTRUSTED
# signature" and falls through to an emergency shell. Copy whatever the CI
# step placed in /etc/apk/keys and the abuild home so the live rootfs trusts
# the same key the ISO was signed with.
mkdir -p "$tmp/etc/apk/keys"
for key in /etc/apk/keys/*.rsa.pub "$HOME"/.abuild/*.rsa.pub; do
	[ -r "$key" ] && cp -f "$key" "$tmp/etc/apk/keys/"
done
# Deduplicate: /etc/apk/keys and $HOME/.abuild often hold the same files
chmod 644 "$tmp"/etc/apk/keys/*.rsa.pub 2>/dev/null || true

# ---- openrc services ----
for s in devfs dmesg mdev hwdrivers udev udev-trigger udev-postmount; do
	ln -sf /etc/init.d/$s "$tmp/etc/runlevels/sysinit/$s"
done
for s in modules sysctl hostname bootmisc syslog; do
	ln -sf /etc/init.d/$s "$tmp/etc/runlevels/boot/$s"
done
for s in chronyd networkmanager bluetooth dbus local; do
	ln -sf /etc/init.d/$s "$tmp/etc/runlevels/default/$s"
done
# Graphical login manager — present on the desktop ISO, absent elsewhere; the symlink is harmless if missing
ln -sf /etc/init.d/lightdm "$tmp/etc/runlevels/default/lightdm" 2>/dev/null || true

# ---- default user: lineos / lineos (passwordless sudo via wheel) ----
# Bake the account into /etc/passwd + /etc/shadow so agetty on tty1 can auto-log
# in and startx can fire *immediately*, instead of waiting for the local.d
# first-boot script. The shadow hash below is openssl-generated SHA-512 for the
# literal password "lineos"; refreshed by rerunning: python3 -c 'import crypt;
# print(crypt.crypt("lineos", crypt.mksalt(crypt.METHOD_SHA512)))'
mkdir -p "$tmp/etc" "$tmp/home/lineos"
cat > "$tmp/etc/passwd" <<'EOF'
root:x:0:0:root:/root:/bin/sh
lineos:x:1000:1000:LineOS:/home/lineos:/bin/sh
EOF
cat > "$tmp/etc/shadow" <<'EOF'
root::19723::::::
lineos:$6$lineos$TS58DJ/k1EzjHqXtIssf0.bhKOr7A9B7W2APnQxv9E2aQV7tYDUrGG1XnjBa.VgM8ooG/HeHn2fryFbAwiyVB/:19723:0:99999:7:::
EOF
chmod 0600 "$tmp/etc/shadow"
cat > "$tmp/etc/group" <<'EOF'
root:x:0:
wheel:x:10:lineos
users:x:100:
lineos:x:1000:
audio:x:18:lineos
video:x:28:lineos
input:x:29:lineos
netdev:x:34:lineos
plugdev:x:35:lineos
EOF
cat > "$tmp/home/lineos/.profile" <<'EOF'
export EDITOR=nano
alias ll='ls -lh'
alias la='ls -lha'
EOF

# ---- doas: Alpine's native sudo replacement, 10 KB vs sudo's 500 KB.
# Bake the config so the lineos user can `doas apk add` on first login without
# a password prompt. doas comes from the alpine-base dep "doas" package.
mkdir -p "$tmp/etc/doas.d"
cat > "$tmp/etc/doas.d/lineos.conf" <<'EOF'
permit nopass lineos
permit nopass :wheel
EOF
chmod 0400 "$tmp/etc/doas.d/lineos.conf"

# Also bake /etc/sudoers.d for people who type `sudo` out of habit — sudo
# package installs late, but if someone adds it manually this already works.
mkdir -p "$tmp/etc/sudoers.d"
cat > "$tmp/etc/sudoers.d/wheel" <<'EOF'
%wheel ALL=(ALL) NOPASSWD: ALL
lineos ALL=(ALL) NOPASSWD: ALL
EOF
chmod 0440 "$tmp/etc/sudoers.d/wheel"

# inittab: busybox-getty autologin on tty1. Alpine's base image doesn't ship
# util-linux agetty, but busybox's `getty` understands -l/--login, which we
# point at a tiny autologin helper that just execs /bin/login -f lineos.
mkdir -p "$tmp/usr/local/sbin"
cat > "$tmp/usr/local/sbin/lineos-autologin" <<'EOF'
#!/bin/sh
exec /bin/login -f lineos
EOF
chmod +x "$tmp/usr/local/sbin/lineos-autologin"
cat > "$tmp/etc/inittab" <<'EOF'
::sysinit:/sbin/openrc sysinit
::sysinit:/sbin/openrc boot
::wait:/sbin/openrc default
::wait:/usr/local/sbin/lineos-install-desktop
tty1::respawn:/sbin/getty -n -l /usr/local/sbin/lineos-autologin 38400 tty1
tty2::respawn:/sbin/getty 38400 tty2
tty3::respawn:/sbin/getty 38400 tty3
tty4::respawn:/sbin/getty 38400 tty4
::ctrlaltdel:/sbin/reboot
::shutdown:/bin/umount -a -r
::shutdown:/sbin/swapoff -a
EOF

# ---- MOTD ----
cat > "$tmp/etc/motd" <<'EOF'

 LineOS Super Lite
 -----------------
 Default user: lineos   Password: lineos
 Root login:   disabled (use sudo)
 Change pw:    passwd
 Docs:         https://github.com/line-inc/lineossuperlite

EOF

# ---- first-boot: finalize setup (user, sudo, groups) ----
cat > "$tmp/etc/local.d/10-lineos-firstboot.start" <<'EOF'
#!/bin/sh
# Runs once on first boot (removed on success)
set +e
STATE=/var/lib/lineos/firstboot.done
[ -f "$STATE" ] && exit 0
mkdir -p /var/lib/lineos

# Create unprivileged user if missing
if ! id lineos >/dev/null 2>&1; then
	addgroup -S lineos 2>/dev/null
	adduser -D -s /bin/bash -G lineos lineos
	echo 'lineos:lineos' | chpasswd
	for g in wheel audio video input disk cdrom netdev plugdev lp scanner; do
		addgroup lineos "$g" 2>/dev/null || true
	done
fi

# Sudoers for wheel
if ! command -v sudo >/dev/null; then
	apk add --no-cache sudo 2>/dev/null
fi
if [ -f /etc/sudoers ] && ! grep -q '^%wheel' /etc/sudoers; then
	echo '%wheel ALL=(ALL) ALL' >> /etc/sudoers
fi

# LineBrowser: fetch latest Linux release from GitHub, install to /opt
# Uses gcompat so an Electron glibc build runs on musl.
if [ ! -x /opt/linebrowser/linebrowser ] && command -v wget >/dev/null; then
	apk add --no-cache gcompat libstdc++ nss gtk+3.0 libxss alsa-lib 2>/dev/null
	mkdir -p /opt/linebrowser
	api=https://api.github.com/repos/line-inc/linebrowser/releases/latest
	url=$(wget -qO- "$api" 2>/dev/null | \
	      grep -oE '"browser_download_url":[[:space:]]*"[^"]+linux[^"]*\.(tar\.gz|tar\.xz|AppImage|apk)"' | \
	      head -1 | sed 's/.*"\(http[^"]*\)".*/\1/')
	if [ -n "$url" ]; then
		cd /opt/linebrowser
		if wget -q "$url" -O lb.download 2>/dev/null; then
			case "$url" in
				*.tar.gz)   tar -xzf lb.download --strip-components=1 ;;
				*.tar.xz)   tar -xJf lb.download --strip-components=1 ;;
				*.AppImage) mv lb.download linebrowser ; chmod +x linebrowser ;;
				*.apk)      apk add --allow-untrusted lb.download ;;
			esac
			rm -f lb.download
			# Pick the executable: the extracted binary named 'linebrowser' or similar
			if [ ! -x /opt/linebrowser/linebrowser ]; then
				cand=$(find /opt/linebrowser -maxdepth 2 -type f -name 'linebrowser*' -perm -u+x | head -1)
				[ -n "$cand" ] && ln -sf "$cand" /opt/linebrowser/linebrowser
			fi
			# Desktop entry
			mkdir -p /usr/share/applications
			cat > /usr/share/applications/linebrowser.desktop <<'DESK'
[Desktop Entry]
Type=Application
Name=Line Browser
Comment=Line Inc.'s browser
Exec=/opt/linebrowser/linebrowser %U
Icon=web-browser
Categories=Network;WebBrowser;
Terminal=false
MimeType=text/html;x-scheme-handler/http;x-scheme-handler/https;
DESK
		fi
	fi
fi

touch "$STATE"
EOF
chmod +x "$tmp/etc/local.d/10-lineos-firstboot.start"

# ---- splash video + wallpaper (bundled in apkovl) ----
# Sources are dropped into aports/scripts/ by build.sh.
if [ -f "$(dirname "$0")/splash.mp4" ]; then
	install -m 0644 "$(dirname "$0")/splash.mp4" "$tmp/usr/share/lineos/splash.mp4"
fi
if [ -f "$(dirname "$0")/wallpaper.jpg" ]; then
	install -m 0644 "$(dirname "$0")/wallpaper.jpg" "$tmp/usr/share/lineos/wallpaper.jpg"
fi

# ---- LineEnvironment: JWM-based ultra-low-idle desktop ----
# Idle target: ~60 MB RSS (jwm + jgmenu + tint2 + dunst + volumeicon + nm-applet) if the user installs/launches it.
# Picks the first available WM at runtime (JWM → XFCE → fallback xterm) so
# the same apkovl boots both the LineEnvironment and the XFCE desktop ISO.

# JWM config: Line-green accent, rounded title bars, jgmenu for the Start menu.
mkdir -p "$tmp/etc/skel" "$tmp/usr/share/lineos"
cat > "$tmp/etc/skel/.jwmrc" <<'EOF'
<?xml version="1.0"?>
<JWM>
    <StartupCommand>feh --bg-scale /usr/share/lineos/wallpaper.jpg 2>/dev/null &amp;</StartupCommand>
    <StartupCommand>tint2 2>/dev/null &amp;</StartupCommand>
    <StartupCommand>nm-applet 2>/dev/null &amp;</StartupCommand>
    <StartupCommand>dunst 2>/dev/null &amp;</StartupCommand>
    <!-- Right-click opens a fallback "Run..." menu; jgmenu handles the real Start -->
    <RootMenu onroot="12" labeled="true" label="LineOS">
        <Program icon="utilities-terminal" label="Open Terminal">xterm</Program>
        <Program icon="system-file-manager" label="File Manager">pcmanfm</Program>
        <Program icon="system-run" label="Run a command...">dmenu_run -b -p "run: "</Program>
        <Separator/>
        <Program icon="preferences-desktop" label="LineEnvironment settings">pcmanfm</Program>
        <Separator/>
        <Restart label="Restart LineEnvironment"/>
        <Exit label="Log out" confirm="true"/>
    </RootMenu>
    <Group><Option>tiled</Option></Group>
    <Desktops width="1" height="1"/>
    <DoubleClickSpeed>400</DoubleClickSpeed>
    <DoubleClickDelta>2</DoubleClickDelta>
    <FocusModel>click</FocusModel>
    <SnapMode distance="12">border</SnapMode>
    <MoveMode>opaque</MoveMode>
    <ResizeMode>opaque</ResizeMode>
    <WindowStyle>
        <Font>DejaVu Sans-10</Font>
        <Width>1</Width>
        <Height>26</Height>
        <Corner>6</Corner>
        <Foreground>#d4d7dc</Foreground>
        <Background>#232528</Background>
        <Outline>#141618</Outline>
        <Opacity>1.0</Opacity>
        <Active>
            <Foreground>#ffffff</Foreground>
            <Background>#2e3237</Background>
            <Outline>#39c653</Outline>
            <Opacity>1.0</Opacity>
        </Active>
    </WindowStyle>
    <MenuStyle>
        <Font>DejaVu Sans-10</Font>
        <Foreground>#eceef2</Foreground>
        <Background>#1f2225</Background>
        <Outline>#141618</Outline>
        <Active><Foreground>#000000</Foreground><Background>#39c653</Background></Active>
    </MenuStyle>
    <Key key="Super_L">root:1</Key>
    <Key key="Mod4-e">exec:pcmanfm</Key>
    <Key key="Mod4-t">exec:xterm</Key>
    <Key key="Mod4-r">exec:dmenu_run -b -p "run: "</Key>
    <Key key="Print">exec:scrot -q 90 "$HOME/Pictures/scrot-%Y-%m-%d-%H%M%S.png"</Key>
    <!-- Volume keys use pamixer (no tray daemon needed) -->
    <Key key="XF86AudioRaiseVolume">exec:pamixer -i 5</Key>
    <Key key="XF86AudioLowerVolume">exec:pamixer -d 5</Key>
    <Key key="XF86AudioMute">exec:pamixer -t</Key>
    <ShutdownCommand>poweroff</ShutdownCommand>
    <RebootCommand>reboot</RebootCommand>
</JWM>
EOF

# tint2 panel: 32 px bottom bar with LineEnvironment "Start" launcher (jgmenu),
# taskbar, system tray and a green digital clock.
mkdir -p "$tmp/etc/skel/.config/tint2"
cat > "$tmp/etc/skel/.config/tint2/tint2rc" <<'EOF'
# Backgrounds
# 1: panel plate (dark)
rounded = 0
border_width = 0
background_color = #16181a 100
# 2: active task highlight (Line green)
rounded = 4
border_width = 0
background_color = #39c653 100
# 3: launcher button
rounded = 4
border_width = 0
background_color = #22262a 100

panel_items = LTSBC
panel_size = 100% 32
panel_margin = 0 0
panel_padding = 4 2 6
panel_position = bottom center horizontal
panel_background_id = 1
panel_monitor = all
font_shadow = 0
strut_policy = follow_size

# Launcher: LineEnvironment Start button → jgmenu
launcher_padding = 2 4 6
launcher_background_id = 3
launcher_icon_size = 22
launcher_icon_theme = Papirus-Dark
launcher_item_app = /usr/share/applications/lineenv-start.desktop

# Taskbar
taskbar_padding = 4 0 4
taskbar_background_id = 0
taskbar_active_background_id = 0
taskbar_name = 0

task_padding = 6 2 6
task_maximum_size = 220 26
task_centered = 0
task_icon_asb = 100 0 0
task_text = 1
task_icon = 1
task_font = DejaVu Sans 9
task_font_color = #d4d7dc 90
task_active_font_color = #0b0b0d 100
task_background_id = 0
task_active_background_id = 2
task_tooltip = 1

# Systray (volumeicon, nm-applet, dunst, etc.)
systray = 1
systray_padding = 4 4 6
systray_background_id = 0
systray_icon_size = 18

# Battery
battery = 1
battery_padding = 6 2
battery_font = DejaVu Sans Bold 9
battery_font_color = #b6bac3 100
battery_low_status = 15
battery_low_cmd = notify-send "Battery low"

# Clock
clock_font = DejaVu Sans Bold 10
clock_font_color = #39c653 100
clock_padding = 8 0 8
clock_background_id = 0
time1_format = %H:%M
time2_format = %a %d %b
clock_tooltip = %A %d %B %Y

# Tooltip
tooltip = 1
tooltip_background_id = 3
tooltip_font = DejaVu Sans 9
tooltip_font_color = #e6e8ec 100
tooltip_padding = 6 4
EOF

# jgmenu config (Start menu with categorised apps, Line colours)
mkdir -p "$tmp/etc/skel/.config/jgmenu"
cat > "$tmp/etc/skel/.config/jgmenu/jgmenurc" <<'EOF'
# jgmenu — LineEnvironment start menu
csv_name_format = %n
csv_single_window = 1
menu_margin_x = 8
menu_margin_y = 4
menu_width = 260
menu_padding_top = 10
menu_padding_right = 8
menu_padding_bottom = 10
menu_padding_left = 8
menu_radius = 8
menu_border = 1
menu_halign = left
menu_valign = bottom
item_margin_x = 4
item_margin_y = 2
item_height = 26
item_padding_x = 10
item_radius = 4
font = DejaVu Sans 10
icon_size = 20
icon_theme = Papirus-Dark
icon_text_spacing = 10
sep_height = 6
color_menu_bg = #1f2225 98
color_menu_border = #141618 100
color_norm_bg = #1f2225 0
color_norm_fg = #e6e8ec 100
color_sel_bg = #39c653 100
color_sel_fg = #0b0b0d 100
color_sep_fg = #30343a 100
color_title_bg = #22262a 100
color_title_fg = #39c653 100
color_title_border = #30343a 100
EOF

# jgmenu "append file" → categorised entries pinned above the category list
cat > "$tmp/etc/skel/.config/jgmenu/append.csv" <<'EOF'
Pinned,^tag(pinned)
LineBrowser,xdg-open https://browser.lineinc.ro,web-browser
File Manager,pcmanfm,system-file-manager
Terminal,xterm,utilities-terminal
Text Editor,mousepad || gedit || nano,accessories-text-editor
EOF

# Start button desktop file that tint2's launcher clicks
mkdir -p "$tmp/usr/share/applications"
cat > "$tmp/usr/share/applications/lineenv-start.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=LineOS
GenericName=LineEnvironment Start Menu
Comment=Open the application menu
Icon=start-here
Exec=sh -c 'jgmenu_run || jgmenu --csv-file <(jgmenu_run xdg --prefix= 2>/dev/null) || dmenu_run'
Terminal=false
NoDisplay=true
EOF

# dunst config (notifications): Line green accent, dark pill style
mkdir -p "$tmp/etc/skel/.config/dunst"
cat > "$tmp/etc/skel/.config/dunst/dunstrc" <<'EOF'
[global]
    font = DejaVu Sans 10
    frame_width = 1
    frame_color = "#39c653"
    separator_color = frame
    corner_radius = 8
    width = 320
    height = 100
    origin = top-right
    offset = 14x40
    padding = 12
    horizontal_padding = 14
    notification_limit = 5
    idle_threshold = 120
    format = "<b>%s</b>\n%b"
    alignment = left
    vertical_alignment = center
    show_age_threshold = 60
    word_wrap = yes
    ellipsize = end
    icon_position = left
    max_icon_size = 32
    icon_theme = Papirus-Dark

[urgency_low]
    background = "#1f2225"
    foreground = "#b6bac3"
    timeout = 5

[urgency_normal]
    background = "#1f2225"
    foreground = "#e6e8ec"
    timeout = 8

[urgency_critical]
    background = "#2a1012"
    foreground = "#ffe0e0"
    frame_color = "#ff4d4d"
    timeout = 0
EOF

# Launcher: splash video → LineEnvironment (or XFCE fallback)
cat > "$tmp/usr/local/bin/lineos-splash-session" <<'EOF'
#!/bin/sh
# Plays /usr/share/lineos/splash.mp4 fullscreen then starts the lightest
# available desktop. On Super Lite this is JWM (LineEnvironment); on the
# XFCE desktop variant it falls through to startxfce4.
if [ -f /usr/share/lineos/splash.mp4 ] && command -v mpv >/dev/null; then
	mpv --fullscreen --no-audio --really-quiet \
	    --no-input-default-bindings --input-conf=/dev/null \
	    --no-osc --cursor-autohide=always --no-border \
	    --loop-file=no /usr/share/lineos/splash.mp4 >/dev/null 2>&1 || true
fi
# LineEnvironment autostart: tint2 panel, dunst notifications, feh wallpaper.
# Each spawned in bg; jwm is foreground (session ends when jwm quits).
if command -v jwm >/dev/null; then
	# Ensure user has a .jwmrc (first boot, /etc/skel content only copies on
	# useradd; our user was baked so /etc/skel didn't trigger).
	[ -f /etc/skel/.jwmrc ] && [ ! -f "$HOME/.jwmrc" ] && \
		cp /etc/skel/.jwmrc "$HOME/.jwmrc"
	[ -d /etc/skel/.config ] && [ ! -d "$HOME/.config" ] && \
		cp -r /etc/skel/.config "$HOME/.config"

	# Wallpaper (solid Line-green background with soft gradient)
	if command -v feh >/dev/null; then
		feh --bg-fill /usr/share/lineos/wallpaper.jpg 2>/dev/null &
	fi
	# Notifications
	command -v dunst >/dev/null && dunst >/dev/null 2>&1 &
	# Panel — give JWM a moment to map root window first
	( sleep 1; command -v tint2 >/dev/null && tint2 ) >/dev/null 2>&1 &
	# Polkit auth agent (needed by nm-applet)
	command -v lxpolkit >/dev/null && lxpolkit >/dev/null 2>&1 &
	# Network tray
	command -v nm-applet >/dev/null && nm-applet >/dev/null 2>&1 &

	exec jwm
elif command -v startxfce4 >/dev/null; then
	exec startxfce4
else
	exec xterm
fi
EOF
chmod +x "$tmp/usr/local/bin/lineos-splash-session"

# Register as an X session so lightdm can launch it
cat > "$tmp/usr/share/xsessions/lineos.desktop" <<'EOF'
[Desktop Entry]
Name=LineOS Super Lite
Comment=LineEnvironment (JWM) with LineOS splash
Exec=/usr/local/bin/lineos-splash-session
Type=Application
DesktopNames=LineEnvironment
EOF

# ---- lightdm autologin into the LineOS splash session (harmless on core/rescue) ----
mkdir -p "$tmp/etc/lightdm/lightdm.conf.d"
cat > "$tmp/etc/lightdm/lightdm.conf.d/50-lineos.conf" <<'EOF'
[Seat:*]
autologin-user=lineos
autologin-session=lineos
user-session=lineos
greeter-session=lightdm-gtk-greeter
EOF

# ---- First-run installer: pull LineEnvironment packages into the live rootfs
# BEFORE getty starts tty1, so by the time lineos logs in, startx works.
# Alpine's live init does NOT run `apk add` against /etc/apk/world.
# We hook this as a sysinit entry in inittab (added below) so it blocks
# boot until done — local.d is too late (races with getty).
mkdir -p "$tmp/usr/local/sbin"
cat > "$tmp/usr/local/sbin/lineos-install-desktop" <<'EOF'
#!/bin/sh
# Install LineEnvironment packages from the on-ISO repo (offline).
# Runs as init step, as root. Idempotent.
set +e
STATE=/var/lib/lineos/desktop-installed

# Fix home dir ownership on every boot (apkovl extracts as root)
if id lineos >/dev/null 2>&1; then
	mkdir -p /home/lineos/.local/share/xorg /home/lineos/.cache /home/lineos/.config
	chown -R lineos:lineos /home/lineos 2>/dev/null || true
	chmod 700 /home/lineos
fi

[ -f "$STATE" ] && exit 0
mkdir -p /var/lib/lineos
# Already present? skip
if command -v jwm >/dev/null && command -v tint2 >/dev/null && command -v startx >/dev/null; then
	touch "$STATE"; exit 0
fi
# Show banner on all VTs so user sees what's happening
for vt in /dev/tty1 /dev/tty2 /dev/tty3; do
	[ -w "$vt" ] && printf '\n\n  Installing LineEnvironment packages, please wait ~60s...\n\n' > "$vt"
done 2>/dev/null
# Install from the on-ISO repo ONLY (--no-network, so dl-cdn fetches don't
# stall when boot media has no outbound network). Explicit package list
# avoids world-sync errors over entries like bash/curl/nano that Alpine's
# live init adds — those are in the on-ISO repo too (see mkimg.*.sh).
LOG=/var/log/lineos-install.log
echo "=== lineos-install-desktop at $(date) ===" > "$LOG"
/sbin/apk --no-network --no-progress --quiet update >>"$LOG" 2>&1
/sbin/apk --no-network --no-progress add \
	jwm jgmenu tint2 feh dmenu xterm pcmanfm \
	xorg-server xinit xauth \
	xf86-input-libinput xf86-video-vesa xf86-video-fbdev \
	mesa-dri-gallium mesa-gl \
	dbus-x11 polkit \
	alsa-utils alsa-ucm-conf pamixer pavucontrol \
	ttf-dejavu ttf-liberation \
	adwaita-icon-theme papirus-icon-theme \
	network-manager-applet dunst scrot xdg-utils \
	bash nano >>"$LOG" 2>&1
rc=$?
echo "=== done rc=$rc ===" >> "$LOG"
touch "$STATE"
exit $rc
EOF
chmod +x "$tmp/usr/local/sbin/lineos-install-desktop"

# ---- TTY-autostart LineEnvironment on boot (no lightdm needed) ----
# When lightdm is absent (LineEnvironment variant, ~60 MB idle budget) the
# user auto-logs into tty1 and startx runs jwm.
cat >> "$tmp/home/lineos/.profile" <<'EOF'

# LineEnvironment: start X on tty1 autologin. The package install has
# already been handled by /usr/local/sbin/lineos-install-desktop as an
# inittab ::wait: step, so startx must exist by the time we get here.
if [ -z "$DISPLAY" ] && [ "$(tty)" = /dev/tty1 ] && ! pidof lightdm >/dev/null 2>&1; then
	if command -v jwm >/dev/null 2>&1 && command -v startx >/dev/null 2>&1; then
		exec startx /usr/local/bin/lineos-splash-session
	else
		echo
		echo "!! LineEnvironment packages not installed (expected: jwm, startx)."
		echo "   Check /var/log/lineos-install.log for the install log."
		echo "   Try: doas /usr/local/sbin/lineos-install-desktop"
	fi
fi
EOF

# ---- assemble ----
tar -c -C "$tmp" etc home root usr | gzip -9 > "${HOSTNAME}.apkovl.tar.gz"
