import csv,re,json,sys
# kunci = (Section,Index,OffsetHex); antrian dari laporan-perbaikan.csv
def sents(x):
    x=re.sub(r'<ESC>[A-Z0-9]{1,2}|<ESC>R|@\d{3,}','',x)
    return [y for y in re.split(r'(?<=[.!?])\s+',x.strip()) if y.strip()]
SELESAI='tools/selesai-tulis-ulang.tsv'
def selesai():
    try: return {l.split('\t')[0] for l in open(SELESAI,encoding='utf-8') if l.strip()}
    except FileNotFoundError: return set()
def antrian():
    done=selesai()
    rep=[r for r in csv.DictReader(open('tools/laporan-perbaikan.csv',encoding='utf-8')) if r['Entry']=='10']
    out=[]
    for r in rep:
        so,st=sents(r['Original']),sents(r['Translation'])
        if len(so)>len(st):
            lost=re.sub(r'@\d{3,}','',' '.join(so[len(st):])).strip()
            k=f"{r['Section']}|{r['Index']}|{r['OffsetHex']}"
            if len(lost)>=12 and k not in done:
                out.append({'s':r['Section'],'i':r['Index'],'o':r['OffsetHex'],
                            'bud':int(r['OrigLen']),'en':re.sub(r'@\d{3,}','',r['Original']).strip()})
    return out
def tulis(B):
    q=antrian(); byidx={}
    for a in q: byidx.setdefault(int(a['i']),[]).append(a)
    lines=[];skip=[];done=[]
    for i,t in B.items():
        for a in byidx.get(int(i),[]):
            tok=r'tok'; import re as _re
            org=[r for r in csv.DictReader(open('tools/laporan-perbaikan.csv',encoding='utf-8'))
                 if r['Entry']=='10' and r['Section']==a['s'] and r['Index']==a['i'] and r['OffsetHex']==a['o']]
            t0=_re.search(r'@\d{3,}\s*$',org[0]['Original']) if org else None
            eff=a['bud']-(len(t0.group(0).strip())+1 if t0 else 0)
            if len(t)<=eff and all(ord(c)<128 for c in t):
                lines.append(f"10|{a['s']}|{a['i']}|{a['o']}|{t}")
                done.append(f"{a['s']}|{a['i']}|{a['o']}")
            else: skip.append((i,a['s'],len(t),a['bud']))
    open('tools/overrides.tsv','a',encoding='utf-8').write('\n# --- batch tulis ulang padat entry 10 ---\n'+'\n'.join(lines)+'\n')
    open(SELESAI,'a',encoding='utf-8').write('\n'.join(done)+'\n')
    return len(lines),skip,len(q)
if __name__=='__main__':
    if len(sys.argv)>1 and sys.argv[1]=='hitung':
        print(len(antrian()))
    else:
        exec(open(sys.argv[1]).read())
        print('ditulis:',*tulis(B))
