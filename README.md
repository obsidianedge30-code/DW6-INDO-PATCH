# DW6 PS2 Patch Bahasa Indonesia

Repositori ini berisi skrip dan data kerja untuk membuat patch lokalisasi
**Dynasty Warriors 6 PS2 versi USA** ke Bahasa Indonesia.

> Status: **WIP — belum final**. Skrip menulis ke salinan ISO kerja dan tidak
> mengubah ISO asli.

## Status patch

Sudah dikerjakan:

- Menu utama, dialog, ensiklopedi, briefing, dan bio.
- Layar judul: `PRESS START BUTTON` dan pilihan `NEW GAME/LOAD GAME`.
- Label entry grafis 1436, 1444, 1451, 1452, 1453, 1455, 1456, dan 1458.
- Pembuatan salinan ISO, patch entry, pembaruan indeks, dan verifikasi hasil.

Masih terbatas:

- Label persiapan seperti `PREPARATION` belum teridentifikasi.
- Menu `OPTIONS`, `ENCYCLOPEDIA`, `CAMP`, `SELECT STORY`, `SELECT SCENARIO`,
  dan `SELECT CHALLENGE` masih memerlukan penyelesaian.
- Sekitar 2.130 fragmen pendek belum diterjemahkan karena slotnya terlalu kecil
  (nama tokoh/jabatan dan fragmen UI sengaja dibiarkan apa adanya).
- Beberapa layout dan teks perlu dicek visual di PCSX2.

## Status terjemahan

Seluruh 12.633 baris terjemahan sudah divalidasi: **0 baris** yang akan dilewati
`14/14b-patch-massal.ps1`, tidak ada lagi token `R`, `<ESC>xx`, `%s`, atau tag `@NNNN`
yang hilang, dan 4 baris kontaminasi tafsir di ensiklopedia sudah diganti.
Dialog entry `10` (3.072 baris) ditulis ulang karena urutan kalimatnya terbalik.
Rinciannya ada di [`docs/laporan-perbaikan-terjemahan.md`](docs/laporan-perbaikan-terjemahan.md).

Pakai CSV gabungan yang sudah tervalidasi:

```powershell
.\scripts\35-validasi-csv.ps1 -TranslationCsv .\translations\master-id-validated.csv
.\scripts\14b-patch-massal.ps1  -TranslationCsv .\translations\master-id-validated.csv
```

## Persiapan

- Windows dengan PowerShell 5.1 atau lebih baru.
- 7-Zip (`7z.exe`) terpasang.
- ISO game asli versi USA.
- `.NET`/C# support yang dibutuhkan beberapa skrip render dan splice.
- Ruang penyimpanan yang cukup untuk ISO dan direktori `hasil-*`.

Jangan commit ISO, LZP2, BIN, atau hasil ekstraksi. File-file itu sudah
dimasukkan ke `.gitignore`.

## Alur kerja

Urutan utamanya:

1. `scripts/01-daftar-isi-iso.ps1` membuat daftar isi dan ringkasan entri ISO.
2. `scripts/02-ambil-file-kecil.ps1` mengekstrak file kecil yang dibutuhkan.
3. `scripts/03-pindai-linkdata.ps1` memindai struktur `LINKDATA.BIN` dan `LINKDATA.IDX`.
4. `scripts/04-ambil-teks-entri.ps1` dan skrip 05–14 mengekstrak serta menerapkan data teks.
5. `15-*` sampai `34-*` memproses entry grafis, LZP2, TIM2, dan splice ISO.

Contoh menjalankan skrip:

```powershell
PowerShell -ExecutionPolicy Bypass -File .\scripts\27d-edit1435.ps1
```

Skrip yang menerima jalur ISO atau file keluaran dapat dijalankan dengan parameter:

```powershell
PowerShell -ExecutionPolicy Bypass -File .\scripts\02-ambil-file-kecil.ps1 `
  -IsoPath "D:\PROJECT-TRANSLATE\Dynasty Warriors 6 (USA).iso"
```

Gunakan skrip versi `b`, `c`, atau `d` sebagai versi penerus hanya bila versi
dasarnya membentuk urutan pengembangan yang sama. Sebelum menjalankan skrip
akhir, pastikan nama entry dan jalur file input sesuai dengan README atau header
skrip tersebut.

## Skrip penting

| Skrip | Fungsi |
| --- | --- |
| `scripts/01-daftar-isi-iso.ps1` | Daftar isi ISO dan laporan entri perlu diperiksa |
| `scripts/02-ambil-file-kecil.ps1` | Ekstraksi file kecil dari ISO |
| `scripts/03-pindai-linkdata.ps1` | Analisis indeks dan entri LINKDATA |
| `scripts/04-ambil-teks-entri.ps1` | Pemecahan entry menjadi file terpisah |
| `scripts/35-validasi-csv.ps1` | Validasi CSV (token, ASCII, panjang) sebelum patch massal |
| `scripts/14-patch-massal.ps1`, `scripts/14b-patch-massal.ps1` | Patch massal data teks (sekarang melaporkan alasan baris yang dilewati) |
| `scripts/19-decompress-lzp2.ps1` | Dekompresi entry LZP2 |
| `20-*` sampai `29-*` | Splice dan render entry grafis tertentu |
| `scripts/31-decompress-sisa.ps1`, `scripts/33-decompress-1454.ps1` | Dekompresi entry tambahan |
| `scripts/32-render-sisa.ps1`, `scripts/34-render-1454.ps1` | Render data entry tambahan |
| `scripts/27d-edit1435.ps1` | Patch layar judul entry 1435 |
| `scripts/28b-splice-lzp2-1444.ps1` | Patch entry grafis 1444 |

## Isi repositori

- `scripts/*.ps1` — skrip PowerShell ekstraksi, analisis, patch, render, dan splice.
- `translations/` — CSV dan data teks terjemahan per entry.
- `linkdata-idx-benar.csv` — referensi indeks LINKDATA.
- `peta-iso.csv` — pemetaan file hasil ekstraksi ISO.
- `docs/catatan-analisis-awal.md` — catatan format LINKDATA, SLUS, dan hasil analisis.
- `docs/cek-akhir.txt` — daftar pemeriksaan visual di PCSX2.
- `docs/laporan-perbaikan-terjemahan.md` — laporan perbaikan terjemahan (sebelum/sesudah).
- `tools/` — skrip bantu Python (terjemahan ulang, perapian token, validasi) + `overrides.tsv`.
- `CONTRIBUTING.md` — aturan kontribusi, data, dan pemeriksaan sebelum commit.
- `.gitignore` — mengabaikan ISO, biner, arsip, hasil kerja, dan file sampah.

## Struktur format LINKDATA

Temuan format yang digunakan skrip:

- Header indeks: magic `SM4L`.
- Jumlah entri: 1463.
- Ukuran record: 16 byte per entry.
- Field record: `StartSector`, `SectorCount`, `FieldC`, dan reserved.
- Offset data: `StartSector * 2048`.
- Beberapa entry menggunakan kompresi LZP2.

Ketika menerjemahkan teks, pertahankan placeholder seperti `%s`, token nama,
kode kontrol, dan tanda timing bila ditemukan agar format entry tidak rusak.

## Pemeriksaan akhir

Ikuti `docs/cek-akhir.txt` saat mengetes ISO dengan PCSX2. Periksa minimal:

- Layar judul dan pemilihan file.
- Menu utama serta sub-menu.
- Judul stage dan layar briefing.
- Layar hasil, rank, dan Game Over.
- Screenshot untuk teks yang bertumpuk, terpotong, atau salah layout.
