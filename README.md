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
| CPU | Pentium II @ 233 MHz / ARMv6 | 1 GHz dual-core |
| RAM | 128 MB minimum, 256 MB recommended | 512 MB minimum, 1 GB recommended |
| Storage | 300 MB | 1.5 GB |
| GPU | VGA text mode | 1024×768, VESA or Intel/AMD/Nouveau |
| Architecture | `x86`, `x86_64`, `armhf`, `armv7`, `aarch64` | — |

Live-boot from a CD works for both; installation to disk is recommended for the desktop edition.

## What's inside

- **Base**: Alpine Linux stable (`musl` libc, `busybox` userland, `openrc` init)
- **Package manager**: `apk` — full access to the Alpine main + community repos
- **Kernel**: Alpine `linux-lts` (stable LTS) with the drivers most old hardware needs
- **Networking**: `wpa_supplicant`, `dhcpcd`, `iproute2-minimal`
- **Shell**: `ash` (default), `bash` installable with `apk add bash`
- **Editor**: `vi` (busybox) + `nano` installable
- **Optional GUI** (image variant `-gui`): `xorg-server`, `jwm`, `pcmanfm`, `xterm`, `netsurf`
- **Package updates**: `apk update && apk upgrade` — fully supported, online

## Image variants

Each release ships three variants, all sized to fit on a standard 700 MB CD-R:

- `lineos-super-lite-x.y-<arch>-core.iso` — text-mode with full drivers, firmware, networking, SSH, Bluetooth (~150-200 MB)
- `lineos-super-lite-x.y-<arch>-desktop.iso` — XFCE desktop, apps (VLC, Audacious, GIMP, Inkscape, Geany, Zathura, GParted), printing (CUPS + HPLIP), scanning (SANE + Simple Scan), full GPU/WiFi/Bluetooth firmware. **No bundled browser** — install your preferred one with `apk add firefox-esr` or `apk add chromium` (~600-700 MB)
- `lineos-super-lite-x.y-<arch>-rescue.iso` — core + partitioning/recovery tools: `testdisk`, `parted`, `ddrescue`, LVM, RAID, SMART (~200-250 MB)

The desktop ISO autologs into XFCE as user `lineos` (password `lineos`).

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
