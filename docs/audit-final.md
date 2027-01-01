# Audit akhir — pemeriksaan menyeluruh terakhir

Dibuat setelah semua entry berisi teks selesai diterjemahkan. Isinya: apa yang
diperiksa, apa yang ditemukan, apa yang diperbaiki, dan apa yang memang
dibiarkan.

## Ringkasan angka

| Metrik | Nilai |
|---|---|
| Baris terjemahan unik | **19.791** |
| Entry berisi teks | **70** (63 di antaranya bank pesan stage) |
| Baris muat slot | **19.791 / 19.791 (100%)** |
| Pelanggaran validasi | **0** |
| Baris yang masih memuat kata Inggris umum (≥2 kata) | **0** |
| `slot-nominal` (SlotLen bukan batas nyata) | 220 — semuanya entry `10` |
| Mepet tanpa sisa | 2.079 |
| md5 `master-id-validated.csv` | `48b36ea0ec5796a7aa92bc9a2ea4a6cb` (idempoten) |

## Yang diperiksa

1. **Sisa bahasa Inggris** — cari kata fungsi Inggris (`the`, `and`, `you`,
   `with`, …) di dalam terjemahan. Hasil: **0 baris**.
2. **Baris yang tidak diterjemahkan** (`Translation` == `Original`) — 4.871 baris,
   seluruhnya nama tokoh/tempat (mis. `Sun Shang Xiang`, `Ru Xu Kou`), jadi
   memang dibiarkan asli. Tidak ada satu pun kalimat Inggris utuh.
3. **Konsistensi glosarium** — `Kastel`, `kamp utama`, `Anda`, `kamu`:
   ditemukan **93 baris** yang tidak sesuai glosarium.
4. **Kalimat hasil mesin yang rusak** — 5 baris di entry `10` dengan struktur
   Indonesia kacau (contoh: `Dibutuhkan buat mendapatkan melompat di aku!`).
5. **Konsistensi terjemahan untuk frasa asli yang sama** — 286 frasa asli punya
   lebih dari satu versi terjemahan (variasi sinonim antar-batch).
6. **Cek token** — `@NNNNN`, `<ESC>xx`, `%s`, `C1..C4`, `R` tidak ada yang hilang.

## Yang diperbaiki (commit audit ini)

| Perbaikan | Baris |
|---|---|
| `Kastel` → `Istana` (menyamakan dengan entry stage yang sudah pakai `Istana`) | 74 |
| `kamp utama` → `kemah utama` | 17 |
| `Anda` / `kamu` → `kau` | 2 |
| 5 kalimat rusak entry `10` diganti versi yang sudah ada di batch lain | 5 |
| **Total baris berubah** | **169** |

Sekaligus `tools/overrides.tsv` dirapikan: **197 kunci ganda** dihapus (dipakai
kemunculan terakhir), jadi sekarang **2.782 kunci unik, 0 duplikat**.

## Yang sengaja dibiarkan

| Temuan | Alasan |
|---|---|
| 286 frasa asli punya beberapa versi terjemahan | Semuanya masih benar dan muat slot; variasi sinonim antar-batch (mis. `R. Tapi,` vs `R. Namun,`). Menyeragamkan semuanya berisiko mengubah kalimat yang sudah pas tanpa manfaat nyata |
| 28 baris memuat kata `Gate` | Bagian dari **nama tempat** resmi (`Tong Gate`, `Jieting`) yang memang tidak diterjemahkan |
| 2 baris yang tidak bisa memakai `kemah utama` | Slot tidak cukup; sudah diganti kalimat pendek yang setara (`fokus jaga kemah utama`) |
| 220 baris `slot-nominal` | `SlotLen` memang lebih kecil dari panjang string aslinya → bukan batas nyata |
| 2.079 baris mepet | Muat 100%; hanya tidak bisa ditambah karakter. Daftarnya di `docs/laporan-slot-sempit.md` |

## Cara mengulang audit ini

```bash
python tools/validasi-terjemahan.py     # harus 0 pelanggaran
python tools/laporan-slot.py            # daftar baris mepet
python tools/cek-overrides.py           # format overrides.tsv
python tools/perbaiki-terjemahan.py     # bangun ulang CSV (idempoten)
md5sum translations/master-id-validated.csv   # jalankan 2x, harus sama
```
