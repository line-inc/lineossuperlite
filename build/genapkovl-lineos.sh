#!/bin/sh -e
# Alpine APK overlay for LineOS Super Lite
# Produces a tar.gz the installer unpacks on first boot.

HOSTNAME="$1"
: "${HOSTNAME:=lineos}"

cleanup() { rm -rf "$tmp"; }
trap cleanup EXIT

tmp="$(mktemp -d)"
mkdir -p "$tmp/etc" "$tmp/etc/apk" "$tmp/etc/runlevels/boot" "$tmp/etc/runlevels/default" \
	"$tmp/etc/network" "$tmp/etc/motd.d" "$tmp/root"

# Hostname
echo "$HOSTNAME" > "$tmp/etc/hostname"

# Default DNS
cat > "$tmp/etc/resolv.conf" <<'EOF'
nameserver 1.1.1.1
nameserver 9.9.9.9
EOF

# Network interfaces (DHCP on eth0 if present)
cat > "$tmp/etc/network/interfaces" <<'EOF'
auto lo
iface lo inet loopback

auto eth0
iface eth0 inet dhcp
EOF

# Keep Alpine package repos pointed at the stable channel
cat > "$tmp/etc/apk/repositories" <<'EOF'
http://dl-cdn.alpinelinux.org/alpine/latest-stable/main
http://dl-cdn.alpinelinux.org/alpine/latest-stable/community
EOF

# Default services
for s in devfs dmesg mdev hwdrivers; do
	ln -s /etc/init.d/$s "$tmp/etc/runlevels/sysinit/$s" 2>/dev/null || mkdir -p "$tmp/etc/runlevels/sysinit"
done
mkdir -p "$tmp/etc/runlevels/sysinit"
for s in devfs dmesg mdev hwdrivers; do
	ln -sf /etc/init.d/$s "$tmp/etc/runlevels/sysinit/$s"
done
for s in modules sysctl hostname bootmisc syslog networking; do
	ln -sf /etc/init.d/$s "$tmp/etc/runlevels/boot/$s"
done
for s in local chronyd; do
	ln -sf /etc/init.d/$s "$tmp/etc/runlevels/default/$s"
done

# MOTD banner
cat > "$tmp/etc/motd" <<'EOF'

 __    _             ___  ___   ___                        __   _ _
|  |  (_)___ ___ ___|   |/ _ \ / __| _  _ _ __  ___ _ _   / /  (_) |_ ___
|  |__| |   | -_|   | | |_  _/ \__ \| || | '_ \/ -_) '_| / /__ | |  _/ -_)
|_____|_|_|_|___|_|_|___| |_|  |___/ \_,_| .__/\___|_|   \____/|_|\__\___|
                                         |_|

 LineOS Super Lite — the smallest Linux with full support.
 Help:   https://github.com/line-inc/lineossuperlite

EOF

# Root shell: friendly first-boot hints
cat > "$tmp/root/.profile" <<'EOF'
# First-boot hints
alias ll='ls -lh'
alias la='ls -lha'
export EDITOR=nano
cat /etc/motd
EOF

# Create a tar that mkimage can place on the ISO
tar -c -C "$tmp" etc root | gzip -9n > "${HOSTNAME}.apkovl.tar.gz"
