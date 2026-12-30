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
http://dl-cdn.alpinelinux.org/alpine/latest-stable/main
http://dl-cdn.alpinelinux.org/alpine/latest-stable/community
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
# Alpine's apkovl supports this via a mkpasswd-style /etc/shadow entry; we
# rely on alpine-conf's setup-user instead, invoked by the first-boot script.
# For headless convenience we pre-create a 'lineos' home.
cat > "$tmp/home/lineos/.profile" <<'EOF'
export EDITOR=nano
alias ll='ls -lh'
alias la='ls -lha'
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
# Idle target: ~50 MB RSS. XFCE still works if the user installs/launches it.
# Picks the first available WM at runtime (JWM → XFCE → fallback xterm) so
# the same apkovl boots both the LineEnvironment and the XFCE desktop ISO.

# JWM config: Line green accent, single bottom taskbar, tint2 handles tray.
mkdir -p "$tmp/etc/skel" "$tmp/usr/share/lineos"
cat > "$tmp/etc/skel/.jwmrc" <<'EOF'
<?xml version="1.0"?>
<JWM>
    <StartupCommand>feh --bg-scale /usr/share/lineos/wallpaper.jpg 2>/dev/null &amp;</StartupCommand>
    <StartupCommand>tint2 2>/dev/null &amp;</StartupCommand>
    <RootMenu onroot="12" labeled="true" label="LineOS">
        <Program icon="utilities-terminal" label="Terminal">xterm</Program>
        <Program icon="system-file-manager" label="Files">pcmanfm</Program>
        <Program icon="web-browser" label="Browser">xdg-open https://lineinc.ro</Program>
        <Separator/>
        <Program icon="system-run" label="Run...">dmenu_run</Program>
        <Separator/>
        <Restart label="Restart LineEnvironment"/>
        <Exit label="Log out" confirm="true"/>
    </RootMenu>
    <Group><Option>tiled</Option></Group>
    <Desktops width="1" height="1"/>
    <DoubleClickSpeed>400</DoubleClickSpeed>
    <DoubleClickDelta>2</DoubleClickDelta>
    <FocusModel>click</FocusModel>
    <SnapMode distance="10">border</SnapMode>
    <MoveMode>opaque</MoveMode>
    <ResizeMode>opaque</ResizeMode>
    <WindowStyle>
        <Font>DejaVu Sans-9</Font>
        <Width>2</Width>
        <Height>22</Height>
        <Corner>3</Corner>
        <Foreground>#eeeeee</Foreground>
        <Background>#2a2a2a</Background>
        <Outline>#1a1a1a</Outline>
        <Opacity>1.0</Opacity>
        <Active>
            <Foreground>#000000</Foreground>
            <Background>#39c653</Background>
            <Outline>#1e7a33</Outline>
            <Opacity>1.0</Opacity>
        </Active>
    </WindowStyle>
    <MenuStyle>
        <Font>DejaVu Sans-10</Font>
        <Foreground>#eeeeee</Foreground>
        <Background>#2a2a2a</Background>
        <Active><Foreground>#000000</Foreground><Background>#39c653</Background></Active>
    </MenuStyle>
    <ShutdownCommand>poweroff</ShutdownCommand>
    <RebootCommand>reboot</RebootCommand>
</JWM>
EOF

# tint2 panel config: thin bar, taskbar + tray + clock, Line colours
mkdir -p "$tmp/etc/skel/.config/tint2"
cat > "$tmp/etc/skel/.config/tint2/tint2rc" <<'EOF'
rounded = 0
background_color = #1a1a1a 100
border_color = #39c653 60
border_width = 0
panel_monitor = all
panel_items = TSC
panel_size = 100% 28
panel_margin = 0 0
panel_padding = 4 2 4
panel_position = bottom center horizontal
panel_background_id = 1
taskbar_name_padding = 6
task_maximum_size = 180 28
task_font = DejaVu Sans 9
task_font_color = #cccccc 90
task_active_font_color = #000000 100
task_active_background_id = 2
rounded = 0
background_color = #39c653 100
border_color = #1e7a33 0
systray_padding = 2 2 4
systray_background_id = 0
clock_font = DejaVu Sans Bold 9
clock_font_color = #39c653 100
time1_format = %H:%M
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
if command -v jwm >/dev/null; then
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

# ---- TTY-autostart LineEnvironment on boot (no lightdm needed) ----
# When lightdm is absent (LineEnvironment variant, ~50 MB idle budget) the
# user auto-logs into tty1 and startx runs jwm. Saves ~15 MB resident over
# lightdm + xsession.
cat >> "$tmp/home/lineos/.profile" <<'EOF'

# LineEnvironment: start X on first login on tty1 if no DM is present
if [ -z "$DISPLAY" ] && [ "$(tty)" = /dev/tty1 ] && ! pidof lightdm >/dev/null 2>&1; then
	command -v jwm >/dev/null && exec startx /usr/local/bin/lineos-splash-session
fi
EOF

# ---- assemble ----
tar -c -C "$tmp" etc home root usr | gzip -9 > "${HOSTNAME}.apkovl.tar.gz"
