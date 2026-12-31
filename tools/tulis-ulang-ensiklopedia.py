import csv,re,sys
# tulis override entri 1450 dst: kunci Entry|Section|Index|OffsetHex, anggaran = slot - token
def eff(r):
    tok=re.search(r'@\d{3,}\s*$',r['Original'])
    return int(r['SlotLen'])-(len(tok.group(0).strip())+1 if tok else 0)
if __name__=='__main__':
    exec(open(sys.argv[1]).read())
    ent=sys.argv[2] if len(sys.argv)>2 else '1450'
    rows=[r for r in csv.DictReader(open('tools/laporan-perbaikan.csv',encoding='utf-8')) if r['Entry']==ent]
    lines=[];bad=[]
    for i,t in B.items():
        hit=[r for r in rows if r['Index']==str(i)]
        for r in hit:
            if len(t)<=eff(r) and all(ord(c)<128 for c in t):
                lines.append(f"{ent}|{r['Section']}|{r['Index']}|{r['OffsetHex']}|{t}")
            else: bad.append((i,r['Section'],len(t),eff(r)))
    open('tools/overrides.tsv','a',encoding='utf-8').write('\n# --- tulis ulang padat ensiklopedia ---\n'+'\n'.join(lines)+'\n')
    print('ditulis',len(lines),'| tolak',bad)
