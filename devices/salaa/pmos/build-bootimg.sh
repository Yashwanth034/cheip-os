#!/usr/bin/env bash
# Pack an Android boot image using the F.19 header geometry.
# Does not flash, unlock, or reboot a phone.
set -euo pipefail

PMOS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEVICE_DIR="$(cd "$PMOS_DIR/.." && pwd)"
REPO_ROOT="$(cd "$DEVICE_DIR/../.." && pwd)"
KERNEL_OUT="${KERNEL_OUT:-$DEVICE_DIR/kernel/out}"
ROOT="${ROOT:-$DEVICE_DIR/out/rootfs}"
OUT="${OUT:-$DEVICE_DIR/out}"
MKBOOTIMG="${MKBOOTIMG:-$REPO_ROOT/.cache/debs/mkbootimg-root/usr/bin/mkbootimg}"
UNPACK="${UNPACK:-$REPO_ROOT/.cache/debs/mkbootimg-root/usr/bin/unpack_bootimg}"
QEMU_SRC="${QEMU_SRC:-$REPO_ROOT/.cache/debs/qemu-root/usr/bin/qemu-aarch64-static}"

[[ -f "$KERNEL_OUT/Image.gz" ]] || { echo "Missing $KERNEL_OUT/Image.gz" >&2; exit 1; }
[[ -f "$KERNEL_OUT/dtbs/mediatek/mt6785-realme-salaa.dtb" ]] || {
    echo "Missing default SALAA DTB" >&2
    exit 1
}
[[ -x "$MKBOOTIMG" && -x "$UNPACK" ]] || { echo "mkbootimg tools missing" >&2; exit 1; }

mkdir -p "$OUT"
INITRAMFS="$OUT/initramfs.cpio.gz"
rm -f "$ROOT/usr/bin/qemu-aarch64-static"

# Prefer the rootfs mkinitfs once the kernel modules are installed into it.
if [[ -d "$ROOT" && -x "$QEMU_SRC" && -e "$ROOT/usr/bin/mkinitfs" ]]; then
    krel="$(tr -d '\n' < "$KERNEL_OUT/kernel.release")"
    mkdir -p "$ROOT/boot/dtbs/mediatek" "$ROOT/usr/lib/modules"
    install -m 644 "$KERNEL_OUT/Image.gz" "$ROOT/boot/vmlinuz-postmarketos-mediatek-mt6785-salaa"
    install -m 644 "$KERNEL_OUT/dtbs/mediatek/mt6785-realme-salaa.dtb" \
        "$ROOT/boot/dtbs/mediatek/mt6785-realme-salaa.dtb"
    if [[ -f "$KERNEL_OUT/modules.tar.gz" ]]; then
        tar -C "$ROOT/usr/lib/modules" -xzf "$KERNEL_OUT/modules.tar.gz" --strip-components=2
    fi
    cp -a "$QEMU_SRC" "$ROOT/usr/bin/qemu-aarch64-static"
    set +e
    unshare --user --map-root-user chroot "$ROOT" /usr/bin/qemu-aarch64-static \
        /usr/bin/mkinitfs -o /boot/initramfs -k "$krel"
    mk_status=$?
    set -e
    rm -f "$ROOT/usr/bin/qemu-aarch64-static"
    if [[ "$mk_status" -eq 0 && -s "$ROOT/boot/initramfs" ]]; then
        cp -a "$ROOT/boot/initramfs" "$INITRAMFS"
        echo "Initramfs produced by postmarketos mkinitfs."
    fi
fi

if [[ ! -s "$INITRAMFS" ]]; then
    echo "mkinitfs did not produce an initramfs; packing a busybox initramfs from the rootfs." >&2
    stage="$(mktemp -d)"
    mkdir -p "$stage/bin" "$stage/proc" "$stage/sys" "$stage/dev" "$stage/newroot"
    cp -a "$ROOT/bin/busybox" "$stage/bin/busybox"
    cat > "$stage/init" << 'EOF'
#!/bin/busybox sh
/bin/busybox --install -s /bin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev
echo "SALAA experimental initramfs. Root filesystem is not mounted by this fallback."
exec /bin/sh
EOF
    chmod 755 "$stage/init"
    (cd "$stage" && find . -print0 | cpio --null -ov --format=newc | gzip -n > "$INITRAMFS")
    rm -rf "$stage"
fi

# F.19 boot header: version 2, page 2048.
# base 0x40078000 + kernel_offset 0x8000 = kernel load 0x40080000
# base + ramdisk_offset 0x07c08000 = 0x47c80000
# base + tags_offset 0x0bc08000 = 0x4bc80000
# Second stage is empty in the stock image; its offset is unused.
"$MKBOOTIMG" \
    --header_version 2 \
    --os_version 12.0.0 \
    --os_patch_level 2024-04 \
    --kernel "$KERNEL_OUT/Image.gz" \
    --ramdisk "$INITRAMFS" \
    --dtb "$KERNEL_OUT/dtbs/mediatek/mt6785-realme-salaa.dtb" \
    --base 0x40078000 \
    --kernel_offset 0x00008000 \
    --ramdisk_offset 0x07c08000 \
    --second_offset 0xbff88000 \
    --tags_offset 0x0bc08000 \
    --pagesize 2048 \
    --cmdline "console=ttyS0,921600n1" \
    --output "$OUT/boot.img"

"$UNPACK" --boot_img "$OUT/boot.img" --out "$OUT/bootimg-unpacked" > "$OUT/bootimg-header.txt"
echo "Boot image: $OUT/boot.img"
echo "Header dump: $OUT/bootimg-header.txt"
echo "This script does not flash or modify a phone."
