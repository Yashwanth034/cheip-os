# MT6785 C-PHY mainline port design — RMX2156

This note captures the exact MediaTek vendor implementation and maps it to the current mainline MT6785 PHY/DRM architecture. It is a development specification for the next kernel patch, not a claim that C-PHY is already implemented.

## Confirmed panel link type and rate

The three vendor NT36672C 1080×2400 panel variants in the RMX2156 product kernel all set:

- `IsCphy = 1`
- `LANE_NUM = LCM_THREE_LANE`
- RGB888 (24 bits per pixel)
- sync-pulse video mode
- 1080×2400 active area

Their common porch values:
- HSA 20, HBP 22, HFP 256
- VSA 10, VBP 10
- 60 Hz HFP/vertical values are chosen so the pixel clock remains about 307 MHz.
- 90 Hz VFP 54
- 45 Hz low-power VFP 2500
- PLL_CLOCK 538 MHz (vendor code uses data rate = PLL_CLOCK × 2 when data_rate is unset).

Rate cross-check:

```
Htotal = 1080 + 20 + 22 + 256 = 1378
Vtotal_90 = 2400 + 10 + 10 + 54 = 2474
Pclk_90 = 1378 × 2474 × 90 = 306,825,480 Hz
C-PHY symbols/trio = Pclk × 24 × 7 / (16 × 3)
```

Using the exact mode totals:
- 90 Hz: Pclk 306,825,480 Hz; symbol rate is 1,073,889,180 symbols/s per trio.
- 60 Hz: Pclk 306,825,480 Hz; symbol rate is 1,073,889,180 symbols/s per trio.
- 45 Hz: Pclk 305,089,200 Hz; symbol rate is 1,067,812,200 symbols/s per trio.
- Vendor target from PLL_CLOCK=538 MHz is 1,076,000,000 symbols/s per trio. The difference is small but must be reconciled against the vendor driver's full DSI clock calculation and exact panel timing before enabling the PHY.

For 60 Hz (VFP 1291) and 45 Hz low-power (VFP 2500), the vertical total is expanded so the pixel clock and C-PHY link clock remain approximately constant. Do not calculate the PHY clock from nominal refresh alone; use the actual horizontal/vertical totals and mode clock.

The generic C-PHY formula from the proposed Linux PHY API is:
`symbol_rate_per_trio = pixel_clock × bits_per_pixel × 7 / (16 × number_of_trios)`.
This matches the 16-bits-per-7-symbols encoding and the vendor link-rate target. See the upstream generic C-PHY API patch series linked below.

## Exact vendor implementation

Source revision:
`Matrixx-Devices/android_kernel_realme_salaa`, branch `16.0`, commit `bf02d5a`.

Primary files:
- `drivers/misc/mediatek/video/mt6785/dispsys/ddp_dsi.c`
- `drivers/misc/mediatek/video/mt6785/dispsys/ddp_reg_dsi.h`
- `drivers/misc/mediatek/video/mt6785/dispsys/ddp_reg_mipi.h`
- LCM drivers: `drivers/misc/mediatek/lcm/nt36672c_fhdp_dsi_vdo_{tianma,jdi,boe}_zal1852/`

### PHY-provider responsibilities

Vendor `DSI_CPHY_clk_setting()`:
- Selects the C-PHY branch when `IsCphy` is true.
- Computes per-trio `data_Rate` from explicit `data_rate` or `PLL_CLOCK × 2`.
- Writes MT6785 MIPI-TX voltage selection at offset `0x0010` (value `0x4444236A`).
- Programs lane/trio pad maps at `PHY_SEL0..3` offsets `0x0040..0x004C`.
- Default pad-map values: `0x65432101`, `0x24210987`, `0x68543102`, `0x00000007`.
- Initializes PLL background/analog power with `PLL_CON4=0x00FF12E0`, `LANE_CON=0x3FFF0088`, then `LANE_CON=0x3FFF00C8`.
- Powers the PLL SDM using `PLL_PWR` bits 0/1.
- Calculates the PLL PCW against the 26 MHz reference clock, chooses post-divider by symbol-rate range, writes `PLL_CON0`, sets `PLL_CON1.POSDIV`, then enables `PLL_EN`.
- C-PHY supported vendor data-rate range is 125 MHz to 2.5 GHz; this is the PHY PLL range, not a safe panel-specific mode limit.

The vendor C-PHY clock-off sequence:
- Clear PLL enable.
- Assert SDM isolation.
- Power down SDM.
- Lower LANE_CON through `0x3FFF0080` then `0x3FFF0000`.

The common provider function also handles pad bias, per-pad calibration data and clock-mode control. The mainline MT8183 provider currently sets up D-PHY signal controls only; it does not program the C-PHY enable/lane mapping path even though some CPHY-named register bit definitions exist.

### DSI-host responsibilities

Vendor `DSI_TXRX_Control()`:
- Programs the DSI host data-lane mask for three active trios.
- Disables EoT for C-PHY mode.
- Uses a C-PHY-specific pad/trio map across `MIPITX_PHY_SEL0..3`.
- Sets the C-PHY clock/data high-speed path after pad assignment.

Vendor `DSI_CPHY_TIMCONFIG()`:
- Computes timing cycles from the vendor link clock.
- Programs the four `DSI_PHY_TIMECON0..3` timing registers.
- Writes `DSI_CPHY_CON0 = 0x012c0003` to enable the DSI host's C-PHY mode and configure its start/settle sequence.
- The C-PHY control registers reside in the DSI host window:
  - `DSI_CPHY_CON0` at 0x120
  - `DSI_CPHY_CON1` at 0x124
  - debug registers at 0x128 and 0x12C

The vendor `DSI_PHY_TIMCONFIG()` dispatcher selects C-PHY or D-PHY timing from the `IsCphy` panel parameter.

## Mainline gap measured in the current MT6785 7.3.4 source

Current mainline source checked in `source/mt6785-mainline-linux`:
- `include/linux/phy/phy.h` defines `PHY_MODE_MIPI_DPHY`, but no `PHY_MODE_MIPI_CPHY`.
- `union phy_configure_opts` contains `mipi_dphy`, but no `mipi_cphy` option.
- `drivers/phy/mediatek/phy-mtk-mipi-dsi.c` creates a simple PHY and uses a clock provider for data rate; there is no `set_mode` or `configure` hook.
- `drivers/phy/mediatek/phy-mtk-mipi-dsi-mt8183.c` programs the D-PHY PLL/pads. It does not set the C-PHY enable bits or trio mapping.
- MT6785's base DTS currently names the PHY `mediatek,mt8183-mipi-tx`; this is the available D-PHY implementation, not proof that the C-PHY path is wired.
- `drivers/gpu/drm/mediatek/mtk_dsi.c` computes data rate as `pixel_clock × bpp / lanes`, assumes at most four D-PHY lanes in `DSI_TXRX_CTRL`, configures D-PHY timings only, and has no C-PHY control write.
- The mainline DSI device structure exposes `lanes` and mode flags but no PHY-type / trio-mode property.
- The DSI binding only advertises `phy-names: dphy`.

## Kernel implementation sequence

The work has to be split across the generic PHY API, MediaTek PHY provider and MediaTek DSI host:

1. **Generic PHY API**
   - Add `PHY_MODE_MIPI_CPHY`.
   - Add a C-PHY configuration struct carrying symbol rate per trio and trio count; timing fields should follow the agreed upstream API design.
   - Add/validate config helpers only after selecting an upstream proposal version to avoid introducing an incompatible local API.

2. **MT6785 MIPI-TX PHY provider**
   - Add a C-PHY mode path that rejects unsupported modes/rates.
   - Port the voltage, background/PLL startup, PCW/post-divider, pad map, trio enable and calibration sequence from vendor code using `readl/writel`, regulator/clock APIs and proper delays.
   - Keep D-PHY behaviour unchanged.
   - Provide a correct shutdown sequence and serialize shared PHY/PLL state.

3. **MediaTek DRM DSI host**
   - Represent C-PHY separately from D-PHY; do not equate three trios to three ordinary data lanes.
   - Calculate per-trio symbol rate using the 16/7 encoding formula.
   - Configure the PHY for C-PHY mode and three trios.
   - Program the DSI C-PHY host control register at 0x120 with named masks/fields rather than an undocumented magic value.
   - Rework lane mask, EoT, clock-mode, reset and command/video timing paths so they match the vendor C-PHY sequence.
   - Preserve all existing D-PHY users.

4. **DT schema and panel**
   - Define a binding-compatible way for the DSI endpoint to select C-PHY and trio count.
   - Add a DRM panel driver only after the correct F.19 supplier variant (Tianma/JDI/BOE) is identified.
   - Validate panel command sequences and link timings against exact stock F.19 data.

5. **Test**
   - Build the kernel and DTB.
   - Validate rate/timing calculations with unit tests or KUnit.
   - Keep DSI/panel disabled until a C-PHY-capable provider and host are both present.
   - First real device boot must be through an explicitly approved reversible test route; do not flash or unlock as part of this source-only work.

## Upstream API reference state

The current mainline tree snapshot does not yet contain a generic C-PHY API. The Linux PHY mailing list has C-PHY API proposals dated 16–17 October 2026; the 17 October series introduces `PHY_MODE_MIPI_CPHY`, `struct phy_configure_opts_mipi_cphy`, default-config helpers and C-PHY timing validation. It states no existing consumer/provider had selected the mode at that point. The port should align with the reviewed/merged upstream interface once its current status is confirmed, rather than invent an incompatible project-local API.

References:
- [Generic C-PHY API patch series, 17 October 2026](https://lkml.iu.edu/2610.2/02989.html)
- [Generic C-PHY API patch 1/3, 17 October 2026](https://lkml.rescloud.iu.edu/2610.2/02990.html)
- [Independent PHY/media C-PHY RFC series, 17 October 2026](https://lkml.rescloud.iu.edu/hypermail/linux/kernel/2610.2/03673.html)

No C-PHY driver or host patch is claimed complete by this note. This file identifies the exact remaining implementation work and the hardware register source.
