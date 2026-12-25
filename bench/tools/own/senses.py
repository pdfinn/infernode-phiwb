#!/usr/bin/env python3
# One word or two? The same situations put under several questions, each question to judges who see none of the others.
#	senses.py dir kinds questions	(files of lines: name TAB words)
import json,re,sys,os
from collections import Counter
name,kinds,questions=sys.argv[1:4]; rows=lambda f:[l.rstrip('\n').split('\t') for l in open(f) if '\t' in l]
sys.argv=['own.py',name,'x','0','0']; os.makedirs(name,exist_ok=True)
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'own.py')).read().split('\n#main\n')[0])
K=rows(kinds); Q=rows(questions); bank=name+'/cases.json'
if not os.path.exists(bank):
    with Ex(6) as ex: T=list(ex.map(lambda k:ask('kinds.md',k[1]),K))
    C=[(k[0],l.strip()) for k,t in zip(K,T) for l in t.splitlines() if len(l)>40]
    J=[(k,c,q,m) for k,c in C for q in Q for m in('sonnet','haiku','claude-opus-5-5')]
    with Ex(16) as ex: A=list(ex.map(lambda x:ask('judge.md',x[1]+'\n\n'+x[2][1],x[3]).strip().splitlines()[0],J))
    D={}
    for (k,c,q,m),a in zip(J,A): D.setdefault(c,{'kind':k,'case':c,'judges':{},'why':{}}); D[c]['judges'].setdefault(q[0],[]).append(re.sub(r'\W.*','',a.lower())); D[c]['why'].setdefault(q[0],[]).append(a)
    json.dump(list(D.values()),open(bank,'w'),indent=1)
D=json.load(open(bank)); said=lambda j:j[0] if len(set(j))==1 and j[0] in('yes','no') else 'split'
print('kind\tcases\t'+'\t'.join(q[0] for q in Q)+'\t(yes/no/split; then answers of "unclear")')
for k,_ in K:
    B=[d for d in D if d['kind']==k]
    print(k,len(B),*('%d/%d/%d; %d'%(*(sum(said(d['judges'][q[0]])==x for d in B) for x in('yes','no','split')),sum(d['judges'][q[0]].count('unclear') for d in B)) for q in Q),sep='\t')
P=[q[0] for q in Q]
for a in P:
    for b in P:
        if a<b:
            c=Counter((said(d['judges'][a]),said(d['judges'][b])) for d in D); print('%s and %s: both yes %d, both no %d, %s alone %d, %s alone %d'%(a,b,c['yes','yes'],c['no','no'],a,c['yes','no'],b,c['no','yes']))
