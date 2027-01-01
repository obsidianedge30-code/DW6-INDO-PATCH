# CARA PASANG — bahasa sederhana

Halaman ini ditulis dengan kalimat pendek dan kata sehari-hari.
Tujuannya: siapa pun bisa mengikuti, walau belum pernah mengoprek game.

---

## 1. Ini apa, singkatnya

Kamu punya file game Dynasty Warriors 6 untuk PS2.
Aslinya bahasanya Inggris.

Kami sudah menerjemahkan teksnya ke Bahasa Indonesia.
Terjemahan itu disimpan di repo ini.

Ada dua cara menikmatinya:

| Cara | Kamu perlu apa | Cocok untuk |
|---|---|---|
| **A. Pakai file game yang sudah jadi** (`DW6-ID.iso`) | File ISO yang sudah dipatch, dari orang lain | Yang cuma mau main |
| **B. Buat sendiri** | ISO game asli + komputer Windows | Yang mau membuat sendiri |

> Repo ini **tidak** berisi file game. Kami tidak membagikan game.
> Kamu harus punya file ISO game sendiri.

---

## 2. Cara A — paling gampang (5 menit)

Kalau kamu sudah punya file bernama `DW6-ID.iso`:

1. Buka aplikasi **PCSX2** di komputer.
2. Klik menu **CDVD**, pilih **ISO Selector**, klik **Browse**.
3. Pilih file `DW6-ID.iso`. Klik **Open**.
4. Klik **System**, lalu **Boot ISO**.
5. Main. Teksnya sudah Indonesia.

Selesai. Tidak ada langkah lain.

Kalau kamu main di PS2 asli (bukan komputer), lihat bagian 6.

---

## 3. Cara B — buat sendiri (30–60 menit)

Ikuti urutannya. Jangan lompat.
Kalau satu langkah error, berhenti dulu. Jangan lanjut.

### Yang harus ada

Centang satu per satu:

- [ ] Komputer **Windows** (bukan HP, bukan Mac, bukan Linux)
- [ ] **PowerShell** — sudah ada di Windows, tidak perlu dipasang
- [ ] **7-Zip** — kalau belum ada, unduh gratis di 7-zip.org
- [ ] **File ISO game versi USA** — kalau ragu, cek: versi USA punya kode `SLUS_217.74`
- [ ] Ruang kosong di disk **± 6 GB**
- [ ] Repo ini sudah diunduh (lihat langkah B1)

### B1. Ambil isi repo ini

Cara gampang tanpa aplikasi tambahan:

1. Buka halaman repo ini di GitHub.
2. Klik tombol hijau **Code**.
3. Klik **Download ZIP**.
4. Ekstrak ZIP-nya. Misalnya ke `D:\PROJECT-TRANSLATE`.

Sekarang di dalam folder itu ada `scripts`, `translations`, `tools`, `docs`.

### B2. Taruh file game di folder itu

1. Pindahkan file ISO game ke `D:\PROJECT-TRANSLATE`.
2. Ganti namanya jadi `dw6-usa.iso` (huruf kecil semua, supaya tidak salah ketik).

### B3. Buka PowerShell di folder itu

1. Buka folder `D:\PROJECT-TRANSLATE`.
2. Klik kanan di ruang kosong, pilih **Open in Terminal** atau **Buka PowerShell di sini**.
3. Ketik perintah `dir` lalu Enter.
4. Kamu harus melihat `dw6-usa.iso`, `scripts`, `translations`.

Kalau `dw6-usa.iso` tidak terlihat, kamu salah folder. Ulangi dari B2.

### B4. Keluarkan dua file besar dari ISO

Ketik satu baris, Enter, tunggu sampai selesai:

```powershell
7z x .\dw6-usa.iso -ohasil-03 LINKDATA.BIN LINKDATA.IDX
```

Sekarang ada folder baru `hasil-03`.
Isinya dua file: `LINKDATA.BIN` (besar, ratusan MB) dan `LINKDATA.IDX` (kecil).

Kalau perintah `7z` tidak dikenal: 7-Zip belum masuk PATH.
Ganti perintahnya jadi:

```powershell
& "C:\Program Files\7-Zip\7z.exe" x .\dw6-usa.iso -ohasil-03 LINKDATA.BIN LINKDATA.IDX
```

### B5. Pecah teks game

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\04-ambil-teks-entri.ps1
```

Tunggu. Muncul folder `hasil-04`.
Kalau selesai tanpa tulisan merah, lanjut.

### B6. Periksa terjemahan (penting)

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\35-validasi-csv.ps1 -TranslationCsv .\translations\master-id-validated.csv
```

Yang dicari: tulisan **0** bermasalah.

Kalau ada baris bermasalah, jangan lanjut. Baris itu akan tetap berbahasa Inggris.

### B7. Buat salinan file game

```powershell
Copy-Item .\dw6-usa.iso .\DW6-ID.iso
```

Sekarang ada dua file: asli dan salinan.
Kami **hanya** mengubah salinan. File asli aman.

### B8. Tempel terjemahan ke salinan

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\14b-patch-massal.ps1 -TranslationCsv .\translations\master-id-validated.csv -IsoPath .\DW6-ID.iso
```

Tunggu sampai selesai. Bisa beberapa menit.

### B9. Mainkan

Buka PCSX2, pilih `DW6-ID.iso`, klik **Boot ISO**.
Cek beberapa layar: judul, menu, nama stage, briefing, hasil pertempuran.

Selesai. `DW6-ID.iso` itu hasil karyamu. Simpan baik-baik.

---

## 4. Kalau ada masalah

Cari tulisan yang muncul di layar, lalu lihat kanan.

| Tulisan di layar | Artinya | Yang harus dilakukan |
|---|---|---|
| `Tidak ada: .\hasil-03\LINKDATA.BIN` | Langkah B4 belum jalan | Ulangi B4 |
| `LINKDATA.IDX tidak valid` | ISO salah versi, atau ekstrak gagal | Pastikan ISO versi **USA**, ulangi B4 |
| `Output sudah ada: .\DW6-ID.iso` | Salinan sudah pernah dibuat | Hapus `DW6-ID.iso`, ulangi B7 lalu B8 |
| `'7z' is not recognized` | 7-Zip belum terpasang | Pasang 7-Zip, atau pakai perintah lengkap di B4 |
| `running scripts is disabled` | Windows melarang skrip | Semua perintah di atas sudah memakai `-ExecutionPolicy Bypass`. Salin persis |
| Sudah dipatch tapi teks masih Inggris | CSV salah, atau ada baris dilewati | Ulangi B6, pastikan hasilnya 0 |
| Teks kepotong atau tumpang tindih | Ada baris terlalu panjang | Catat nama stage, laporkan di GitHub Issues |

Masih bingung? Buka **Issues** di halaman GitHub repo ini, tulis pertanyaan.
Sertakan foto layar PowerShell-nya.

---

## 5. Bagian yang mungkin masih Inggris

Dua bagian kecil belum ikut otomatis:

1. **Menu sistem** (simpan/muat, opsi).
2. **Beberapa label menu berupa gambar.**

Berkas untuk bagian itu dulu dibuat di komputer pembuat patch, dan tidak ikut
diunggah ke repo.

Artinya: kalau kamu hanya menjalankan langkah B1–B9, dua bagian itu bisa masih
Inggris. **Game tetap jalan normal.** Teks cerita, dialog, ensiklopedi, nama
stage, dan briefing sudah Indonesia.

---

## 6. Main di PS2 asli (bukan komputer)

Pilih salah satu:

**Lewat USB / hard disk (OPL)**
1. Pasang aplikasi **OPL** di PS2 dan **OPL Manager** di komputer.
2. Kirim `DW6-ID.iso` ke USB atau hard disk lewat OPL Manager.
3. Pilih mode **DVD**.
4. Jalankan dari menu OPL di PS2.

**Bakar ke DVD**
1. Siapkan DVD kosong dan aplikasi pembakar (mis. ImgBurn).
2. Bakar `DW6-ID.iso`.
3. Masukkan ke PS2, main seperti biasa.

---

## 7. Kalau kamu mau ikut memperbaiki terjemahan

Semua teks ada di folder `translations`, bentuknya file CSV.
Bisa dibuka dengan Excel atau Notepad.

Aturannya singkat:

- Jangan hapus tanda khusus seperti `%s`, `R`, `@03929`, `<ESC>C4`.
  Tanda itu "kode" yang dipakai game.
- Terjemahan **tidak boleh lebih panjang** dari teks Inggris aslinya.
- Kalau sudah mengubah, jalankan pemeriksaan:

```powershell
python tools\validasi-terjemahan.py
```

Harus berakhir dengan **0 pelanggaran**.
Cara mengirim perbaikan: lihat `CONTRIBUTING.md`.

---

## 8. Kamus mini (istilah yang sering muncul)

| Istilah | Arti gampangnya |
|---|---|
| **ISO** | Satu file besar berisi seluruh isi kepingan DVD game |
| **Patch** | Tambalan. Di sini: mengganti tulisan Inggris jadi Indonesia |
| **PowerShell** | Aplikasi ketik-perintah bawaan Windows |
| **Skrip** | File berisi deretan perintah untuk komputer |
| **Terminal / PowerShell di sini** | Jendela untuk mengetik perintah di dalam satu folder |
| **PATH** | Daftar folder yang dikenali Windows saat kamu mengetik nama program |
| **CSV** | Tabel sederhana yang bisa dibuka Excel |
| **Entry** | Satu "buku catatan" kecil di dalam file game |
| **Patch massal** | Menambal banyak bagian sekaligus, otomatis |

---

## 9. Ringkasan super singkat

- Punya `DW6-ID.iso`? → buka PCSX2, pilih file itu, main.
- Belum punya? → ikuti B1 sampai B9 di atas, urut, jangan lompat.
- Error? → lihat tabel bagian 4.
- Bingung? → tanya di GitHub Issues, sertakan foto layar.
