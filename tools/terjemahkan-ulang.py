"""Terjemahkan ulang dialog/briefing yang rusak memakai model en->id lokal.
Output: tools/mt_cache.json (kunci Entry|Section|Index|OffsetHex -> teks terjemahan).
Token khusus (<ESC>..<ESC>R, R, %s, C1<Nama>, @NNNN) dipertahankan persis.
"""
import csv, glob, json, os, re, time
import torch
from huggingface_hub import hf_hub_download
from transformers import AutoTokenizer, MarianMTModel, MarianConfig

MODEL = 'Helsinki-NLP/opus-mt-en-id'
TOKEN = re.compile(r'(<ESC>[A-Z0-9]{2}.*?<ESC>R|(?<![A-Za-z0-9])R(?![A-Za-z0-9])|%[sd]|C1[A-Za-z][A-Za-z\'\- ]*)')
TAG = re.compile(r'(@\d{3,})\s*$')
SENT = re.compile(r'(?<=[.!?])\s+(?=[A-Z"\'<])')

def split_sentences(text):
    # jangan pecah di dalam token <ESC>...<ESC>R
    parts = TOKEN.split(text)
    out = []
    for i, p in enumerate(parts):
        if i % 2 == 1 or not p.strip():
            out.append(p)
        else:
            for s in SENT.split(p):
                out.append(s)
    return out

def load_model():
    tok = AutoTokenizer.from_pretrained(MODEL, padding_side='left')
    sd = torch.load(hf_hub_download(MODEL, 'pytorch_model.bin'), map_location='cpu', weights_only=False)
    sd['lm_head.weight'] = sd['model.shared.weight']
    model = MarianMTModel(MarianConfig.from_pretrained(MODEL))
    model.load_state_dict(sd)
    model.eval()
    return tok, model

def translate_batch(sentences, tok, model, batch=48):
    res = []
    with torch.no_grad():
        for i in range(0, len(sentences), batch):
            chunk = sentences[i:i+batch]
            inp = tok(chunk, return_tensors='pt', padding=True, truncation=True, max_length=256)
            out = model.generate(**inp, max_new_tokens=220, num_beams=1)
            res.extend(tok.decode(x, skip_special_tokens=True) for x in out)
    return res

def rebuild(orig, translated_sentences):
    # gabungkan kembali dengan token asli berurutan
    o_parts = split_sentences(orig.rstrip())
    prose = [p for p in o_parts if p.strip() and not TOKEN.fullmatch(p.strip())]
    if len(prose) != len(translated_sentences):
        return None
    it = iter(translated_sentences)
    rebuilt = []
    for p in o_parts:
        if p.strip() and not TOKEN.fullmatch(p.strip()):
            lead = p[:len(p) - len(p.lstrip())]
            trail = p[len(p.rstrip()):]
            rebuilt.append(lead + next(it).strip() + trail)
        else:
            rebuilt.append(p)
    return ''.join(rebuilt).strip()

def clean_id(s):
    # hindari warna religius yang kadang disisipkan model
    s = s.replace('Sesungguhnya ', '').replace('sesungguhnya ', '')
    s = re.sub(r'\bkafir\b', 'orang yang tak beriman', s)
    s = s.replace('  ', ' ').strip()
    # rapikan spasi sebelum tanda baca
    s = re.sub(r'\s+([,.!?;:])', r'\1', s)
    return s

def main():
    cache_path = 'tools/mt_cache.json'
    cache = json.load(open(cache_path, encoding='utf-8')) if os.path.exists(cache_path) else {}
    rows = []
    seen = set()
    for f in sorted(glob.glob('translations/*.csv')):
        with open(f, encoding='utf-8-sig', newline='') as fh:
            for r in csv.DictReader(fh):
                e, sec = r['Entry'], r['Section']
                target = (e == '10' and sec in ('3', '4', '5')) or e in ('81', '1461')
                if not target:
                    continue
                k = '|'.join((e, sec, r['Index'], r['OffsetHex']))
                if k in cache or k in seen:
                    continue
                seen.add(k)
                rows.append((k, (r['Original'] or '').strip()))
    print('baris perlu diterjemahkan ulang:', len(rows))
    if not rows:
        return
    tok, model = load_model()
    # kumpulkan semua kalimat prose
    jobs = []  # (key, list of prose sentences)
    for k, orig in rows:
        tag_m = TAG.search(orig)
        body = orig[:tag_m.start()].strip() if tag_m else orig
        parts = split_sentences(body)
        prose = [p.strip() for p in parts if p.strip() and not TOKEN.fullmatch(p.strip())]
        jobs.append((k, orig, prose))
    all_sent = [s for _, _, prose in jobs for s in prose]
    print('total kalimat:', len(all_sent))
    t0 = time.time()
    tr = translate_batch(all_sent, tok, model)
    print('selesai dalam', round(time.time()-t0, 1), 'detik')
    it = iter(tr)
    ok = 0
    for k, orig, prose in jobs:
        trans = [clean_id(next(it)) for _ in prose]
        tag_m = TAG.search(orig)
        tag = tag_m.group(1) if tag_m else ''
        out = rebuild(orig if not tag else orig[:tag_m.start()].strip() + ' ' + tag, trans)
        if out:
            if tag:
                out = re.sub(r'@\d{3,}\s*$', '', out).rstrip() + tag
            cache[k] = out
            ok += 1
    json.dump(cache, open(cache_path, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('cache tersimpan:', ok, 'entri')

if __name__ == '__main__':
    main()
