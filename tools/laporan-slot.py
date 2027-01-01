#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""laporan-slot.py — daftar baris yang "mepet": terjemahan pas sepanjang aslinya.

Untuk apa: baris seperti ini MUAT slot (tidak melanggar aturan patcher), tetapi
tidak punya sisa ruang sama sekali, jadi kalau nanti teksnya diedit sedikit saja
harus dipendekkan dulu. Laporan ini dipakai saat menyunting manual.

Pakai:
    python tools/laporan-slot.py                     # ringkas ke layar
    python tools/laporan-slot.py --out docs/laporan-slot-sempit.md
    python tools/laporan-slot.py --entry 10 --limit 50
"""
import argparse
import collections
import csv
import glob

MASTER = 'translations/*.csv'
FIELDS = ['Entry', 'Section', 'Index', 'OffsetHex', 'SlotLen', 'Original', 'Translation']


def ambil_baris(pola):
    """Semua CSV di translations/, didedupe (master + CSV per-entry + master-slus
    memuat baris yang sama, jadi tanpa dedupe angkanya dobel)."""
    out = []
    seen = set()
    for p in sorted(glob.glob(pola)):
        with open(p, encoding='utf-8-sig', newline='') as fh:
            for r in csv.DictReader(fh):
                k = (r.get('Entry'), r.get('Section'), r.get('Index'), r.get('OffsetHex'))
                if k in seen:
                    continue
                seen.add(k)
                out.append(r)
    return out


def analisis(rows):
    mepet = []
    nominal = []
    for r in rows:
        o = r.get('Original') or ''
        t = r.get('Translation') or ''
        if not t:
            continue
        lim = len(o.rstrip())
        slot = int(r['SlotLen']) if (r.get('SlotLen') or '').strip() else 99999
        if len(t) > lim:
            continue                      # itu pelanggaran, bukan "mepet"
        if len(t) == lim and lim > 0 and t != o.rstrip():
            mepet.append((r['Entry'], r['Index'], lim, len(t), o, t))
        if len(t) > slot and lim > slot:
            nominal.append((r['Entry'], r['Index'], slot, lim, len(t)))
    return mepet, nominal


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--csv', default=MASTER, help='pola/berkas CSV (default semua di translations/)')
    ap.add_argument('--entry', help='saring satu entry (mis. 10)')
    ap.add_argument('--limit', type=int, default=25, help='jumlah contoh yang dicetak')
    ap.add_argument('--out', help='tulis laporan Markdown ke berkas ini')
    a = ap.parse_args()

    rows = ambil_baris(a.csv)
    mepet, nominal = analisis(rows)
    if a.entry:
        mepet = [m for m in mepet if m[0] == a.entry]
        nominal = [n for n in nominal if n[0] == a.entry]

    per_entry = collections.Counter(m[0] for m in mepet)
    urut = sorted(mepet, key=lambda m: (-len(m[4]), m[0], m[2]))
    baris = []
    baris.append('# Laporan baris "mepet" (tanpa sisa ruang)\n')
    baris.append('Dibuat oleh `tools/laporan-slot.py` dari `%s`.\n' % a.csv)
    baris.append('Arti istilah:\n')
    baris.append('| Istilah | Arti |')
    baris.append('|---|---|')
    baris.append('| pelanggaran | `len(Translation) > len(Original.rstrip())` — **0** berarti aman dipatch |')
    baris.append('| mepet tanpa sisa | terjemahan **pas** sepanjang aslinya; muat, tapi tidak bisa ditambah 1 karakter pun |')
    baris.append('| slot-nominal | `SlotLen` (jarak offset) lebih kecil dari panjang string **aslinya** — angka itu bukan batas nyata, jadi bukan risiko |')
    baris.append('')
    baris.append('## Ringkasan\n')
    baris.append('| Metrik | Jumlah |')
    baris.append('|---|---|')
    baris.append('| Baris unik (semua CSV, didedupe) | %d |' % len(rows))
    baris.append('| Mepet tanpa sisa | **%d** |' % len(mepet))
    baris.append('| Slot-nominal (bukan batas nyata) | %d |' % len(nominal))
    baris.append('')
    baris.append('## Sebaran per entry\n')
    baris.append('| Entry | Baris mepet |')
    baris.append('|---|---|')
    for e, c in per_entry.most_common():
        baris.append('| `%s` | %d |' % (e, c))
    baris.append('')
    baris.append('## Contoh terpanjang (%d)\n' % min(a.limit, len(urut)))
    baris.append('| Entry | Index | Panjang | Asli | Terjemahan |')
    baris.append('|---|---|---|---|---|')
    for e, idx, lim, lt, o, t in urut[:a.limit]:
        bersih = lambda s: s.replace('|', '\\|').replace('\n', ' ')
        baris.append('| `%s` | %s | %d | %s | %s |' % (e, idx, lim, bersih(o), bersih(t)))
    teks = '\n'.join(baris) + '\n'

    if a.out:
        with open(a.out, 'w', encoding='utf-8') as fh:
            fh.write(teks)
        print('laporan ditulis: %s (%d baris mepet, %d slot-nominal)' % (a.out, len(mepet), len(nominal)))
    else:
        print('\n'.join(baris[:24]))
        print('... (%d baris mepet, %d slot-nominal; pakai --out untuk laporan penuh)'
              % (len(mepet), len(nominal)))


if __name__ == '__main__':
    main()
