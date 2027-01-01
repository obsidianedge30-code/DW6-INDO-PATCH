# Cara pasang / cara membuat ISO patch

Panduan langkah-demi-langkah. Ada dua jalur:

- **A. Pakai ISO yang sudah dipatch** — kalau kamu menerima `DW6-ID.iso` dari
  orang lain (atau rilis). Ini jalur pemain.
- **B. Bangun sendiri dari repo ini** — butuh ISO asli versi USA. Ini jalur yang
  benar-benar bisa diulang dari isi repo.

> Repo ini **tidak** membagikan ISO, `LINKDATA.BIN`, `SLUS_217.74`, atau data
> game apa pun (semua masuk `.gitignore`). Kamu wajib punya ISO original sendiri.

---

## 0. Yang harus ada dulu

| Kebutuhan | Keterangan |
|---|---|
| Windows 10/11 | Skrip patch berbasis PowerShell 5.1 + `System.Drawing` (tidak jalan di Linux/WSL) |
| PowerShell 5.1 | Bawaan Windows. Cek: `$PSVersionTable.PSVersion` |
| 7-Zip | Perintah `7z` harus bisa dipanggil. Cek: `7z` (munculkan bantuan) |
| ISO **Dynasty Warriors 6 (USA)** | Harus versi USA (`SLUS_217.74`). Versi PAL/Jepang tidak didukung |
| Ruang disk | ± 2× ukuran ISO (ISO asli + `DW6-ID.iso` + folder `hasil-*`) |
| Repo ini | Clone git **atau** unduh ZIP dari GitHub, lalu ekstrak |

Clone repo:

```powershell
cd D:\
git clone https://github.com/obsidianedge30-code/DW6-INDO-PATCH.git PROJECT-TRANSLATE
cd D:\PROJECT-TRANSLATE
```

Kalau tidak punya git: klik **Code → Download ZIP** di GitHub, ekstrak ke
`D:\PROJECT-TRANSLATE`.

Letakkan ISO di folder repo dan beri nama sederhana, mis.:

```
D:\PROJECT-TRANSLATE\dw6-usa.iso
```

---

## A. Jalur pemain — memakai ISO yang sudah dipatch

1. Simpan `DW6-ID.iso` di folder mana pun.
2. **PCSX2** (paling mudah): `CDVD → ISO Selector → Browse`, pilih `DW6-ID.iso`,
   lalu `System → Boot ISO`. Tidak perlu setting tambahan.
3. **OPL (PS2 asli)**: salin ISO ke USB/HDD lewat `USBUtil`/`OPL Manager`,
   mode **DVD**, lalu jalankan dari menu OPL. Jangan ganti nama file setelah
   diinstal.
4. **Bakar ke DVD** (opsional): butuh DVD±R dan imgburn; boot seperti game biasa.

Catatan: patch ini **tidak** mengubah struktur ISO — hanya isi teks di dalam
`LINKDATA.BIN` dan (kalau ikut dipatch) `SLUS_217.74`, jadi ISO tetap bisa
di-boot seperti game asli.

---

## B. Jalur membangun sendiri dari repo

Semua perintah dijalankan di PowerShell, dari `D:\PROJECT-TRANSLATE`.
Jalankan bertahap; jangan lanjut kalau satu langkah error.

### B1. Ekstrak `LINKDATA.BIN` + `LINKDATA.IDX` dari ISO

Skrip repo **tidak** mengekstrak dua berkas besar ini (sengaja: ukurannya
ratusan MB), jadi lakukan manual dengan 7-Zip:

```powershell
New-Item -ItemType Directory -Force hasil-03 | Out-Null
7z x .\dw6-usa.iso -ohasil-03 LINKDATA.BIN LINKDATA.IDX
Get-ChildItem hasil-03 | Select-Object Name,Length
```

Hasil yang benar: `LINKDATA.BIN` (± 300 MB, boleh beda tergantung rilis) dan
`LINKDATA.IDX` (± 23 KB). Kalau `LINKDATA.IDX` kosong/tidak ada, ISO-nya salah.

### B2. Cek struktur indeks (opsional, cepat)

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\03-pindai-linkdata.ps1
```

Harus melaporkan header `SM4L` dengan 1.463 entri. Kalau bukan `SM4L`, berhenti —
ISO-mu bukan versi yang didukung.

### B3. Pecah teks per entry

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\04-ambil-teks-entri.ps1
```

Menghasilkan `hasil-04\entri\entry_XXXX.bin` (dipakai patcher) dan
`teks-entri.txt` (untuk dibaca manusia).

### B4. Validasi CSV terjemahan SEBELUM patch

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\35-validasi-csv.ps1 `
  -TranslationCsv .\translations\master-id-validated.csv
```

Target: **0 baris bermasalah**. Kalau ada yang dilaporkan, jangan lanjut —
baris itu akan dilewati patcher dan teksnya tetap Inggris.

### B5. Siapkan salinan kerja ISO

```powershell
Copy-Item .\dw6-usa.iso .\DW6-ID.iso
```

Skrip patcher menulis ke `DW6-ID.iso`; **ISO asli tidak pernah disentuh**.

### B6. Patch massal semua teks + sambung ke ISO

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\14b-patch-massal.ps1 `
  -TranslationCsv .\translations\master-id-validated.csv `
  -IsoPath .\DW6-ID.iso
```

Skrip ini membaca `hasil-04\entri\entry_NNNN.bin`, menulis hasil ke
`hasil-batch\entry_NNNN_id.bin`, lalu menimpa entry itu di dalam `DW6-ID.iso`
pada extent ISO9660-nya (ukuran tidak berubah, jadi ISO tetap valid).

### B7. Uji di PCSX2

Boot `DW6-ID.iso`, lalu ikuti checklist `docs/cek-akhir.txt`. Minimal periksa:
layar judul, menu utama, judul stage, briefing, hasil pertempuran.

Selesai. Sampai titik ini **seluruh teks dialog, ensiklopedi, bio, briefing, dan
bank pesan stage `65`–`127`** sudah Bahasa Indonesia.

---

## C. Bagian yang belum bisa diotomasi dari repo

Dua hal ini butuh berkas yang **tidak** ada di repo (dulu dibuat di mesin
pembuat patch). Kalau kamu tidak punya berkasnya, lewati saja — game tetap
jalan, hanya bagian itu yang masih Inggris.

| Bagian | Berkas yang dibutuhkan | Keterangan |
|---|---|---|
| Menu sistem (`SLUS_217.74`) | `hasil-slus\SLUS_217.74_id.bin` | Dipasang dengan `scripts\09-sambung-slus.ps1`. Belum ada skrip yang membangun berkas ini dari nol; `master-slus-id-validated.csv` (442 baris) adalah datanya |
| Label menu berupa gambar (`1435`, `1444`, `1451`–`1458`) | potongan `entryNNNN-id-part1.txt` / `part2.txt` di folder kerja | Dipasang dengan `scripts\20b`–`29-*splice-lzp2*.ps1`. Skrip splice menolak jalan kalau potongan itu tidak ada |

Kalau kamu punya `SLUS_217.74` asli hasil ekstrak ISO, berkas menu bisa
ditambal dengan patcher generik:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\06-patch-umum.ps1 `
  -EntryBin .\hasil-slus\SLUS_217.74 `
  -TranslationCsv .\translations\master-slus-id-validated.csv `
  -OutputBin .\hasil-slus\SLUS_217.74_id.bin

powershell -ExecutionPolicy Bypass -File .\scripts\09-sambung-slus.ps1 `
  -IsoPath .\DW6-ID.iso
```

Langkah ini **belum diuji** end-to-end di repo (offset SLUS harus cocok dengan
kolom `OffsetHex` di CSV). Kalau ragu, lewati — tidak mempengaruhi teks dialog.

---

## D. Error yang sering muncul

| Pesan | Arti & solusi |
|---|---|
| `Tidak ada: .\hasil-03\LINKDATA.BIN` | Langkah B1 belum dijalankan, atau nama foldernya beda (`hasil-03`) |
| `LINKDATA.IDX tidak valid` / bukan `SM4L` | ISO bukan versi USA, atau ekstraksi 7-Zip gagal (ulangi B1) |
| `Output sudah ada: .\DW6-ID.iso` | Hapus dulu `DW6-ID.iso`, lalu ulangi B5–B6 |
| `isexpected 7z` / `'7z' is not recognized` | 7-Zip belum masuk PATH. Pakai `& "C:\Program Files\7-Zip\7z.exe" x ...` |
| `running scripts is disabled on this system` | Tambahkan `-ExecutionPolicy Bypass` (semua contoh di atas sudah memakai) |
| Patch jalan tapi teks masih Inggris | CSV yang dipakai bukan `master-id-validated.csv`, atau B4 melaporkan baris yang dilewati |
| Teks terpotong / tumpang tindih | Catat entry + index-nya, laporkan sebagai issue; perbaikan lewat `tools/overrides.tsv` |

---

## E. Cek cepat bahwa patch benar-benar masuk

```powershell
python tools\validasi-terjemahan.py
python tools\laporan-slot.py
```

Yang pertama harus berakhir `0 pelanggaran`. Yang kedua menampilkan berapa baris
yang "mepet" (informasi saja, bukan error).
