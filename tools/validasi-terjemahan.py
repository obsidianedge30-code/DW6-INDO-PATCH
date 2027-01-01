"""Validasi ketat CSV terjemahan: token, tag, ASCII, panjang slot, kontaminasi.

Catatan soal "slot":
  * Batas nyata patcher = len(Original.rstrip())  -> pelanggaran `over_slot`.
  * Kolom SlotLen (jarak offset ke string berikutnya) BUKAN batas nyata untuk
    semua entry. Di entry 10 (dialog pertempuran) string aslinya sendiri lebih
    panjang daripada SlotLen, jadi angka itu hanya artefak tata letak. Baris
    seperti itu dihitung sebagai `slot_nominal` (informasi), bukan peringatan.
"""
import csv, glob, re, sys, collections

ESC = re.compile(r'<ESC>[A-Z0-9]{2}')
PCT = re.compile(r'%[sd]')
TAG = re.compile(r'(@\d{3,})\s*$')
STANDALONE_R = re.compile(r'(?<![A-Za-z0-9])R(?![A-Za-z0-9])')
CONTAM = re.compile(r'(allah|firaun|nabi syuaib|nabi musa|nabi harun|azab|tafsir|lafal khalaqakum)', re.I)


def validate(path, seen=None):
    with open(path, encoding='utf-8-sig', newline='') as fh:
        rows = list(csv.DictReader(fh))
    err = collections.Counter()
    samples = collections.defaultdict(list)
    info = collections.Counter()
    for r in rows:
        if seen is not None:
            k0 = (r.get('Entry'), r.get('Section'), r.get('Index'), r.get('OffsetHex'))
            if k0 in seen:
                continue
            seen.add(k0)
        o = r.get('Original') or ''
        t = r.get('Translation') or ''
        key = (r.get('Entry'), r.get('Section'), r.get('Index'), r.get('OffsetHex'))

        def fail(kind, detail=''):
            err[kind] += 1
            if len(samples[kind]) < 6:
                samples[kind].append((key, o[:80], t[:80], detail))

        if not t.strip():
            fail('empty')
        if any(ord(c) > 127 for c in t):
            fail('non_ascii')
        if ESC.findall(o) != ESC.findall(t):
            fail('esc_mismatch')
        if PCT.findall(o) != PCT.findall(t):
            fail('pct_mismatch')
        tm = TAG.search(o)
        tt = TAG.search(t)
        if (tm.group(1) if tm else '') != (tt.group(1) if tt else ''):
            fail('tag_mismatch')
        if STANDALONE_R.search(o) and not STANDALONE_R.search(t):
            fail('R_lost')
        if len(re.findall(r'C\d', t)) > 1 and len(re.findall(r'C\d', o)) <= 1:
            fail('double_C_tag')

        lim = len(o.rstrip())            # aturan patcher: byte(Translation) <= byte(Original)
        slot = int(r['SlotLen'] or 99999) if (r.get('SlotLen') or '').strip() else 99999
        if len(t) > lim:
            fail('over_slot', f'{len(t)}>{lim}')
        elif len(t) > slot:
            # hanya berarti kalau string aslinya memang muat di slot itu
            if lim > slot:
                info['slot_nominal'] += 1
            else:
                err['slot_sempit'] += 1
        if len(t) == lim and lim > 0 and t != o.rstrip():
            info['mepet_tanpa_sisa'] += 1
        if CONTAM.search(t):
            fail('contamination')
        if 'FitSlot' in r and r.get('FitSlot') != ('YES' if len(t) <= len(o.rstrip()) else 'NO'):
            fail('fitslot_column')
    return len(rows), err, samples, info


def main(argv):
    detail = '--detail' in argv
    targets = [a for a in argv if not a.startswith('--')] or sorted(glob.glob('translations/*.csv'))
    total_rows = 0
    total_err = collections.Counter()
    total_info = collections.Counter()
    seen = set()          # hindari dobel hitung: master + CSV per-entry berisi baris yang sama
    per_entry = collections.Counter()
    for p in targets:
        n, err, samples, info = validate(p, seen)
        total_rows += n
        total_err.update(err)
        total_info.update(info)
        if err:
            print('FAIL', p, dict(err))
            for k, v in samples.items():
                for s in v[:2]:
                    print('   ', k, s)
    print('=== TOTAL ===', total_rows, 'baris diproses (' + str(len(seen)) + ' unik);',
          sum(total_err.values()), 'pelanggaran;', dict(total_err) or '{}')
    print('    info: slot-nominal (SlotLen bukan batas nyata):',
          total_info['slot_nominal'],
          '| mepet tanpa sisa (hasil pendekatan):', total_info['mepet_tanpa_sisa'])
    if detail:
        for p in targets:
            with open(p, encoding='utf-8-sig', newline='') as fh:
                for r in csv.DictReader(fh):
                    k = (r.get('Entry'), r.get('Section'), r.get('Index'), r.get('OffsetHex'))
                    if k in per_entry.keys() or True:
                        per_entry[r.get('Entry')] += 1
        top = per_entry.most_common(8)
        print('    baris unik per entry (terbanyak):', ', '.join(f'{e}={c}' for e, c in top))
    return 1 if total_err else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
