# Panduan Kontribusi

## Prinsip kerja

- Jangan ubah atau commit ISO game asli.
- Jalankan skrip patch hanya pada salinan ISO kerja.
- Simpan hasil ekstraksi dan patch di folder `hasil-*` atau folder kerja lokal.
- Pertahankan placeholder dan kode kontrol yang ada pada teks sumber.
- Kirim perubahan bersama ringkasan entry atau layar yang diuji.

## Struktur data

- Skrip PowerShell berada di `scripts/`.
- Terjemahan dan data intermediate berada di `translations/`.
- File referensi dengan nama `entryNNNN-*` berkaitan dengan entry numerik LINKDATA.
- Versi skrip yang berakhiran `b`, `c`, atau `d` adalah versi lanjutan dari versi
  dasar dengan nomor yang sama.

## Menambah atau memperbaiki terjemahan

1. Identifikasi entry dan sumber data yang digunakan.
2. Bandingkan teks asli dengan hasil dekompresi atau render.
3. Pertahankan panjang teks hanya jika slot entry membatasinya.
4. Jangan menghapus placeholder seperti `%s`, token nama, kode awalan, atau timing.
5. Jalankan script kompresi/splice pada ISO salinan.
6. Tes layar terkait di PCSX2 dan catat entry, posisi, serta hasil visual.

## Menambah skrip

Gunakan awalan angka yang mencerminkan urutan proses, misalnya `35-nama-fungsi.ps1`.
Setiap skrip sebaiknya memiliki:

- Header singkat tentang tujuan dan output.
- `#Requires -Version 5.1`.
- Penanganan file dan jalur input secara eksplisit.
- Verifikasi format, ukuran, atau magic number sebelum menulis file.
- Pesan kesalahan yang menyebut file atau entry bermasalah.
- Jaminan bahwa ISO sumber tidak ditulis langsung.

## Pemeriksaan sebelum commit

Pastikan tidak ada file berikut yang ikut ditambahkan:

- `.iso`
- `.bin`
- `.lzp2`
- `hasil-*`
- file ZIP ISO atau hasil ekstraksi kerja

Gunakan status Git untuk memastikan hanya skrip, CSV terjemahan, dokumentasi,
dan aset yang sengaja dipublikasikan yang akan ditambahkan.
