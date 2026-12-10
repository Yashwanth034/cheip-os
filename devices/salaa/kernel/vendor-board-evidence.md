# Verified vendor-board evidence — project 20682

This note records evidence from the matching Realme MT6785 Android vendor kernel source. It is a source-analysis record, **not a Linux device tree** and not proof that the corresponding hardware already works under mainline Linux.

## Identity correlation

The handset reported through read-only ADB:

- `ro.product.model=RMX2156`
- `ro.product.device=RMX2156L1`
- `ro.product.board=RM6785`
- `ro.board.platform=mt6785`
- `ro.boot.prjname=20682`
- `ro.build.display.id=RMX2156_11_F.19`

The Android device tree `Matrixx-Devices/android_device_realme_salaa` (branch `16.0`) identifies RMX2156 as part of the shared `salaa` / Realme G95 family and references the companion `Matrixx-Devices/android_kernel_realme_salaa` branch `16.0`.

Inspected companion-kernel revision: `bf02d5a` (shallow checkout, branch `16.0`).

The exact F.19 package's `Projectconfig.xml` identifies base/download project `20682`; its product properties identify Narzo 30 project `20741`. The live phone's `ro.boot.prjname=20682` matches the package's base project. The stock F.19 DTBO itself contains three product overlays with `platform_support_project=20682`. Therefore `arch/arm64/boot/dts/mediatek/oplus6785_20682.dts` and its `20682` include tree are the matching board-source family for RMX2156 F.19. The exact product overlays still need to be selected/merged correctly; the three DTBO entries differ in many board properties.

It includes:

- `mediatek/oplus6785/common/oplus6785_20682.dtsi`
- `mediatek/oplus6785/20682/oplus6785_20682_charger.dtsi`
- `mediatek/cust_mt6785_camera_20682.dtsi`
- `mediatek/oplus6785/20682/cust.dtsi`

This is the correct board-data family to analyze for RMX2156; other MT6785 board files must not be substituted without proof.

## Touchscreen evidence

In `oplus6785/common/oplus6785_20682.dtsi`, the `&spi3` node declares:

- `compatible = "novatek,nf_nt36672c"`
- `chip-name = "NT36672C_NF"`
- SPI maximum frequency 15 MHz
- Reset GPIO 2
- Interrupt GPIO 1
- Touch/display geometry 1080 × 2400
- 16 × 36 TX/RX channels
- Project selection 20682

The matching vendor source is:

`drivers/input/touchscreen/oplus_touchscreen/Novatek/NT36672C_noflash/nvt_drivers_nt36672c_noflash.c`

It is an Oplus/MediaTek vendor driver with MTK SPI and Oplus touch-framework dependencies. It is not directly usable as a mainline Linux driver. The source must be reviewed and the necessary protocol, reset, IRQ, power and firmware behaviour ported to an upstream SPI/input driver model. Firmware licensing and whether this is truly a no-flash controller variant must be checked.

## Display evidence and unresolved mismatch

The same common DTSI has legacy boot-framebuffer metadata naming:

`nt35595_fhd_dsi_cmd_truly_nt50358_drv`

It also declares a DSI panel node with:

- `compatible = "truly,td4330,vdo"`
- DSI controller `dsi0`
- panel-enable GPIO 41
- reset GPIO 42
- bias GPIOs 28 and 29

The legacy vendor driver file `drivers/misc/mediatek/lcm/nt35595_fhd_dsi_cmd_truly_nt50358/nt35595_fhd_dsi_cmd_truly_nt50358.c` declares 1080 × 1920 dimensions. Meanwhile the touch node reports 1080 × 2400, and `salaa_defconfig` lists multiple NT36672C FHD+ 60/90 Hz Tianma/JDI/BOE LCM choices rather than this legacy driver.

Therefore the active panel vendor, driver and timing for this exact F.19 handset are **not established** by the source snippets alone. The boot DTB/DTBO, the actual selected LCM name from the exact stock build, and/or stock kernel logs are required before writing a DRM panel driver or a mainline panel node. Do not copy the old 1080 × 1920 init table or assume the DSI `compatible` fully identifies the module.

## Other board references worth following

- `oplus6785/20682/cust.dtsi` describes selected sensor candidates, Goodix fingerprint interrupt GPIO 75, touch supply, and camera-related I2C nodes.
- `oplus6785/20682/oplus6785_20682_charger.dtsi` describes a BQ27541 battery gauge at I2C address 0x55 and an MP2650 charger at 0x5c, along with Oplus-specific charger logic.
- `oplus6785/common/oplus6785_20682.dtsi` contains the board's vendor pinmux and display-power details.

These are leads from the vendor kernel, not ready-to-copy mainline bindings. Each node and its electrical semantics must be mapped to the mainline driver and binding.

## Mainline port implications

Cheip OS requires a mainline Linux kernel and postmarketOS userspace; the vendor 4.14.186 Android kernel is not a Cheip OS target. The MT6785 mainline work at `https://github.com/kalpakprod/mt6785-linux` supplies an SoC-level starting point, but its tested board is Xiaomi `rosemary`, not Realme `salaa`.

The next source-dependent work is:

1. Obtain the exact RMX2156_11_F.19 stock boot image and DTBO, or a complete authorised DTB dump.
2. Verify the selected display module, resolution, refresh rate, DSI mode, panel ID and power sequence.
3. Port NT36672C no-flash SPI touchscreen support to a mainline driver.
4. Map the board's PMIC/regulator, UFS, USB, Wi-Fi/BT, audio, sensors and modem to mainline bindings and drivers.
5. Build and validate a dedicated `salaa` DTS and kernel configuration against the MT6785 mainline tree.

No mainline DTS, kernel patch, image or install method is claimed complete by this note.
