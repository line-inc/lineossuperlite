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

Each release ships three variants, all way smaller than LineOS Lite:

- `lineos-super-lite-x.y-<arch>-core.iso` — **~70 MB**. Text-mode with the essentials: kernel-lts, minimal firmware (Realtek NIC, Intel/AMD microcode), `dhcpcd`, `wpa_supplicant`, `openssh-client`, `nano`, `wget`. Install anything else with `apk add`.
- `lineos-super-lite-x.y-<arch>-desktop.iso` — **~250 MB**. Minimal XFCE (session, panel, desktop, thunar, terminal, settings), `mousepad`, `ristretto`, `mpv`, `xarchiver`, LightDM autologin, PolicyKit, NetworkManager, common WiFi firmware. **LineBrowser** installed from the latest Line Inc. release on first boot.
- `lineos-super-lite-x.y-<arch>-rescue.iso` — **~120 MB**. Core + `testdisk`, `parted`, `ddrescue`, `cryptsetup`, `lvm2`, `mdadm`, `smartmontools`, `ntfs-3g`, `btrfs-progs`, `xfsprogs`, `exfatprogs`, `nvme-cli`.

The desktop ISO autologs into XFCE as user `lineos` (password `lineos`).

Anything not bundled is one `apk add <package>` away from the full Alpine ecosystem (~28,600 packages) — including Firefox, Chromium, LibreOffice, GIMP, CUPS, etc. The ISO stays tiny on purpose; the box stays installable.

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
