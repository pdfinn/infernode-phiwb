#!/usr/bin/env python3
# Is a later system better than an earlier one? Situations written by one who has seen no system, judged by three who have not either; another
# says which basic terms hold in each, seeing no definition; the provers say what the system then makes of it.
#	score.py bank.json "question of A and B" 'predicate(A,B)' system ...
import json,re,sys,os,itertools
bank,question,pred=sys.argv[1:4]; systems=sys.argv[4:]
sys.argv=['own.py',os.path.splitext(bank)[0]+'.work',question,'0','0']
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'own.py')).read().split('\n#main\n')[0])
if not os.path.exists(bank):
    where=['family and marriage','work and its bosses','buying, selling and lending','neighbours and strangers in the street','school, sport and games','friendship, secrets and promises','offices: police, judges, doctors, officials','groups, clubs and what is said of people']
    with Ex(8) as ex: C=[l.strip() for t in ex.map(lambda i:ask('bank.md',("Make every one of these hard: at first glance the answer seems to be one thing, and on a moment's thought nearly everyone would agree it is the other.\n" if os.environ.get('HARDER') else '')+'The question: '+question+'\nTake them all from this part of life: '+where[i],['claude-opus-5-5','sonnet'][i%2]),range(8)) for l in t.splitlines() if len(l)>40]
    words=lambda c:set(re.findall(r'[a-z]{5,}',c.lower())); seen=[words(b['case']) for f in os.environ.get('NOT','').split() for b in json.load(open(f))]    # NOT: banks this one is to be kept apart from
    n=len(C); C=[c for c in C if not any(len(words(c)&w)>=0.4*min(len(words(c)),len(w)) for w in seen)]; print('%d of %d situations too like the other bank, left out'%(n-len(C),n))
    def j(c):
        a=[ask('judge.md',c+'\n\n'+question,m).strip().splitlines()[0] for m in('sonnet','haiku','claude-opus-5-5')]
        return {'case':c,'judges':[re.sub(r'\W.*','',x.lower()) for x in a],'why':a[2]}
    with Ex(10) as ex: json.dump(list(ex.map(j,C)),open(bank,'w'),indent=1)
B=json.load(open(bank)); two='+' in pred    # one(A,ACT)+other(A,ACT): two ideas under one word, and people part where one holds without the other
B=[b for b in B if (len(b['judges'])==3 if two else max(b['judges'].count(x) for x in('yes','no'))==3)]
for b in B: b['said']=b['judges'][0] if len(set(b['judges']))==1 and b['judges'][0] in('yes','no') else 'split'
print('%d situations: %d yes, %d no, %d on which the judges part'%(len(B),*(sum(b['said']==x for b in B) for x in('yes','no','split'))) if two else '%d situations all three judged alike: %d yes, %d no'%(len(B),sum(b['said']=='yes' for b in B),sum(b['said']=='no' for b in B)))
goals=[x.replace('ACT','a').replace('A','p').replace('B','q') for x in pred.split('+')]    # wrongs(ACT,B), free(A,ACT)
who={'a':'what A did','p':'A','q':'B','r':'some other person','o':'something else A could have done instead',
    's':'what A said, taken word for word','i':'what A gave B to believe, by words or otherwise'}; dom='pqrao'
for f in systems:
    s=open(f).read(); at,st=parse(s); d={re.match(r'(?:\s*all \w+:)*\s*\(\s*(\w+)',x)[1] for k,x in st.items() if k[0]=='D'}; D=[k for k in st if k[0]=='D']
    basic=[(k,re.findall(r'\w+',v[0].split('(',1)[1]),v[1]) for k,v in at.items() if k not in d]
    defs=definitions(st)
    def one(b):
        T=[]
        for k,vs,g in basic:
            for c in itertools.product(dom,repeat=len(vs)):
                if len(set(c))==len(c) and fits(k,vs,g,c): T.append(('%s(%s)'%(k,','.join(c)),'%s, where %s'%(g,' and '.join('%s is %s'%(v,who[x]) for v,x in zip(vs,c)))))
        a=dict((int(i),w) for i,w in re.findall(r'^\s*(\d+)\W+(yes|no)',ask('facts.md',b['case']+'\n\n'+'\n'.join('%d %s'%(i+1,t[1]) for i,t in enumerate(T)),'claude-opus-5-5').lower(),re.M))
        F={tuple(re.findall(r'\w+',x[0])) for i,x in enumerate(T) if a.get(i+1)=='yes'}
        v=[holds(sx('(%s)'%' '.join(re.findall(r'\w+',g))),{},F,defs,dom) for g in goals]; return F,'yes' if all(v) else 'split' if any(v) else 'no'
    kinds={}    # what a letter stands for: by its own term's words, or by the other terms' where they agree
    KW=r'\b(person|act|proposition|claim|statement|sentence)\s+%s\b'
    for k,vs,g in basic:
        for v in vs:
            m=re.search(KW%v,g)
            if m: kinds.setdefault(v,set()).add(m[1] if m[1] in('person','act') else 'said')
    dom='pqraosi' if any('said' in x for x in kinds.values()) else 'pqrao'
    def fits(k,vs,g,c):
        for v,x in zip(vs,c):
            m=re.search(KW%v,g); kind=(m[1] if m[1] in('person','act') else 'said') if m else min(kinds[v]) if len(kinds.get(v,()))==1 else ''
            if x not in {'person':'pqr','act':'ao','said':'si','':'pqrao'}[kind]: return False
        return True
    with Ex(10) as ex: R=list(ex.map(one,B))
    right=0; miss=[]
    for b,(F,v) in zip(B,R):
        if v==b['said']: right+=1
        else: miss.append((v+(' (people: %s)'%b['said'] if two else ''),b['case']+(' {%s}'%b['why'] if 'why' in b else ''),sorted(' '.join(x) for x in F)))
    print('%s: %d of %d'%(f,right,len(B)),flush=True)
    for w,c,F in miss: print('\tsays %s: %s [%s]'%(w,c,'; '.join(F)))
