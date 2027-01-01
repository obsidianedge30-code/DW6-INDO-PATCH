# DW6 PS2 Patch Bahasa Indonesia

Repositori ini berisi skrip dan data kerja untuk membuat patch lokalisasi
**Dynasty Warriors 6 PS2 versi USA** ke Bahasa Indonesia.

> Status: **WIP — belum final**. Skrip menulis ke salinan ISO kerja dan tidak
> mengubah ISO asli.

**Rilis terbaru: [`v1.1.0`](https://github.com/obsidianedge30-code/DW6-INDO-PATCH/releases/tag/v1.1.0)**
— terjemahan tuntas (stage `65`–`127` selesai). Unduh `master-id-validated.csv`
di halaman rilis kalau hanya butuh data terjemahannya.

**Baru di sini? Baca dulu → [`docs/CARA-PASANG.md`](docs/CARA-PASANG.md)**
Panduan pasang ditulis dengan **bahasa sederhana** (kalimat pendek, tanpa istilah
rumit): cara memakai ISO yang sudah dipatch, atau membuatnya sendiri dari repo,
plus tabel "kalau muncul tulisan ini, lakukan itu".

## Status patch

Sudah dikerjakan (per commit terakhir):

- Menu sistem (`SLUS`): simpan/muat, opsi, layar hasil, kunci MobileJOY — 100% Indonesia.
- Dialog cerita (`35`), dialog pertempuran (`10`), ensiklopedi (`1450`),
  briefing (`1461`), bio (`36`, `1459`), event Chibi (`81`).
- Ejaan/label entry grafis 1435, 1436, 1444, 1451, 1452, 1453, 1455, 1456, 1458.
- Seluruh bank pesan stage `65`–`127` (63 entry, 7.121 string) — tuntas.
- Pembuatan salinan ISO, patch entry, pembaruan indeks, dan verifikasi hasil.

Catatan yang sudah ditutup (disimpan sebagai jejak audit):

- **Entri `65`–`127`** (bank pesan per stage: label peta, objektif, pengumuman,
  briefing taktis): **SELESAI 63/63** — 7.121 string, entry `65`–`127`.
- **Entri `1462`** (3.857 byte) — **sudah diverifikasi 2025 lewat render**, hasilnya:
  bukan LZP2, `TIM2: 0` (tidak ada gambar), dan 0 string ASCII ≥ 6 karakter.
  Jadi isinya data non-teks (tabel/padding), **tidak ada teks yang terlewat**.
  Alat render: `tools/render-entry.py` (port Python dari skrip `31`/`32`, tanpa
  PowerShell/`System.Drawing`). Jalankan di folder berisi
  `LINKDATA.BIN`+`LINKDATA.IDX` hasil ekstrak ISO:

  ```bash
  python tools/render-entry.py --entry 1462 --out hasil-22
  # kalau sudah punya hasil-19/entry_1462_dec.bin:
  python tools/render-entry.py --from-file hasil-19/entry_1462_dec.bin --out hasil-22
  ```

  Hasil: `entry_1462_dec.bin`, `e1462-II.png` per sprite TIM2,
  `entry_1462_sheet.png`, dan `laporan.txt`.
- **Slot sudah diaudit**: angka lama "440 peringatan slot-sempit" ternyata dobel
  hitung (master + CSV per-entry). Hasil audit: **220** baris `slot-nominal`
  (semuanya entry `10`, dan string Inggris aslinya *juga* lebih panjang daripada
  `SlotLen` → angka itu bukan batas nyata, jadi bukan risiko) dan **2.080** baris
  *mepet tanpa sisa* (muat sempurna, hanya tidak bisa ditambah karakter).
  Rincian per entry: `docs/laporan-slot-sempit.md`
  (`python tools/laporan-slot.py --out docs/laporan-slot-sempit.md`).

Sisa pekerjaan (opsional, tidak menghalangi bermain):

- **Cek visual di PCSX2** (`docs/cek-akhir.txt`) — laporkan layar yang tumpang
  tindih/terpotong.
- **Bagian yang butuh berkas di luar repo**: menu `SLUS_217.74` dan label menu
  berupa gambar. Rinciannya di
  [`docs/CARA-PASANG.md` bagian 5](docs/CARA-PASANG.md#5-bagian-yang-mungkin-masih-inggris).

## Status terjemahan

Seluruh 19.791 baris terjemahan sudah divalidasi: **0 baris** yang akan dilewati
`14/14b-patch-massal.ps1`, tidak ada lagi token `R`, `<ESC>xx`, `%s`, atau tag `@NNNN`
yang hilang, dan 4 baris kontaminasi tafsir di ensiklopedia sudah diganti.
Dialog entry `10` (3.072 baris) ditulis ulang karena urutan kalimatnya terbalik.
Rinciannya ada di [`docs/laporan-perbaikan-terjemahan.md`](docs/laporan-perbaikan-terjemahan.md).

Pakai CSV gabungan yang sudah tervalidasi:

```powershell
.\scripts\35-validasi-csv.ps1 -TranslationCsv .\translations\master-id-validated.csv
.\scripts\14b-patch-massal.ps1  -TranslationCsv .\translations\master-id-validated.csv
```

## Persiapan (ringkas)

Panduan lengkap + perintah siap tempel ada di
[`docs/CARA-PASANG.md`](docs/CARA-PASANG.md). Ringkasnya:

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
- `translations/` — CSV terjemahan per entry + payload biner untuk splice (lihat `translations/README.md`).
- `linkdata-idx-benar.csv` — referensi indeks LINKDATA.
- `peta-iso.csv` — pemetaan file hasil ekstraksi ISO.
- `docs/CARA-PASANG.md` — **panduan memasang/membangun ISO patch** (jalur pemain & jalur build, error umum).
- `docs/catatan-analisis-awal.md` — catatan format LINKDATA, SLUS, dan hasil analisis.
- `docs/cek-akhir.txt` — daftar pemeriksaan visual di PCSX2.
- `docs/laporan-perbaikan-terjemahan.md` — laporan perbaikan terjemahan (sebelum/sesudah), 22 lapis pemeriksaan.
- `docs/status-terkini.md` — snapshot angka audit terkini + cara memverifikasi sendiri.
- `docs/laporan-slot-sempit.md` — daftar baris "mepet" per entry (hasil `tools/laporan-slot.py`).
- `docs/audit-final.md` — hasil audit akhir: apa yang diperiksa, diperbaiki, dan yang sengaja dibiarkan.
- `tools/README.md` — penjelasan tiap skrip bantu dan aturan menambah override.
- `tools/` — skrip bantu Python (`perbaiki-terjemahan.py`, `validasi-terjemahan.py`, `cek-overrides.py`, `laporan-slot.py`, `render-entry.py`) + `overrides.tsv`.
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
