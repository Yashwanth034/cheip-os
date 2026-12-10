#!/usr/bin/env bash
set -euo pipefail

DEVICE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$DEVICE_DIR/../../.." && pwd)"
SOURCE_URL="$(tr -d '\r\n' < "$DEVICE_DIR/source.url")"
SOURCE_COMMIT="$(tr -d '\r\n' < "$DEVICE_DIR/source.commit")"
PATCH_SERIES="$DEVICE_DIR/patches/series"
KERNEL_SRC="${KERNEL_SRC:-$REPO_ROOT/.cache/mt6785-linux-salaa}"
OUT_DIR="${OUT_DIR:-$KERNEL_SRC/.output}"
ARTIFACTS="${ARTIFACTS:-$DEVICE_DIR/out}"
JOBS="${JOBS:-2}"
LLVM_PATH="${LLVM_PATH:-/usr/lib/llvm-18/bin}"
LOCAL_TOOLS=(
    "$REPO_ROOT/.cache/debs/lld-root/usr/lib/llvm-18/bin"
    "$REPO_ROOT/.cache/debs/bison-root/usr/bin"
    "$REPO_ROOT/.cache/debs/flex-root/usr/bin"
    "$REPO_ROOT/.cache/debs/m4-root/usr/bin"
)
EXTRA_PATH=""
for dir in "${LOCAL_TOOLS[@]}"; do
    [[ -d "$dir" ]] && EXTRA_PATH="$dir:$EXTRA_PATH"
done
export PATH="$EXTRA_PATH$LLVM_PATH:$PATH"
if [[ -d "$REPO_ROOT/.cache/debs/bison-root/usr/share/bison" ]]; then
    export BISON_PKGDATADIR="$REPO_ROOT/.cache/debs/bison-root/usr/share/bison"
fi
if [[ -x "$REPO_ROOT/.cache/debs/m4-root/usr/bin/m4" ]]; then
    export M4="$REPO_ROOT/.cache/debs/m4-root/usr/bin/m4"
fi

command -v git >/dev/null
command -v make >/dev/null
command -v clang >/dev/null
command -v ld.lld >/dev/null
command -v bison >/dev/null
command -v flex >/dev/null

if [[ ! -d "$KERNEL_SRC/.git" ]]; then
    mkdir -p "$(dirname "$KERNEL_SRC")"
    git clone --filter=blob:none --no-checkout "$SOURCE_URL" "$KERNEL_SRC"
fi

git -C "$KERNEL_SRC" fetch --depth 1 origin "$SOURCE_COMMIT"
git -C "$KERNEL_SRC" checkout --detach "$SOURCE_COMMIT"
git -C "$KERNEL_SRC" reset --hard "$SOURCE_COMMIT"
git -C "$KERNEL_SRC" clean -fdx

while IFS= read -r patch; do
    [[ -z "$patch" || "$patch" == \#* ]] && continue
    git -C "$KERNEL_SRC" apply --check "$DEVICE_DIR/patches/$patch"
    git -C "$KERNEL_SRC" apply "$DEVICE_DIR/patches/$patch"
done < "$PATCH_SERIES"

# Board DTS maintained in variants/ is what gets compiled. The patch series
# carries the same files so a patch-only tree matches; this copy keeps the
# readable sources authoritative if they are edited later.
if [[ -f "$DEVICE_DIR/variants/mt6785-realme-salaa-common.dtsi" ]]; then
    install -m 644 "$DEVICE_DIR"/variants/mt6785-realme-salaa*.dts \
        "$DEVICE_DIR"/variants/mt6785-realme-salaa*.dtsi \
        "$KERNEL_SRC/arch/arm64/boot/dts/mediatek/"
fi

export KBUILD_BUILD_VERSION=1

make -C "$KERNEL_SRC" O="$OUT_DIR" ARCH=arm64 LLVM=1 \
    HOSTLDFLAGS="-fuse-ld=lld" salaa_defconfig

for required in \
    CONFIG_ARCH_MEDIATEK \
    CONFIG_MFD_MT6397 \
    CONFIG_REGULATOR_MT6359 \
    CONFIG_MFD_MT6360 \
    CONFIG_REGULATOR_MT6360 \
    CONFIG_MTK_MMSYS \
    CONFIG_DRM_MEDIATEK \
    CONFIG_DRM_PANEL_NOVATEK_NT36672C_CPHY \
    CONFIG_PHY_MTK_MIPI_DSI \
    CONFIG_TOUCHSCREEN_NOVATEK_NT36672C_SPI \
    CONFIG_SPI_MT65XX \
    CONFIG_SCSI_UFS_MEDIATEK \
    CONFIG_PHY_MTK_UFS; do
    grep -q "^${required}=y$" "$OUT_DIR/.config" || {
        echo "Required kernel option missing: $required" >&2
        exit 1
    }
done

make -C "$KERNEL_SRC" O="$OUT_DIR" -j"$JOBS" ARCH=arm64 LLVM=1 \
    Image modules \
    mediatek/mt6785-realme-salaa.dtb \
    mediatek/mt6785-realme-salaa-tianma.dtb \
    mediatek/mt6785-realme-salaa-jdi.dtb \
    mediatek/mt6785-realme-salaa-boe.dtb

mkdir -p "$ARTIFACTS/dtbs/mediatek"
install -Dm644 "$OUT_DIR/arch/arm64/boot/Image" "$ARTIFACTS/Image"
gzip -c -n "$ARTIFACTS/Image" > "$ARTIFACTS/Image.gz"
for dtb in mt6785-realme-salaa mt6785-realme-salaa-tianma mt6785-realme-salaa-jdi mt6785-realme-salaa-boe; do
    install -Dm644 "$OUT_DIR/arch/arm64/boot/dts/mediatek/$dtb.dtb" \
        "$ARTIFACTS/dtbs/mediatek/$dtb.dtb"
done
install -Dm644 "$OUT_DIR/include/config/kernel.release" "$ARTIFACTS/kernel.release"
install -Dm644 "$OUT_DIR/.config" "$ARTIFACTS/kernel.config"
[[ ! -f "$OUT_DIR/modules.builtin" ]] || install -Dm644 "$OUT_DIR/modules.builtin" "$ARTIFACTS/modules.builtin"
make -C "$KERNEL_SRC" O="$OUT_DIR" ARCH=arm64 LLVM=1 \
    modules_install INSTALL_MOD_PATH="$ARTIFACTS/modules" INSTALL_MOD_STRIP=1
tar -C "$ARTIFACTS/modules" -czf "$ARTIFACTS/modules.tar.gz" lib/modules
(
    cd "$ARTIFACTS"
    sha256sum Image Image.gz kernel.release kernel.config modules.tar.gz dtbs/mediatek/*.dtb > SHA256SUMS
)
echo "Build complete. Artifacts: $ARTIFACTS"
echo "This script does not create a boot.img or flash/install anything."
