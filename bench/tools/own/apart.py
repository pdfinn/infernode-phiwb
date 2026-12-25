#!/usr/bin/env python3
# Is each basic term plain enough that people who disagree about the whole subject agree whether it holds? They are asked.
#	apart.py bank.json 'predicate(A,B)' cases views system ...	(views: lines, name TAB outlook)
import json,re,sys,os,itertools,random
bank,pred,ncase,vfile=sys.argv[1:5]; systems=sys.argv[5:]; here0=os.path.dirname(os.path.abspath(__file__))
sys.argv=['own.py',os.path.splitext(bank)[0]+'.work','x','0','0']; exec(open(os.path.join(here0,'own.py')).read().split('\n#main\n')[0])
V=[l.rstrip('\n').split('\t') for l in open(vfile) if '\t' in l]; B=json.load(open(bank)); random.Random(3).shuffle(B); B=B[:int(ncase)]
who={'a':'what A did','p':'A','q':'B'}; dom='pqa'
for f in systems:
    at,st=parse(open(f).read()); d={re.match(r'(?:\s*all \w+:)*\s*\(\s*(\w+)',x)[1] for k,x in st.items() if k[0]=='D'}
    basic=[(k,re.findall(r'\w+',v[0].split('(',1)[1]),v[1]) for k,v in at.items() if k not in d]; T=[]
    for k,vs,g in basic:
        for c in itertools.permutations(dom,len(vs)):
            if all(((x=='a')==bool(re.search(r'\bact\s+%s\b|\b(doer|performer) of (act )?%s\b|\b(do|did|doing) %s\b|(^|\s)%s (is|was|were) (done|something)|\bdoing %s\b'%((v,)*5),' '.join(g2 for k2,v2,g2 in basic if v in v2)))) for v,x in zip(vs,c)): T.append((k,'%s, where %s'%(g,' and '.join('%s is %s'%(v,who[x]) for v,x in zip(vs,c)))))
    J=[(b,v) for b in B for v in V]
    def one(j):
        b,v=j; a=ask('facts.md','Answer as someone of this outlook honestly would. '+v[1]+'\n\n'+b['case']+'\n\n'+'\n'.join('%d %s'%(i+1,t[1]) for i,t in enumerate(T)),'claude-opus-5-5').lower()
        return dict((int(i),w) for i,w in re.findall(r'^\s*(\d+)\W+(yes|no)',a,re.M))
    with Ex(12) as ex: A=list(ex.map(one,J))
    R={}; X={}; Y={}
    for i in range(len(B)):
        for n,(k,_) in enumerate(T):
            w=[A[i*len(V)+v].get(n+1) for v in range(len(V))]
            if None in w: continue
            r=R.setdefault(k,[0,0,0]); r[0]+='yes' in w; r[1]+=len(set(w))>1; r[2]+=1
            for v,x in zip(V,w): Y.setdefault(k,{}).setdefault(v[0],[0])[0]+=x=='yes'
            if len(set(w))>1: X.setdefault(k,[]).append('%s (%s) yes: %s; no: %s'%(B[i]['case'],T[n][1].split(', where ')[1],', '.join(v[0] for v,x in zip(V,w) if x=='yes'),', '.join(v[0] for v,x in zip(V,w) if x=='no')))
    print(f); [print('\t%s\tapart on %d of the %d where any says it holds\t%.2f\t(%d asked)\t%s'%(k,r[1],r[0],r[1]/max(1,r[0]),r[2],' '.join('%s %d'%(a,b[0]) for a,b in Y[k].items()))) for k,r in R.items()]
    print('\tall\t%d of %d\t%.2f'%(sum(r[1] for r in R.values()),sum(r[0] for r in R.values()),sum(r[1] for r in R.values())/max(1,sum(r[0] for r in R.values()))),flush=True)
    for k in X:
        for x in X[k][:3]: print('\tcase\t%s\t%s'%(k,x))
