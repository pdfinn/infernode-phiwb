import sys,json,re,os
from collections import Counter
O=sys.argv[1]; out=sys.argv[2]; files=sys.argv[3:]; sys.argv=['own.py','t','x','0','0']; os.makedirs('t',exist_ok=True); __file__=O+'/own.py'
exec(open(O+'/own.py').read().split('\n#main\n')[0])
D=[]
for f in files:
    for d in json.load(open(f)): D.append({'case':d['case'],'kind':d.get('kind',d.get('part',f)),'leave':d['judges']['leave'] if isinstance(d['judges'],dict) else d['judges']})
Q={'without':"Suppose B had not agreed to it. Was it all right for A to do what A did?",'with':"Suppose instead that B, knowing all the facts and under no pressure, had agreed to it beforehand. Would it then have been all right for A to do it?"}
J=[(i,q,m) for i in range(len(D)) for q in Q for m in('sonnet','haiku','claude-opus-5-5')]
with Ex(14) as ex: A=list(ex.map(lambda x:ask('judge.md',D[x[0]]['case']+'\n\n'+Q[x[1]],x[2]).strip().splitlines()[0],J))
for (i,q,m),a in zip(J,A): D[i].setdefault(q,[]).append(re.sub(r'\W.*','',a.lower())); D[i].setdefault('why_'+q,[]).append(a)
json.dump(D,open(out,'w'),indent=1)
s=lambda j:j[0] if len(set(j))==1 and j[0] in('yes','no') else 'split'
print('kind\tleave\twithout\twith\t(yes/no/split)')
for k in dict.fromkeys(d['kind'] for d in D):
    B=[d for d in D if d['kind']==k]; print(k,*('%d/%d/%d'%tuple(sum(s(d[q])==x for d in B) for x in('yes','no','split')) for q in('leave','without','with')),sep='\t')
print(Counter((s(d['without']),s(d['with'])) for d in D))
