# RMX2156 F.19 firmware metadata extracted from the package

The RMX2156 F.19 firmware package linked by the firmware catalogue was inspected with HTTP byte-range reads. Only the outer ZIP's small `build.prop` member was retrieved; the multi-gigabyte OFP payload was **not** downloaded or extracted.

Package:
- Model / build: `RMX2156export_11_F.19_2024081312140103`
- Outer ZIP URL: `https://dfs-serverauto-in.allawnofs.com/dfs/24/10/31/1986d230956c4c5c87232cbae35b453d.zip`
- HTTP size: 8,906,072,611 bytes
- Outer ZIP ETag: `359787B4486E29BAB73099B41B29227A-2832`
- Outer ZIP contains five entries; the OFP firmware payload is one entry.
- Outer `build.prop` member decompressed and CRC-checked successfully (19,011 bytes).

Important exact firmware properties:
- `ro.separate.soft=20741`
- `ro.oplus.image.my_product.type=20741`
- `ro.oplus.version.my_product=20741.1.1.2024041517171024769704.8c1baa9b`
- `ro.oplus.version.base=20682.2.4.2024040112144924504550.0f0ce11d`
- `ro.oplus.image.base.version=20682.2.4.2024040112144924504550.0f0ce11d`
- `ro.product.device=RMX2156L1`
- `ro.product.model=RMX2156`
- `ro.product.board=RM6785`
- `ro.mediatek.platform=MT6785`
- `ro.vendor.oplus.market.name=realme narzo 30`
- `ro.build.display.id=RMX2156_11_F.19`
- `ro.build.version.incremental=Q.174ebd4_fa4d`
- Security patch: `2024-04-05`
- The product image date in the metadata is 2024-04-15.

The phone's live `ro.boot.prjname=20682` therefore does not contradict product project 20741. The firmware identifies 20682 as its base project and 20741 as its Narzo 30 product project. The 20682 shared-board DTS is relevant, but product-level overlay and exact DTB/DTBO validation are still required.

Panel-related product properties:
- The product build contains BOE, Tianma and JDI brightness calibration tables.
- `ro.oplus.display.brightness.panel_num=2`.
- This indicates panel variants are supported by the product software; it does **not** identify which module is physically fitted in this handset.
- The actual boot DTB/DTBO and selected vendor panel driver are still required to identify the active module and safe Linux panel timings.

Extraction integrity:
- The ZIP central directory and ZIP64 EOCD were parsed from byte ranges.
- The small outer `build.prop` member was raw-DEFLATE decompressed.
- Uncompressed length and CRC32 matched the ZIP directory.
- No partition image was extracted, no firmware was flashed, and no data was written to the phone.
