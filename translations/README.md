# Isi folder `translations/`

Folder ini mencampur **teks terjemahan** dan **payload biner untuk splice**.
Baca dulu sebelum mengedit.

## 1. CSV teks terjemahan (yang biasa diedit)

| Pola nama | Isi |
|---|---|
| `master-id-validated.csv` | **Gabungan semua entry, tervalidasi.** Ini yang dipakai `scripts/14b-patch-massal.ps1`. |
| `master-slus-id-validated.csv` | Gabungan khusus entry `SLUS` (menu sistem). |
| `entry10-*-id.csv` | Dialog pertempuran entry 10, dipecah per blok (s3/s4/s5). |
| `entry1450-b*.csv`, `b3*-1450.csv`, `entry1450-part1.csv` | Ensiklopedi entry 1450, dipecah per batch. |
| `entry1461-b1..b12-id.csv` | Briefing entry 1461. |
| `entry1459-bio-id.csv` | Bio perwira entry 1459. |
| `entry1460-misi-id.csv` | **58 deskripsi misi/stage entry 1460** (layar pilih stage). |
| `p81-01.csv` | Pesan objektif event `p81` (Chibi). |
| `entry36-id.csv`, `slus-menu*-id.csv` | Bio singkat entry 36 dan menu SLUS. |

Jangan mengedit CSV ini manual untuk perbaikan massal — tambahkan baris ke
`tools/overrides.tsv` lalu jalankan `python tools/perbaiki-terjemahan.py`, karena
CSV akan ditimpa ulang dari backup asli.

## 2. `*-part*.txt` — payload biner, **bukan teks biasa**

File `entry1436-id*-part*.txt`, `entry1444-id*.txt`, `entry1451-*`, `entry1452-*`,
`entry1455-*`, `entry1458-*` adalah potongan biner hasil render teks Indonesia
untuk entry grafis (TIM2/LZP2). File ini **dibaca oleh** script splice:

- `scripts/20*.ps1`, `21*`, `23*`, `24*`, `25*`, `26*`, `28*`, `29*`

Karena itu jangan dihapus dan jangan diedit dengan editor teks — byte-nya harus
utuh. Kalau perlu dibuat ulang, jalankan script `19-*`/`31-*`/`33-*` (decompress),
lalu `22-*`/`32-*`/`34-*` (render) dan script splice terkait.

## 3. Berkas kerja lain

| Berkas | Keterangan |
|---|---|
| `entry1450-cache.json`, `entry65-cache.json` | Cache terjemahan mesin untuk entry tersebut (mempercepat regenerasi). |
| `b3-1450.zip` | Arsip kerja batch b3 ensiklopedi. Tidak dipakai saat patch. |
| `entry0000-dec-render.png` | Contoh hasil render untuk pengecekan visual. |

## 4. Yang belum ada di sini

Entry **`1462`** (3.857 byte) tidak menghasilkan satu string pun saat diekstrak.
Sudah dicek dengan `tools/render-entry.py`: bukan LZP2, `TIM2: 0`, dan 0 string
ASCII ≥ 6 karakter → isinya data non-teks (tabel/padding), tidak ada yang bisa
diterjemahkan di sana. Kalau layar tertentu masih
menampilkan teks Inggris, kemungkinan teksnya ada di entry grafis (TIM2/LZP2)
dan harus ditangani lewat script render, bukan CSV.
