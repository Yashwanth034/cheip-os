# RMX2156 / SALAA kernel port

Kernel source: `https://github.com/kalpakprod/mt6785-linux`
Pinned revision: see [`source.commit`](source.commit).
Patch entry point: [`patches/series`](patches/series).

## Implemented in source

- ARM64 kernel `Image` builds and links with the MT6785 PHY provider.
- MT6785 C-PHY setup and the MediaTek DSI host C-PHY path are implemented; the DSI host object compiles.
- Novatek NT36672C SPI no-flash touchscreen driver is present.
- NT36672C DRM panel support contains Tianma, JDI and BOE init/suspend tables.
- Three board-DTB variants select matching panel and touch firmware names.
- `salaa_defconfig` captures the target kernel configuration.

## Reproducible kernel build

From a clean checkout at the pinned revision, run:

```sh
KERNEL_SRC=/path/to/mt6785-linux \
SALAA_VENDOR_DIR=/path/to/proprietary_vendor_realme_salaa \
JOBS=2 ./devices/salaa/kernel/build.sh
```

`SALAA_VENDOR_DIR` is optional for kernel compilation, but the matching proprietary NT36672C touch firmware is required for a functioning touchscreen. Build artifacts are written under the kernel checkout's `out/salaa-rmx2156/artifacts/`.

## Not test-ready

A successful kernel/DTB compile is not a hardware boot test. The exact panel supplier has not been read from the live stock kernel command line, so the three variant DTBs must not be treated as interchangeable. The panel driver currently exposes only the 60 Hz mode; dynamic 90 Hz switching is not implemented.

The stock F.19 DTB memory/reserved-memory map is not yet reconciled with the full RAM layout reported by Android. Wi-Fi, Bluetooth, audio, modem, camera, fingerprint and suspend/resume support are not complete or hardware-verified. No initramfs/root filesystem or Android boot image has been produced. The previous read-only phone check reported a locked bootloader and no confirmed OEM-unlock path.

`build.sh` builds kernel artifacts and modules only. It never installs, flashes, unlocks, erases or reboots the phone. Do not treat the output as flashable until the remaining board bring-up and boot-chain checks pass.

## Reproducible build (current)

Run `./build.sh` from this directory. It checks out the pinned source commit from `source.url`/`source.commit`, applies `patches/series`, loads `arch/arm64/configs/salaa_defconfig`, and builds the ARM64 `Image` plus the default and three supplier-specific SALAA DTBs. The default job count is 2 to stay within the host memory budget; override with `JOBS=2` or another safe value.

Artifacts are written to `devices/salaa/kernel/out/`. This is a build-only workflow: it does not package an initramfs, create a boot image, unlock the bootloader, or write to a phone. Hardware support remains unverified; see `../WORK-STATUS-2026-12-09.md`.
