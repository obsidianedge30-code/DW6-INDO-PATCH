# Catatan analisis awal — Dynasty Warriors 6 (USA) PS2

## LINKDATA.IDX terverifikasi
- Header 16 byte: magic `SM4L`, jumlah entri = 1463, total sektor = 160052, reserved 0.
- Per entri 16 byte LE: `StartSector, SectorCount, FieldC, 0`.
- `StartByte = StartSector * 2048`; entri rapat tanpa celah; jumlah SectorCount = 160052 (pas ukuran LINKDATA.BIN).
- FieldC diduga ukuran asli (uncompressed) dalam byte: selalu <= SectorCount*2048.
- Tafsir lama 32-byte/entri SALAH untuk versi PS2 (format itu untuk PC DW7/8).

## SLUS_217.74 (2.941.440 byte) — teks ASCII polos ditemukan
- 0x2ACAF0 dst: pesan memory card / sistem (save-load, slot 1, format, dsb).
- 0x2B0528 dst: tabel nama karakter & generic officer (tetap Inggris, tidak diterjemahkan).
- 0x2B1808 dst: forces (Wei/Wu/Shu Forces), 0x2B19F0 dst: nama stage/battle.
- 0x2B1D28 dst: judul musik BGM (Menu Screen, Character Screen, Encyclopedia, Camp...).
- 0x2B3AB8 dst: label kontrol/aksi (Attack: Weak/Normal/Strong, Musou Attack, True Musou, Defend...).
- 0x2B6000 dst: nama senjata/benda; 0x2B6350 dst: deskripsi efek benda (Max Health increased by 5, dst).
- 0x2B7980 dst: prompt interim save / Player 2 / unlock.
- 0x2BCA70: `PRESS START BUTTON`, `TIME UP`.
- Kalimat panjang (dialogue-like) hanya ~127 di SLUS — dialog cerita/subtitle kemungkinan besar ada di entri LINKDATA.BIN, bukan di SLUS.
- OVL_00.BIN / OVL_01.BIN: tidak ada path LINKDATA/teks menu yang jelas dari strings ASCII.

## Langkah berikut
Pindai semua 1.463 entri LINKDATA.BIN di PC pemilik ISO (skrip 03): header 16 byte pertama,
jumlah string Inggris mentah/dekompresi-zlib per entri, sampel teks. Biner tidak diunggah.

## Hasil pindai LINKDATA (langkah 03)
- zlib pada offset 0/12: 0 berhasil. 22 entri berheader LZP2 (magic 4C5A5032 AE47813F; u32 @8 = ukuran asli; u32 @12 = ukuran kompresi; nilai @12 cocok FieldC pada entri yang diperiksa). Algoritma LZP2 PS2 DW5 (DW5Tools) kemungkinan sama — uji dekompresi terpisah.
- 653 entri >=10 "English-like" mentah, mayoritas positif palsu dari TIM2 (142 entri), model tm3 (212), dll.
- Entri teks asli teridentifikasi dari sampel kalimat:
  - 10: pesan battle, FieldC 223412, strings antara lain "R has been captured by", "%s".
  - 35: dialog cerita (FieldC 144728), 36: dialog (4128).
  - 65-127: file per-stage (nama tempat + dialog/event), header awal sama (0B 00 00 00 5C 00 00 00 ...).
  - 1450: teks sejarah/ensiklopedia (274000), 1459: bio officer (4060), 1460: deskripsi misi/stage (4983), 1461: 75913 belum jelas, 1462: 3857 belum jelas.
- Placeholder penting: `R` (token nama, didahului byte kontrol non-ASCII), `%s`, kode awalan seperti `00`/`41`/`75`, akhiran `@<angka>` pada sebagian dialog (kemungkinan ID/timing voice). Semua harus dipertahankan saat penerjemahan/repack.
