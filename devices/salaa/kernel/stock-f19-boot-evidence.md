# Stock RMX2156 F.19 boot and device-tree evidence

This report records metadata extracted from the exact Realme Narzo 30 F.19 firmware package. Firmware images were extracted to a temporary host directory for analysis only. No stock image, proprietary blob, or private firmware key is committed to this repository.

## Firmware identity and project IDs

Outer package:
- Package/build label: `RMX2156export_11_F.19_2024081312140103`
- Device: Realme Narzo 30 4G, `RMX2156` / `RMX2156L1`
- Build: `RMX2156_11_F.19`
- Incremental: `Q.174ebd4_fa4d`
- Security patch: `2024-04-05`
- Product: `ro.vendor.oplus.market.name=realme narzo 30`
- SoC: MT6785 / RM6785

The exact firmware's own metadata resolves the two project numbers:
- Base/download project: `20682` (`Projectconfig.xml` says `download_id="20682"`, `project="20682"`, `Common_software_project="20682"`).
- Product project: `20741` (`ro.separate.soft=20741`, `ro.oplus.image.my_product.type=20741`).
- The live handset reports `ro.boot.prjname=20682`, which matches the firmware base project. This is not a conflict with product project 20741.

The vendor kernel board overlay `oplus6785_20682.dts` and the 20682 product overlay family are therefore the right hardware-source family for this F.19 product. The base boot DTB itself is generic MT6785 SoC data; the product board data is supplied by DTBO overlays.

## Boot image

The selected F.19 `boot.img` was extracted from the firmware's OFP entry and recognized as an Android boot image. Header values:

| Field | Value |
|---|---:|
| Header version | 2 |
| Header size | 1,660 bytes |
| Page size | 2,048 bytes |
| Kernel size | 15,663,519 bytes |
| Kernel load address | `0x40080000` |
| Ramdisk size | 1,434,510 bytes |
| Ramdisk load address | `0x47c80000` |
| Second-stage size | 0 |
| Tags address | `0x4bc80000` |
| Embedded DTB table size | 141,677 bytes |
| Embedded DTB load address | `0x4bc80000` |
| Base DTB entries | 1 |

The embedded DTB table has Android DT table magic `0xd7b7ab1e`, one entry of 141,613 bytes, containing a valid FDT (`0xd00dfeed`).

The base FDT identifies itself as:
- `model = "MT6785"`
- `compatible = "mediatek,MT6785"`

Its boot arguments include:
```
console=tty0 console=ttyS0,921600n1 root=/dev/ram vmalloc=400M slub_debug=OFZPU swiotlb=noforce cgroup.memory=nosocket,nokmem firmware_class.path=/vendor/firmware page_owner=on loop.max_part=7
```

The base FDT's `/memory` node reports one region beginning at `0x40000000` with size `0x3e605000`. This is **not a complete RAM map for a new Linux image**: the running Android phone reports `MemTotal=5,770,816 kB`. Do not copy that single range as the full device memory definition. The bootloader/vendor firmware may add or alter memory reservations; the complete DRAM map and loader reservations must be resolved before making a bootable board DTS.

The base DTB has eight MediaTek reserved-memory areas (SSMR, ZMC, SSPM share, SCP share, ION carveout, connectivity, Wi-Fi and ADSP). Their vendor sizes/alloc-ranges are documented in the original FDT, but they are not automatically safe to reproduce in a mainline tree without understanding which firmware blocks remain resident and which regions the bootloader dynamically reserves.

## Exact F.19 DTBO

The selected `dtbo.img` is a valid Android DTBO image with:
- Android DTBO magic `0xd7b7ab1e`
- Three overlays
- Entries with IDs 0, 1 and 2
- Total table size 241,573 bytes (file size 245,280 bytes)

All three overlays contain:
- Panel node `compatible = "truly,td4330,vdo"`
- Panel enable GPIO 41
- Panel reset GPIO 42
- Panel bias GPIOs 28 and 29
- Novatek touchscreen `compatible = "novatek,nf_nt36672c"`
- Touch chip name `NT36672C_NF`
- SPI maximum frequency 15 MHz
- Touch reset GPIO 2
- Touch interrupt GPIO 1
- Touch matrix 16 × 36
- Touch/display geometry 1080 × 2400
- Base-project selection `platform_support_project = 20682`

Framebuffer/legacy display boot tags:
- DTBO entry 0: `nt35595_fhd_dsi_cmd_truly_nt50358_drv`, 60 Hz boot tag.
- DTBO entry 1: same legacy LCM tag, 60 Hz boot tag.
- DTBO entry 2: `oplus20730_samsung_ams643xy04_lcm_drv`, 60 Hz boot tag.

The overlays differ in many board-level properties beyond their display tag: charger nodes, camera wiring, sensor nodes, touch IRQ polarity, GPIO pin states and other platform configuration. They are not three simple interchangeable panel-supplier aliases. The handset's selected overlay must be identified before choosing one of these product variants as the single board configuration.

## Live display and ODM cross-check

Read-only observations from the actual phone:
- Display geometry: 1080 × 2400.
- Active refresh mode: 90 Hz.
- Advertised modes: 45, 60 and 90 Hz.
- Default mode reported by Android: 60 Hz.
- ODM partition includes BOE-, JDI- and Tianma-related panel calibration files.
- Android panel-ID sysfs entries exist but are permission-restricted to root; no privilege escalation was attempted.

The Matrixx SALAA vendor kernel has three 1080 × 2400 NT36672C LCM variants (Tianma/JDI/BOE). All set `IsCphy=1`, three lanes/trios, RGB888 and use separate supplier-specific init tables. The boot overlay's legacy LCM name and the vendor defconfig's active LCM list do not line up one-to-one, so the exact active module and its init table remain unresolved.

## Partition/boot layout from the product scatter

The F.19 product scatter contains both EMMC_USER and UFS_LU2 profiles. The live phone uses the UFS-style `/dev/block/sdc` partition map, and the FDT contains the MT6785 UFS host and PHY nodes.

Representative UFS_LU2 entries:

| Partition | Start | Size |
|---|---:|---:|
| boot | `0x56900000` | `0x02000000` (32 MiB) |
| dtbo | `0x59100000` | `0x00800000` (8 MiB) |
| recovery | `0x59900000` | `0x06200000` (98 MiB) |
| vbmeta | `0x0bf08000` | `0x00800000` (8 MiB) |
| vbmeta_system | `0x0c708000` | `0x00800000` (8 MiB) |
| vbmeta_vendor | `0x0cf08000` | `0x00800000` (8 MiB) |
| super | `0x60800000` | `0x1e0000000` |
| userdata | `0x25b800000` | `0x380000000` |

These are firmware scatter linear addresses, not instructions to flash these locations. The bootloader remains locked, AVB is enabled in the Android device configuration, and no install/revert method is validated.

## What this changes in the mainline port

1. Use the F.19 product/base identity above and the 20682 board overlay family as the hardware source baseline.
2. Preserve all three product DTBO entries as separate variants until the exact active overlay and panel supplier are identified.
3. Port the NT36672C no-flash SPI controller to mainline SPI/input APIs; do not reuse the existing I²C Novatek driver by changing its compatible.
4. Implement the MT6785 C-PHY DSI transmitter path before the TD4330 panel can be driven. The current mainline MT6785 PHY/DRM DSI path is D-PHY-only.
5. Resolve complete usable RAM and reserved-memory semantics; the one-region base DTB memory node does not describe all RAM seen by the stock kernel.
6. Build and boot-test plain postmarketOS first, then integrate Cheip OS.

Extraction/check status: firmware identity, boot header, embedded DTB table, base FDT magic, DTBO header and all three overlay FDTs were parsed successfully. The OFP image files and extracted proprietary payloads were kept in temporary storage, not added to Git. No operation was performed on the phone's storage.
