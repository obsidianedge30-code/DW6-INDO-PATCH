import csv,re,json,sys
# kunci = (Section,Index,OffsetHex); antrian dari laporan-perbaikan.csv
def sents(x):
    x=re.sub(r'<ESC>[A-Z0-9]{1,2}|<ESC>R|@\d{3,}','',x)
    return [y for y in re.split(r'(?<=[.!?])\s+',x.strip()) if y.strip()]
def antrian():
    rep=[r for r in csv.DictReader(open('tools/laporan-perbaikan.csv',encoding='utf-8')) if r['Entry']=='10']
    out=[]
    for r in rep:
        so,st=sents(r['Original']),sents(r['Translation'])
        if len(so)>len(st):
            lost=re.sub(r'@\d{3,}','',' '.join(so[len(st):])).strip()
            if len(lost)>=12:
                out.append({'s':r['Section'],'i':r['Index'],'o':r['OffsetHex'],
                            'bud':int(r['OrigLen']),'en':re.sub(r'@\d{3,}','',r['Original']).strip()})
    return out
def tulis(B):
    q=antrian(); byidx={}
    for a in q: byidx.setdefault(int(a['i']),[]).append(a)
    lines=[];skip=[]
    for i,t in B.items():
        for a in byidx.get(int(i),[]):
            if len(t)<=a['bud'] and all(ord(c)<128 for c in t):
                lines.append(f"10|{a['s']}|{a['i']}|{a['o']}|{t}")
            else: skip.append((i,a['s'],len(t),a['bud']))
    open('tools/overrides.tsv','a',encoding='utf-8').write('\n# --- batch tulis ulang padat entry 10 ---\n'+'\n'.join(lines)+'\n')
    return len(lines),skip,len(q)
if __name__=='__main__':
    if len(sys.argv)>1 and sys.argv[1]=='hitung':
        print(len(antrian()))
    else:
        exec(open(sys.argv[1]).read())
        print('ditulis:',*tulis(B))
