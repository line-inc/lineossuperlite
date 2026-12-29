# LineOS Super Lite

> The smallest Linux in the world with **full package support**.

LineOS Super Lite is an Alpine Linux-based distribution tuned to run on almost anything — from a Pentium II with 32 MB of RAM to a modern board — while still giving you `apk` and the full Alpine package ecosystem.

## Why

LineOS Lite already runs on old hardware. Super Lite goes one step further for:

- Ancient desktops and laptops (late-90s / early-2000s)
- Rescue USB sticks
- Embedded boards
- Virtual machines where every MB matters
- Teaching / minimal reproducible environments

## Hardware targets

| Resource | core (text) | desktop (XFCE) |
|---|---|---|
| CPU | Pentium II @ 233 MHz / ARMv6 | Pentium III @ 500 MHz |
| RAM | 32 MB minimum, 64 MB recommended | 192 MB minimum, 256 MB recommended |
| Storage | 150 MB | 500 MB |
| GPU | VGA text mode | 800×600 VESA |
| Architecture | `x86`, `x86_64`, `armhf`, `armv7`, `aarch64` | — |

Live-boot works for both; the desktop edition still fits on one 700 MB CD with room to spare.

## Size comparison

| Distribution | ISO size | Desktop |
|---|---|---|
| **LineOS Super Lite (core)** | **~70 MB** | none |
| **LineOS Super Lite (desktop)** | **~250 MB** | XFCE |
| Tiny Core | 16 MB | FLWM (no package support) |
| SliTaz | 50 MB | LXDE |
| Puppy Linux | 300 MB | JWM |
| antiX | 700 MB | IceWM |
| LineOS Lite | 1.5 GB | XFCE |
| Ubuntu Mini | 2.5 GB | GNOME |

## What's inside

- **Base**: Alpine Linux stable (`musl` libc, `busybox` userland, `openrc` init)
- **Package manager**: `apk` — full access to the Alpine main + community repos
- **Kernel**: Alpine `linux-lts` (stable LTS) with the drivers most old hardware needs
- **Networking**: `wpa_supplicant`, `dhcpcd`, `iproute2-minimal`
- **Shell**: `ash` (default), `bash` installable with `apk add bash`
- **Editor**: `vi` (busybox) + `nano` installable
- **Optional desktop** (image variant `-desktop`): minimal XFCE, LightDM, Thunar, Mousepad, Ristretto, mpv
- **Package updates**: `apk update && apk upgrade` — fully supported, online

## Image variants

Six editions, each matching one from the LineOS / LineOS Lite line-up (plus an all-in-one that fits on a single 650 MB CD):

| Edition | ISO | Target | What's inside |
|---|---|---|---|
| **core** | **~70 MB** | Pentium II, 32 MB RAM, SBCs, VMs | kernel-lts, minimal firmware, `dhcpcd`, `wpa_supplicant`, `openssh-client`, `nano`, `wget` |
| **desktop** | **~250 MB** | Old PCs, daily driver | Minimal XFCE (session/panel/wm/settings/thunar/terminal), mousepad, ristretto, mpv, xarchiver, LightDM autologin, NetworkManager, **LineBrowser** (first-boot) |
| **server** | **~180 MB** | VPS, home server | openssh-server, nginx, docker + compose, certbot, fail2ban, nftables, cronie, chrony, htop, tmux, git |
| **family** | **~500 MB** | Home / kid-friendly PC | desktop + GCompris, Tux suite (Paint/Math/Type), KDE Edu (Kalzium/KGeography/KTurtle/KLettres/Kanagram), Stellarium, Minetest, timekpr-next, dnsmasq content filter |
| **rescue** | **~120 MB** | Recovery USB | testdisk, parted, ddrescue, cryptsetup, lvm2, mdadm, smartmontools, ntfs-3g, btrfs-progs, xfsprogs, exfatprogs, nvme-cli |
| **all** | **~600 MB** | Everything on one CD | desktop + server stack + educational suite + rescue tools, all bundled; fits one 650 MB CD |

The desktop and family ISOs autolog into XFCE as user `lineos` (password `lineos`).

Anything not bundled is one `apk add <package>` away from the full Alpine ecosystem (~28,600 packages) — including Firefox, Chromium, LibreOffice, GIMP, CUPS, etc. The ISOs stay tiny on purpose; the box stays installable.

## Building the image

```sh
# Clone and run on Alpine (or a Docker container with Alpine)
git clone https://github.com/line-inc/lineossuperlite.git
cd lineossuperlite
./build/build.sh core x86_64
# Output: out/lineos-super-lite-<ver>-x86_64-core.iso
```

See [`build/README.md`](build/README.md) for the full build pipeline.

## Roadmap

- [ ] First public ISO (core + gui, x86_64, i386)
- [ ] ARM builds (armhf, aarch64)
- [ ] Preconfigured rescue image
- [ ] GitHub Actions CI building ISOs on every tag
- [ ] Website on https://line-inc.github.io/lineossuperlite/

## License

Alpine-based images inherit Alpine's licensing. Custom scripts in this repo are MIT.
