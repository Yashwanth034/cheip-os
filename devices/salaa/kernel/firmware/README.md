# SALAA touchscreen firmware inputs

The three project-20682 NT36672C no-flash files used for local testing are sourced from the `16.0` branch of `Matrixx-Devices/proprietary_vendor_realme_salaa` (source commit `3b061af6d0592be5f3e7d77c00f83b09240c9360`), under `proprietary/odm/firmware/tp/20682/`.

Files: `FW_NT36672C_NF_TIANMA.bin`, `FW_NT36672C_NF_JDI.bin`, and `FW_NT36672C_NF_BOE.bin`. Their format, checksum, boundary marker and partition ranges were validated locally against the ported parser.

These are proprietary firmware blobs. They are not copied into this repository and must not be redistributed. The local postmarketOS build creates a temporary `firmware-realme-salaa` package from a separate vendor-source checkout.
