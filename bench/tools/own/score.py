#!/usr/bin/env python3
# Is a later system better than an earlier one? Situations written by one who has seen no system, judged by three who have not either; another
# says which basic terms hold in each, seeing no definition; the provers say what the system then makes of it.
#	score.py bank.json "question of A and B" 'predicate(A,B)' system ...
import json,re,sys,os,itertools
bank,question,pred=sys.argv[1:4]; systems=sys.argv[4:]
sys.argv=['own.py',os.path.splitext(bank)[0]+'.work',question,'0','0']
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'own.py')).read().split('\n#main\n')[0])
if not os.path.exists(bank):
    with Ex(2) as ex: C=[l.strip() for t in ex.map(lambda m:ask('bank.md','The question: '+question,m),['claude-opus-5-5','sonnet']) for l in t.splitlines() if len(l)>40]
    def j(c):
        J=[re.sub(r'\W.*','',ask('judge.md',c+'\n\n'+question,m).strip().lower().splitlines()[0]) for m in('sonnet','haiku','claude-opus-5-5')]
        return {'case':c,'judges':J}
    with Ex(6) as ex: json.dump(list(ex.map(j,C)),open(bank,'w'),indent=1)
B=json.load(open(bank)); B=[b for b in B if max(b['judges'].count(x) for x in('yes','no'))==3]
print('%d situations all three judged alike: %d yes, %d no'%(len(B),sum(b['judges'][0]=='yes' for b in B),sum(b['judges'][0]=='no' for b in B)))
goal=pred.replace('ACT','a').replace('A','p').replace('B','q')    # wrongs(ACT,B), free(A,ACT)
who={'a':'what A did','p':'A','q':'B','r':'some other person','o':'something else A could have done instead'}; dom='pqrao'
def sx(t):    # a formula, by way of its form for Z3, as lists
    t=re.findall(r'[()]|[^\s()]+',t); p=[0]
    def go():
        w=t[p[0]]; p[0]+=1
        if w!='(': return w
        l=[]
        while t[p[0]]!=')': l.append(go())
        p[0]+=1; return l
    return go()
def holds(e,env,facts,defs):    # is it so, among these five
    o,a=e[0],e[1:]; h=lambda x,v=env:holds(x,v,facts,defs)
    if o=='not': return not h(a[0])
    if o=='and': return all(map(h,a))
    if o=='or': return any(map(h,a))
    if o=='=>': return not h(a[0]) or h(a[1])
    if o=='=': return h(a[0])==h(a[1])
    if o in('forall','exists'): return (all if o=='forall' else any)(h(a[1],{**env,a[0][0][0]:c}) for c in dom)
    v=tuple(env.get(x,x) for x in a)
    if o in defs: vs,b=defs[o]; return holds(b,dict(zip(vs,v)),facts,defs)
    return (o,)+v in facts
for f in systems:
    s=open(f).read(); at,st=parse(s); d={re.match(r'(?:\s*all \w+:)*\s*\(\s*(\w+)',x)[1] for k,x in st.items() if k[0]=='D'}; D=[k for k in st if k[0]=='D']
    basic=[(k,re.findall(r'\w+',v[0].split('(',1)[1]),v[1]) for k,v in at.items() if k not in d]
    defs={}
    for k in D:
        e=sx(smt(st[k])[0])
        while e[0]=='forall': e=e[2]
        defs[e[1][0]]=(e[1][1:],e[2])
    def one(b):
        T=[]
        for k,vs,g in basic:
            for c in itertools.product('apqro',repeat=len(vs)):
                if len(set(c))==len(c) and fits(k,vs,g,c): T.append(('%s(%s)'%(k,','.join(c)),'%s, where %s'%(g,' and '.join('%s is %s'%(v,who[x]) for v,x in zip(vs,c)))))
        a=dict((int(i),w) for i,w in re.findall(r'^\s*(\d+)\W+(yes|no)',ask('facts.md',b['case']+'\n\n'+'\n'.join('%d %s'%(i+1,t[1]) for i,t in enumerate(T)),'claude-opus-5-5').lower(),re.M))
        F={tuple(re.findall(r'\w+',x[0])) for i,x in enumerate(T) if a.get(i+1)=='yes'}
        return F,holds(sx('(%s)'%' '.join(re.findall(r'\w+',goal))),{},F,defs)
    def fits(k,vs,g,c):
        for v,x in zip(vs,c):
            m=re.search(r'(person|act|state|claim)\s+%s\b|\b%s\b[^,;]{0,12}\b(person|act|state|claim)\b'%(v,v),g); kind=(m[1] or m[2]) if m else ''
            if kind=='person' and x in 'ao' or kind=='act' and x in 'pqr': return False
        return True
    with Ex(6) as ex: R=list(ex.map(one,B))
    right=0; miss=[]
    for b,(F,v) in zip(B,R):
        if ('yes' if v else 'no')==b['judges'][0]: right+=1
        else: miss.append(('yes' if v else 'no',b['case'],sorted(' '.join(x) for x in F)))
    print('%s: %d of %d'%(f,right,len(B)),flush=True)
    for w,c,F in miss: print('\tsays %s: %s [%s]'%(w,c,'; '.join(F)))
