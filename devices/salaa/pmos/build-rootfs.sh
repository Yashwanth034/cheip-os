#!/usr/bin/env bash
# Build an aarch64 postmarketOS root filesystem for the SALAA port.
# Does not flash, unlock, or reboot a phone. Host package scripts for the
# foreign architecture fail unless qemu-user is registered; busybox links are
# repaired afterwards with qemu-aarch64-static.
set -euo pipefail

PMOS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEVICE_DIR="$(cd "$PMOS_DIR/.." && pwd)"
REPO_ROOT="$(cd "$DEVICE_DIR/../.." && pwd)"
ROOT="${ROOT:-$DEVICE_DIR/out/rootfs}"
KEYS="${KEYS:-$REPO_ROOT/.cache/salaa-keys}"
APK="${APK:-$REPO_ROOT/.cache/debs/apk-root/apk.static}"
QEMU="${QEMU:-$REPO_ROOT/.cache/debs/qemu-root/usr/bin/qemu-aarch64-static}"

ALPINE_MAIN="https://dl-cdn.alpinelinux.org/alpine/v3.25/main"
ALPINE_COMMUNITY="https://dl-cdn.alpinelinux.org/alpine/v3.25/community"
PMOS_REPO="https://mirror.postmarketos.org/postmarketos/v26.12"

[[ -x "$APK" && -d "$KEYS" ]] || {
    echo "apk.static or repository keys are missing under $REPO_ROOT/.cache" >&2
    exit 1
}

if [[ -d "$ROOT/etc" ]]; then
    echo "Refusing to reuse an existing root at $ROOT" >&2
    exit 1
fi
mkdir -p "$ROOT"

set +e
"$APK" --usermode --root "$ROOT" --arch aarch64 --keys-dir "$KEYS" --initdb \
    -X "$ALPINE_MAIN" \
    -X "$ALPINE_COMMUNITY" \
    -X "$PMOS_REPO" \
    add postmarketos-base
apk_status=$?
set -e
if [[ ! -f "$ROOT/etc/os-release" && ! -f "$ROOT/usr/lib/os-release" ]]; then
    echo "postmarketos-base was not installed (apk status $apk_status)" >&2
    exit 1
fi

mkdir -p "$ROOT/etc/apk/keys"
cp -a "$KEYS"/*.rsa.pub "$ROOT/etc/apk/keys/" 2>/dev/null || true
# The signature blob extracted next to the keys is not a repository key.
rm -f "$ROOT/etc/apk/keys/.SIGN.RSA."*.pub

if [[ -x "$QEMU" && -x "$ROOT/bin/busybox" ]]; then
    "$QEMU" -L "$ROOT" "$ROOT/bin/busybox" --install -s "$ROOT/bin"
    "$QEMU" -L "$ROOT" "$ROOT/bin/busybox" sh -c 'cat /etc/os-release || cat /usr/lib/os-release'
fi

echo "Root filesystem: $ROOT"
echo "apk exit status was $apk_status (non-zero usually means foreign-arch package scripts could not run)."
echo "This script does not flash or modify a phone."
