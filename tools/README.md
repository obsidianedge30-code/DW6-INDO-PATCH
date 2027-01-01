# `tools/` — skrip bantu Python

Semua skrip di sini dipakai **sebelum** patch PowerShell. Alur singkatnya:

```bash
python tools/cek-overrides.py        # 1. pastikan overrides.tsv sehat (wajib, exit 1 bila rusak)
python tools/perbaiki-terjemahan.py  # 2. regenerasi seluruh CSV + master-id-validated.csv
python tools/validasi-terjemahan.py  # 3. cek token/panjang/ASCII/dialog menggantung
```

| Berkas | Isi |
|---|---|
| `overrides.tsv` | Sumber kebenaran koreksi manual. Format `Entry\|Section\|Index\|OffsetHex\|teks`. Baris diawali `#` adalah komentar. Newline dalam teks ditulis `\n`. |
| `perbaiki-terjemahan.py` | Membangun ulang semua CSV dari backup asli + `overrides.tsv` + glosarium, memulihkan token (`R`, `<ESC>xx`, `%s`, `C1`, `@NNNN`), dan memendekkan agar muat slot. **Idempoten**: dijalankan dua kali hasilnya sama. |
| `validasi-terjemahan.py` | Pelapor akhir: 0 pelanggaran = aman dipatch. Baris didedupe antar-CSV (master, per-entry, `master-slus`), jadi angka tidak dobel. `slot-nominal` = `SlotLen` lebih kecil dari panjang string asli (bukan batas nyata, bukan risiko); `mepet tanpa sisa` = terjemahan pas sepanjang aslinya. |
| `laporan-slot.py` | Rincian baris *mepet tanpa sisa* per entry + contoh terpanjang, keluaran Markdown (`docs/laporan-slot-sempit.md`). |
| `cek-overrides.py` | Penjaga format `overrides.tsv`: 5 kolom, offset valid, ASCII, tidak ada komentar yang menempel di nilai terjemahan, tidak ada baris tergabung. |
| `mt_cache.json` | Cache terjemahan mesin en→id (dipakai untuk dialog entry 10). |
| `laporan-perbaikan.csv` | Laporan per baris: panjang asli, panjang hasil, status muat slot, catatan. |
| `render-entry.py` | Port Python dari `scripts/31`/`32`: dekompres entry LZP2 lalu render sprite TIM2 jadi PNG + contact sheet (`laporan.txt`). Tanpa dependensi (`struct`/`zlib`). Untuk memeriksa entry grafis seperti `1462`. |
| `terjemahkan-ulang.py`, `tulis-ulang.py`, `tulis-ulang-ensiklopedia.py` | Skrip sekali pakai saat penulisan ulang dialog/ensiklopedia. Disimpan untuk jejak, bukan bagian alur rutin. |
| `need_repair.json`, `fix2.json`, `antrian-entry10.json`, `selesai-tulis-ulang.tsv` | Daftar kerja sementara dari proses penulisan ulang; boleh diabaikan saat patch. |

## Aturan menambah override

1. Kunci wajib lengkap `Entry|Section|Index|OffsetHex` — cek dulu di CSV terkait.
2. Panjang teks **tidak boleh melebihi** `len(Original.rstrip())`; kalau melebihi,
   baris itu dilewati patcher dan terjemahan lama bertahan. Sediakan 1–2 varian lebih pendek.
3. Jangan mengubah token: `@NNNN`, `<ESC>xx`, `<ESC>R`, `%s`, `C1..C4`.
4. Selalu akhiri blok baru dengan newline, lalu jalankan `cek-overrides.py`.
