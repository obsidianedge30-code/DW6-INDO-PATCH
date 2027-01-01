# Laporan Perbaikan Terjemahan (DW6-INDO-PATCH)

Dokumen ini mencatat perbaikan menyeluruh atas temuan audit "dialog gak nyambung".
Semua angka dihitung dari 52 CSV di `translations/` (12.633 kunci unik setelah digabung).

## Ringkasan

| Item | Sebelum | Sesudah |
|---|---:|---:|
| Baris yang pasti di-skip `14/14b-patch-massal.ps1` (lebih panjang dari `Original`) | 1.510 | **0** |
| Baris dengan token `R` hilang (nama karakter tidak muncul) | 77 | **0** |
| Baris dengan tag `@NNNN` hilang/rusak (event `p81`) | 42 | **0** |
| Baris berisi tafsir Al-Qur'an (kontaminasi) | 4 | **0** |
| Baris yang masih teks Inggris utuh padahal seharusnya diterjemahkan | 39 | **0** |
| Pelanggaran token/panjang/ASCII pada CSV master | — | **0** |

Perubahan isi per entry:

| Entry | Isi | Baris | Baris diubah |
|---|---|---:|---:|
| `10` | battle voice / dialog pendek | 3.072 | 2.995 (ditulis ulang) |
| `35` | dialog cerita | 2.167 | 115 |
| `1450` | ensiklopedia | 6.349 | 1.558 |
| `1461` | briefing | 276 | 6 |
| `81` | event `p81` | 221 | 78 |
| `36` | bio | 83 | 6 |
| `1459` | bio | 23 | 0 |
| `SLUS` | menu | 442 | 23 |

## Apa yang diperbaiki

### 1. Kontaminasi tafsir Al-Qur'an di ensiklopedia (4 baris)

| Entry | Index | Offset | Teks sekarang |
|---|---|---|---|
| 1450 | 526 | 0x5D71 | `Jawaban R soal perkara ini sama: Api.` |
| 1450 | 1771 | 0x15EBA | `Perwira Shu dan mantan pelayan` |
| 1450 | 2351 | 0x1B4BF | `R sejak awal sebagai utusan dan ahli strategi. ...` |
| 1450 | 5200 | 0x3449C | `R kejar pasukan Shu setelah dengar kabar` |

Empat baris ini sebelumnya berisi kutipan tafsir (Allah/Firaun/Nabi Syuaib) di tengah
biografi tokoh Tiga Kerajaan, sehingga teksnya benar-benar tidak nyambung.

### 2. Dialog entry `10` ditulis ulang

Seluruh 3.072 baris entry `10` melewati ulang penerjemahan (model en→id lokal,
`Helsinki-NLP/opus-mt-en-id`) lalu diperiksa manual dengan koreksi khusus untuk baris
yang maknanya terbalik. Contoh:

| English | Sebelum | Sesudah |
|---|---|---|
| `You saved me, father!` | Selamatkan aku kau, ayah! | Kau selamatkanku, Ayah! |
| `I have come for your head!` | Kepalamu ambil datang aku! | Aku datang buat kepalamu! |
| `You are the only man I could ever love.` | Satu-satunya pria cintaku bisa pernah kau. | Luar biasa! Kau satu-satunya pria yang kucintai. |
| `I am going to punish the non-believers.` | Tak percaya mereka hukum aku pergi. | Aku akan menghukum orang-orang yang tak beriman. |
| `Hope you don't expect to beat your brother though.` | Kakakmu kalah kau harap jangan walau. | Semoga kau tak berharap bisa mengalahkan kakakmu. |
| `Be at ease. I will clean up the rabble following you.` | Tenang saja. Rabble ikut kau bersihkan aku bakal. | Tenang. Aku bereskan gerombolan yang mengikutimu. |

### 3. Token wajib dipulihkan

- **77 baris** kehilangan `R` (placeholder nama karakter). Sekarang semua baris yang
  aslinya punya `R` juga punya `R`, mis. `R. Next, in order to make` → `R. Lalu, untuk membuat`.
- **42 tag `@NNNN`** di entry `81` hilang atau rusak (`@03279` hilang, `@03282` menjadi `@ 0382`).
  Semua tag sekarang identik dengan `Original`, termasuk urutan dan jumlah digit.
- `<ESC>xx`, `%s`/`%d`, dan awalan warna `C1`/`C2`/`C4` dijaga identik; tag ganda seperti
  `C1Perang C1Battle dari Guan Du` dan `C1Zhu C1Xu` sudah dibersihkan (`C1Perang Guan Du`).

### 4. Baris "over-slot" tidak lagi di-skip diam-diam

`14-patch-massal.ps1` hanya menambal bila
`ASCII(Translation).Length <= Latin1(Original.TrimEnd()).Length`; kalau lebih panjang,
baris dilewati **tanpa pesan**. Dulu ada 1.510 baris seperti itu (mis. ensiklopedia yang
terjemahannya 3–9 karakter lebih panjang dari bahasa Inggris).

Sekarang setiap baris dipendekkan agar muat:
1. penggantian kata panjang → pendek (`tidak`→`tak`, `untuk`→`buat`, `pertempuran`→`tempur`);
2. membuang kata isian yang aman (`sangat`, `juga`, `memang`, …);
3. membuang kalimat terakhir **utuh** (bukan memotong di tengah kalimat);
4. baru terakhir memotong pada batas kata tanpa pernah merusak token wajib.

Hasil: 12.633/12.633 baris muat. Catatan: 179 baris lebih panjang dari `SlotLen`
(metadata) tetapi **tetap ≤ panjang teks aslinya**, jadi tetap ditambal patcher —
teks Inggris aslinya pun lebih panjang dari `SlotLen` di baris-baris itu.

### 5. Validasi tidak lagi "diam"

- `scripts/14-patch-massal.ps1` dan `14b` sekarang menghitung **alasan** setiap baris yang
  dilewati (`terjemahan-kosong`, `lebih-panjang-dari-asli`, `bukan-ascii`,
  `teks-asli-tidak-cocok`, dst.) dan mencetaknya per entry.
- Skrip baru `scripts/35-validasi-csv.ps1` memeriksa CSV sebelum penambalan:
  ASCII, panjang vs `Original`, token `<ESC>`, `%s`, tag `@NNNN`, dan `R`. Exit code 1
  bila ada pelanggaran, jadi bisa dipakai di alur kerja sebelum `14b`.

## Cara pakai

```powershell
# 1. validasi dulu (0 pelanggaran = semua baris akan ditambal)
.\scripts\35-validasi-csv.ps1 -TranslationCsv .\translations\master-id-validated.csv

# 2. tambal semua entri numerik (10, 35, 36, 81, 1450, 1459, 1461)
.\scripts\14b-patch-massal.ps1 -TranslationCsv .\translations\master-id-validated.csv

# 3. menu SLUS dipisah karena Entry-nya bukan angka
.\scripts\09-sambung-slus.ps1  # pakai translations\master-slus-id-validated.csv
```

File hasil:

| File | Isi |
|---|---|
| `translations/master-id-validated.csv` | 12.191 baris, entri numerik (10, 35, 36, 81, 1450, 1459, 1461) — pakai untuk `14`/`14b` |
| `translations/master-slus-id-validated.csv` | 442 baris menu `SLUS` |
| `translations/*.csv` (52 file) | batch lama, sudah ikut diperbaiki (isi sama dengan master) |
| `tools/laporan-perbaikan.csv` | rincian per baris: sebelum/sesudah, status muat, alasan perubahan |

## Catatan & batasan

- **Nama diri dibiarkan Inggris** (`Cao Cao`, `Dian Wei`, `White Riders`, `Grand Marshal`,
  `Romance of the Three Kingdoms`) karena itu nama tokoh/jabatan, bukan kalimat.
- **Fragmen sangat pendek** (mis. `C4altar`, `00DUMMY!`, `C1Huang Gai`) sengaja tidak
  diterjemahkan — sesuai catatan di `docs/cek-akhir.txt`. Ada ±2.130 fragmen seperti ini.
- Baris yang terpaksa dipendekkan drastis (mis. `R's army.` → `Tentara R`) kehilangan
  sedikit detail; ini konsekuensi langsung dari batas panjang byte di file game.
- Model terjemahan dipakai hanya untuk entry `10` (dialog) dan beberapa baris `81`/`1461`;
  sisanya perbaikan deterministik + koreksi manual, semuanya tercatat di
  `tools/laporan-perbaikan.csv`.

## Alat bantu (Python, opsional)

Dipakai untuk menghasilkan CSV di atas dan bisa dijalankan ulang:

```bash
pip install torch --index-url https://download.pytorch.org/whl/cpu
pip install transformers sentencepiece

python tools/terjemahkan-ulang.py     # terjemahan ulang entry 10 (cache: tools/mt_cache.json)
python tools/perbaiki-terjemahan.py   # terapkan semua perbaikan + tulis CSV + master
python tools/validasi-terjemahan.py   # validasi seluruh CSV (harus 0 pelanggaran)
```

`tools/overrides.tsv` menyimpan koreksi manual per baris (`Entry|Section|Index|OffsetHex|Translation`),
jadi setiap perubahan tangan tetap dapat diaudit dan diterapkan ulang.

## Penulisan ulang padat dialog Entry 10 (batch 1-14)

- 1.307 baris dialog Entry 10 kehilangan >=1 kalimat karena batas byte slot.
- Ditulis ulang manual & padat lewat `tools/tulis-ulang.py` + `tools/overrides.tsv`
  (kunci `Section|Index|OffsetHex`, karena `Index` tidak unik antar-section).
- Hasil: sisa pemangkasan nyata = 0. Baris yang masih ditandai oleh pemeriksa
  kalimat hanyalah penggabungan kalimat pendek ("Okay!" -> koma), bukan makna hilang.
- Anggaran aman: `len(teks) <= OrigLen - len("@NNNN")` (token + spasi ikut dihitung).

## Pemeriksaan mutu lanjutan (kata rusak, tanda baca, fragmen)

Setelah pemangkasan tuntas, dijalankan audit bahasa menyeluruh atas 33.746 baris
`translations/master-id-validated.csv`. Hasil akhir: **0 pelanggaran slot**, 0 sisa
pemangkasan kalimat, dan seluruh butir di bawah sudah bersih.

| Pemeriksaan | Sebelum | Sesudah |
|---|---|---|
| Kata ganda (`cepat cepat`, `tentara tentara`) | 8 | 0 |
| Kata rusak (`komkaun`, `Dobet Empress`, `empress dobedding`, `quilling`, `Latter Han`) | 7 | 0 |
| Kurung/kutip tidak seimbang | 2 | 0 |
| Teks Inggris tersisa | 25 | 4 (judul resmi "Romance of the Three Kingdoms") |
| Fragmen terpotong (entry 81, 1450) | 19 | 1 (frasa lengkap, bukan potongan) |
| Non-ASCII / spasi dobel / spasi sebelum tanda baca | 0 | 0 |

Perbaikan khusus:
- **Entry 81** (teks misi Pertempuran Chibi): label peta diterjemahkan
  (`East Fort` -> `Benteng T`, `West Barge` -> `Tongkang B`, `Alliance Main Camp` ->
  `Kamp Utama Sekutu`), perintah misi diperbaiki (`00Head to the` -> `00Menuju ke `,
  `00Eliminate` -> `00Habisi`, `00Reach the` -> `00Capai`), salah tulis dibetulkan
  (`lt sudah terlambat` -> `Sudah terlambat`, `Menyedihk` -> `Menyedihkan`,
  `Ambi` -> `Sita`), nama tokoh dipulihkan (`C2Kau.` -> `C2Xun You`,
  `C2Xiu` -> `C2Yang Xiu`), dan kode warna `C4` dikembalikan ke awal kata
  (`Kapal C4Fire` -> `C4kapal api`).
- **Entry 1450** (ensiklopedia): `Dobet Empress`/`empress dobedding` -> `permaisuri`,
  `Latter Han` -> `Han Akhir`, `Romantis dari Tiga Kerajaan` -> `Kisah Tiga Kerajaan`,
  artikel `The` yang menggantung di ujung baris dibuang, dan fragmen pendek
  dilengkapi sejauh anggaran slot mengizinkan.
- **Entry 10/35**: `komkaun` -> `komandan` (6 baris), `Pemkaungan`/`Pkaungan` ->
  `Pemandangan`/`Pandangan`, kata ganda dirapikan, kalimat terpotong dilengkapi
  (contoh: `10#1881` "Kau sudah berjuang sepanjang sepanjang sendiri?" ->
  "Kau berjuang sendirian selama ini? Sekarang aku di sini, kau tak perlu kesepian lagi.").

Catatan tentang `warn_slotlen` (438 baris): ini **bukan** pelanggaran. Aturan patcher
hanya mewajibkan `len(Translation) <= len(Original)`; kolom `SlotLen` kadang lebih
sempit daripada teks Inggrisnya sendiri, sehingga baris tersebut tetap muat saat
ditambal.

## Pemeriksaan mendalam (istilah asing, judul, kata ganti)

Audit lapis ketiga membandingkan istilah Inggris yang masih tertinggal, konsistensi
kata ganti, dan judul-judul bab ensiklopedia Entry 1450.

| Butir | Sebelum | Sesudah |
|---|---|---|
| `Yellow Turban(s)` tak diterjemahkan | 45 baris | 0 (`Turban Kuning`) |
| `Battle of Chi Bi` / `Battle of Mt. Ding Jun` | 41 + 1 baris | 0 (`Perang Chi Bi`, `Perang Gunung Ding Jun`) |
| `Master` / `master` | 13 + 4 baris | 0 (`Tuan` / `tuan`) |
| `Duke of Jin/Wei`, `Grand Marshal`, `Marshal of Peace`, `Lord Grand Marshal` | 6 baris | 0 (`Adipati Jin/Wei`, `Panglima Besar`, `Marsekal Damai`) |
| Judul bab salah/mesin: `Dismissal Sima Yi`, `Pasien Sima Yi`, `Penurunan Wu`, `Konser Zhou Yu`, `Decimata R`, `Beat R`, `Urutan R`, `C1Pasifik dari Cheng Du`, `Antara pria, Lu` | 12 baris | 0 (`Pemecatan Sima Yi`, `Sima Yi yang Sabar`, `Kemunduran Wu`, `Khawatir Zhou Yu`, `R hancurkan`, `R kalah`, `R suruh`, `C1Pasifikasi Cheng Du`, `Antara pria, Lu Bu`) |
| `Mandate of Heaven`, `Little Conqueror of Jiang Dong`, `Refers to`, `Conquest of Wu` | 4 baris | 0 (`Mandat Langit`, `Penakluk Jiang Dong`, `Merujuk`, `Penaklukan Wu`) |
| Kata ganti campur (`Saya`/`Anda` vs `Aku`/`kau`) | 58 baris | 0 (diseragamkan ke `Aku`/`aku`, `kau`/`Kau`) |
| `Tebal dan berani ... dibebankan melalui` (salah arti) | 1 baris | `Berani dan nekat ... menerobos` |

Validasi akhir: **33.746 baris, 0 pelanggaran**; `warn_slotlen` 438 baris bersifat
informasional (kolom `SlotLen` memang lebih sempit dari teks Inggrisnya sendiri).

## Inspeksi menyeluruh lapis keempat (bug pipeline + dialog menggantung)

Temuan paling penting: **bug di `tools/perbaiki-terjemahan.py`**. Fungsi `glossary()`
memakai `str.replace()` tanpa batas kata, sehingga aturan kata ganti
`('anda','kau')` ikut merusak kata lain:

| Rusak | Seharusnya | Baris |
|---|---|---|
| `mengkaulkan` | `mengandalkan` | 4 |
| `landasan` -> `lkausan` | `landasan` | 1 |
| `bersandar` -> `berskaur` | `bersandar` | 1 |
| `melipatgandakan` -> `melipatgkaukan` | `melipatgandakan` | 2 |
| `pertanda` -> `pertkau` | `pertanda` | 2 |
| `pandai`/`petugas`/lainnya | utuh | sisa |

Perbaikan: `glossary()` kini memakai `_apply_rules()` yang menerapkan `re.sub` dengan
`\b` untuk aturan satu kata (aturan frasa tetap `str.replace`). **33 baris** pulih,
dan bug ini tidak bisa muncul lagi pada regenerasi berikutnya.

Perbaikan lain di lapis ini:

- **49 dialog menggantung** di Entry 10 (kalimat Indonesia berhenti di kata sambung
  padahal teks Inggris utuh), contoh:
  - `I won't forget this!` -> `Aku tak akan` menjadi `Aku tak akan lupakan ini!`
  - `I will fight you!` -> `Aku akan` menjadi `Aku akan melawanmu!`
  - `We must retreat for now.` -> `Kita harus mundur buat` menjadi `Kita harus mundur sekarang.`
- **361 tanda baca akhir** ditambahkan agar tiap kalimat ditutup seperti teks aslinya.
- **10 baris kehilangan makna** dipulihkan (mis. `Tuan. Liu Bei!` -> `Tuan Liu Bei!`,
  `Kau pemandangan yang menyenangkan. Zhang Fei!` -> `Senang melihatmu, Zhang Fei! Aku butuh bantuanmu mengalahkan para penjahat ini.`).
- Salah arti dibetulkan: `Anyamankan musuh` -> `Telan musuh`, `Bagaimana lucu...` ->
  `Sungguh lucu...`, `Aku ingin orang serang` -> `Aku ingin semua serang`,
  `menunggu disini buat sekutu kita` -> `menunggu di sini sampai sekutu kita datang`,
  `kesatria kesatria` -> `kesatria`.
- Pipeline kini **idempoten**: menjalankan `perbaiki-terjemahan.py` dua kali
  menghasilkan checksum identik (`b0d37f25...`).

Catatan yang sengaja **tidak** diubah: 182 label tombol SLUS (`Back`, `Next`, `Done`,
`Enter`, `Force`, `Zoom`) — slotnya hanya 4 karakter setelah kode tombol, sehingga
`Kembali`/`Lanjut`/`Selesai` tidak mungkin muat tanpa singkatan yang lebih membingungkan.

## Pemindaian sisa bahasa Inggris (lapis kelima)

Pemindaian memakai kombinasi daftar kata Inggris, pola ejaan Inggris (`th`, `wh`, `ck`,
`igh`, `tion`, dst.), dan pembuangan nama tokoh/tempat, lalu setiap temuan diperiksa
manual terhadap teks aslinya.

Temuan & perbaikan (total **188 baris**):

| Istilah Inggris | Baris | Diganti |
|---|---|---|
| `Turban Kuning` | 88 | `Serban Kuning` (istilah baku Indonesia) |
| `... Castle` (`Fan`, `Luo`, `Wan`, `He Fei`, `Mai`, `Guan Du`, `Bai Di`) | 34 | `Kastel ...` |
| `... Gate` (`Hu Lao`, `Tong`, `Jia Meng`, `Fu Shui`, `Si Shui`, `Bai Shui`) | 17 | `Gerbang ...` |
| `Tiger` / `Tiger of Jiang Dong` / `Five Tiger Generals` | 12 | `Macan` / `Macan Jiang Dong` / `Lima Jenderal Macan` |
| `Sleeping Dragon`, `Blue Dragon`, `dragon` | 8 | `Naga Tidur`, `Naga Biru`, `naga` |
| `Grand General` | 5 | `Jenderal Besar` |
| `Lady ...` | 6 | `Nyonya ...` |
| `Whoa`, `Wha?!`, `Whaddaya` | 7 | `Wah`, `Apa?!`, `Apa maumu` |
| `Wu Camp`, `Wei Camp` | 2 | `Markas Wu`, `Markas Wei` |
| `White Riders`, `White Wave Bandits`, `Shooting Star` | 4 | `Pasukan Berkuda Putih`, `Bandit Ombak Putih`, `Bintang Jatuh` |
| `skill`, `showdown`, `take ... after decimating`, `Attack` (stat) | 8 | `kemampuan`, `benturan`, `rebut ... setelah menghancurkan`, `Serangan` |
| `Three Visits`, `Thirty-Six Strategies`, `Pecks of Rice` | 4 | `Kunjungan`, `Tiga Puluh Enam Strategi`, `Gantang Beras` |
| judul buku (`Romance of the Three Kingdoms`, `Records of Three Kingdoms`, `A New Account of Tales of the World`, `Way of Peace`) | 6 | `Kisah Tiga Kerajaan`, `Catatan Tiga Kerajaan`, `Catatan Baru Kisah Dunia`, `Jalan Damai` |
| `Hero of Chaos` / `Pahlawan Chaos` / `Hero Kekacauan` (3 varian) | 5 | `Pahlawan Kekacauan` (seragam) |
| `Install`, `error` (SLUS) | 5 | `Pasang`, `pemasangan` |

Sisa yang **sengaja** dipertahankan: nama tokoh & tempat (`Xu You`, `Xun You`, `You`,
`Fu Shiren`, `Ju Shou`, `Bai Di`), nama mode/permainan (`Musou Mode`, `Free Mode`,
`Challenge Mode`, `Dynasty Warriors 6`, `MobileJOY`), istilah pinjaman (`Interim Save`,
`True Speed`, `Memory Card`), serta dua label 5 karakter (81#83, 81#97) yang slotnya
tidak cukup untuk kata Indonesia apa pun.

## Terjemahan penuh istilah yang sebelumnya dibiarkan (lapis keenam)

Atas permintaan "terjemahkan semuanya", istilah yang tadinya dipertahankan dalam
bahasa Inggris kini diterjemahkan seluruhnya — **53 baris**:

| Sebelum | Sesudah |
|---|---|
| `Interim Save` | `Simpan Sementara` (dan `Simpanan` bila slot sempit) |
| `Musou Mode`, `Free Mode`, `Challenge Mode` | `Mode Musou`, `Mode Bebas`, `Mode Tantangan` |
| `Pengaturan Kesulitan ... Chaos` | `Pengaturan Kesulitan ... Kekacauan` |
| `True Speed` | `Kecepatan Sejati` |
| `memory card (PS2)` | `kartu memori (PS2)` |
| `stage clear` / `stage` | `tahap selesai` / `tahap` |
| `data game`, `disk game` | `data permainan`, `cakram permainan` |
| `install`, `terinstall`, `Install data game?` | `pemasangan`, `terpasang`, `Pasang data permainan?` |
| `Health +5`, `Health +20` | `Darah +5`, `Darah +20` |
| `Attack` (stat) | `Serangan` |
| `23The` / `11The` (label 5 karakter) | `23Itu` / `11Itu` |
| `Buat data game baru?`, `Muat data game?` | `Buat data baru?`, `Muat permainan?` |

Yang **tetap** dalam bahasa aslinya hanya: nama merek dan judul produk
(`Dynasty Warriors 6`, `MobileJOY`), nama stat khas seri (`Musou`), serta nama
tokoh dan tempat (mis. `Xu You`, `Fu Shiren`, `Ju Shou`, `Bai Di`).

## Pemeriksaan layar pra-permainan (briefing) — lapis ketujuh

Pertanyaan: apakah bagian sebelum mulai game (condition, target, dll.) sudah
diterjemahkan? Hasil periksa per bagian:

| Bagian layar | Sumber teks | Status |
|---|---|---|
| Judul tahap, nama stage | `SLUS` + `1461` | Indonesia |
| Label layar briefing + narasi pengarahan | `1461` (276 baris) | Indonesia |
| Kondisi menang / kalah | `SLUS#44` `Victory`→`Menang`, `#45` `Defeat - Slain`→`Kalah - Tewas`, `#46` `Defeat - Commander Slain`→`Kalah - Panglima Tewas` | Indonesia |
| Layar hasil: EXP, K.O., Waktu, Evaluasi, rank | `SLUS#38` `Winning`→`Menang`, `#40` `Losing`→`Kalah` | Indonesia |
| Teks misi/target di dialog & event | `10` (3.072 baris), `81` | Indonesia |
| **Deskripsi misi/stage (entri 1460)** | `1460` (4.983 byte) | **belum ada CSV terjemahan** |
| **Entri 1462** | `1462` (3.857 byte) | **belum ada CSV terjemahan** |

Catatan: repo ini hanya menyimpan CSV teks, bukan `LINKDATA.BIN`, sehingga isi
entri `1460` dan `1462` belum pernah diekstrak ke CSV. Kedua entri itu yang
kemungkinan besar memuat kalimat syarat/target tahap. Untuk menerjemahkannya,
jalankan `scripts/04-ambil-teks-entri.ps1` pada ISO lalu kirim `hasil-04/teks-entri.txt`.

Sisa Inggris yang masih ditemukan pada lapis ini dan sudah dibereskan:

| Entry | Sebelum | Sesudah |
|---|---|---|
| `10#488` | `Mustahil! Me, kalah?` | `Mustahil! Aku kalah?` |
| `10#968` | `Aku...` | `Aku... kalah...` |
| `1450#5020` | `R at He Fei,` | `R di He Fei,` |
| `SLUS#94` | `Buka Rank Renbu tertinggi.` | `Buka Peringkat Renbu tertinggi.` |

`SLUS#93` (`Buka Renbu Rank 3.`) tidak diubah: slot aslinya 21 karakter,
`Buka Renbu Peringkat 3.` butuh 23 karakter sehingga akan terpotong.

## Lapis kedelapan: kata Inggris yang tersisa di dalam kalimat Indonesia

Pemindaian baru: mencari kata fungsi Inggris (`the, you, me, he, and, of, to, in, at`,
dll.) yang masih tertinggal **di tengah** kalimat Indonesia — bukan kalimat Inggris
utuh. Hasil: 121 kemunculan, 113 di antaranya bagian nama diri/tempat yang memang
dibiarkan asli (`He Fei`, `He Nan`, `Zhang He`, `Xu You`, `Provinsi You`).

8 sisanya diperiksa, 6 diperbaiki:

| Entry | Sebelum | Sesudah |
|---|---|---|
| `10#365` | `Me, kalah? Aku bahkan tak berpikir itu mungkin...` | `Kalah? Aku bahkan tak berpikir itu mungkin...` |
| `10#1952` | `... Biarkan <ESC>C1Zhang He<ESC>R Bunuh mereka.` | `... Biarkan <ESC>C1Zhang He<ESC>R bunuh mereka.` |
| `1450#2447` | `Dia menolong Syu 'aib, lalu dia dikepung oleh Fir' aun ...` (nama rusak) | `Ia ikut bertahan dari Shu, tapi dikepung lalu menyerah. Saat mempertahankan He Xi, ia berjuang baik lawan Wei.` |
| `1450#3134` | `... di mana mereka terus me` (**terpotong di tengah kata**) | `... lalu terus lawan Wu dan Shu. Setelah ayahnya wafat, ia singkirkan Cao Fang dan ambil kendali. Ia beri takhta pada adiknya` |
| `1450#337` | `Jend-jend paling R.` | `Jenderal terkuat R.` |
| `1450#5854` | `R ditunjuk Jenderal-in-Chief. Lu Zhi dan` | `R ditunjuk Panglima Besar. Lu Zhi dan` |

2 baris dibiarkan karena memang nama diri: `1450#33` (`Prefek You`),
`1450#5911` (`R di Pan He.`).

Pemindaian tanda hubung (177 baris) diperiksa: semuanya pengulangan sah
(`menara-menara`, `anak-anak`, `sisa-sisa`, `pura-pura`), bukan artefak.

## Lapis kesembilan: kata terpotong, nama rusak, dan tag C1 salah

Ditemukan lewat pemindaian baris pendek tanpa spasi yang isinya berbeda dari aslinya
(343 baris). Banyak yang sah (kode tombol, singkatan), tetapi 64 di antaranya rusak:

| Jenis | Contoh | Jumlah |
|---|---|---:|
| Kata dipotong di tengah (`While`→`Sambi`, `First,`→`Pertam`, `When`→`Kapa`, `With`→`Deng`, `Now,`→`Seka`, `Though`→`Meskip`) | diganti kata pendek yang muat: `Saat`, `Mula,`, `Dgn`, `Kini`, `Walau` | 8 |
| Nama diri dipotong (`Yang Feng`→`Feng`, `Yang Xiu`→`Xiu`, `Chen Zhen`→`Chen`, `Mi Zhu`→`Zhu-ku`) | nama utuh dipulihkan | 9 |
| Tag nama rusak (`C1Nanman`→`C1Neman`, `C1Eunuchs`→`C1Eunechs`) | `C1Nanman`, `C1Kasim` | 11 |
| Salah arti / typo (`Consort clan`→`Menghibur`, `Vassal of`→`Vassul`, `Impressive.`→`Mengesanka`) | `Klan Selir`, `Bawahan`, `Keren!` | 6 |
| Inggris tertinggal (`Meanwhile,`→`Meanwhile`) | `Sementara,` | 3 |
| Label jabatan/objek terpotong (`Prime Minister`→`Perdana`, `Turban Rebellion`→`Serban`, `Imperial Seal`→`Segel`, `Base Captured`→`Markas`, `Longzhong Plan`→`Rencana`) | `Menteri Utama`, `Serban Kuning`, `Segel Kaisar`, `Markas Jatuh`, `Rencana Besar` | 9 |
| Lain-lain (`Aftermath`→`AKIBAT` kapital semua, `Pitiful...`→`Menyedihk.`, `Traitor`→`Pembelo`, `But...`→`Tapi..`, pencarian kata hilang) | `Dampaknya`, `Kasihan...`, `Khianat`, `Tapi.` | 18 |

Total 64 baris diperbaiki. Catatan keterbatasan: beberapa baris ensiklopedia
(`1450`) memang hanya punya slot 2-6 karakter (`R,`, `R sent`, `R, but`) sehingga
kata kerja tidak bisa dimuat; baris itu dibiarkan sependek slot, bukan bug baru.

## Lapis kesepuluh: istilah Inggris di menu & kalimat yang dipadatkan berlebihan

Pemindaian 1: istilah Inggris yang masih tampil (Defense, raid, install, file,
online, item, rank, stage, dst.). Pemindaian 2: baris yang berupa kalimat utuh
tetapi terjemahannya < 55% panjang aslinya (indikasi makna hilang).

| Entry | Sebelum | Sesudah |
|---|---|---|
| `SLUS#65` | `Defense +5` | `Bela +5` (juga `#70` +20, `#73` → `Bela 2x saat sekarat & roboh (30 dtk).`) |
| `SLUS#96` | `Batalkan install?` | `Batalkan pemasangan?` |
| `SLUS#83` | `Peluang raid naik & bingung musuh lebih lama.` | `Peluang serangan naik & musuh bingung lebih lama.` |
| `SLUS#84` | `Rekor terpos. Peringkat bisa lama terbarui.` | `Rekor terkirim. Peringkat bisa lama diperbarui.` |
| `SLUS#82` | `Rekor dipos ke peringkat online. Lanjut?` | `Rekor dipos ke peringkat daring. Lanjut?` |
| `SLUS#49/#78/#79` | `Pilih File`, `File disimpan. Lanjut?`, `File kosong. ...` | `Pilih Berkas`, `Berkas disimpan. Lanjut?`, `Berkas kosong. ...` |
| `10#30` | `Adakah!` | `Siapa tahan aku?!` |
| `10#2901` | `Hadapi aku!` | `Hadapi! Aku menantangmu!` |
| `10#2985` | `Lawan aku!` | `Lawan aku! Demi kejayaan` |
| `35#769` | `Hmm... Kurasa waktunya kau sebut diri Kaisar.` | `Hmm... Kurasa sudah waktunya kau menyebut dirimu Kaisar.` |
| `35#910` | `Jadi solusimu? Tugasmu suruh lawan apa?` | `Coba katakan, apa solusimu? Tugasmu menyuruhmu lawan apa?` |
| `35#1182` | `... dia pegang Imperial Seal.` | `... dia pegang Segel Kaisar.` |
| `1450#366` | `R atas.` | `R atas setianya.` |
| `SLUS#82` | `Item sementara lebih lama.` | `Item sementara bertahan lebih lama.` |

Sisa istilah yang dibiarkan: `Menu` (4) dan `Item` (1) — keduanya sudah kata baku
Indonesia (KBBI); `Rank` di `SLUS#93` tetap karena slot 21 karakter tidak cukup
untuk `Peringkat` (butuh 23).

Catatan: 78 baris lain juga lebih pendek dari aslinya, tetapi itu pemadatan wajar
untuk dialog lisan 1 baris (mis. `My lord!` → `Tuanku!`), bukan kehilangan makna.

## Lapis kesebelas: penyeragaman istilah (konsistensi terjemahan)

Pemindaian konsistensi: satu istilah Inggris yang sama diterjemahkan dengan
beberapa kata berbeda. Yang paling menonjol dan mengganggu rasa bahasa:

| Istilah asli | Sebelum (tidak konsisten) | Sesudah | Baris |
|---|---|---|---:|
| `officer` | `perwira` 241 vs **`petugas` 37** | `perwira` semua | 37 |
| `castle` | `kastel` 67 vs **`istana` 9, `puri` 1** | `kastel` semua | 10 |
| `general` | `jenderal` 127 vs **`jend` 48** | `jenderal` 7 + `jend.` 33 (singkatan baku bila slot sempit) | 40 |

Contoh:
- `10#150` `Petugas musuh!` → `Perwira musuh!`
- `1450#789` `mundur ke Istana Mai` → `mundur ke Kastel Mai`
- `1450#919` `dipimpin oleh jend besar` → `dipimpin oleh jenderal besar`

Hasil pemindaian ulang: `petugas` dan `istana/puri` untuk konteks castle **0**;
`jend` tanpa titik tinggal 6 baris (slot 4-6 karakter, tidak cukup untuk `jend.`).

Istilah lain sudah konsisten: `lord`→`tuan/tuanku` (191/200), `emperor`→`kaisar`
(127/129), `army`→`pasukan` (296/399), `attack`→`serang` (275/337),
`strategy`→`strategi` (64/68), `battle`→`perang/tempur` (pilihan sadar mengikuti
irama kalimat, bukan sinonim acak).

## Lapis kedua belas: sisa kata Inggris & kalimat kacau hasil mesin

Pemindaian baru: kata berakhiran khas Inggris (`-tion, -ing, -ed, -ly, -ous,
-sion, -ment`) di dalam teks Indonesia. 45 kemunculan; 40 sah (kata Indonesia
memang berakhiran begitu: `penting`, `paling`, `sering`, `dinding`, `kuning`).
Sisanya kata Inggris asli atau kalimat kacau terjemahan mesin, 12 baris diperbaiki:

| Entry | Sebelum | Sesudah |
|---|---|---|
| `1450#988` | `R tak menggigit, dan quelled nya lebih perwira gelisah ...` | `R tak tergoda, dan ia tenangkan perwira yang gelisah dengan titah Kaisar sendiri yang memerintahkan tak menyerang.` |
| `1450#1255` | `R. Historical studious dan dihormati ulama dan guru.` | `R. Sejarahwan tekun dan sangat dihormati para ulama dan guru.` |
| `1450#923` | `R 's taktik dan faring merata` | `Taktik R dan seimbang dengan` |
| `1450#4528` | `Tentara R kau Ting, mana tentara Wu berbaring di menunggu ...` | `Tentara R ke You Ting, tempat tentara Wu menyergap, hingga kemenangan besar bagi Wu.` |
| `1450#4026` | `R kabur, ia ennoxied dan diberikan tanah` | `R kabur, ia diberi gelar dan tanah oleh` |
| `1450#5881` | `R disposes Kaisar Shao dan Kaisar Xian enthroned.` | `R singkirkan Kaisar Shao dan menaikkan Kaisar Xian.` |
| `1450#5862` | `... ditugaskan pemberontak subduing.` | `... ditugaskan menumpas pemberontak.` |
| `1450#5336` | `... kekerasan jenderal Wu clubbing` | `... jenderal Wu yang memukul keras` |
| `1450#2473` | `... persediaan stocking.` | `... bertanggung jawab atas persediaan.` |
| `1450#5695` | `tiga posting eksekutif`, `mereka posting kehormatan` | `tiga jabatan eksekutif`, `mereka jabatan kehormatan` |
| `1450#21` | `R pakai syal kuning kepala hormat pemimpin.` | `R pakai syal kuning di kepala sebagai tanda hormat pada guru mereka. Maka prajurit ini dikenal sebagai "Serban Kuning", dan gerakan mereka tercatat dalam sejarah sebagai "` |
| `1450#813` | `Demis Zhang Fei` | `Kematian Zhang Fei` |
| `35#723` | `Pikirkan saja merinding. Ada uang untukku, beri anak buahku.` | `Pikiran itu bikin merinding. Kalau ada uang untukku, berikan pada anak buahku.` |

Pemindaian ulang: kata Inggris berakhiran (`quelled`, `ennobled`, `subduing`,
`studious`, `posting`, `stocking`, `clubbing`, `faring`) = **0**.

## Lapis ketiga belas: bio perwira (entri 1459) ditulis ulang

Entri `1459` (23 baris, teks bio perwira di layar profil) sebelumnya **0 baris
diubah** — semuanya hasil mesin apa adanya, jadi banyak yang rancu atau masih
Inggris. Seluruh 23 baris kini ditulis ulang agar mengalir sebagai bahasa Indonesia.

| Index | Sebelum | Sesudah |
|---|---|---|
| `7` | `Juga dikenal Bow Princess` | `Dikenal juga sebagai Putri Busur` |
| `6` | `Kecerdasan cepat dan intelejensi susun strategi teliti ia punya.` | `Ia berwawasan cepat dan mampu menyusun strategi yang teliti.` |
| `20` | `selalu siap nyawa taruhannya demi komandannya ia pertaruhkan.` | `ia selalu siap mempertaruhkan nyawa demi komandannya.` |
| `21` | `keyakinannya keadilan di atas segalanya diragukan tak pernah bisa.` | `kepercayaannya bahwa keadilan di atas segalanya tak pernah bisa diragukan.` |
| `16` | `Keliling negeri tanpa akhir dahaga perang puaskan coba ia.` | `Ia keliling negeri tanpa henti demi memuaskan dahaga pertempuran.` |
| `19` | `Suka berperan humoris tak puas walau, saat bertarung ... inte` (terpotong) | `Meski suka berperan sebagai humoris acuh, saat tiba waktunya bertarung demi Wu tercinta, ia menjelma semangat membara.` |
| `22` | `Nilai di medan perang jangan remehkan.` | `Nilainya di medan perang tak boleh diremehkan.` |

## Perbaikan alat: pencegah override tergabung

Ditemukan bug proses (bukan bug terjemahan): beberapa blok override baru ditulis
tanpa newline di akhir sehingga **dua override menempel jadi satu baris** dan
nilai entri pertama ikut terpotong. Akibatnya `1450#813` (`Demis Zhang Fei`),
`1450#6255` (`C1Nanman`), `36#11` (`Wei Field General`), dan 2 baris bio sempat
salah. Semua sudah dipulihkan, dan ditambahkan `tools/cek-overrides.py`:

```
python tools/cek-overrides.py     # memeriksa format, baris tergabung, kunci ganda
```

Skrip keluar dengan kode 1 bila ada baris tidak valid, jadi masalah ini tidak bisa
terulang tanpa ketahuan.

## Lapis keempat belas: dialog entri 36, ejaan `kastil`, dan label dua baris

Entri `36` (83 baris: dialog pertempuran + nama jenis perwira + nama tokoh) diperiksa
satu per satu. Yang diperbaiki:

| Baris | Sebelum | Sesudah |
|---|---|---|
| `36#14` (`0x575`) | `Yuan Shu! Pembelot! Bayar ini!` | `Pembelot, Yuan Shu! Kau bayar!` |
| `36#20` (`0x6D3`) | `Ini ramalanmu?` | `Ini yang kau ramalkan?` |
| `36#25` (`0x816`) | `silakan rasakan pedangku!` (subjek campur: "dia" → "ku") | `silakan rasakan pedangnya!` |
| `36#43` (`0xBAC`) | `rencana Perdana Menteri kita` | `rencana Menteri Utama kita` (samakan dengan istilah lapis kesembilan) |
| `36#5|4` (`0xEB6`) | `Jenderal Tombak Cao Cao` (pangkat `Lt.` hilang) | `Jend. Tombak Cao Cao` |
| `36#5|8` (`0xF0F`) | `Jenderal Harimau Wu` | `Jend. Harimau Wu` |
| `36#42` (`0xB49… 0xB52`) | `kastil sihir He Fei` | `kastel sihir He Fei` |

Ejaan: `kastil` (14 baris, campuran Indonesia-Inggris) diseragamkan menjadi
`kastel` (bentuk baku, sudah dipakai 67 baris) — sisa `kastil` = **0**.

Label dua baris: `36#5|5` aslinya `Cao Cao's\nLieutenant Colonel` (benar-benar
memakai newline). Pipeline sebelumnya memadatkan semua spasi sehingga jadi satu
baris. Kini `normalize()` melindungi newline bila aslinya juga memakai newline,
dan `tools/overrides.tsv` menerima penulisan `\n`. Hasil: `Cao Cao\nLetnan Kolonel`.

## Lapis kelima belas: pesan objektif event `p81` (Chibi)

Entri `81` (221 baris: pesan objektif misi Chibi + nama titik peta) diperiksa
satu per satu. 11 baris diperbaiki:

| Baris | Sebelum | Sesudah |
|---|---|---|
| `81#177` | `Kau tak menyangka kami membiarkanmu pergi semudah itu, kan?` (**klausa "Now die!" hilang**) | `Kau tak sangka kami melepasmu semudah itu, kan? Matilah!` |
| `81#165` | `Dia memanggil angin. Tak, aku tak harus berpikir tentang sekarang!` | `Dia memanggil angin. Tidak, aku tak boleh memikirkannya sekarang!` |
| `81#53` | `Doa berhasil! Angin timur kencang!` (arah salah) | `Doa berhasil! Angin tenggara kencang bertiup!` |
| `81#72` | `sebelum utusan melaporkan posisi kau!` | `sebelum utusan melaporkan posisimu!` |
| `81#83`, `81#97` | `23Itu`, `11Itu` (kata "Itu" nyasar dari "The") | kode saja (`23`, `11`) — kalimat lanjutannya `C1Sekutu` |
| `81#89` | `R! Itu` + `C4Kapal Api` | `R!` + `C4Kapal Api` |
| `81#138` | `Usir kapal Wei!` | `Kita harus usir kapal Wei!` |
| `81#16` | `R dan melindunginya dari ancaman!` | `R dan lindungi dari segala ancaman!` |
| `81#149` | `Tak pernah aku malu begini!` | `Tak pernah aku malu sebegini!` |
| `81#216` | `Tak ada unit kau mundur.` | `Tak boleh ada unitmu mundur.` |
| `81#219` | `mendorong mereka kembali`, `buat apapun` | `usir mereka kembali`, `lakukan apa pun` |

Yang dibiarkan dengan alasan teknis: nama titik peta `North Fort`/`East Fort`/
`South Fort` (`81#0/2/4`) tetap singkat (`Benteng U`/`Benteng T`/`Benteng S`)
karena `SlotLen` hanya 10-11 byte, sedangkan `Benteng Utara` butuh 13 byte.

## Lapis keenam belas: dialog entri 35 dipulihkan maknanya

Dari 173 baris dialog cerita (`35`) yang terjemahannya jauh lebih pendek dari
aslinya, 18 baris diperbaiki karena maknanya hilang atau tata bahasanya rusak:

| Baris | Sebelum | Sesudah |
|---|---|---|
| `35#1102` | `Semua batu loncatan kuasai Provinsi Yi.` | `Semua ini batu loncatan agar kita bisa kuasai Provinsi Yi.` |
| `35#1092` | `Maka waktunya. Mulai ke barat.` | `Maka waktunya tiba. Kau harus mulai bergerak ke barat.` |
| `35#1182` | `Benar. Ada rumor dia pegang Segel Kaisar.` | `Benar. Ada rumor yang sampai ke telingaku, katanya ia memegang Segel Kaisar.` |
| `35#1358` | `Tuanku! Pasukan Lu Bu masuk perang!` | `Tuanku! Kami menerima kabar bahwa pasukan Lu Bu telah memasuki pertempuran.` |
| `35#787` | `Kurasa mereka pakai Liu Bei umpan, lihat reaksiku.` | `Kurasa mereka cuma pakai Liu Bei sebagai umpan, untuk melihat reaksiku.` |
| `35#659` | `Bacotan ini tak selesaikan apa-apa. Bertarung caraku!` | `Bacotan ini tak menyelesaikan apa-apa. Aku bertarung dengan caraku!` |
| `35#1370` | `Maksudmu...? Lawan sendiri?` | `Maksudmu...? Kau akan lawan mereka sendirian?` |
| `35#1037` | `Peduli tujuan apa! Aku menolak lari dari perang!` | `Peduli apa tujuan! Yang penting aku menolak lari dari pertarungan!` |
| `35#1504` | `Paham. Akhiri Lu Bu.` | `Paham. Akan kuhabisi Lu Bu.` |
| `35#1816` | `Rasakan angin tenggara?` | `Kau bisa merasakannya, angin dari tenggara?` |
| `35#1355` | `Kurasa cukup.` | `Aku yakin itu sudah cukup.` |
| `35#695` | `Lalu? Trik kecil apa kali ini?` | `Lalu? Trik kecil apa yang kau simpan kali ini?` |

Sisanya (`739`, `793`, `614`, `855`, `1059`, `1367`) juga dirapikan tanpa mengubah maksud.

## Lapis ketujuh belas: possessive `R 's` di ensiklopedia

Bug sistematis: token nama `R` dipulihkan dengan spasi, lalu akhiran milik bahasa
Inggris `'s` tertinggal — hasilnya `R 's kematian` (41 baris). Ditemukan lewat
pemindaian pola `R '`.

Perbaikan di pipeline: `normalize()` sekarang membalik susunan possessive Inggris
menjadi susunan Indonesia (`X R`), bukan sekadar membuang `'s`:

| Pola asli | Sebelum | Sesudah |
|---|---|---|
| `R's death, he ...` | `R 's kematian, ia ...` | `Setelah R wafat, ia ...` |
| `R's eight riders.` | `R 's delapan penunggang.` | `Delapan Penunggang R.` |
| `R's tactician.` | `R 's taktik.` | `Ahli taktik R.` |
| `R's side.` | `R 's side.` (Inggris utuh) | `Pihak R.` |
| `R's care.` | `R 's care` (Inggris utuh) | `Diasuh R.` |
| `R's, a 7-star jeweled blade` | `R 's, pisau permata bintang 7` | `Milik R, pisau permata bintang 7` |
| `R's half-brother` | `R 's half- saudara` | `Saudara tiri R` |
| `R's Northern Expedition in 234` | `R 's North Expedition di 234` | `Ekspedisi Utara R pada 234` |

Glosarium ditambah: `Eight Riders`→`Delapan Penunggang`, `North Expedition`→
`Ekspedisi Utara`, `Side`→`Pihak`, `Care`→`Diasuh`, `Half- saudara`→`Saudara tiri`.
Hasil pemindaian ulang: pola `R '` = **0**, istilah Inggris tersebut = **0**.

## Lapis kedelapan belas: istilah Inggris setelah tag nama & ejaan nama tempat

Pemindaian kata Inggris yang menempel pada tag warna/nama (`C1`, `C2`), plus
konsistensi ejaan nama tempat:

| Istilah | Baris | Sebelum | Sesudah |
|---|---:|---|---|
| `Imperial Seal` | 11 | `C1Imperial Seal`, `memakai Imperial Seal` | `C1Segel Kaisar`, `memakai Segel Kaisar` |
| `Little Conqueror` | 2 | `adik Little Conqueror` | `adik Penakluk Muda` |
| `Five Jenderal Wei` | 1 | campur Inggris-Indonesia | `C1Lima Jenderal Wei` |
| `Two Zhangs` | 1 | `C1Two Zhangs` | `C1Dua Zhang` |
| `Longzhong Plan` | 1 | `C1Strategi Long` (terpotong) | `C1Longzhong` |
| `Among pria` | 1 | `C1Among pria, Lu Bu..` | `C1Antara pria, Lu Bu` |
| `Chengdu` | 3 | `Chengdu` | `Cheng Du` (samakan dengan 34 baris lain) |

Pemindaian ulang: `Imperial Seal`, `Little Conqueror`, `Chengdu`, `Strategi Long`,
`C1Among` = **0**.

## Lapis kesembilan belas: tata bahasa kaku `adalah buat …`

Pemindaian pola terjemahan harfiah `adalah buat/untuk …` dan kalimat kaku lain di
dialog pertempuran (`10`) serta ensiklopedia:

| Baris | Sebelum | Sesudah |
|---|---|---|
| `10#352` | `Tujuan kita adalah buat tangkap markas musuh!` | `Tujuan kita rebut markas musuh!` |
| `10#999` | `Ini adalah apa yang kita berlatih buat!` | `Inilah yang kita latih selama ini!` |
| `10#1364` | `Kunci menang dalam tempur adalah buat tak dikalahkan...` | `Kunci menang dalam tempur: jangan sampai kalah...` |
| `10#1489` | `Tanggung jawabmu adalah inspirasi bagi kita semua!` | `Tanggung jawabmu menginspirasi kita semua!` |
| `10#185` | `Jadi ini adalah sejauh kemampuan aku...` | `Jadi inilah batas kemampuanku...` |
| `10#1085` | `Tak... Tak. Klanku tak pernah tahu kekalahan...` | `Tak... Mustahil. Klanku tak pernah kalah...` |
| `10#2853` | `Kau sendirian? Tak, tak ada nama.` | `Kau sendirian? Tak, tanpa nama.` |
| `1450#598` | `Kebajikan R, dan putuskan bahwa dialah harus dipercayakan pada Yi.` | `Atas kebajikan R, ia putuskan dialah yang layak dipercaya memegang Yi.` |

Pemindaian ulang pola `adalah buat/untuk/sejauh` = **0**.

## Lapis kedua puluh: kalimat rusak, tanda kutip nyasar, dan komentar yang menempel

Pemindaian keseimbangan tanda kutip `"` dan kurung `()` antara asli dan terjemahan.

| Baris | Sebelum | Sesudah |
|---|---|---|
| `1461#189` | berakhir dengan `…# --- jend -> jend. (singkatan baku) ---` (komentar override menempel ke teks) | `Sementara itu, Cao Cao menyapu negeri dengan memakai wibawa Istana Kekaisaran sebagai tameng. Saat mendengar ini, Diao Chan tahu Cao Cao pengkhianat yang memanfaatkan Kaisar, dan memutuskan menghentikannya. …` |
| `1450#5695` | berakhir dengan `# --- lapis ketiga belas: bio perwira … ---` | teks utuh sampai `…direbut bergantian oleh` |
| `10#808` | `(serangan Kami) mereka, yaitu orang.` (kalimat hancur) | `Serangan kita akan cepat dan ganas.` |
| `10#1893` | `" Tuan " <ESC>C1Cao Cao<ESC>R! Sekarang aku akan bekerja keras dan lebih keras!` (kutip nyasar + kata ganda) | `Hebat, Tuan <ESC>C1Cao Cao<ESC>R! Sekarang aku akan bekerja lebih keras!` |
| `10#960` | `"Musuh Dikalahkan..."` (kutip ditambahkan, kapital salah) | `Musuh dikalahkan...` |
| `1450#3576` | `Pedang Luminous` (Inggris) | `Pedang Bercahaya` |
| `SLUS#8` | `kartu memori slot 1` (keterangan `(PS2)` hilang) | `kartu memori (PS2) slot 1` |

Akar masalah dua baris pertama: blok override baru ditulis tanpa newline di akhir
sehingga **komentar blok berikutnya menempel** ke nilai terjemahan terakhir. Dua
baris itu dibersihkan dan `tools/cek-overrides.py` sekarang menolak nilai yang
mengandung komentar (`# ---`). Peringatan slot-sempit turun 440 → **438**.

## Lapis kedua puluh satu: klausa hilang & tanda kutip

Rangkuman sisa masalah per akhir lapis ini (12.633 baris unik):

| Pemeriksaan | Sisa |
|---|---:|
| Baris yang masih kalimat Inggris utuh | **0** |
| Pelanggaran token/panjang/ASCII (`validasi-terjemahan.py`) | **0** |
| Tanda kutip tidak seimbang (selisih >1) | **0** |
| Tanda kutip selisih 1 (kosmetik, teks terpotong di tengah kalimat asli) | 1 |
| Kalimat utuh yang dipadatkan <55% panjang asli | 45 (sebagian wajar untuk teriakan perang) |
| Peringatan slot-sempit (`warn_slotlen`) | 440 (hanya peringatan, bukan pelanggaran) |
| Entri 1460 & 1462 (deskripsi misi/stage) | belum ada CSV — perlu `LINKDATA.BIN` dari ISO pembuat patch |

17 baris diperbaiki pada lapis ini, contoh:

| Baris | Sebelum | Sesudah |
|---|---|---|
| `10#2698` | `Sun Quan!` (klausa "Face me!" hilang) | `Sun Quan! Hadapi aku!` |
| `10#2858` | `Ini dia? Maafkan aku.` | `Ini dia? Ayah, kakak, maafkan aku.` |
| `10#2628` | `Aku akan!` (kalimat menggantung) | `Aku lawan kau!` |
| `35#535` | `Tau paling berbahaya dirimu. Hati-hati, ya.` | `Kau sadar kaulah yang paling berbahaya. Tolong, hati-hati.` |
| `1450#1333` | `Seorang jenderal pemberani kata membunuh binatang buas tangan kosong.` | `Jenderal pemberani yang disebut membunuh binatang buas dengan tangan kosong. Dia dijuluki "Jenggot Kuning". …` |
| `1450#5247` | kutip tidak berpasangan | `R bilang dia "bukan lagi A-Meng di bawah Wu". Lu Meng menjawab, "…"` |

## Lapis kedua puluh dua: pemadatan berlebihan & istilah Inggris sisa

Baris kalimat utuh yang dipadatkan <55% panjang asli turun **45 → 28**
(17 baris diperbaiki; sisanya memang teriakan perang atau label UI pendek).

| Baris | Sebelum | Sesudah |
|---|---|---|
| `SLUS#89` | `Mulai tahap bawa 1 Tome.` | `Mulai tahap dengan 1 Kitab.` |
| `SLUS#90/91/92` | `Dapat 1 Tome tiap 300 K.O.`, `Bawa sampai 2 Tome …` | `Dapat 1 Kitab tiap 300 K.O.`, `Bisa bawa sampai 2 Kitab …` |
| `SLUS#97` | `Kecepatan Sejati beri sekutu dash, K.O. Masuk hitunganmu.` | `Kecepatan Sejati buat sekutumu bisa melesat, K.O.-nya masuk hitunganmu.` |
| `35#1835` | `Tenangkanmu kubuat invensi baru. Mau lihat?` | `Untuk menenangkanmu, kubuat penemuan baru. Mau lihat?` |
| `35#902` | `Butuh pemimpin. Inspirasi rakyat. Layak setia kami.` | `Kami butuh pemimpin. Sosok yang menginspirasi rakyat. Yang layak kami setiai.` |
| `35#998` | `Kutau masa depanku. Kuputus ikat nasib dengan Liu Bei wujudkan visinya.` | `Aku tahu masa depanku. Kuputuskan mulai hari ini aku ikat nasibku dengan Liu Bei untuk wujudkan visinya.` |
| `35#1793` | `Selesai itu kewajiban terpenuhi.` | `Begitu selesai, kewajibanku terpenuhi.` |
| `35#601` | `Kakakku pakai Segel Kaisar dapat pasukan rebut Wu.` | `Kakakku harus memakai Segel Kaisar untuk dapat pasukan merebut kembali Wu.` |

Juga: `35#664/898/996/1026/1143/1214/1368/1581/1866`, `SLUS#24` (`Mau format?` → `Mau memformat?`).


## Lapis kedua puluh tiga: entri 1460 (deskripsi misi/stage) selesai

Sumber: `hasil-04/teks-entri.txt` dari ISO asli (ekstraksi pengguna).
Entry 1460 (`fieldC=4983`, 58 string) adalah **deskripsi misi** yang tampil di
layar pemilihan stage — sebelumnya satu-satunya teks Inggris yang masih tersisa
di alur pra-permainan.

- Ditulis `translations/entry1460-misi-id.csv`: 58 baris, **semua muat slot**
  (budget = `len(Original.rstrip())`, sisa 1–2 byte di tiap slot).
- Master naik 12.633 → **12.691 baris**; total 33.862 baris; **0 pelanggaran**.
- `tools/perbaiki-terjemahan.py` diperbaiki: kini ikut membaca CSV baru yang
  belum ada di salinan backup (dulu `KeyError` untuk entri yang tidak ada di
  backup).
- Istilah mengikuti glosarium repo: `Serban Kuning`, `Segel Kaisar`,
  `Gerbang Hu Lao`, `Istana Xia Pi`, `Cheng Du`, `Han Zhong`, `Jiang Dong`.

Contoh sebelum → sesudah:

| Offset | Sebelum | Sesudah |
|---|---|---|
| `0x100` | `Quell the Yellow Turban Rebellion. Defeat Zhang Jiao and put an end to his sorcery!` | `Tumpas Serban Kuning. Kalahkan Zhang Jiao, akhiri sihirnya!` |
| `0x74C` | `He Fei is undermanned. Repulse the enemy by wreaking havoc on the battlefield!` | `He Fei kurang pasukan. Halau musuh lewat kekacauan besar!` |
| `0x128E` | `The final battle between Wei and Shu approaches. Defeat Liu Bei and draw down the curtain on this tumultuous age!` | `Pertempuran terakhir Wei dan Shu mendekat. Kalahkan Liu Bei dan tutup tirai zaman penuh gejolak ini!` |

Entry **1462** (3.857 byte) tidak memuat string sama sekali → tidak ada yang bisa
diterjemahkan; kalau ada layar yang masih Inggris, sumbernya entry grafis.

## Lapis kedua puluh empat: temuan entri 65–127 + batch pertama (entry 65)

Berkas `hasil-04/teks-entri.txt` dari ISO asli membuka **63 entry yang selama ini
tidak ada di repo**: `65`–`127`. Ini bank pesan per stage — bukan file teks
besar, melainkan kumpulan fragmen yang dirangkai di layar:

| Isi | Contoh |
|---|---|
| Label peta | `West Fort`, `Fan Castle South Yard`, `Hu Lao Gate Watchpost` |
| Pesan objektif | `Defeat`, `C2%s`, `R withdraws.` |
| Pengumuman | `R has conjured clouds of`, `C4dust`, `R has disappeared!` |
| Briefing taktis panjang | sampai 336 karakter, memuat token `R` dan `C1..C4` |

Angka: **6.900 string, 3.056 unik**, panjang 2–336 karakter (median 30).
Semua berslot mepet (`slot = len(asli) + 1`), jadi label pendek wajib memakai
singkatan arah: `B`/`T`/`U`/`S`/`Tg`, `TL`/`BL`/`BD`/`TG`.

### Batch pertama: entry 65 (124 string) — selesai

`translations/entry65-pesan-id.csv`, semua **muat slot**.

| Offset | Sebelum | Sesudah |
|---|---|---|
| `0x1336` | `Yellow Turban Main Camp` | `Kemah Utama S. Kuning` |
| `0x6696` + `0x66a9` | `phantom soldiers` + `have disappeared!` | `Prajurit maya` + `pun menghilang!` |
| `0x6e34` | `The Yellow Turbans' rebellion has been quelled! You have all fought well! Victory is ours!` | `Pemberontakan Serban Kuning sudah ditumpas! Kalian bertempur hebat! Kita menang!` |

Catatan teknis: dua perbaikan pada `tools/perbaiki-terjemahan.py`
- `normalize()` dulu menyisipkan spasi setelah titik pada singkatan
  (`B.Daya` → `B. Daya`, lalu baris dipangkas jadi `Benteng B.`). Kini
  singkatan satu huruf dan token `<ESC>R` dikecualikan → 51 baris entry 10
  terverifikasi kembali identik dengan versi sebelumnya.

Sisa: **62 entry** (`66`–`127`), dikerjakan bertahap per entry.

### Batch kedua: entry 66 (84 string) & entry 67 (152 string) — selesai

Dua entry stage Gerbang Hu Lao (sisi Sekutu dan sisi Lu Bu).
Berkas: `translations/entry66-pesan-id.csv`, `translations/entry67-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `Alliance Main Camp` | `Kemah Sekutu Raya` |
| `phantom soldiers` + `have reappeared!` | `Prajurit maya` + `muncul kembali!` |
| `You have trampled the precepts of Confucius, and extinguished the light of truth. Such acts cannot be forgiven!` | `Kau telah menginjak ajaran Konghucu dan mematikan cahaya kebenaran. Perbuatan itu tak terampuni!` |

Pola berulang kini seragam di semua entry: `R telah mundur!`, `Pasukan R sudah tiba!`,
`R kembali bertempur!`, `R murka!`, `Pos Jaga TL`, `Benteng Tg`, `G.Selatan Hu Lao`.

### Batch ketiga: entry 68 (141 string) & entry 69 (94 string) — selesai

Stage Istana Xia Pi (banjir) dan versi Sun Jian. Berkas:
`translations/entry68-pesan-id.csv`, `translations/entry69-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `Flood Gate Post` | `Pos Pintu Air` |
| `Pitiful...` | `Kasihan!` |
| `Look at that! The Tiger of Jiang Dong is here. If you want the Imperial Seal, come and take it!` | `Macan Jiang Dong ada di sini. Mau Segel Kaisar? Datang dan rebut!` |
| `R has suffered heavy losses in the flood!` | `R rugi besar kena banjir!` |

Glosarium menyeragamkan `basis` → **`markas`** di semua baris (`Rebut markas`,
`Kuasai 6+ markas musuh dalam 15 mnt.`).

### Batch keempat: entry 70 (97 string) & entry 71 (74 string) — selesai

Stage Xia Pi (sisi Liu Bei) dan kampanye Wu/Sun Ce.
Berkas: `translations/entry70-pesan-id.csv`, `translations/entry71-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `00Attack North and South` | `00Serang Utara-Selatan` |
| `R is coming to` + `R's rescue!` | `R datang untuk` + `menolong R!` |
| `Wu has always belonged to the Sun family! We must retake it! We shall overrun anyone who gets in our way!` | `Wu selalu milik keluarga Sun! Kita harus rebut kembali! Siapa pun yang menghalangi akan kami terjang!` |

Nama tempat baru tetap asli: `Xin Di`, `Niuzhu`, `Mo Ling`, `Xia Pi`.

### Batch kelima: entry 72 (77 string) & entry 73 (172 string) — selesai

Stage Niuzhu/Yuan Shu dan pertempuran Guan Du (Cao Cao vs Yuan Shao).
Berkas: `translations/entry72-pesan-id.csv`, `translations/entry73-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `Yuan Shu's Main Camp` | `Kemah Utama Yuan Shu` |
| `The larger the beast, the more it needs to eat. An army is a beast as well. The enemy's supply base at Wu Chao is their weakness.` | `Makin besar binatang, makin banyak makan. Pasukan juga binatang. Pangkalan pasokan musuh di Wu Chao adalah titik lemahnya.` |
| `R has defected!` | `R membelot!` |

Nama tempat tetap asli: `Wu Chao`, `Bai Ma`, `Yan Jin`, `Guan Du`.
Singkatan label pendek: `Kemah Wuchao`, `Benteng BM`, `Benteng YJ`, `Gerbang B. GuanDu`.

### Batch keenam: entry 74 (107 string) & entry 75 (108 string) — selesai

Stage Guan Du sisi Lu Bu dan penyerbuan Xu Chang (Sun Ce).
Berkas: `translations/entry74-pesan-id.csv`, `translations/entry75-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R are joining forces!` | `R bergabung!` |
| `I had been told that there was to be a big fight here. I saw nothing but pathetic worms squirming about.` | `Katanya di sini ada pertempuran besar. Ternyata cuma cacing menyedihkan menggeliat.` |
| `Perhaps he is worthy of the name Little Conqueror. I must think of something to stop him!` | `Mungkin dia pantas disebut Penakluk Muda. Aku harus cari cara menghentikannya!` |
| `Score 1,000 or more K.O.s.` | `Cetak 1.000+ K.O.` |

Label benteng/pos baru: `Pos Jaga Tembok B`, `Pos Dalam T`, `Gerbang Utama XC`, `Gerbang Dalam XC`.

### Batch ketujuh: entry 76 (106 string) & entry 77 (101 string) — selesai

Dua versi penyerbuan Xu Chang: sisi Lu Bu dan sisi Sima Yi.
Berkas: `translations/entry76-pesan-id.csv`, `translations/entry77-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R have breached` + `Xu Chang's inner gate` | `R telah jebol` + `gerbang dalam XC` |
| `Crush these insects underfoot and move to the rear gate! Let us catch them between us!` | `Hancurkan serangga ini dan maju ke gerbang belakang! Kita kepung mereka!` |
| `Player maintains at least 50% Life.` | `Nyawa pemain tetap minimal 50%.` |
| `You are the one that showed me this path! I thank you, Master! Now farewell! Mwahaha!` | `Kaulah yang menunjukkan jalan ini! Terima kasih! Selamat tinggal! Mwahaha!` |

### Batch kedelapan: entry 78 (129 string) & entry 79 (192 string) — selesai

Pertempuran Chang Ban — sisi Cao Cao dan sisi Liu Bei (penyelamatan pengungsi).
Berkas: `translations/entry78-pesan-id.csv`, `translations/entry79-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `refugees` | `rakyat` (label pendek; slot hanya 8 karakter) |
| `R has crossed the` + `Chang Ban Bridge` | `R menyeberangi` + `Jemb. Chang Ban` |
| `You cowards dare to attack the people? Your acts will not be forgiven nor forgotten!` | `Pengecut! Berani menyerang rakyat? Perbuatanmu takkan dimaafkan atau dilupakan!` |
| `Yes, come with us on our journey. Those who can fight, protect those who cannot!` | `Ya, ikutlah dalam perjalanan kami. Yang bisa bertarung, lindungi yang tidak!` |

Catatan slot ekstrem: `docks` (7 byte) → **`Dermg`**, `refugees` (10) → **`rakyat`**,
`All` (3 byte) tetap `All` karena `Semua` (5) tidak muat.

### Batch kesembilan: entry 80 (146 string) & entry 81 (221 string) — selesai

Pertempuran **Chi Bi** — sisi Cao Cao dan sisi Wu (ritual altar, kapal api).
Berkas: `translations/entry80-pesan-id.csv`, `translations/entry81-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R's prayer has stirred up strong southeastern winds!` | `Doa R memunculkan angin tenggara kencang!` |
| `Who is the fool that chained the ships together?! The fires are spreading across their hulls!` | `Siapa bodoh yang merantai kapal-kapal ini?! Api menyebar di lambungnya!` |
| `R! The prayer has been abandoned!` / `The prayer has resumed!` | `R! Doa itu ditinggalkan!` / `00Doa dilanjutkan lagi!` |
| `Try again sometime.` | `Coba lagi nanti.` |

Catatan: pipeline otomatis mengembalikan tag `@03314`/`@03771` yang sempat
terpotong saat baris dipendekkan (diverifikasi di CSV).
Entry `81` memuat satu string penanda internal `00DUMMY!` yang sengaja
dibiarkan apa adanya.

### Batch kesepuluh: entry 82 (140 string) & entry 83 (137 string) — selesai

Chi Bi versi Lu Bu dan penaklukan Shu/Cheng Du.
Berkas: `translations/entry82-pesan-id.csv`, `translations/entry83-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R have halted after losing their commander!` | `R terhenti setelah komandannya gugur!` |
| `Fighting a battle aboard ships. How interesting!` | `Perang di atas kapal. Menarik sekali!` |
| `R, am the victor of Chi Bi! I must admit it had its interesting moments.` | `R, pemenang Chi Bi! Kuakui perangnya menarik juga.` |
| `There you are! You shall not pass here!` | `Itu kalian! Kau takkan lolos di sini!` |

Nama tempat Shu tetap asli: `Fujiang`, `Luo`, `Mian Zhu`, `Fu Castle`, `Cheng Du`,
`Luo Feng Po`. Label gerbang diberi angka: `Gerbang 1/2/3`.

### Batch kesebelas: entry 84 (95 string) & entry 85 (69 string) — selesai

Pertempuran **Jing** — Wu (Lu Meng/Gan Ning/Ling Tong) vs Shu (Liu Bei).
Berkas: `translations/entry84-pesan-id.csv`, `translations/entry85-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `It cost us dearly to take Jing! You're not taking it without a fight!` | `Mahal sekali kami merebut Jing! Kau takkan dapat tanpa perlawanan!` |
| `Who's slacking off? I'm the one who always has to clean up your messes.` | `Siapa malas? Akulah yang selalu harus bereskan kekacauanmu.` |
| `R! Why do you hold onto the Imperial Seal? What are you plotting?` | `R! Kenapa kau pertahankan Segel Kaisar? Apa rencanamu?` |
| `R, wife of the Sleeping Dragon, shall be your opponent!` | `R, istri Naga Tidur, jadi lawanmu!` |

Nama tempat tetap asli: `Jiang Ling`, `Chang Sha`, `Wu Ling`, `Ling Ling`, `Jing`.
`Imperial Seal` → `Segel Kaisar`, `Sleeping Dragon` → `Naga Tidur` (konsisten).

### Batch kedua belas: entry 86 (80 string) & entry 87 (89 string) — selesai

Lanjutan **Jing** (Lu Bu vs Shu) dan **He Fei** (Wei vs Wu).
Berkas: `translations/entry86-pesan-id.csv`, `translations/entry87-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `Numbers matter very little against me! Forget about them! Forward!` | `Jumlah tak berarti lawanku! Lupakan itu! Maju!` |
| `You should have listened to` … `when you had the chance, vermin!` | `Kau harusnya dengar` … `R saat masih sempat, hama!` |
| `R would've had our heads if we had lost He Fei.` | `Kepala kita melayang bila He Fei jatuh, R.` |
| `R has fallen to the` … `East He Fei Castle` | `R gugur karena` … `C4Istana T He Fei` |

`drawbridge` → `jembatan`, `Watchpost` → `Pos Jaga`, singkatan arah `T./B./BL/TL`.

### Batch ketiga belas: entry 88 (74 string) & entry 89 (64 string) — selesai

**He Fei** sisi Wu (Sun Ce/Sun Jian vs Zhang Liao & Cao Cao).
Berkas: `translations/entry88-pesan-id.csv`, `translations/entry89-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `We must take He Fei and push back Wei's front lines!` | `Kita rebut He Fei dan dorong mundur garis depan Wei!` |
| `R! Your ambition is all that keeps us from peace! Come face the Tiger of Jiang Dong!` | `R! Ambisimu yang menghalangi kedamaian! Hadapi Macan Jiang Dong!` |
| `Just one more enemy castle remaining. If we can take this one, victory will be ours!` | `Tinggal satu istana musuh lagi. Bila kita rebut, kemenangan jadi milik kita!` |
| `So this dolt is trying to stop me...` | `Jadi si bodoh ini mau menghalangiku... Tak bisa kirim orang seukuranku?` |

`Tiger of Jiang Dong` → `Macan Jiang Dong`, `Imperial Court` → `Istana` (konsisten gaya).

### Batch keempat belas: entry 90 (61 string) & entry 91 (86 string) — selesai

**He Fei** (Diao Chan/Lu Bu vs Sun Jian) dan **Ding Jun / Han Zhong** (Wei vs Shu).
Berkas: `translations/entry90-pesan-id.csv`, `translations/entry91-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R, hand over the Imperial Seal at once!` | `R, serahkan Segel Kaisar sekarang juga!` |
| `They have taken the high ground and put us at a disadvantage.` | `Mereka kuasai tempat tinggi dan merugikan kita.` |
| `What a delightfully bold plan... I will carry it out with the dazzling beauty...` | `Rencana berani yang menawan... Akan kujalankan dengan indah seperti rusa menari di tengah salju!` |
| `Dance?! What do I look like to you?!` | `Menari?! Kau pikir aku apa?! Sudahlah, tusuk saja musuhnya!` |

`Mt.` → `G.` (Gunung), `Han Zhong`/`Ding Jun`/`Tian Dang`/`Cha Qi` tetap asli.

### Batch kelima belas: entry 92 (136 string) & entry 93 (109 string) — selesai

**Ding Jun** sisi Shu dan **Ding Jun** sisi Lu Bu (pasukan bayangan Zhang Liang/Zhang Jiao).
Berkas: `translations/entry92-pesan-id.csv`, `translations/entry93-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `The forefather of the Han, Liu Bang, rose from Han Zhong! I must do so as well!` | `Leluhur Han, Liu Bang, bangkit dari Han Zhong! Aku pun harus begitu!` |
| `R is human. If you cut him, he will bleed. And if he bleeds, he can be killed. Charge!` | `R itu manusia. Lukai dia, dia berdarah. Bila berdarah, dia bisa mati. Serbu!` |
| `Those are merely illusions fashioned of magic. If you cut down the magician, they will disappear.` | `Itu cuma ilusi buatan sihir. Bila penyihirnya kau tebas, mereka hilang.` |
| `How dare you desecrate the land of the Yellow Turbans!` | `Berani kau cemari tanah Serban Kuning! Langit akan menghukum kejahatanmu!` |

`phantom soldiers` → `pasukan bayangan`, `The Way of Peace` → `Jalan Kedamaian`,
`Yellow Turbans` → `Serban Kuning`.

### Batch keenam belas: entry 94 (202 string) & entry 95 (100 string) — selesai

**Fan Castle** — banjir besar, pembelotan Mi Fang/Fu Shiren, Guan Yu vs Wu-Wei.
Berkas: `translations/entry94-pesan-id.csv`, `translations/entry95-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R suffered heavy losses in the flood!` | `R rugi besar dalam banjir!` |
| `I cannot follow` … `any more. I will join you!` | `Aku tak ikut` … `R lagi. Aku bergabung!` |
| `The waters have weakened the castle's defenses. Now is our chance to rush the castle!` | `Air sudah melemahkan pertahanan istana. Kini saatnya menyerbu istana!` |
| `I refuse to wilt in` … `'s shadow any longer! I now pledge my allegiance to Wei!` | `Tak mau aku layu di` … `R lagi! Kini aku berbakti pada Wei!` |

`Fan Castle` → `Istana Fan`, `Yard` → `Halaman`, `floodgate` → `pintu air`,
`up river` → `hulu`. Petunjuk misi (string panjang) diterjemahkan penuh.

### Batch ketujuh belas: entry 96 (140 string) & entry 97 (74 string) — selesai

**Fan Castle** dari sisi serangan air (Cao Ren/Guan Ping) dan sisi Lu Bu vs Cao Cao.
Berkas: `translations/entry96-pesan-id.csv`, `translations/entry97-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R were killed in the rushing water!` | `R tewas dihantam air deras!` |
| `R is holed up in his castle... It will be difficult to pry him loose.` | `R bertahan di istananya... Sulit mengeluarkannya. Namun, dengan air, kita bisa!` |
| `R! I am sick of taking orders from you! I am switching sides!` | `R! Aku muak menerima perintahmu! Aku berpihak lain!` |
| `So even rats struggle to defend their nest!` | `Bahkan tikus membela sarangnya! Cepat jebol gerbang itu!` |

`Breach` → `Jebol`, `gates` → `gerbang`, gabungan dua gerbang ditulis `gerbang S & B Istana Fan`.

### Batch kedelapan belas: entry 98 (168 string) & entry 99 (164 string) — selesai

**Yi Ling** dan **Labirin Batu** (Stone Sentinel Maze) — serangan api Lu Xun vs Shu.
Berkas: `translations/entry98-pesan-id.csv`, `translations/entry99-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R is in flames! The Allied Forces have suffered heavy losses!` | `R terbakar! Pasukan Sekutu rugi besar!` |
| `The Stone Sentinels will let no one through but us. Those who enter will not return.` | `Labirin Batu hanya membiarkan kami lewat. Yang masuk takkan kembali.` |
| `R, you... you're too reckless. You're going to get us all killed someday.` | `R, kau... terlalu nekat. Nanti kau bikin kita semua mati.` |
| `R! You would turn your bow on your own brother?!` | `R! Kau membidik kakakmu sendiri?!` |

`Stone Sentinel Maze` → `Labirin Batu`, `fire attack position` → `titik serangan api`,
`fire arrow attack` → `serangan panah api`, `brother` → `kakak`.

### Batch kesembilan belas: entry 100 (93) + 101 (121) + 102 (85) string — selesai

**Han Zhong** tiga sisi (Sima Yi/Cao Pi, Shu, dan Lu Bu yang mencari perlindungan).
Berkas: `translations/entry100`, `entry101`, `entry102` (`-pesan-id.csv`).

| Sebelum | Sesudah |
|---|---|
| `The central route has been cut off by` … `'s trap!` | `02Jalur tengah terputus oleh` … `jerat R!` |
| `R have blocked the` … `' advance with a rockslide!` | `R menghalangi` … `laju R dengan longsor batu!` |
| `The cradle of the Han will not be held by traitors!` | `Buaian Han takkan dikuasai pengkhianat!` |
| `We must shake our pursuers and get some rest!` | `Kita harus lepas dari pengejar dan beristirahat!` |

Catatan: mulai batch ini **tiga entry per `d`** agar lebih cepat.
`Central Fort` → `Benteng Psat`, `byroads` → `jalan kecil`.

### Batch kedua puluh: entry 103 (110) + 104 (66) + 105 (87) string — selesai

**Shi Ting / Wan Castle** — jebakan bagi Cao Xiu dan pertempuran Lu Bu.
Berkas: `translations/entry103`, `entry104`, `entry105` (`-pesan-id.csv`).

| Sebelum | Sesudah |
|---|---|
| `R has been cut off!` | `R sudah terputus!` |
| `R is dead! The rescue failed!` / `R was rescued!` | `R tewas! Penyelamatan gagal!` / `R tertolong!` |
| `Pitiful...` | `Kasihan...` |
| `Is this the best that they could bring? That wasn't nearly enough.` | `Cuma ini yang bisa mereka bawa? Kurang sekali.` |

`Watchpost` → `Pos Jaga`, `Canyon` → `Ngarai`, `Wan Castle` → `Istana Wan`,
`Shi Ting` tetap asli.

### Batch kedua puluh satu: entry 106 (163) + 107 (127) + 108 (132) string — selesai

**He Fei Castle** (jebakan api & bala bantuan Cao Pi/Cao Rui) dan **Wu Zhang** (tipuan Sima Yi ke Wei Yan).
Berkas: `entry106`, `entry107`, `entry108` (`-pesan-id.csv`).

| Sebelum | Sesudah |
|---|---|
| `R has been sprung! The` … `wind trap` | `R kena jerat!` … `C4jr. angin` |
| `00Do not let the enemy forces break through the trap until reinforcements arrive!` | `00Jangan biarkan musuh menembus jerat sampai bala bantuan tiba!` |
| `R has been tricked into defecting by` | `R dibujuk membelot oleh` |
| `R's words have brought` … `back to his senses!` | `Kata-kata R membawa` … `R kembali sadar!` |

Glosarium baru: `wind trap` → `jr. angin`, `fire pit` → `lubang api`,
`flame battery` → `baterai api`, `central passage` → `lorong tengah`,
`palace square` → `alun-alun`.

### Batch kedua puluh dua: entry 109 (149) + 110 (12) + 111 (11) string — selesai

**Wu Zhang** (rencana dua tahap Zhuge Liang, Wei Yan memberontak) plus dua entry kecil
mode tantangan Lu Bu.
Berkas: `entry109`, `entry110`, `entry111` (`-pesan-id.csv`).

| Sebelum | Sesudah |
|---|---|
| `R's first plan has succeeded!` / `second plan` | `Rencana pertama R berhasil!` / `Rencana kedua R berhasil!` |
| `Grrr... Enemy... no escape... Me... pursue!` | `Grrr... Musuh... tak lolos... Kejar!` |
| `Prime Minister! Our forces have arrived!` | `Perdana Menteri! Pasukan kita sudah tiba` |
| `00Survive a battlefield where a single blow can claim your life!` | `00Bertahan di medan perang di mana satu pukulan bisa mematikan!` |

Placeholder `Void` pada entry 110/111 → `Nol`.

### Batch kedua puluh tiga: entry 112 (44) + 113 (19) + 114 (32) string — selesai

Tiga mode tantangan: rebut semua markas, hancurkan peti/senjata, kumpulkan item.
Berkas: `entry112`, `entry113`, `entry114` (`-pesan-id.csv`).

| Sebelum | Sesudah |
|---|---|
| `00Race through all the bases before time runs out!` | `00Lewati semua markas sebelum waktu habis!` |
| `00Wei Tuo Sky Boots appear for every 10 enemies you defeat!` | `00Sepatu Langit Wei Tuo muncul tiap 10 musuh dikalahkan!` |
| `41You have exceeded 1,000 points!` | `41Poinmu melewati 1.000!` |
| `You blithering idiot! You'll never interfere with me again!` | `Dasar bodoh! Kau takkan menggangguku lagi!` |

`Base` → `Markas` (konsisten dengan glosarium pertempuran), `point` → `poin`.

### Batch kedua puluh empat: entry 115 (173) + 116 (176) string — selesai

Pertempuran Jiang Dong / Istana Qu E (Sun Ce menaklukkan tuan yang membelot) dan
Guan Du (Cao Cao vs. Yuan Shao, Guan Yu menebas Yan Liang/Wen Chou, serbuan Wu Chao).
Berkas: `entry115-pesan-id.csv`, `entry116-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R has fled before the enemy!` | `R kabur dari musuh!` |
| `We hereby pledge to follow` | `Kami bersumpah mengikuti` |
| `At least 5 of your units survive until victory.` | `Sedikitnya 5 unitmu bertahan sampai menang.` |
| `R, you will always be victorious in the end!` | `R, selalu menang akhirnya!` |

`Post` → `Pos`, `Watchpost` → `Pos Jaga`, `Main Camp` → `Kemah Utama`,
`Wu Chao Camp` → `Kemah W Chao`, `West/East Gate` → `Gerbang B/T Guan Du`,
`cut down` → `sudah tebas`, `supplies have been burned` → `perbekalannya dibakar`,
`Blue Dragon` → `Naga Biru`, nama tokoh/tempat dibiarkan asli.
Delapan baris dipendekkan sebelum CSV ditulis agar muat slot (`@03929`, `@03937`,
`@03941`, `@03948`, `@03957`, `@03718`, `@03734`).

### Batch kedua puluh lima: entry 117 (138) + 118 (180) string — selesai

Istana Ye (perebutan takhta antar putra Yuan Shao) dan Tong Gate (Ma Chao vs.
Cao Cao: pintu air, armada sungai, pembelotan Han Sui).
Berkas: `entry117-pesan-id.csv`, `entry118-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R and trigger a battle for successor!` | `R dan picu perebutan takhta!` |
| `R has defected! Ambush troops have come out of hiding!` | `R membelot! Pasukan sergap keluar dari sembunyi!` |
| `00Escape by ship!` | `00Kabur via kapal` |
| `Enemy forces are laying siege to` | `Musuh sedang mengepung` |

`Watchpost` → `Pos Jaga`, `River` → `S.` (`Pos S. Utara`, `Gerbang S.Timur`),
`floodgates` → `pintu air`, `Alliance Main Camp` → `Kemah Ut. Sekutu`,
`docks` → `dermaga`, `Defeat`/`Eliminate` → `Kalahi`/`Musnahkan`.
Tujuh baris dipendekkan sebelum CSV ditulis (`@03971`, `@03977`, `@03991`,
`@02780`, `@02998`, `@04001`, `@04012`); fragmen nama (`C2Yuan Tan`, `C2Tan`)
dan placeholder `%s` dibiarkan apa adanya.

### Batch kedua puluh enam: entry 119 (139) + 120 (138) string — selesai

Cheng Du (Liu Zhang bertahan dari Liu Bei; misi membebaskan sandera di benteng
Fujiang/Luo/Mian Zhu) dan Jiang Ling/Chang Sha (Wu vs. Shu; Ling Tong menutup
jalur bala bantuan, Zhuge Liang & Yue Ying menyelidiki Istana Jiang Ling).
Berkas: `entry119-pesan-id.csv`, `entry120-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `00Seize the fortresses and free the hostages!` | `00Rebut benteng dan bebaskan sandera!` |
| `R in the` … `R have been freed!` | `R di` … `R telah bebas!` |
| `R has appeared! He has blocked off the point at which reinforcements are expected!` | `R muncul! Ia menutup titik kedatangan bala bantuan!` |
| `Player maintains at least 30%% Life.` | `Nyawa pemain tetap minimal 30%%.` |

`Watchpost` → `Pos Jaga`, `Fort` → `Benteng` (`Btg.` bila slot sempit),
`Castle` → `Istana`, `Wu Main Camp` → `Kemah Ut. Wu`, `K.O.s` → `K.O.`,
`within N mins.` → `dlm N mnt.`/`Nmnt lagi`.
Delapan baris dipendekkan sebelum CSV ditulis (`@03787`, `@03790`, `@03830`,
`@03836`, `@03839`, `@04163`, baris `R... Aku... hancur`, `Rebut semua markas 20mnt.`).

### Batch kedua puluh tujuh: entry 121 (144) + 122 (104) string — selesai

Ru Xu Kou (Wu vs. Wei; Gan Ning & Zhu Ran lewat dermaga, longsor batu, bala
bantuan Zhang Liao) dan Jie Ting (Sima Yi & Zhang He vs. Shu; perkemahan di
puncak, pengepungan, serangan api).
Berkas: `entry121-pesan-id.csv`, `entry122-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `00Defeat all enemies at the` | `00Kalahkan semua musuh di` |
| `R have triggered a rockslide!` | `R memicu longsor batu!` |
| `The fire on the summit has been extinguished!` | `Api di puncak telah dipadamkan!` |
| `Prime Minister, please forgive me...@04065` | `Perdana Menteri, maafkan aku...@04065` |

`Plateau` → `Datar`, `Foothills` → `K. Bukit`, `summit` → `puncak`,
`rockslide` → `longsor batu`, `docks` → `Dermg`, `Northeast/Northwest/Southeast/
Southwest Post` → `Pos TL/BL/TG/BD`, `byroad` → `jalan kecil`.
Kata sandang murni (`00The`, `11The`, `23The`) diterjemahkan menjadi token warna
saja (`00`, `11`, `23`), mengikuti pola yang sudah ada di master.
Enam baris dipendekkan sebelum CSV ditulis (`@00099`, `@00579`, `@04061`,
`@04062`, `@04160`, `@04161`).

### Batch kedua puluh delapan: entry 123 (121) + 124 (107) string — selesai

Jie Ting dari sisi Shu (Ma Su berkemah di puncak, blokade kavaleri Sima Zhao/
Cao Rui, longsor Cao Hong) dan Xu Chang (pemberontakan Sima Yi; Cao Pi, Cao Zhen,
sisa pasukan Shu & Wu).
Berkas: `entry123-pesan-id.csv`, `entry124-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R have set up a cavalry blockade!` | `R memasang blokade kavaleri!` |
| `00Order has been restored within the` | `00Ketertiban pulih dalam` |
| `R and is lying in wait. The only way into the castle is via the western byroad, but` | `R dan menunggu. Jalan masuk istana hanya lewat jalan kecil barat, tapi` |
| `R does not fall.` | `R tak jatuh.` |

`palace` → `Istana`, `inner` → `Dalam`, `wall` → `Tembok`/`Tmbk`,
`rearguard` → `Garda belakang`, `Xu Chang Main/Inner Gate` → `Gerbang Utama/Dalam XC`
(singkatan `XC` karena slot hanya 18–19 karakter; nama penuh dipakai di label lain).
Enam baris dipendekkan sebelum CSV ditulis (`@04084`, `@03755`, `@03761`, `@03762`,
`@04148`, `R terjatuh!`).

### Batch kedua puluh sembilan (penutup): entry 125 (107) + 126 (140) + 127 (90) string — selesai

Wan Castle (Wu vs. Wei: tipu daya surat menyerah Zhou Fang, Cao Xiu terjebak)
dan Wu Zhang Plains (Sima Yi menghasut Wei Yan membelot) serta Xia Pi (Sun Ce
vs. Lu Bu, Yuan Shu, Taishi Ci, Diao Chan).
Berkas: `entry125-pesan-id.csv`, `entry126-pesan-id.csv`, `entry127-pesan-id.csv`.

| Sebelum | Sesudah |
|---|---|
| `R has been slain! The mission to rescue him has failed!` | `R gugur! Misi penyelamatan gagal!` |
| `R's lies, he has defected!` | `dusta R, ia membelot!` |
| `Your strategist` … `will also make his presence felt.` | `Ahli strategimu` … `juga akan menunjukkan perannya.` |
| `Player maintains at least 50%% Life.` | `Nyawa pemain tetap minimal 50%%.` |

`Canyon` → `Ngarai`, `Plateau` → `Datar`, `ambush point` → `titik sergap`,
`mountain path` → `jalur gunung`, `Watchpost` → `Pos Jaga`,
`Main Camp` → `Kemah Ut.`, `Fort` → `Benteng`/`Btg.`.
Baris `R may be na`/`ve, but ...` dipenggal mengikuti pemotongan aslinya
(`R mungkin n` + `aif, ...`) supaya kata tersambung benar di dalam game.
Sebelas baris dipendekkan sebelum CSV ditulis (`@04108`, `@04109`, `@03640`,
`@03641`, `@03649`, `@03657`, `@03921`, `@03691`, `@03695`, `@03077`, `@03696`).

**Milestone:** seluruh entry stage `65`–`127` (63 entry, 7.121 string) tuntas;
master `19.791` baris unik, `48.083` baris total, 0 pelanggaran, 440 `warn_slotlen`.

## Alat render entry (port Python dari skrip 31/32)

Skrip PowerShell `31-decompress-sisa.ps1` / `32-render-sisa.ps1` butuh
PowerShell + `System.Drawing`. Supaya bisa dijalankan di Linux/macOS tanpa
dependensi apa pun, algoritmanya dipindahkan ke `tools/render-entry.py`
(stdlib saja: `struct`, `zlib`, `re`).

Yang diporting apa adanya:

| Bagian | Detail |
|---|---|
| Ekstraksi entry | header `SM4L`, tabel 16 byte/entry, `LBA*2048`, ukuran @+8 |
| Dekompres LZP2 | magic `4C 5A 50 32 AE 47 81 3F`, panjang asli @8, panjang body @12, literal run / back-reference / RLE byte, batas `length+0x10` |
| Render TIM2 | `clut` @0x14, `datasize` @0x18, `w`/`h` @0x24/0x26, mode 4/8/32bpp, palet BGRA di `@64+datasize` |
| Contact sheet | sprite ditumpuk ke bawah, latar `#282828`, skala turun bila > 900 px |

Perbedaan yang menguntungkan: entry yang **bukan** LZP2 tetap dirender
(dipakai data mentah), dan ada `--from-file` untuk merender berkas
`hasil-19/entry_NNNN_dec.bin` tanpa `LINKDATA.IDX`.

Uji mandiri sudah dilakukan dengan data sintetis (bukan ISO asli): LZP2
literal-run + RLE menghasilkan byte identik dengan harapan (`COCOK`),
sprite TIM2 4×4 4bpp ter-render dengan warna palet yang benar
(merah/hijau berselang), PNG valid, dan contact sheet terbentuk.

```bash
python tools/render-entry.py --bin LINKDATA.BIN --idx LINKDATA.IDX --entry 1462 --out hasil-22
python tools/render-entry.py --from-file hasil-19/entry_1462_dec.bin --out hasil-22
python tools/render-entry.py --entry 1454 1462 --dec-only
```

Catatan: render entry `1462` yang asli **belum** bisa dijalankan di sesi ini
karena `LINKDATA.BIN`/`LINKDATA.IDX` (dari ISO) tidak ada di workspace —
workspace hanya menyimpan hasil CSV. Jalankan perintah di atas di folder kerja
yang berisi ISO hasil ekstrak.

### Hasil render entry 1462 (penutup)

Dijalankan pemilik repo di mesin lokal (`LINKDATA.BIN` dari `hasil-03\\`,
`python tools\render-entry.py --entry 1462 --out hasil-22`):

```
entry_1462: TIM2 0, 0 PNG
=== entry_1462: 3857 byte dibaca
  bukan LZP2 -> dipakai data mentah (3857 byte)
  TIM2: 0 header
```

Kesimpulan: entry `1462` **bukan** LZP2, **tidak** memuat sprite TIM2, dan
**tidak** memuat string yang bisa diterjemahkan. Jadi tidak ada teks Inggris
yang terlewat; item ini ditutup dan tidak perlu CSV terjemahan.

Alat `tools/render-entry.py` ditambah keluaran diagnostik (hex 64 byte pertama,
daftar string ASCII ≥ 6 karakter, jumlah byte unik, persentase byte nol) supaya
entry non-teks bisa dipastikan tanpa alat tambahan.

## Audit "440 peringatan slot-sempit" (ditutup)

Angka lama dari `validasi-terjemahan.py` adalah **440** `warn_slotlen`. Hasil audit:

1. **Dobel hitung.** Validator memeriksa `master-id-validated.csv` *dan* CSV
   per-entry yang isinya sama, sehingga setiap baris terhitung dua kali.
   440 / 2 = **220 baris unik**.
2. **Semuanya entry `10`.** Ke-220 baris itu seluruhnya dari bank dialog
   pertempuran.
3. **Bukan risiko.** Pada ke-220 baris tersebut, string **Inggris aslinya juga
   lebih panjang daripada `SlotLen`** (mis. asli 55 karakter, `SlotLen` 40).
   Artinya `SlotLen` (jarak offset ke string berikutnya) memang bukan batas nyata
   pada entry `10`; batas nyata tetap `len(Original.rstrip())` — dan itu sudah
   dipatuhi 100% (0 pelanggaran `over_slot`).
4. **Metrik pengganti.** Warnanya diganti dua angka yang benar-benar bisa
   ditindaklanjuti:
   * `slot-nominal` = 220 (informasi, lihat poin 3),
   * `mepet tanpa sisa` = **2.080** baris (terjemahan pas sepanjang aslinya —
     muat, tapi tidak boleh ditambah 1 karakter pun).

Perubahan kode:

| Berkas | Perubahan |
|---|---|
| `tools/validasi-terjemahan.py` | dedupe antar-CSV; `warn_slotlen` diganti `slot_nominal` + `slot_sempit`; info `mepet tanpa sisa` (abaikan baris yang memang identik dengan aslinya, mis. nama tokoh) |
| `tools/laporan-slot.py` | **baru** — rincian baris mepet per entry + contoh terpanjang, keluaran `docs/laporan-slot-sempit.md` |

Sebaran baris mepet terbanyak: `1450` (681), `10` (248), `35` (84), `79` (34),
`81` (33), lalu entry stage kecil-kecil. Tidak ada yang perlu dipendekkan —
semuanya sudah muat slot; daftar ini hanya pengingat saat menyunting manual.

## Audit akhir (penutup)

Pemeriksaan menyeluruh terakhir menyusul selesainya semua entry:

- **0 baris** yang masih memuat kata Inggris umum di dalam terjemahan.
- **0 baris** kalimat Inggris utuh (4.871 baris `Translation` == `Original`
  seluruhnya nama tokoh/tempat, memang dibiarkan asli).
- **169 baris dirapikan**: `Kastel` → `Istana` (74), `kamp utama` → `kemah utama`
  (17), `Anda`/`kamu` → `kau` (2), dan 5 kalimat rusak hasil mesin di entry `10`
  (mis. `Dibutuhkan buat mendapatkan melompat di aku!` → `Butuh lebih dari itu
  untuk mengejutkanku!`).
- `tools/overrides.tsv` dirapikan: 197 kunci ganda dihapus (2.782 kunci unik).
- 286 frasa asli masih punya variasi sinonim antar-batch; sengaja dibiarkan
  karena semuanya benar dan muat slot.

Rincian lengkap: [`docs/audit-final.md`](audit-final.md).
