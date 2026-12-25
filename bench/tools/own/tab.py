import re,json,sys
from math import comb
for bank,f in zip(sys.argv[1::2],sys.argv[2::2]):
    B=json.load(open(bank)); ac={}; kd={}
    for b in B:
        j=b['judges']; ac[b['case'][:100]]=j[0] if len(set(j))==1 and j[0] in('yes','no') else 'split'; kd[b['case'][:100]]=b.get('kind','')
    w={}
    for l in open(f):
        m=re.match(r'\tsays (\w+) \(people: (\w+)\): (.*)',l)
        if m: w[m[3][:100]]=m[1]
    T={}
    for c,a in ac.items(): k=(a,w.get(c,a)); T[k]=T.get(k,0)+1
    print(f); [print('  people %-5s | both %3d  one %3d  neither %3d'%(a,*(T.get((a,p),0) for p in('yes','split','no')))) for a in('yes','no','split')]
    n1=sum(T.get((a,'split'),0) for a in('yes','no','split')); a1=T.get(('split','split'),0); N=len(ac); K=sum(T.get(('split',p),0) for p in('yes','no','split'))
    p=sum(comb(n1,i)*comb(N-n1,K-i) for i in range(a1,min(n1,K)+1) if K-i<=N-n1)/comb(N,K)
    ag=sum(v for (a,_),v in T.items() if a!='split'); print('  part where one holds %d/%d, elsewhere %d/%d, p=%.6f; as one idea needing both, right of %d/%d agreed'%(a1,n1,K-a1,N-n1,p,T.get(('yes','yes'),0)+T.get(('no','no'),0)+T.get(('no','split'),0),ag))
    if any(kd.values()):
        for k in dict.fromkeys(kd.values()): print('   ',k,{p:sum(1 for c in ac if kd[c]==k and w.get(c,ac[c])==p) for p in('yes','split','no')})
