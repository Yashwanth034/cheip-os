# RMX2156 SALAA port — work status (2026-12-09)

## State

**Experimental port; not install-ready and not safe to flash.** `device.json` remains `status: port`, `install: not-ready`, with no hardware features marked as working. The postmarketOS device package is test-only and sets `deviceinfo_flash_method="none"`. There is no `install.json`.

No command in this work has written to the phone, changed its bootloader state, rebooted it, or flashed/erased a partition.

## Hardware identity established

- Model: Realme Narzo 30 4G, RMX2156 / RMX2156L1.
- SoC: MT6785 / RM6785 (Helio G95), board family SALAA.
- Stock build inspected: RMX2156_11_F.19.
- Live `ro.boot.prjname=20682`; F.19 package metadata distinguishes base project 20682 from product project 20741.
- Stock kernel: 4.14.186+; Android boot image header version 2; UFS partition layout.
- Bootloader is currently locked (`ro.boot.flash.locked=1`, AVB device state `locked`). An official unlock route for this exact RMX2156 firmware has not been verified.

## Implemented in the local port source

- MT6785 mainline base at the 7.3.4 source revision.
- MT6785 MIPI C-PHY additions to the PHY/DRM DSI path, plus a SALAA 1080×2400 60 Hz NT36672C panel driver with Tianma/JDI/BOE init tables.
- Novatek NT36672C no-flash SPI touchscreen driver with stock project-20682 command-line marker selection and supplier-specific firmware lookup.
- The active vendor LCM power/reset mapping has been corrected to panel-enable GPIO41, reset GPIO42, VSP GPIO23 and VSN GPIO202.
- An MT6360/VTP mapping was investigated but is **not enabled**: the exact 20682 PMIC LDO and IRQ pin are not yet proven. The touchscreen node is disabled in every DTB until that mapping and the SPI3 pin route are confirmed.
- Local firmware-format checks passed for Tianma, JDI and BOE images: FwUp header, expected image boundary marker, checksum and 15 partition descriptors all validated. Proprietary binaries remain outside this Git repository.
- A postmarketOS `device-realme-salaa` package recipe and a separate local-only `firmware-realme-salaa` package recipe exist in the isolated build tree.

## Reproducible build workflow

The local `kernel/build.sh` now checks out the pinned 7.3.4 source, applies `kernel/patches/series`, uses the full resolved `salaa_defconfig`, and targets only the Image plus the four SALAA DTBs. It intentionally does not generate a boot image or flash/install anything.

## Current validation status

- Individual MT6785 PHY, MediaTek DSI host and touchscreen driver objects compiled in earlier passes.
- The default SALAA DTB and supplier panel variants compiled in earlier targeted passes. The latest panel GPIO/default-DTB safety changes require a final targeted rebuild; the final `Image` link is not yet confirmed.
- The full-tree `dtbs` target is not a useful gate at present because an unrelated upstream Xiaomi Begonia DTS has a missing `dither0_out` label. SALAA-specific targets are used instead.
- postmarketOS package builds have been attempted in an isolated container. No completed set of APK packages, rootfs image or boot image has been confirmed yet.

## Blockers before any phone boot test

1. **Complete DRAM map and reservations:** the stock base FDT exposes only one `/memory` range at 0x40000000 of size 0x3e605000, while Android reports about 5.5 GiB usable memory. The remaining memory banks and bootloader/vendor reservations must be reconstructed. Guessing a larger range could overwrite secure/modem/DSP memory.
2. **Touch power and SPI3 route:** the vendor refers to a VTP rail but the exact main-PMIC regulator, voltage and IRQ mapping are not yet proven; the vendor DTS also does not specify which MT6785 SPI3_A/SPI3_B pin group is selected. The touchscreen and SPI3 remain disabled in all DTBs.
3. **Boot chain / AVB / unlock:** the bootloader and vbmeta are locked, and a supported official unlock path has not been proven. No BROM/DA or security bypass will be attempted.
4. **Hardware validation:** C-PHY panel timing, reset/bias sequencing, touchscreen operation, UFS rootfs handoff, USB networking, GPU, power/charging, Wi-Fi/Bluetooth, audio, modem, camera and suspend have not been tested under mainline Linux.
5. **Recovery:** no verified stock restore/rollback procedure or backup of the protected boot partitions is available.

The default `mt6785-realme-salaa.dtb` enables the DSI panel with command-line-based supplier selection; SPI3 and the touch node remain disabled. The `-tianma`, `-jdi` and `-boe` DTBs are explicit experimental **panel-only** overrides; their SPI controller and touchscreen node stay disabled. They are not evidence of a working display or touch subsystem.

## Android Studio / emulation

Android Studio can use ADB for Android-side diagnostics and app testing, but its Android Virtual Device does not emulate the MT6785, Realme PMIC, UFS, bootloader, C-PHY display or SPI touchscreen. A generic ARM64 QEMU machine can test Linux userspace in isolation, not these board drivers. The meaningful hardware test remains a non-destructive boot test on the actual RMX2156, only after a supported unlock/boot path and a safe memory map are established.

## Why the open-source repositories are not a ready-to-flash image

Cheip OS supplies the common Linux userland and UI. The public Realme SALAA Android kernel source is a downstream Android/MediaTek kernel with vendor-only APIs and board configuration. It does not automatically provide a working mainline postmarketOS device port. That requires adapting the board DT, PMIC/regulators, display C-PHY, touchscreen SPI/firmware, memory map, kernel config, initramfs/rootfs and Android boot-image format—and then validating them on hardware.
