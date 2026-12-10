# SALAA panel / touch variants

These files are copied into the kernel tree by `build.sh` and are the board
description that gets compiled.

The default `mt6785-realme-salaa.dtb` leaves DSI, the panel, SPI3 and the
touchscreen disabled. The fitted NT36672C supplier was not identified on this
handset, and no boot-command-line marker was captured from the running F.19
kernel, so the default DTB does not guess one.

`mt6785-realme-salaa-tianma.dtb`, `-jdi.dtb` and `-boe.dtb` enable only that
supplier's panel. They are experimental and untested. SPI3 and the touchscreen
stay disabled in every DTB: the mainline pinctrl sources do not show whether
SPI3_A or SPI3_B is wired, and the touch VTP regulator is not identified.

Panel pins follow the F.19 DTBO: enable GPIO 41, reset GPIO 42, bias GPIO 28
and GPIO 29. A conflicting note that named VSP GPIO 23, VSN GPIO 202 and reset
GPIO 44 was not used, because it disagrees with the DTBO reset pin.

There is no `/memory` node and the reserved-memory node is empty. The F.19
base FDT's single region does not match the RAM Android reports, and the other
banks were not recovered. Display and storage operation are untested.
