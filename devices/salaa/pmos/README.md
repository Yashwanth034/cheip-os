# SALAA postmarketOS packaging

The device APKBUILD depends on `linux-postmarketos-mediatek-mt6785-salaa`. The optional local-only `firmware-realme-salaa` package is staged for later touch bring-up but is not installed while the touchscreen node is disabled. The kernel APKBUILD in the isolated pmaports build tree is a binary package recipe that wraps the locally built `Image.gz`, SALAA DTBs, kernel release and built-in module list. No proprietary firmware binary is stored in this repository.

The first image profile is serial-console-only (`ttyS0;921600`, no framebuffer wait, no flash method). It is a packaging/test scaffold, not a validated boot image. A correct DRAM/reserved-memory map and a supported bootloader unlock/boot method are still required before a device boot test.


`./stage-pmaports.sh` stages the device package, local prebuilt kernel package and local-only touch firmware into an existing pmaports checkout after `kernel/build.sh` has produced `kernel/out/`. The proprietary firmware sources are read from the local Matrixx SALAA vendor checkout and are not copied into this repository.
