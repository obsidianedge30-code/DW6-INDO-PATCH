# Panduan mengecilkan riwayat repo (opsional, belum dijalankan)

Ukuran `.git` saat ini sekitar **88 MB** karena CSV terjemahan ikut ter-versi
berkali-kali (file 1,5 MB × puluhan revisi). Isi repo terkini hanya ~8 MB.

> **Peringatan:** langkah di bawah **menulis ulang riwayat** (hash commit berubah).
> Lakukan hanya jika Anda sudah punya salinan/clone cadangan, dan tidak ada
> kolaborator lain yang memakai clone lama.

## 1. Prasyarat

```bash
pip install git-filter-repo
git clone https://github.com/<user>/DW6-INDO-PATCH.git dw6-bersih
cd dw6-bersih
git tag cadangan-riwayat-lama      # penanda di clone lama, bukan pengganti backup
```

Backup dulu (wajib):

```bash
git bundle create ../dw6-riwayat-lama.bundle --all
```

## 2. Buang blob besar dari riwayat

Contoh: hanya menyimpan 1 revisi terakhir untuk `tools/laporan-perbaikan.csv`
(1,8 MB, dibuat ulang setiap kali pipeline jalan) dan arsip `b3-1450.zip`.

```bash
git filter-repo --invert-paths \
  --path tools/laporan-perbaikan.csv \
  --path translations/b3-1450.zip
```

Atau pakai aturan ukuran (buang blob > 200 KB dari seluruh riwayat):

```bash
git filter-repo --strip-blobs-bigger-than 200K
```

## 3. Bersihkan dan dorong ulang

```bash
git reflog expire --expire=now --all
git gc --prune=now --aggressive
du -sh .git
git push --force-with-lease origin main
```

`--force-with-lease` dipakai (bukan `--force`) supaya push dibatalkan bila remote
sudah berubah sejak clone.

## 4. Setelah itu

- `tools/laporan-perbaikan.csv` tetap dihasilkan ulang oleh
  `python tools/perbaiki-terjemahan.py`; tambahkan ke `.gitignore` bila tidak mau
  menyimpannya di repo.
- Semua hasil patch tidak terpengaruh: patch memakai
  `translations/master-id-validated.csv`, bukan riwayat git.

## Alternatif tanpa menulis ulang riwayat

- Biarkan `.git` apa adanya (88 MB masih wajar untuk repo berisi data).
- Atau mulai repo baru berisi snapshot sekarang:
  `git checkout --orphan bersih && git add -A && git commit -m "snapshot"`,
  lalu push ke repo baru dan arsipkan repo lama.
