# RMX2156 display and touch source analysis

This note records the matching Realme SALAA vendor implementation. It is a porting source, not a mainline implementation and not a claim that Cheip OS already works.

## Matching product configuration

The inspected companion vendor-kernel branch is `Matrixx-Devices/android_kernel_realme_salaa`, branch `16.0`, revision `bf02d5a`.

Its `arch/arm64/configs/salaa_defconfig` selects:

```
CONFIG_CUSTOM_KERNEL_LCM="oppo20730_samsung_ams643xy04_dsi_cmd nt36672c_fhdp_dsi_vdo_tianma_zal1852 nt36672c_fhdp_dsi_vdo_jdi_zal1852 nt36672c_fhdp_dsi_vdo_boe_zal1852"
CONFIG_LCM_WIDTH="1080"
CONFIG_LCM_HEIGHT="2400"
CONFIG_TOUCHPANEL_NOVA_NT36672C_NOFLASH=y
CONFIG_TOUCHPANEL_MTK_PLATFORM=y
CONFIG_SPI_MT65XX=y
```

This proves the product kernel includes three separate 1080×2400 panel supplier variants, plus a separate Samsung panel module for the product-family variant. It does not identify which supplier is physically fitted in a specific handset.

## Tianma / JDI / BOE panel parameters

The three vendor LCM drivers are:

- `drivers/misc/mediatek/lcm/nt36672c_fhdp_dsi_vdo_tianma_zal1852/`
- `drivers/misc/mediatek/lcm/nt36672c_fhdp_dsi_vdo_jdi_zal1852/`
- `drivers/misc/mediatek/lcm/nt36672c_fhdp_dsi_vdo_boe_zal1852/`

Common values found in all three:

| Parameter | Vendor setting |
|---|---:|
| Resolution | 1080 × 2400 |
| DSI mode | Sync-pulse video |
| DSI electrical mode | C-PHY |
| Lane count | 3 |
| Pixel format | RGB888 |
| Vertical sync / back porch | 10 / 10 |
| Vertical front porch at 60 Hz | 1291 |
| Vertical front porch at 90 Hz | 54 |
| Horizontal sync / back porch / front porch | 20 / 22 / 256 |
| PLL clock | 538 MHz |
| Default refresh | 60 Hz |
| High refresh | 90 Hz |
| Low-power refresh mode | 45 Hz |

The vendor driver also has variant-specific panel command tables, backlight calibration and round-corner data. The three supplier variants must not be collapsed into one init sequence without validating the installed module.

## Touchscreen: NT36672C no-flash over SPI

The board DTS and matching driver use:

- `compatible = "novatek,nf_nt36672c"`
- `chip-name = "NT36672C_NF"`
- SPI bus `spi3`
- Reset GPIO 2
- Interrupt GPIO 1, falling edge
- Touch/display geometry 1080 × 2400
- 16 TX × 36 RX channels
- Up to 10 contacts

Vendor driver location:

`drivers/input/touchscreen/oplus_touchscreen/Novatek/NT36672C_noflash/`

The driver is coupled to the Oplus touch framework and MediaTek SPI interface. The existing mainline `novatek-nvt-ts.c` driver in the MT6785 tree is an I²C driver for a different Novatek protocol; it cannot be repurposed by only changing its compatible string. A proper mainline SPI/input driver needs to port the packet framing, page/address selection, reset state, IRQ handling, touch event decoding, and any firmware loading/validation sequence from the vendor driver.

The vendor Kconfig/Makefile uses `CONFIG_TOUCHPANEL_NOVA_NT36672C_NOFLASH` and directly builds the Oplus-specific object. Its firmware/license and the no-flash controller behaviour must be reviewed before redistribution.

## DTBO prebuilt caveat

The Matrixx Android device tree includes `prebuilts/dtbo` with three overlays. The overlays expose:

- a Truly TD4330 DSI panel node (`truly,td4330,vdo`);
- the Novatek NT36672C SPI touch node;
- 1080 × 2400 touch geometry;
- project/product-family GPIO and regulator fragments.

The first two overlay records carry the legacy boot LCM tag `nt35595_fhd_dsi_cmd_truly_nt50358_drv`; the third record carries `oplus20730_samsung_ams643xy04_lcm_drv`. This does **not** line up directly with the `salaa_defconfig` LCM selection list, which contains the Tianma/JDI/BOE NT36672C FHD+ drivers and a separate 20730 Samsung driver. The DTBO prebuilt's exact firmware provenance is not yet proven to be the handset's stock F.19 DTBO.

Therefore the prebuilt overlay is a useful hardware map, but not yet the definitive panel selector for this exact unit. The exact F.19 stock boot image/DTBO and/or boot log must be decoded to establish the selected supplier variant and actual panel init sequence.

## Live handset display observations

Read-only Android service output collected from this exact handset on 2026-12-09:

- Internal display logical/physical frame: 1080 × 2400.
- Active Android display mode: 90 Hz.
- Advertised modes: 60 Hz, 90 Hz and 45 Hz.
- Default display mode: 60 Hz.
- Product project reported by Oplus runtime services: 20741.
- ODM calibration files present: `tianma_nt36672c_tianma_eyeprotect_data.xml`, `jdi_nt_nt36672c_dsjm_eyeprotect_data.xml`, and BOE-related panel calibration XML.

The Android display service verifies the resolution and refresh-rate envelope, but does not expose the physical panel supplier in `dumpsys display`. The panel HAL's `/sys/kernel/oplus_display/panel_id` and `panel_serial_number` nodes exist, but the shell user is denied access. No root escalation or permission change was attempted.

The presence of all three supplier calibration files means their existence alone cannot identify which panel is installed. The exact F.19 stock DTB/DTBO and/or a privileged panel-ID read is still needed to select a single mainline panel command table.

## Mainline C-PHY transport blocker

The vendor LCM source explicitly sets `params->dsi.IsCphy = 1` in each of the three RMX2156 1080×2400 NT36672C supplier drivers. It also selects `LCM_THREE_LANE`; these are three C-PHY trios, not three D-PHY data lanes.

The inspected MT6785 Linux 7.3.4 tree does not currently provide a complete C-PHY DSI path:

- `include/linux/phy/phy.h` has `PHY_MODE_MIPI_DPHY`, but no `PHY_MODE_MIPI_CPHY`.
- `include/linux/phy/phy-mipi-dphy.h` defines D-PHY configuration only; there is no C-PHY configure structure.
- `drivers/gpu/drm/mediatek/mtk_dsi.c` uses DSI lane-count semantics up to four lanes and does not configure C-PHY trio mode.
- `drivers/phy/mediatek/phy-mtk-mipi-dsi.c` registers the MIPI TX provider with D-PHY operations; its match table has no C-PHY-specific mode.
- `drivers/phy/mediatek/phy-mtk-mipi-dsi-mt8183.c` defines C-PHY-related register bit names but the current code does not select or program C-PHY mode.
- The in-tree MediaTek MIPI CSI RX PHY has C-PHY receiver support, but that is a camera receiver and does not implement the display transmitter path.

This blocks the panel even after its supplier and init table are known. A mainline port needs coordinated changes to the generic PHY mode/configuration API, MediaTek MIPI-TX PHY programming and MediaTek DSI host timing/packet/lane logic, plus binding updates and validation. Simply adding a panel node, changing `compatible`, or reusing the current four-lane D-PHY configuration cannot drive this C-PHY panel safely.

The Android 4.14 vendor stack uses `IsCphy` inside its proprietary MediaTek LCM/DSI path. Its source is a reference for the hardware sequence and register programming, not directly reusable code without adapting it to the mainline PHY/DRM APIs and checking licensing.

## Mainline implementation plan

1. Keep the supplier variants separate until the exact handset's active display is established.
2. Port the selected panel's command sequence and power/reset ordering into a DRM panel driver using the generic MIPI-DSI panel API.
3. Add a dedicated SPI Novatek NT36672C no-flash driver using the Linux SPI, GPIO, regulator, IRQ and multitouch input APIs.
4. Bind the touch controller to the exact interrupt polarity and reset/power sequencing from the verified board DT.
5. Build and schema-check the DTB; do not test a panel sequence that assumes the wrong supplier or voltage rails.

No panel driver, touchscreen driver, kernel patch or new RMX2156 DTS has been added on the strength of this source note alone.
