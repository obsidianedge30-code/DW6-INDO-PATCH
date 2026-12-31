"""Validasi ketat CSV terjemahan: token, tag, ASCII, panjang slot, kontaminasi."""
import csv, glob, re, sys, collections

ESC = re.compile(r'<ESC>[A-Z0-9]{2}')
PCT = re.compile(r'%[sd]')
TAG = re.compile(r'(@\d{3,})\s*$')
STANDALONE_R = re.compile(r'(?<![A-Za-z0-9])R(?![A-Za-z0-9])')
CONTAM = re.compile(r'(allah|firaun|nabi syuaib|nabi musa|nabi harun|azab|tafsir|lafal khalaqakum)', re.I)

def validate(path):
    with open(path, encoding='utf-8-sig', newline='') as fh:
        rows = list(csv.DictReader(fh))
    err = collections.Counter()
    samples = collections.defaultdict(list)
    for r in rows:
        o = r.get('Original') or ''
        t = r.get('Translation') or ''
        key = (r.get('Entry'), r.get('Section'), r.get('Index'), r.get('OffsetHex'))
        def fail(kind, detail=''):
            err[kind] += 1
            if len(samples[kind]) < 6:
                samples[kind].append((key, o[:80], t[:80], detail))
        if not t.strip(): fail('empty')
        if any(ord(c) > 127 for c in t): fail('non_ascii')
        if ESC.findall(o) != ESC.findall(t): fail('esc_mismatch')
        if PCT.findall(o) != PCT.findall(t): fail('pct_mismatch')
        tm = TAG.search(o); tt = TAG.search(t)
        if (tm.group(1) if tm else '') != (tt.group(1) if tt else ''): fail('tag_mismatch')
        if STANDALONE_R.search(o) and not STANDALONE_R.search(t): fail('R_lost')
        if len(re.findall(r'C\d', t)) > 1 and len(re.findall(r'C\d', o)) <= 1: fail('double_C_tag')
        lim = len(o.rstrip())   # aturan patcher: byte(Translation) <= byte(Original)
        if len(t) > lim: fail('over_slot', f'{len(t)}>{lim}')
        elif len(t) > (int(r['SlotLen'] or 99999)): err['warn_slotlen'] += 1
        if CONTAM.search(t): fail('contamination')
        if 'FitSlot' in r and r.get('FitSlot') != ('YES' if len(t) <= len(o.rstrip()) else 'NO'): fail('fitslot_column')
    return len(rows), err, samples

if __name__ == '__main__':
    targets = sys.argv[1:] or sorted(glob.glob('translations/*.csv'))
    total_rows = 0
    total_err = collections.Counter()
    for p in targets:
        n, err, samples = validate(p)
        total_rows += n
        total_err.update(err)
        if err:
            print('FAIL', p, dict(err))
            for k, v in samples.items():
                for s in v[:2]: print('   ', k, s)
    warns = total_err.pop('warn_slotlen', 0)
    print('=== TOTAL ===', total_rows, 'baris;', sum(total_err.values()), 'pelanggaran;',
          dict(total_err), '| peringatan slot-sempit:', warns)
    sys.exit(1 if total_err else 0)
