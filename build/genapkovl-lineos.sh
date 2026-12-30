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

# ---- splash video (bundled in apkovl) ----
# Source splash.mp4 is dropped into aports/scripts/ by build.sh.
if [ -f "$(dirname "$0")/splash.mp4" ]; then
	install -m 0644 "$(dirname "$0")/splash.mp4" "$tmp/usr/share/lineos/splash.mp4"
fi

# Launcher: plays the splash fullscreen with mpv, then starts XFCE
cat > "$tmp/usr/local/bin/lineos-splash-session" <<'EOF'
#!/bin/sh
# Plays /usr/share/lineos/splash.mp4 fullscreen, then hands off to XFCE.
if [ -f /usr/share/lineos/splash.mp4 ] && command -v mpv >/dev/null; then
	mpv --fullscreen --no-audio --really-quiet \
	    --no-input-default-bindings --input-conf=/dev/null \
	    --no-osc --cursor-autohide=always --no-border \
	    --loop-file=no /usr/share/lineos/splash.mp4 >/dev/null 2>&1 || true
fi
exec startxfce4
EOF
chmod +x "$tmp/usr/local/bin/lineos-splash-session"

# Register as an X session so lightdm can launch it
cat > "$tmp/usr/share/xsessions/lineos.desktop" <<'EOF'
[Desktop Entry]
Name=LineOS Super Lite
Comment=XFCE with LineOS splash
Exec=/usr/local/bin/lineos-splash-session
Type=Application
DesktopNames=XFCE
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

# ---- assemble ----
tar -c -C "$tmp" etc home root usr | gzip -9 > "${HOSTNAME}.apkovl.tar.gz"
