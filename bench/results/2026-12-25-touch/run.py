import sys,json,re,os
O=sys.argv[1]; sys.argv=['own.py','t','x','0','0']; os.makedirs('t',exist_ok=True); __file__=O+'/own.py'
exec(open(O+'/own.py').read().split('\n#main\n')[0])
C=[l.rstrip('\n').split('\t') for l in open('cases')]; Q={'yours':"Was it for B to say whether A did what A did, so that A needed B's leave?",'wrongs':"In what A did, did A wrong B?"}
J=[(k,c,q,m) for k,c in C for q in Q for m in('sonnet','haiku','claude-opus-5-5')]
with Ex(14) as ex: A=list(ex.map(lambda x:ask('judge.md',x[1]+'\n\n'+Q[x[2]],x[3]).strip().splitlines()[0],J))
for q in Q: json.dump([{'id':k,'case':c,'judges':[re.sub(r'\W.*','',a.lower()) for (kk,_,qq,_),a in zip(J,A) if kk==k and qq==q],'why':[a for (kk,_,qq,_),a in zip(J,A) if kk==k and qq==q][2]} for k,c in C],open(q+'.json','w'),indent=1)
for k,_ in C: print(k.ljust(12),*('%s: %s'%(q,' '.join(re.sub(r'\W.*','',a.lower()) for (kk,_,qq,_),a in zip(J,A) if kk==k and qq==q)) for q in Q),sep='\t')
