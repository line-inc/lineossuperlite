# Build pipeline

LineOS Super Lite ISOs are built with Alpine's `aports` / `mkimage.sh` workflow.

## Prerequisites

- Alpine Linux host (bare-metal, VM, or Docker)
- `apk add alpine-sdk alpine-conf build-base syslinux grub squashfs-tools xorriso`
- Checkout of [`aports`](https://gitlab.alpinelinux.org/alpine/aports):
  ```sh
  git clone --depth 1 https://gitlab.alpinelinux.org/alpine/aports ~/aports
  ```

## Build

```sh
./build/build.sh <variant> <arch>
# variant : core | gui | rescue
# arch    : x86_64 | x86 | aarch64 | armv7
```

The script:

1. Copies our `mkimg.lineos-super-lite.sh` + `genapkovl-lineos.sh` into `~/aports/scripts/`
2. Runs `mkimage.sh --profile lineos_super_lite_<variant>`
3. Moves the produced ISO to `out/`

## Files

| File | Purpose |
|---|---|
| `build.sh` | Entry-point wrapper |
| `mkimg.lineos-super-lite.sh` | Alpine `mkimage` profile (adds to `MKIMG_PROFILES`) |
| `profiles/core.list` | Package list for the text-mode variant |
| `profiles/gui.list` | Package list for the JWM GUI variant |
| `profiles/rescue.list` | Package list for the rescue variant |
| `genapkovl-lineos.sh` | APK overlay (default users, motd, network config) |
| `motd` | First-login banner |

## Resulting sizes (target)

| Variant | ISO | Installed | RAM at idle |
|---|---|---|---|
| `core` | ~90 MB | ~250 MB | ~32 MB |
| `gui` | ~150 MB | ~500 MB | ~96 MB |
| `rescue` | ~120 MB | ~350 MB | ~48 MB |
