# Catatan rilis v1.1.0 — Terjemahan tuntas (stage 65–127)

Draf catatan rilis untuk GitHub Releases. Tempel isi bagian "Isi rilis" ke
kolom deskripsi rilis.

---

## Ringkasan

Terjemahan Bahasa Indonesia untuk **Dynasty Warriors 6 (PS2, versi USA)** kini
**lengkap untuk semua teks yang ada di dalam game**.

Sejak `v1.0.0` ada **93 commit** baru. Yang paling besar: seluruh bank pesan
stage (`65`–`127`) selesai diterjemahkan.

| Angka | Nilai |
|---|---|
| Baris terjemahan (unik) | **19.791** |
| Entry berisi teks yang diterjemahkan | **70** |
| Bank pesan stage | **63/63 entry** (7.121 string) |
| Pelanggaran validasi (token/panjang/ASCII) | **0** |
| md5 `master-id-validated.csv` | `e88f2eecaf7ba62d68092faa79a519f7` |

## Yang baru sejak v1.0.0

- **Bank pesan stage `65`–`127` selesai 63/63** — 7.121 string: label peta,
  nama markas/gerbang/pos, pengumuman pertempuran, kondisi kemenangan, dan
  briefing taktis.
- **Panduan pasang** [`docs/CARA-PASANG.md`](../docs/CARA-PASANG.md) — ditulis
  dengan bahasa sederhana: 5 langkah untuk pemain, 9 langkah untuk membuat
  sendiri dari repo, tabel "kalau muncul tulisan ini, lakukan itu", kamus mini.
- **Alat baru**:
  - `tools/render-entry.py` — buka entry LINKDATA (LZP2/TIM2) jadi PNG tanpa
    PowerShell (dipakai memverifikasi entry `1462`).
  - `tools/laporan-slot.py` — daftar baris yang panjangnya mepet per entry.
- **Validator diperbaiki** — baris tidak lagi dihitung dua kali antar-CSV;
  peringatan `warn_slotlen` diganti metrik yang benar (`slot-nominal` dan
  `mepet tanpa sisa`).
- **Entry `1462` diverifikasi**: bukan LZP2, `TIM2: 0`, 0 string ASCII →
  data non-teks, tidak ada teks yang terlewat.

## Isi rilis

Lampirkan berkas berikut sebagai *Release assets*:

| Berkas | Isi |
|---|---|
| `master-id-validated.csv` | Semua terjemahan entry numerik (19.349 baris) — dipakai `14/14b-patch-massal.ps1` |
| `master-slus-id-validated.csv` | Terjemahan menu sistem `SLUS` (442 baris) |

**Tidak dilampirkan:** file ISO game, `LINKDATA.BIN`, `SLUS_217.74`, atau biner
hasil ekstraksi. Repo ini hanya berisi skrip + data terjemahan; kamu harus punya
ISO original sendiri.

## Cara pakai singkat

Punya `DW6-ID.iso`? Buka PCSX2 → ISO Selector → pilih file → Boot ISO.

Belum punya? Ikuti 9 langkah di
[`docs/CARA-PASANG.md`](../docs/CARA-PASANG.md):

```powershell
7z x .\dw6-usa.iso -ohasil-03 LINKDATA.BIN LINKDATA.IDX
powershell -ExecutionPolicy Bypass -File .\scripts\04-ambil-teks-entri.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\35-validasi-csv.ps1 -TranslationCsv .\translations\master-id-validated.csv
Copy-Item .\dw6-usa.iso .\DW6-ID.iso
powershell -ExecutionPolicy Bypass -File .\scripts\14b-patch-massal.ps1 -TranslationCsv .\translations\master-id-validated.csv -IsoPath .\DW6-ID.iso
```

## Yang belum ikut otomatis

- Menu sistem (`SLUS_217.74`) dan beberapa label menu berupa gambar — berkas
  tambalannya dibuat di luar repo. Game tetap jalan normal; bagian itu bisa
  masih Inggris kalau kamu hanya menjalankan langkah teks di atas.
- Cek visual di PCSX2 masih berjalan (`docs/cek-akhir.txt`). Laporkan layar yang
  tumpang tindih/terpotong lewat Issues.

## Syarat

- Dynasty Warriors 6 **PS2 versi USA** (`SLUS_217.74`).
- Windows + PowerShell 5.1 + 7-Zip (untuk membuat patch sendiri).
- PCSX2 (emu) atau PS2 asli dengan OPL/DVD (untuk bermain).

## Ucapan

Terjemahan ini hasil kerja bertahap: 29 batch entry stage, audit berlapis, dan
validasi otomatis di setiap commit. Kalau menemukan kalimat yang aneh, kirim
perbaikan lewat `tools/overrides.tsv` atau buka Issue.
