# Implementation status

Last updated: 2026-12-09

| Area | Current evidence | Status |
|---|---|---|
| ARM64 kernel | `Image` linked successfully with MT6785 PHY support | Compile verified |
| MT6785 MIPI PHY | C-PHY provider compiles; helper symbols are private to MT6785 | Compile verified |
| MediaTek DSI host | C-PHY host object compiles; uses panel-specified 1,076 MHz rate when provided | Object compile verified |
| SALAA board DTS | Base DTB emitted; full `dtbs` pass also hits an unrelated upstream Begonia DTS error | Partial |
| NT36672C panel | Tianma/JDI/BOE command tables added; 60 Hz only; no hardware test | Compile pending final link / unverified |
| NT36672C touch | SPI driver object compiled; firmware selection is explicit per variant | Compile verified; hardware unverified |
| Panel supplier | Not identified from live runtime command line | Blocked |
| RAM/reserved memory | Stock F.19 memory map not reconciled with full Android RAM layout | Blocked |
| Wi-Fi / BT / audio / modem / camera / fingerprint | No complete mainline board support | Missing |
| Boot image / rootfs | Not assembled | Missing |
| Safe test path | Bootloader was reported locked; no unlock path confirmed | Blocked |

No phone writes, unlock attempts, installs, reboots, flashes, commits or pushes were performed.
