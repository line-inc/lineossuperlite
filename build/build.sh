#!/bin/sh -e
# LineOS Super Lite — ISO build entry point.
#
# Usage: ./build/build.sh <variant> <arch>
#   variant : core | desktop | server | family | rescue | all
#   arch    : x86_64 | x86 | aarch64 | armv7
#
# Needs Alpine Linux host (bare-metal, VM, or docker.io/alpine:latest)
# with: apk add alpine-sdk alpine-conf build-base syslinux grub-bios \
#              squashfs-tools xorriso rsync sudo git

variant="${1:-all}"
arch="${2:-x86_64}"

case "$variant" in
	core|desktop|server|family|rescue|all) ;;
	*) echo "unknown variant: $variant (expected core|desktop|server|family|rescue|all)" >&2; exit 2;;
esac

root="$(cd "$(dirname "$0")/.." && pwd)"
aports="${APORTS_DIR:-$HOME/aports}"
out="${OUT_DIR:-$root/out}"

if [ ! -d "$aports" ]; then
	echo ">>> Cloning aports (via GitHub mirror) into $aports"
	git clone --depth 1 https://github.com/alpinelinux/aports "$aports"
fi

echo ">>> Wiring LineOS Super Lite profile into aports/scripts/"
install -m 0755 "$root/build/mkimg.lineos-super-lite.sh" "$aports/scripts/"
install -m 0755 "$root/build/genapkovl-lineos.sh" "$aports/scripts/"
install -m 0644 "$root/build/assets/splash.mp4" "$aports/scripts/splash.mp4"

mkdir -p "$out"

echo ">>> Building variant=$variant arch=$arch"
cd "$aports/scripts"
./mkimage.sh \
	--tag "lineos-super-lite-$(date -u +%Y%m%d)" \
	--outdir "$out" \
	--arch "$arch" \
	--repository https://dl-cdn.alpinelinux.org/alpine/latest-stable/main \
	--repository https://dl-cdn.alpinelinux.org/alpine/latest-stable/community \
	--profile "lineos_super_lite_$variant"

echo ">>> Done. Output in: $out"
ls -lh "$out"/*.iso 2>/dev/null || true
