#!/usr/bin/env bash
# Stage the SALAA device, prebuilt kernel and optional touch firmware into a
# directory abuild or pmbootstrap can build. Proprietary firmware is copied
# only when a local vendor checkout is supplied. Nothing is flashed.
set -euo pipefail

DEVICE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PMOS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KERNEL_OUT="${KERNEL_OUT:-$DEVICE_DIR/kernel/out}"
STAGING="${1:-${STAGING_DIR:-$PMOS_DIR/staging}}"
VENDOR_DIR="${SALAA_VENDOR_DIR:-}"

if [[ ! -f "$KERNEL_OUT/Image.gz" || ! -f "$KERNEL_OUT/kernel.release" ]]; then
    echo "Kernel artifacts are missing in $KERNEL_OUT. Run kernel/build.sh first." >&2
    exit 1
fi

sha512_file() {
    sha512sum "$1" | awk '{print $1}'
}

rewrite_checksums() {
    local dir="$1"
    python3 - "$dir" << 'PY'
import hashlib, pathlib, re, sys
directory = pathlib.Path(sys.argv[1])
apk = directory / "APKBUILD"
text = apk.read_text()
match = re.search(r'^source="(.*)"', text, re.M | re.S)
if not match:
    raise SystemExit(f"no source= in {apk}")
body = match.group(1).strip()
if "\n" in body:
    sources = [line.strip() for line in body.splitlines() if line.strip()]
else:
    sources = body.split()
lines = []
for name in sources:
    digest = hashlib.sha512((directory / name).read_bytes()).hexdigest()
    lines.append(f"{digest}  {name}")
stripped = re.sub(r'\nsha512sums=".*"$', "", text, count=1, flags=re.S)
if not stripped.endswith("\n"):
    stripped += "\n"
apk.write_text(stripped + 'sha512sums="\n' + "\n".join(lines) + '\n"\n')
PY
}

stage_tree() {
    local name="$1"
    local src="$2"
    rm -rf "$STAGING/$name"
    mkdir -p "$STAGING/$name"
    cp -a "$src"/. "$STAGING/$name"/
}

mkdir -p "$STAGING"
stage_tree device-realme-salaa "$PMOS_DIR"
# The device recipe directory must not contain the nested kernel/firmware trees.
rm -rf "$STAGING/device-realme-salaa/kernel" \
       "$STAGING/device-realme-salaa/firmware" \
       "$STAGING/device-realme-salaa/staging" \
       "$STAGING/device-realme-salaa/README.md" \
       "$STAGING/device-realme-salaa/stage-pmaports.sh"

stage_tree linux-postmarketos-mediatek-mt6785-salaa "$PMOS_DIR/kernel"
kdst="$STAGING/linux-postmarketos-mediatek-mt6785-salaa"
install -m 644 "$KERNEL_OUT/Image.gz" "$kdst/Image.gz"
install -m 644 "$KERNEL_OUT/kernel.release" "$kdst/kernel.release"
install -m 644 "$KERNEL_OUT/modules.builtin" "$kdst/modules.builtin"
install -m 644 "$KERNEL_OUT/modules.tar.gz" "$kdst/modules.tar.gz"
for dtb in mt6785-realme-salaa mt6785-realme-salaa-tianma mt6785-realme-salaa-jdi mt6785-realme-salaa-boe; do
    install -m 644 "$KERNEL_OUT/dtbs/mediatek/$dtb.dtb" "$kdst/$dtb.dtb"
done
rewrite_checksums "$kdst"
rewrite_checksums "$STAGING/device-realme-salaa"

fwsrc=""
if [[ -n "$VENDOR_DIR" && -d "$VENDOR_DIR/proprietary/odm/firmware/tp/20682" ]]; then
    fwsrc="$VENDOR_DIR/proprietary/odm/firmware/tp/20682"
elif [[ -d "$DEVICE_DIR/../../.cache/salaa-firmware/20682" ]]; then
    fwsrc="$DEVICE_DIR/../../.cache/salaa-firmware/20682"
fi

if [[ -n "$fwsrc" ]]; then
    stage_tree firmware-realme-salaa "$PMOS_DIR/firmware"
    fdst="$STAGING/firmware-realme-salaa"
    for bin in FW_NT36672C_NF_TIANMA.bin FW_NT36672C_NF_JDI.bin FW_NT36672C_NF_BOE.bin; do
        if [[ ! -f "$fwsrc/$bin" ]]; then
            echo "Missing firmware file: $fwsrc/$bin" >&2
            exit 1
        fi
        install -m 644 "$fwsrc/$bin" "$fdst/$bin"
    done
    rewrite_checksums "$fdst"
    echo "Firmware package staged from $fwsrc (not copied into git)."
else
    echo "Touch firmware was not staged. Set SALAA_VENDOR_DIR to the Matrixx vendor checkout."
    echo "The touchscreen node is disabled, so the device package does not depend on it."
fi

echo "Staged packages: $STAGING"
echo "This script does not install or flash a phone."
