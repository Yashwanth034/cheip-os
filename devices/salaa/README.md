# Realme Narzo 30 4G (RMX2156) — SALAA

Device evidence collected read-only from the connected phone:

- Model: `RMX2156`; device variant: `RMX2156L1`
- SoC / board: MediaTek Helio G95 / `MT6785`
- Project ID: `20682`
- Stock build: Android 12, `RMX2156_11_F.19`
- Stock kernel: `4.14.186+`

## Port state

**Port in progress — not test-ready.** The source tree now contains MT6785 C-PHY/DSI work, an NT36672C panel driver with three supplier-specific variants, a Novatek SPI touch driver, a target defconfig, a pinned kernel patch series and a no-flash build script. Compilation is not equivalent to a successful device boot.

The exact active panel supplier remains unconfirmed. The stock memory/reserved-memory layout is not yet reconciled, and boot-critical UFS support has not been validated for this board. A bootable root filesystem and Android boot image are not assembled. The phone's bootloader was reported locked; no unlock or flash operation has been attempted. Wi-Fi, Bluetooth, audio, modem, camera, fingerprint and suspend/resume are incomplete or unverified.

## Build

Use [`build.sh`](build.sh) with `KERNEL_SRC` set to a clean checkout of the pinned kernel source. See [`kernel/README.md`](kernel/README.md) for the source revision, firmware requirements and artifact paths. The build script only produces host-side kernel artifacts; it does not install or flash the phone.
Current port and validation status: [WORK-STATUS-2026-12-09.md](WORK-STATUS-2026-12-09.md).
