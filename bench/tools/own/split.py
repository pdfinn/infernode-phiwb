#!/usr/bin/env python3
# Two ideas under one word: found from the cases judges part over, and tried on cases kept back: does it say where they will part?
#	split.py dir system 'word(A,ACT)' "question of A and B" rounds cases.json ...
import json,os,random,re,sys
name,system,word,question,turns=sys.argv[1:6]; files=sys.argv[6:]; os.makedirs(name,exist_ok=True)
P=[x.strip(' )') for x in word.split('(')[1].split(',')]; C={}
for f in files:
    for d in json.load(open(f)):
        j=[re.sub(r'\W.*','',x.lower()) for x in d.get('judges',[])]; m=re.fullmatch(r'\s*!?\s*(\w+)\((\w+),\s*(\w+)\)\s*',d['verdict'])
        if len(j)!=3 or not m or m[1]!=word.split('(')[0]: continue
        C.setdefault(d['case'][:60],{'case':'%s (%s. Below, %s.)'%(d['case'],str(d.get('who','')).rstrip('. '),'; '.join({'ACT':'what A did is %s, and A is whoever did it','A':'A is %s','B':'B is %s'}[k]%v for k,v in zip(P,m.groups()[1:]))),'judges':j,'why':' / '.join(x.replace('\t',': ') for x in d['judges'])})
C=[C[k] for k in sorted(C)]; random.Random(7).shuffle(C); n=len(C)//3
json.dump(C[:n],open(name+'/held.json','w'),indent=1); json.dump(C[n:],open(name+'/train.json','w'),indent=1)
args='('+word.split('(')[1]; pred='one%s+other%s'%(args,args); here=os.path.dirname(os.path.abspath(__file__))
sys.argv=['own.py',name,'two ideas under the word '+word.split('(')[0],'0','0','1',name+'/train.json',question,pred]
exec(open(os.path.join(here,'own.py')).read().split('\n#main\n')[0])
told_=lambda b:('- all say %s: '%b['judges'][0] if len(set(b['judges']))==1 else '- they part: ')+b['case']+' {'+b['why']+'}'
u='The word: '+word+'\nThe question they were asked: '+question+'\n\nThe system:\n'+open(system).read()+'\n\nThe cases:\n'+'\n'.join(map(told_,C[n:]))
had=lambda k:'%s/first.%d'%(name,k)    # those of an earlier run are taken up again
with Ex(4) as ex: S=list(ex.map(lambda k:(open(had(k)).read(),faults(open(had(k)).read())) if os.path.exists(had(k)) else build('split.md',u+'\n\nFour people work at this apart from one another; you are number %d. Trust your own eye.'%(k+1),'first.%d'%k),range(4)))
with Ex(4) as ex: M=list(ex.map(lambda k:misses('%s/first.%d'%(name,k)),range(4)))
for k,((t,f),m) in enumerate(zip(S,M)): say('--- pair %d: %d of %d%s; %s'%(k+1,m[0],len(C)-n,', FAULTY' if f else '',' | '.join(re.findall(r'(?m)^# ((?:one|other|apart):.*)',t))[:900]))
k=max((m[0],k) for k,(t,m) in enumerate(zip(S,M)) if not t[1])[1]; s=S[k][0]; score[1]=M[k]; open(name+'/system.1','w').write(s); say('--- pair %d is taken'%(k+1))
for g in range(1,int(turns)+1):
    s,f=step(g,s+'\n\nIt defines two ideas, one(...) and other(...), that the word "%s" is taken to run together: where both hold it says yes, where neither holds no, and where one holds without the other it says that people will part (split). Keep both terms, named so. Put to three people who had not seen it, these came out otherwise than it says; what each said is in {}:\n'%word.split('(')[0]+'\n'.join('- '+l for l in score[g][1].values()))
say('END')
