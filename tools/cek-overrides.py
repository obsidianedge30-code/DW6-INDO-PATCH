#!/usr/bin/env python3
"""Periksa tools/overrides.tsv: format, kunci ganda, dan baris tergabung.

Dipakai sebelum menjalankan perbaiki-terjemahan.py. Keluar dengan kode 1 bila ada
masalah, supaya baris yang tergabung (mis. dua override menempel tanpa newline)
tidak diam-diam menimpa terjemahan yang salah.
"""
import collections, re, sys

PATH = 'tools/overrides.tsv'
KEY = re.compile(r'\|\d+\|0x[0-9A-Fa-f]+\|')

def main() -> int:
    keys = collections.Counter()
    problems = []
    for no, line in enumerate(open(PATH, encoding='utf-8'), 1):
        line = line.rstrip('\n')
        if not line.strip() or line.startswith('#'):
            continue
        parts = line.split('|')
        if len(parts) != 5:
            problems.append(f'baris {no}: {len(parts)} kolom (harus 5) -> {line[:80]}')
            continue
        if len(KEY.findall(line)) != 1:
            problems.append(f'baris {no}: lebih dari satu kunci (baris tergabung)')
        entry, section, index, offset, text = parts
        if not re.fullmatch(r'0x[0-9A-Fa-f]+', offset):
            problems.append(f'baris {no}: offset tidak valid {offset!r}')
        if any(ord(c) > 126 for c in text):
            problems.append(f'baris {no}: teks non-ASCII')
        if '# ---' in text or text.lstrip().startswith('#'):
            problems.append(f'baris {no}: komentar menempel di nilai terjemahan')
        keys[(entry, section, index, offset)] += 1
    dup = [k for k, n in keys.items() if n > 1]
    total = sum(keys.values())
    print(f'override: {total} kunci unik, {len(keys)} baris terbaca')
    print(f'kunci ganda (yang terakhir dipakai): {len(dup)}')
    for p in problems:
        print('MASALAH', p)
    return 1 if problems else 0

if __name__ == '__main__':
    sys.exit(main())
