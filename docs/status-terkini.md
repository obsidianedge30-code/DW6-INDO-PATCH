# Status terkini terjemahan (snapshot)

Angka di bawah dihasilkan dari `translations/master-id-validated.csv`
(13.051 baris unik, 12 entry):

| Pemeriksaan | Hasil |
|---|---|
| Pelanggaran token / panjang / ASCII | **0** |
| Baris yang masih kalimat Inggris utuh (ID == EN) | **0** |
| Dialog menggantung (kalimat terpotong tanpa lanjutan) | **0** |
| Kata ganda (`yang yang`, `di di`, dst.) | **0** |
| Tanda kutip tidak berpasangan (selisih > 1) | **0** |
| `warn_slotlen` (muat slot tapi mepet) | 440 |
| Kalimat utuh yang dipadatkan < 55% panjang asli | 28 (sebagian wajar: teriakan perang, label UI) |
| Entri tanpa CSV terjemahan | `1462` (tidak memuat teks: 0 string) |
| Entri stage 65–127 (label peta, objektif, briefing taktis) | 3/63 selesai (entry 65, 66, 67); 6.900 string menunggu |

Entry yang sudah diterjemahkan penuh: `10`, `35`, `36`, `81`, `1450`, `1459`,
`1460`, `1461`, `65`, `66`, `67`, dan `SLUS`.

## Cara memverifikasi sendiri

```bash
python tools/cek-overrides.py
python tools/perbaiki-terjemahan.py
python tools/validasi-terjemahan.py        # target: 0 pelanggaran
md5sum translations/master-id-validated.csv  # jalankan dua kali: harus sama (idempoten)
```

Versi PowerShell untuk patch:

```powershell
./scripts/35-validasi-csv.ps1 -TranslationCsv ./translations/master-id-validated.csv
./scripts/14b-patch-massal.ps1 -TranslationCsv ./translations/master-id-validated.csv
```
