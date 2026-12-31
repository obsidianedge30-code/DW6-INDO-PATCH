"""Perbaiki seluruh CSV terjemahan DW6-INDO-PATCH.

Alur:
1. Bangun basis kanonik dari backup asli (terjemahan terlengkap per kunci).
2. Terapkan koreksi manual (tools/overrides.tsv), terjemahan ulang model untuk
   dialog entry 10 (tools/mt_cache.json), dan perbaikan tag nama ganda.
3. Pulihkan token R / <ESC>xx / %s / C1 / @NNNN, hapus non-ASCII.
4. Pendekkan agar muat di slot asli (sesuai aturan 14/14b-patch-massal.ps1).
5. Tulis hasil perbaikan ke SEMUA CSV asli + translations/master-id-validated.csv.
"""
import csv, glob, json, os, re, shutil, collections

BASE = 'translations'
BACKUP = '/home/user/DW6-INDO-PATCH-ORIGINAL-BACKUP'
FIELDS = ['Entry','Section','Index','OffsetHex','SlotLen','Original','Translation','FitSlot','Notes']

OVERRIDES = {}
for line in open('tools/overrides.tsv', encoding='utf-8'):
    if not line.strip() or line.startswith('#'):
        continue
    e, s, i, h, t = line.rstrip('\n').split('|', 4)
    OVERRIDES[(e, s, i, h)] = t.replace('\\n', '\n')

MT = json.load(open('tools/mt_cache.json', encoding='utf-8')) if os.path.exists('tools/mt_cache.json') else {}

DOUBLE_TAG = {
    'C1Battle of Guan Du': 'C1Perang Guan Du',
    'C1Xu Zhu': 'C1Xu Zhu',
    'C2Xu Zhu': 'C2Xu Zhu',
    'C1Sha Moke': 'C1Sha Moke',
    "C2Cao Cao's Forces": 'C2Pasukan Cao Cao',
    'C1Longzhong Plan': 'C1Rencana Longzhong',
    'C4Fire Ships': 'C4Kapal Api',
}

TAG_END = re.compile(r'(@\d{3,})\s*$')
ESC_TOK = re.compile(r'<ESC>[A-Z0-9]{2}')
PCT_TOK = re.compile(r'%[sd]')
STANDALONE_R = re.compile(r'(?<![A-Za-z0-9])R(?![A-Za-z0-9])')
ASCII_MAP = {'’':"'", '‘':"'", '“':'"', '”':'"', '–':'-', '—':'-', '…':'...'}

# kata isian yang aman dibuang tanpa merusak tata bahasa
FILLERS_SOFT = [
    'benar-benar','sangat','sekali','juga','lagi','sudah','telah','para','adalah',
    'saja','pun','hanya','memang','tampaknya','rupanya','konon','katanya',
    'mungkin','baru','masih','segala','setiap','semua','lebih','begitu','kini',
    'sekarang','benar','sungguh','betul','bahwa','secara','sebenarnya','tersebut',
]
# kata yang hanya dibuang bila benar-benar kepepet (bisa merusak tata bahasa)
FILLERS_HARD = [
    'yang','ini','itu','dari','untuk','pada','dalam','dengan','sebagai','oleh',
    'dan','atau','ke','di','bagi','terhadap','tentang','agar','supaya','karena',
    'bila','kalau','jika','maka','lalu','ketika','saat','setelah','sebelum',
    'seperti','akan','bisa','dapat','harus','perlu','satu','sebuah','seorang',
    'suatu',
]
FILLERS = FILLERS_SOFT + FILLERS_HARD
SHORTEN = [
    ('tidak','tak'), ('akan','bakal'), ('untuk','buat'), ('kepada','ke'),
    ('pada','di'), ('memiliki','punya'), ('mengambil','ambil'),
    ('menyelamatkan','selamatkan'), ('menghukum','hukum'),
    ('mengalahkan','kalahkan'), ('menghadapi','hadapi'),
    ('memberikan','beri'), ('mendengar','dengar'), ('melihat','lihat'),
    ('pertahankan','tahan'), ('terima kasih','makasih'), ('pengkhianat','khianat'),
    ('jenderal','jend'), ('pertempuran','tempur'), ('pangkalan','basis'),
    ('melarikan diri','kabur'), ('kemenangan','menang'), ('berhenti','stop'),
    ('berangkat','pergi'), ('mengikuti','ikuti'), ('membiarkan','biarkan'),
    ('mengetahui','tahu'), ('membutuhkan','butuh'), ('melakukan','lakukan'),
    ('menerima','terima'), ('mengirim','kirim'), ('memulai','mulai'),
    ('menghentikan','hentikan'), ('mengusir','usir'), ('mengejar','kejar'),
    ('menangkap','tangkap'), ('membunuh','bunuh'), ('mengampuni','ampuni'),
    ('menghancurkan','hancurkan'), ('menyerang','serang'), ('mengepung','kepung'),
    ('segera','cepat'), ('benar-benar',''), ('sangat',''),
]

def to_ascii(s):
    for a, b in ASCII_MAP.items():
        s = s.replace(a, b)
    return s.encode('ascii', 'ignore').decode('ascii')

def protected_spans(s):
    return [m.span() for m in re.finditer(
        r'<ESC>[A-Z0-9]{1,2}(?:[^<]*?<ESC>R)?|@\d{3,}|%[sd]|'
        r'C\d[A-Za-z][A-Za-z\' .-]*|(?<![A-Za-z0-9])R(?![A-Za-z0-9])', s)]

def in_spans(pos, spans):
    return any(a <= pos < b for a, b in spans)

def overlaps(start, end, spans):
    return any(a < end and start < b for a, b in spans)

GLOSSARY = [
    ('Eight Riders', 'Delapan Penunggang'), ('eight riders', 'delapan penunggang'),
    ('North Expedition', 'Ekspedisi Utara'), ('Half- saudara', 'Saudara tiri'),
    ('half- saudara', 'saudara tiri'), ('Side ', 'Pihak '), (' Care', ' Diasuh'),
    ('Petugas Shu', 'Perwira Shu'), ('petugas Shu', 'perwira Shu'),
    ('Petugas Wei', 'Perwira Wei'), ('Petugas Wu', 'Perwira Wu'),
    ('Eyebrows Putih', 'Alis Putih'), ('pelanggaran Anda', 'seranganmu'),
    ('pelanggaran', 'serangan'), ('Pengkhianat', 'Pembelot'),
    ('petugas', 'perwira'), ('Orang-orang ', 'Orang '), ('orang-orang ', 'orang '),
    ('mengisi perkemahan utama musuh', 'serbu markas utama musuh'),
    ('mengisi perkemahan', 'serbu markas'), ('mengisi kamp', 'serbu kamp'),
    ('perkemahan', 'markas'), ('pangkalan', 'markas'),
    ('pertahanan dasar', 'pertahanan markas'), ('dasar musuh', 'markas musuh'),
    ('dasar itu', 'markas itu'), ('Dasar itu', 'Markas itu'),
    ('menyerang dasar', 'menyerang markas'), ('pertunjukan', 'peragaan'),
    ('membawa kemuliaan', 'membawa kejayaan'), ('Taruhan', 'Bertaruh'),
    ('menarik napas', 'ambil napas'), ('Tuhan', 'Tuan'),
    ('pkaungan', 'pandangan'), ('Basis', 'Markas'), ('basis', 'markas'),
    ('Reinforce', 'Perkuat'), ('reinforce', 'perkuat'),
    ('bakal', 'akan'), ('makasih', 'terima kasih'),
    ('Me... ', 'Aku... '), ('aku , gila', 'aku benar-benar marah'),
]
DIALOG_GLOSSARY = [('Anda', 'kau'), ('anda', 'kau'), ('apakah kau', 'apa kau'),
                   ('Guru ', 'Tuan '), ('Guru,', 'Tuan,'), ('Guru!', 'Tuan!'),
                   ('Guru.', 'Tuan.'), ('Guru', 'Tuan')]

def recapitalize(t):
    t = re.sub(r'(^|[.!?]\s+)([a-z])', lambda m: m.group(1) + m.group(2).upper(), t)
    return t

def _apply_rules(t, rules):
    # aturan satu kata memakai batas kata agar tidak merusak kata lain
    # (mis. 'anda' tidak boleh mengubah 'tanda' / 'pandangan')
    for a, b in rules:
        if re.fullmatch(r'\w+', a):
            t = re.sub(r'\b' + re.escape(a) + r'\b', b, t)
        else:
            t = t.replace(a, b)
    return t

def glossary(t, is_dialog=False):
    t = _apply_rules(t, GLOSSARY)
    if is_dialog:
        t = _apply_rules(t, DIALOG_GLOSSARY)
    return recapitalize(t)

def normalize(o, t, is_dialog=False):
    t = glossary(t, is_dialog)
    t = to_ascii(t)
    # Baris yang di aslinya memakai newline (mis. label dua baris) harus tetap
    # dua baris: lindungi newline dari pemadatan spasi di bawah.
    NL = '\x01' if '\n' in o and '\n' in t else None
    if NL:
        t = t.replace('\n', NL)
    t = re.sub(r'\s+', ' ', t).strip()
    t = re.sub(r'\s+([,.!?;:])', r'\1', t)
    # Sisipkan spasi setelah akhir kalimat, TAPI jangan setelah singkatan satu huruf
    # (mis. 'B.Daya') dan jangan setelah token nama '<ESC>R'.
    def _spasi(m):
        s0, i = m.string, m.start()
        j = i - 2
        if j >= 0 and s0[j - 1:j + 1] == '>R':
            return ' '           # token nama '<ESC>R' tetap diikuti spasi
        if j >= 0 and s0[j].isupper() and (j == 0 or not s0[j - 1].isalpha()):
            return ''            # singkatan satu huruf, mis. B.Daya
        return ' '
    t = re.sub(r'(?<=[.!?])(?=[A-Z][a-z])', _spasi, t)
    tag_m = TAG_END.search(o)
    o_tag = tag_m.group(1) if tag_m else ''
    t = re.sub(r'@\s*\d+\s*$', '', t).rstrip()
    for c in set(re.findall(r'C\d(?=[A-Za-z])', o)):
        t = t.replace(c + ' ', c)
    # buang tag warna ganda (mis. 'C1Rencana C1Longzhong')
    if len(re.findall(r'C\d', o)) <= 1 and len(re.findall(r'C\d(?=[A-Za-z])', t)) > 1:
        first = True
        def _drop(m):
            nonlocal first
            if first:
                first = False
                return m.group(0)
            return ''
        t = re.sub(r'C\d(?=[A-Za-z])', _drop, t)
        t = re.sub(r'\s+', ' ', t).strip()
    # rapikan spasi setelah token <ESC>...<ESC>R bila terjemahan menempelkan kata
    t = re.sub(r'(<ESC>[A-Z0-9]{2}[^<]*<ESC>R)(?=[A-Za-z])', r'\1 ', t)
    if o_tag:
        t = t + o_tag
    # Possessive Inggris pada token nama: "R 's X, ..." -> "X R, ..."
    # (bug lama: token R dipulihkan lalu menyisakan "'s" bahasa Inggris)
    t = re.sub(r"(?<![A-Za-z])R\s+'s\s+([^,.]{1,40}?),", r"\1 R,", t)
    t = re.sub(r"(?<![A-Za-z])R\s+'s\s+([^,.]{1,40})\.", r"\1 R.", t)
    t = re.sub(r"(?<![A-Za-z])R\s+'s\s+([^,.]{1,40})$", r"\1 R", t)
    t = re.sub(r"(?<![A-Za-z])R\s+'s(?![A-Za-z])", r"R", t)
    t = re.sub(r"(?<![A-Za-z])R\s+(?=')", r"R", t)

    if NL:
        t = t.replace(NL, '\n')
    if ESC_TOK.findall(o) != ESC_TOK.findall(t):
        if sorted(ESC_TOK.findall(o)) == sorted(ESC_TOK.findall(t)):
            it = iter(ESC_TOK.findall(o))
            t = ESC_TOK.sub(lambda m: next(it), t)
    if STANDALONE_R.search(o) and not STANDALONE_R.search(t):
        t = 'R ' + t
    if PCT_TOK.findall(o) != PCT_TOK.findall(t):
        op, tp = PCT_TOK.findall(o), PCT_TOK.findall(t)
        if len(op) == len(tp):
            it = iter(op); t = PCT_TOK.sub(lambda m: next(it), t)
    return t.strip()

def shorten(o, t, slot):
    # Batas keras = panjang teks asli (aturan 14/14b-patch-massal.ps1).
    # SlotLen hanya metadata; teks Inggris aslinya sendiri sering lebih panjang dari SlotLen.
    limit = len(o.rstrip())
    if len(t) <= limit:
        return t
    for a, b in SHORTEN:
        if len(t) <= limit:
            break
        t = re.sub(r'\b' + re.escape(a) + r'\b', b, t, flags=re.I)
        t = re.sub(r'\s+', ' ', t).strip()
    if len(t) <= limit:
        return t
    if t.endswith('.') and len(t) - 1 <= limit:
        return t[:-1].rstrip()
    # rapikan dulu dengan membuang kata-kata bernilai rendah di akhir teks
    LOWVALUE = set(FILLERS) | {'sendiri', 'sebenarnya', 'pula', 'lah', 'kah', 'sih', 'deh'}
    guard2 = 0
    while len(t) > limit and guard2 < 40:
        guard2 += 1
        mt = TAG_END.search(t)
        tg = mt.group(1) if mt else ''
        bd = t[:mt.start()].rstrip() if mt else t.rstrip()
        tl = (' ' + tg) if tg else ''
        ws = list(re.finditer(r'[^\s]+', bd))
        if len(ws) <= 1:
            break
        last = ws[-1]
        core_w = re.sub(r'[^\w%-]', '', last.group(0)).lower()
        if in_spans(last.start(), protected_spans(bd)) or core_w not in LOWVALUE:
            break
        bd = bd[:last.start()].rstrip(' ,.;:!?')
        bd = re.sub(r'\s+([,.!?;:])', r'\1', bd)
        t = (bd + tl).strip()
    if len(t) <= limit:
        return recapitalize(t)
    # buang kata isian lunak dulu (informasi tetap utuh)
    for w in FILLERS_SOFT:
        if len(t) <= limit:
            break
        pat = re.compile(r'\b' + re.escape(w) + r'\b', re.I)
        while len(t) > limit:
            m = pat.search(t)
            if not m or in_spans(m.start(), protected_spans(t)):
                break
            rest = (t[:m.start()] + t[m.end():]).strip()
            if not rest or len(rest.split()) < 2:
                break
            t = re.sub(r'\s+', ' ', re.sub(r'\s+([,.!?;:])', r'\1', rest))
    if len(t) <= limit:
        return recapitalize(t)
    # buang kalimat terakhir yang utuh (hasil lebih rapi daripada pangkas kata)
    tag_m0 = TAG_END.search(t)
    tag0 = tag_m0.group(1) if tag_m0 else ''
    tail0 = (' ' + tag0) if tag0 else ''
    body0 = t[:tag_m0.start()].rstrip() if tag_m0 else t
    while len(body0) + len(tail0) > limit:
        sents = re.split(r'(?<=[.!?])\s+', body0)
        if len(sents) < 2:
            break
        cand = sents[:-1]
        cand_text = ' '.join(cand)
        if not re.search(r'<ESC>|@\d{3,}|%[sd]', cand_text) and re.search(r'<ESC>|@\d{3,}|%[sd]', sents[-1]):
            break   # token wajib ada di kalimat terakhir: jangan dibuang
        body0 = cand_text
    t = (body0 + tail0).strip()
    if len(t) <= limit:
        return t
    for w in FILLERS_HARD:
        if len(t) <= limit:
            break
        pat = re.compile(r'\b' + re.escape(w) + r'\b', re.I)
        while len(t) > limit:
            m = pat.search(t)
            if not m or in_spans(m.start(), protected_spans(t)):
                break
            rest = (t[:m.start()] + t[m.end():]).strip()
            if not rest:
                break   # jangan mengosongkan teks
            t = rest
            t = re.sub(r'\s+([,.!?;:])', r'\1', t)
            t = re.sub(r'\s+', ' ', t)
    if len(t) <= limit:
        return t
    # buang kata (dari belakang) yang bukan token terlindungi, di tempat
    tag_m = TAG_END.search(t)
    tag = tag_m.group(1) if tag_m else ''
    body = t[:tag_m.start()].rstrip() if tag_m else t.rstrip()
    tail = (' ' + tag) if tag else ''
    spans = protected_spans(body)
    core = ''.join(body[a:b] for a, b in spans)
    if len(core) + len(tail) > limit:
        return None  # token wajib saja sudah melebihi slot
    guard = 0
    import os
    DBG = os.environ.get('DBG')
    while len(body) + len(tail) > limit and guard < 200:
        guard += 1
        spans = protected_spans(body)
        words = [m for m in re.finditer(r'\S+', body) if not overlaps(m.start(), m.end(), spans)]
        if not words:
            break
        if len(words) == 1 and not spans:
            break   # sisakan satu kata; biarkan pemotongan paksa yang merapikan
        m = words[-1]
        if DBG: print('  del', repr(m.group()), 'len', len(body)+len(tail), 'lim', limit, 'spans', spans)
        body = (body[:m.start()] + body[m.end():]).strip()
        body = re.sub(r'\s+([,.!?;:])', r'\1', body)
        body = re.sub(r'\s{2,}', ' ', body)
    t = (body + tail).strip()
    if len(t) > limit and tag:
        # coba tanpa spasi sebelum tag
        cand = (body + tag).strip()
        if len(cand) <= limit:
            return cand
    if len(t) > limit:
        # potong paksa pada batas kata, jangan memotong token terlindungi
        cut = limit - len(tail)
        if cut <= 0:
            return None
        spans = protected_spans(body)
        for a, b in spans:
            if a < cut < b:
                cut = a
                break
        before = re.findall(r'<ESC>[A-Z0-9]{1,2}|@\d{3,}|%[sd]', body)
        body = body[:cut].rstrip(' ,.;:!?')
        while body.count('<ESC>') % 2:
            body = body[:body.rfind('<ESC>')].rstrip()
        after = re.findall(r'<ESC>[A-Z0-9]{1,2}|@\d{3,}|%[sd]', body)
        if before != after:
            return None     # pemotongan akan merusak token wajib
        t = (body + tail).strip()
    return t

def slot_int(slot):
    return int(slot or 0) or 9999

def tokens_ok(o, t):
    if t is None:
        return False
    esc_o = re.findall(r'<ESC>[A-Z0-9]{1,2}', o)
    esc_t = re.findall(r'<ESC>[A-Z0-9]{1,2}', t)
    if esc_o != esc_t:
        return False
    if re.findall(r'%[sd]', o) != re.findall(r'%[sd]', t):
        return False
    om, tm = TAG_END.search(o), TAG_END.search(t)
    if (om.group(1) if om else '') != (tm.group(1) if tm else ''):
        return False
    if STANDALONE_R.search(o) and not STANDALONE_R.search(t):
        return False
    return True

POST = [('berpkaungan','berpandangan'),('pkaungan','pandangan'),
        ('Basis','Markas'),('basis','markas'),('Reinforce','Perkuat'),
        ('makasih','terima kasih'),('bakal','akan'),
        ('aku , gila','aku benar-benar marah'),('Me... ','Aku... '),
        ('saya saya','saya'),('komkaunnya','komandan'),('komkaun','komandan'),('Pemkaungan','Pemandangan'),('pemkaungan','pemandangan'),('Pkaungan','Pandangan'),('pkaungan','pandangan'),('Yellow Turbans','Turban Kuning'),('Yellow Turban','Turban Kuning'),('Battle of ','Perang '),('Master','Tuan'),('Mandate of Heaven','Mandat Langit'),('Little Conqueror of Jiang Dong','Penakluk Jiang Dong'),('master','tuan'),('Lord Grand Marshal','Panglima Besar'),('Duke Wei','Adipati Wei'),('Marshal of Peace','Marsekal Damai'),('Kuning Turban','Turban Kuning'),('kekalahan besar ke','kekalahan besar dari'),('Saya ','Aku '),(' saya ',' aku '),(' Anda ',' kau '),('Anda ','Kau ')]

def postfix(t):
    for a, b in POST:
        t = t.replace(a, b)
    return t

def kapital(t):
    return re.sub(r'((?:^|[.!?]\s+))(\w)', lambda m: m.group(1) + m.group(2).upper(), t)

def process(o, cur, key, slot, is_dialog):
    t = cur
    if key in OVERRIDES:
        t = OVERRIDES[key]
    elif is_dialog and '|'.join(key) in MT:
        t = MT['|'.join(key)]
    elif o in DOUBLE_TAG:
        t = DOUBLE_TAG[o]
    t = normalize(o, t, is_dialog)
    t = kapital(postfix(t))
    short = shorten(o, t, slot)
    if short is None:
        # slot asli lebih sempit dari teks Inggrisnya sendiri: pakai batas panjang asli
        short = shorten(o, t, len(o.rstrip()))
    en = o.rstrip()
    if not tokens_ok(o, short):
        alt = shorten(o, normalize(o, cur, is_dialog), slot)
        if tokens_ok(o, alt):
            short = alt
        elif len(en) <= slot_int(slot):
            short = en
        elif tokens_ok(o, cur):
            short = cur
    if short is not None:
        bare = re.sub(r'<ESC>[A-Z0-9]{1,2}|<ESC>R|@\d{3,}|%[sd]|C\d|\s+', '', short)
        if not bare.strip(' .,;:!?-') and len(en) <= slot_int(slot):
            short = en          # hasil tinggal token: teks asli lebih informatif
    if short is not None and len(short) <= 3 and len(en) <= len(short) and short != en:
        short = en      # fragmen sangat pendek: lebih baik pakai teks asli yang muat
    if short is None:
        return None
    res = kapital(postfix(short))
    lim = slot_int(slot)
    if lim and len(res) > lim:
        pendek = res.replace('Terima kasih','Makasih').replace('terima kasih','makasih')
        if len(pendek) <= lim:
            res = pendek
    if len(res) > len(short):
        alt = shorten(o, res, slot)
        if alt is not None and tokens_ok(o, alt):
            res = kapital(postfix(alt))
    return res

def main():
    if not os.path.exists(BACKUP):
        shutil.copytree(BASE, BACKUP)
    # 1. kanonik dari backup
    canon = {}
    for f in sorted(glob.glob(BACKUP + '/*.csv')):
        with open(f, encoding='utf-8-sig', newline='') as fh:
            for r in csv.DictReader(fh):
                k = (r['Entry'], r['Section'], r['Index'], r['OffsetHex'])
                t = (r.get('Translation') or '').strip()
                if k not in canon or len(t) > len(canon[k][0]):
                    canon[k] = (t, r['Original'], r.get('SlotLen',''))
    # 1b. CSV baru yang belum ada di salinan backup (mis. entri 1460) ikut diproses
    for f in sorted(glob.glob(BASE + '/*.csv')):
        if os.path.basename(f).startswith('master'):
            continue
        with open(f, encoding='utf-8-sig', newline='') as fh:
            for r in csv.DictReader(fh):
                k = (r['Entry'], r['Section'], r['Index'], r['OffsetHex'])
                if k in canon:
                    continue
                canon[k] = ((r.get('Translation') or '').strip(), r['Original'], r.get('SlotLen', ''))
    # 2. perbaiki sekali per kunci
    fixed, notes = {}, {}
    for k, (t, o, slot) in canon.items():
        if not t.strip():                       # belum pernah diterjemahkan -> simpan teks asli
            res = o.rstrip()
            fixed[k] = res
            notes[k] = 'fallback-inggris(belum-diterjemahkan)'
            continue
        res = process(o, t, k, slot, k[0] == '10' and k[1] in ('3','4','5'))
        slotn = int(slot or 0) or 9999
        reason = []
        if k in OVERRIDES: reason.append('koreksi-manual')
        elif k[0] == '10' and k[1] in ('3','4','5') and '|'.join(k) in MT: reason.append('terjemahan-ulang-model')
        elif o in DOUBLE_TAG: reason.append('tag-nama-ganda')
        if res is None:
            if len(o.rstrip()) <= slotn:
                res = o.rstrip(); reason.append('fallback-inggris(token-wajib-tak-muat)')
            else:
                res = t; reason.append('TIDAK-MUAT')
        fixed[k] = res
        notes[k] = ';'.join(reason)
    # 3. tulis ke semua CSV
    files = sorted(glob.glob(BASE + '/*.csv'))
    files = [f for f in files if not f.endswith('master-id-validated.csv')]
    changed, stats = 0, collections.Counter()
    for f in files:
        with open(f, encoding='utf-8-sig', newline='') as fh:
            rows = list(csv.DictReader(fh))
        if not rows:
            continue
        cols = list(rows[0].keys())
        for r in rows:
            k = (r['Entry'], r['Section'], r['Index'], r['OffsetHex'])
            o = r.get('Original') or ''
            new = fixed[k]
            if r.get('Translation','') != new:
                changed += 1
                stats[r['Entry']] += 1
            r['Translation'] = new
            r['FitSlot'] = 'YES' if len(new) <= len(o.rstrip()) else 'NO'
        with open(f, 'w', encoding='utf-8', newline='') as fh:
            w = csv.DictWriter(fh, fieldnames=cols, lineterminator='\r\n')
            w.writeheader(); w.writerows(rows)
    # 4. master CSV
    def sk(k):
        e = k[0]
        r = canon[k]
        return (0 if e.isdigit() else 1, int(e) if e.isdigit() else 0,
                int(k[1] or 0), int(k[2] or 0), int(k[3], 16))
    master = []
    for k in sorted(fixed, key=sk):
        _, o, slot = canon[k]
        master.append({'Entry':k[0],'Section':k[1],'Index':k[2],'OffsetHex':k[3],
                       'SlotLen':slot,'Original':o,'Translation':fixed[k],
                       'FitSlot':'YES' if len(fixed[k]) <= len(o.rstrip()) else 'NO',
                       'Notes':notes[k]})
    # master untuk 14/14b-patch-massal.ps1: hanya entri numerik (Entry harus int)
    numeric = [r for r in master if str(r['Entry']).isdigit()]
    others = [r for r in master if not str(r['Entry']).isdigit()]
    with open(BASE + '/master-id-validated.csv', 'w', encoding='utf-8', newline='') as fh:
        w = csv.DictWriter(fh, fieldnames=FIELDS, lineterminator='\r\n')
        w.writeheader(); w.writerows(numeric)
    with open(BASE + '/master-slus-id-validated.csv', 'w', encoding='utf-8', newline='') as fh:
        w = csv.DictWriter(fh, fieldnames=FIELDS, lineterminator='\r\n')
        w.writeheader(); w.writerows(others)
    # 5. laporan perbaikan
    rep = []
    for k in sorted(fixed, key=sk):
        t0, o, slot = canon[k]
        slotn = int(slot or 0) or 9999
        rep.append({'Entry':k[0],'Section':k[1],'Index':k[2],'OffsetHex':k[3],
                    'SlotLen':slot,'OrigLen':len(o.rstrip()),'NewLen':len(fixed[k]),
                    'Status':'muat-slot' if len(fixed[k]) <= len(o.rstrip()) else 'LEBIH-SLOT',
                    'Diubah':'ya' if fixed[k] != t0 else 'tidak',
                    'Notes':notes[k],'Original':o,'Translation':fixed[k]})
    with open('tools/laporan-perbaikan.csv','w',encoding='utf-8',newline='') as fh:
        w = csv.DictWriter(fh, fieldnames=['Entry','Section','Index','OffsetHex','SlotLen','OrigLen','NewLen','Status','Diubah','Notes','Original','Translation'], lineterminator='\r\n')
        w.writeheader(); w.writerows(rep)
    fit = sum(1 for r in rep if r['Status'] == 'muat-slot')
    print('baris muat slot:', fit, '/', len(rep))
    print('baris diubah:', changed, dict(stats))
    print('master CSV:', len(master), 'baris unik')

if __name__ == '__main__':
    main()
