# Status terkini terjemahan (snapshot)

Angka di bawah dihasilkan dari `translations/master-id-validated.csv`
(19.791 baris unik, 72 entry):

| Pemeriksaan | Hasil |
|---|---|
| Pelanggaran token / panjang / ASCII | **0** |
| Baris yang masih kalimat Inggris utuh (ID == EN) | **0** |
| Dialog menggantung (kalimat terpotong tanpa lanjutan) | **0** |
| Kata ganda (`yang yang`, `di di`, dst.) | **0** |
| Tanda kutip tidak berpasangan (selisih > 1) | **0** |
| `slot-nominal` (SlotLen < panjang asli → bukan batas nyata) | 220 (semuanya entry `10`) |
| Konsistensi glosarium (`Kastel`/`kamp utama`/`Anda`/`kamu`) | **0** sisa (169 baris dirapikan) |
| Kunci ganda di `tools/overrides.tsv` | **0** (2.782 kunci unik) |
| Mepet tanpa sisa (muat, tak bisa ditambah karakter) | 2.080 |
| Kalimat utuh yang dipadatkan < 55% panjang asli | 28 (sebagian wajar: teriakan perang, label UI) |
| Entri tanpa CSV terjemahan | `1462` — **diverifikasi lewat render**: bukan LZP2, `TIM2: 0`, 0 string ASCII → data non-teks |
| Entri stage 65–127 (label peta, objektif, briefing taktis) | **63/63 selesai** (7.121 string, entry 65–127) |

Entry yang sudah diterjemahkan penuh: `10`, `35`, `36`, `81`, `1450`, `1459`,
`1460`, `1461`, `65`–`127`, dan `SLUS`.

## Cara memasang patch

Panduan lengkap (jalur pemain & jalur build dari repo, plus error umum):
[`docs/CARA-PASANG.md`](CARA-PASANG.md).

## Cara memverifikasi sendiri

```bash
python tools/cek-overrides.py
python tools/perbaiki-terjemahan.py
python tools/validasi-terjemahan.py        # target: 0 pelanggaran
python tools/laporan-slot.py --out docs/laporan-slot-sempit.md   # rincian baris mepet
python tools/cek-overrides.py             # format overrides.tsv, 0 kunci ganda
md5sum translations/master-id-validated.csv  # jalankan dua kali: harus sama (idempoten)
```

Versi PowerShell untuk patch:

```powershell
./scripts/35-validasi-csv.ps1 -TranslationCsv ./translations/master-id-validated.csv
./scripts/14b-patch-massal.ps1 -TranslationCsv ./translations/master-id-validated.csv
```
