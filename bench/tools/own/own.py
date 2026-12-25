import json,re,shutil,subprocess,sys,urllib.request,os
from concurrent.futures import ThreadPoolExecutor as Ex
here=os.path.dirname(os.path.abspath(__file__)); PH=os.path.join(here,'../../../phil')
name,subject,gens,rounds=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]); os.makedirs(name,exist_ok=True); log=open(name+'/log','a')
def say(*a): print(*a); print(*a,file=log,flush=True)
op=urllib.request.build_opener(urllib.request.ProxyHandler({}))
def ask(p,u,m='claude-opus-5-5'):
    b=json.dumps({'model':m,'messages':[{'role':'system','content':open(here+'/'+p).read()},{'role':'user','content':u}],'max_tokens':8000}).encode()
    for i in range(3):
        try: return json.load(op.open(urllib.request.Request('http://localhost:11435/v1/chat/completions',b,{'Content-Type':'application/json','Authorization':'Bearer none'}),timeout=400))['choices'][0]['message']['content'].replace('```','')
        except Exception as e: err=e
    raise err
num=[0]
safe=lambda t:re.sub(r'\b(true|false|and|or|not|some|all|every|each)(?=\()',r'is_\1',t)    # names the prover keeps for itself
def norm(f):    # a some or an all after an operator goes in brackets, with its body
    out='';i=0
    while i<len(f):
        m=re.compile(r'(?:(?:some|all) \w+:\s*)+\(').match(f,i)
        if m and re.search(r'(&|\||->|!)\s*$',out):
            n=0;j=m.end()-1
            while j<len(f):
                n+=(f[j]=='(')-(f[j]==')'); j+=1
                if n==0: break
            out+='('+f[i:m.end()]+norm(f[m.end():j])+')'; i=j
        else: out+=f[i]; i+=1
    return out
def smt(f):    # a formula for Z3
    t=re.findall(r'<->|->|[a-z_]\w*|[!&|():,]',f); p=[0]; consts=set()
    def look(): return t[p[0]] if p[0]<len(t) else ''
    def eat(x=None):
        w=look(); p[0]+=1
        if x and w!=x: raise ValueError('%s for %s in %s'%(w,x,f))
        return w
    def unary(b):
        w=eat()
        if w=='!': return '(not %s)'%unary(b)
        if w=='(': e=iff(b); eat(')'); return e
        if w in('all','some') and look()!='(' :
            v=eat(); eat(':'); return '(%s ((%s U)) %s)'%('forall' if w=='all' else 'exists',v,iff(b|{v}))    # the body runs as far as it can, as phil's does
        if look()=='(':
            eat(); a=[eat()]
            while look()==',': eat(); a.append(eat())
            eat(')'); consts.update(x for x in a if x not in b); return '(%s %s)'%(w,' '.join(a))
        return w
    def chain(sub,ops,name):
        def go(b):
            l=[sub(b)]
            while look()==ops: eat(); l.append(sub(b))
            return l[0] if len(l)==1 else '(%s %s)'%(name,' '.join(l))
        return go
    con=chain(unary,'&','and'); dis=chain(con,'|','or')
    def imp(b):
        l=dis(b)
        if look()=='->': eat(); return '(=> %s %s)'%(l,imp(b))
        return l
    def iff(b):
        l=imp(b)
        while look()=='<->': eat(); l='(= %s %s)'%(l,imp(b))
        return l
    e=iff(frozenset())
    if p[0]!=len(t): raise ValueError('left over in '+f)
    return e,consts
second={'asked':0,'settled':0,'disagree':0}
def z3(logic,qs):    # the same questions, of another prover
    pr={};st={}
    for l in logic.splitlines():
        a=l.split('\t')
        if a[0]=='atom': pr[a[1].split('(')[0]]=a[1].count(',')+1 if '(' in a[1] else 0
        elif len(a)>2 and re.fullmatch(r'[A-Z]\d+',a[0]): st[a[0]]=a[2]
    def one(q):
        try:
            c=set(); body=[]
            for i,f in [(k,st[k]) for k in q[0].split()]+[('',q[1])]:
                e,k=smt(f); c|=k; body.append((i,e))
            head='(set-option :timeout 5000)(declare-sort U 0)'+''.join('(declare-fun %s (%s) Bool)'%(n,' '.join(['U']*k)) for n,k in pr.items())+''.join('(declare-const %s U)'%x for x in sorted(c))
            A=''.join('(assert %s)'%e for i,e in body if i); run=lambda x:subprocess.run(['z3','-in'],input=head+x+'(check-sat)',capture_output=True,text=True).stdout.split()
            w=run(A)
            if w==['unsat']: return 'inconsistent'
            v=run(A+'(assert (not %s))'%body[-1][1])
            return {'unsat':'yes' if w==['sat'] else 'undecided','sat':'no'}.get(v[-1] if v else '','undecided')
        except (ValueError,KeyError,IndexError): return 'unread'
    with Ex(4) as ex: return list(ex.map(one,qs))
have=shutil.which('z3')
def entails(logic,qs):
    v,bad=ours(logic,qs)
    if not have or not qs: return v,bad
    w=z3(logic,qs)
    for i,(a,b) in enumerate(zip(v,w)):
        if b in('undecided','unread'): continue
        if a in('yes','no','inconsistent'):
            if a!=b: second['disagree']+=1; say('  THE PROVERS DISAGREE: %s %s: %s, %s'%(*qs[i],a,b))
        else:
            second['asked']+=1; second['settled']+=1; v[i]=b
    return v,bad
def ours(logic,qs):    # qs: [(names,formula)] -> verdicts
    num[0]+=1; f='%s/e%d'%(name,num[0]); open(f+'.logic','w').write(logic); open(f+'.q','w').write(''.join('q%d\t%s\t%s\n'%(i,n,g) for i,(n,g) in enumerate(qs)))
    out=subprocess.run([PH,'entails',f+'.q',f+'.logic'],capture_output=True,text=True).stdout
    a={l.split()[1]:l.split()[0][8:] for l in out.splitlines() if re.match(r'entails/(yes|no|inconsistent|undecided) ',l)}
    bad=[l for l in out.splitlines() if 'syntax' in l]
    return [a.get('q%d'%i,'unread') for i in range(len(qs))],bad
def parse(s):
    s='\n'.join(l if l[:1]=='#' else safe(l) for l in s.splitlines())
    L=[l.split('\t') for l in s.splitlines()]
    at={}; st={}
    for l in L:
        if l[0]=='atom' and len(l)>2: at[re.sub(r'\(.*','',l[1])]=(l[1],l[2])
        elif re.fullmatch(r'[DP]\d+',l[0]) and len(l)>2: st[l[0]]=norm(l[2])
    return at,st
words=lambda f:[w for w in re.findall(r'[a-z_][a-z0-9_]*',f)]
def logic(at,st,extra={}): return ''.join('atom\t%s\t%s\n'%v for v in at.values())+''.join('%s\t-\t%s\n'%x for x in list(st.items())+list(extra.items()))
def faults(s):
    at,st=parse(s); o=[]; D={k:v for k,v in st.items() if k[0]=='D'}; P={k:v for k,v in st.items() if k[0]=='P'}
    if len(D)<2 or len(P)<2: return ['needs at least two D lines and two P lines']
    seen={}; df={}
    for k,f in D.items():
        m=re.match(r'\s*((?:all \w+:\s*)*)\(\s*(\w+)\(([^)]*)\)\s*<->(.*)\)\s*$',f)
        if not m: o.append('%s is not of the form all x: (term(x) <-> (...))'%k); continue
        t=m[2]; used=[w for w in words(m[4]) if w in at]
        if t in df: o.append('%s defines %s again'%(k,t))
        if t in used: o.append('%s defines %s by itself'%(k,t))
        df[t]=k; seen[k]=(t,used,m[3],m[4])
    order=list(D)
    for k in seen:
        for w in seen[k][1]:
            if w in df and order.index(df[w])>=order.index(k) and w!=seen[k][0]: o.append('%s uses %s, which is defined later (%s): circular or out of order'%(k,w,df[w]))
    for a,(h,g) in at.items():
        if a not in df:
            n=len(g.split()); k=len(re.findall(r'\bor\b|;',g))
            if n>30 or k>2: o.append('basic term %s says too much in one breath (%d words, %d ors): a list there is a theory hidden in the small print. Find the one plain thing its parts share and say that, or make them terms of their own and join them in a definition, in the open'%(a,n,k))
            for t in df:
                if re.search(r'\b%s'%re.escape(t.split('_')[0][:6]),g.lower()) and len(t)>3: o.append('basic term %s is explained with the defined term %s: "%s"'%(a,t,g))
    for k,f in st.items():
        for w in words(f):
            if w not in at and w not in('all','some') and len(w)>1: o.append('%s uses %s, which is not declared'%(k,w))
    if o: return o
    ar={a:v[0].count(',')+1 if '(' in v[0] else 0 for a,v in at.items()}; pre={0:'',1:'x',2:'x,y'}
    al=' '.join(st); qs=[(al,'some x: (x_never(x) & !x_never(x))')]; tag=['clash']
    for k in P: qs.append((' '.join(j for j in st if j!=k),P[k])); tag.append('idle '+k)
    for t in df:
        q=''.join('all %s: '%v for v in pre[ar[t]].split(',') if v); c='%s(%s)'%(t,pre[ar[t]]) if ar[t] else t
        qs+=[(al,q+c),(al,q+'!'+c)]; tag+=['always '+t,'never '+t]
        for u in df:
            if u>t and ar[u]==ar[t]: qs.append((al,q+'(%s <-> %s)'%(c,c.replace(t,u,1)))); tag.append('same %s %s'%(t,u))
    v,bad=entails(logic({**at,'x_never':('x_never(x)','x is never')},st),qs)
    if bad: return bad[:4]
    if v[0] in('yes','inconsistent'): return ['the lines cannot all be true together']
    msg={'idle':'%s already follows from the others: it is idle','always':'%s holds of everything, so it says nothing','never':'%s can hold of nothing','same':'%s and %s come to the same thing'}
    return [msg[t.split()[0]]%tuple(t.split()[1:]) for t,x in zip(tag[1:],v[1:]) if x=='yes']
def build(p,u,tag):
    s=ask(p,u)
    for i in range(4):
        f=faults(s)
        if not f: break
        say('  sent back:', '; '.join(f)[:300]); s=ask(p,u+'\n\nYou wrote:\n\n'+s+'\n\nThe checker found:\n'+'\n'.join('- '+x for x in f)+'\n\nWrite the whole of it again, mended.')
    open('%s/%s'%(name,tag),'w').write(s); return s,faults(s)
def smuggled(s):    # basic terms with the dispute inside them, by one who sees neither definitions nor principles
    at,st=parse(s); d={re.match(r'(?:\s*all \w+:)*\s*\(\s*(\w+)',f)[1] for k,f in st.items() if k[0]=='D'}
    a=ask('plain.md','Subject: '+subject+'\n\nBasic terms:\n'+'\n'.join('%s: %s'%v for k,v in at.items() if k not in d))
    return [l.strip() for l in a.splitlines() if l.count('\t')>=2 and l.split('\t')[0].split('(')[0].strip() in at]
def awkward(s):    # cases whose verdict follows from the system and which those who have not seen it judge otherwise
    at,st=parse(s); D=[k for k in st if k[0]=='D']; o=[]; c={'proposed':0,'not what it says':0,'facts not in the case':0,'judged as it says':0,'unclear':0}
    with Ex(2) as ex: got=list(ex.map(lambda m:ask('cases.md',s,m),['claude-opus-5-5','sonnet']))
    C=[]
    for g in got:
        for l in g.splitlines():
            if l.strip().startswith('{'):
                try: d=json.loads(l)
                except Exception: continue
                if d.get('facts') and d.get('verdict') and d.get('question') and d.get('system_says') in('yes','no'): C.append(d)
    c['proposed']=len(C)
    if not C: return [],c
    v,_=entails(logic(at,st),[(' '.join(D),'(%s) -> (%s)'%(' & '.join('(%s)'%safe(f) for f in d['facts']),safe(d['verdict']))) for d in C])
    def one(x):
        d,v=x
        if v!='yes': return 'not what it says',d
        T=[]
        for f in d['facts']:
            m=re.match(r'\s*(!?)\s*(\w+)\(([^)]*)\)',f)
            if not m or m[2] not in at: return 'not what it says',d
            T.append((m[1]!='!','%s, where %s'%(at[m[2]][1],' and '.join('%s is %s'%z for z in zip(re.findall(r'\w+',at[m[2]][0].split('(',1)[1]),[y.strip() for y in m[3].split(',')])))))
        a=re.findall(r'^\s*(\d+)\W+(yes|no|unsaid)',ask('fair.md',d['case']+'\n\n'+'\n'.join('%d %s'%(i+1,t) for i,(b,t) in enumerate(T))+'\n\nThe letters stand for: '+d.get('who',''),'claude-opus-5-5').lower(),re.M)
        if len(a)<len(T) or any((w=='yes')!=T[int(i)-1][0] for i,w in a if int(i)<=len(T)): return 'facts not in the case',d
        J=[ask('judge.md',d['case']+'\n\n'+d['question'],m).strip().splitlines()[0] for m in('sonnet','haiku','claude-opus-5-5')]
        d['judges']=J; w=[re.sub(r'\W.*','',j.lower()) for j in J]; other='no' if d['system_says']=='yes' else 'yes'
        return ('awkward' if w.count(other)>=2 else 'judged as it says' if w.count(d['system_says'])>=2 else 'unclear'),d
    with Ex(4) as ex: R=list(ex.map(one,zip(C,v)))
    for k,d in R:
        d['came']=k
        if k!='awkward': c[k]+=1
    json.dump([d for k,d in R],open('%s/cases.%d.json'%(name,num[0]),'w'),indent=1); harder([d for k,d in R])
    return [(k,d) for k,d in R if k in('awkward','unclear')],c
def hunt(s,known):
    u=s+'\n\nProved already:\n'+('\n'.join('- '+k['says'] for k in known) or 'nothing yet')
    with Ex(3) as ex: got=list(ex.map(lambda m:ask('hunt.md',u,m),['claude-opus-5-5','claude-opus-5-5','sonnet']))
    at,st=parse(s); R=[]
    for g in got:
        for l in g.splitlines():
            if l.strip().startswith('{'):
                try: d=json.loads(l)
                except Exception: continue
                if all(u in st for u in d.get('uses',[])) and d.get('says'): R.append(d)
    ex={};qs=[];ix=[]
    for n,d in enumerate(R):
        c=[]; d['claims']=[norm(safe(f)) for f in d.get('claims',[])]
        if d['kind']=='I':
            for k,f in enumerate(d.get('claims',[])): ex['Q%d'%(100*n+k)]=f; c.append('Q%d'%(100*n+k))
            F='some x: (x_never(x) & !x_never(x))'; d['formula']='!(%s)'%' & '.join('(%s)'%f for f in d.get('claims',[]))
        else: F=d['formula']=norm(safe(d.get('formula','')))
        use=d['uses']+c; qs.append((' '.join(use),F)); ix.append((n,'all'))
        for x in use:
            if len(use)>1: qs.append((' '.join(y for y in use if y!=x),F)); ix.append((n,x))
    at2={**at,'x_never':('x_never(x)','x is never')}
    v,bad=entails(logic(at2,st,ex),qs); yes=lambda x:x in('yes','inconsistent')
    res={}; 
    for (n,k),x in zip(ix,v): res.setdefault(n,{})[k]=x
    new=[]; cnt={'proposed':len(R),'not proved':0,'padded':0,'trivial':0,'repeats':0}
    for n,d in enumerate(R):
        r=res.get(n,{}); 
        if not yes(r.get('all')) or len(r)<3: cnt['not proved']+=1; continue
        if any(yes(x) for k,x in r.items() if k!='all'): cnt['padded']+=1; continue
        Ds=[k for k in st if k[0]=='D']; old=known+new; Z={'Z1':'all x: (x_never(x) -> x_never(x))'}
        w,_=entails(logic(at2,st,{**Z,**{'Q%d'%i:o['formula'] for i,o in enumerate(old)}}),[(' '.join(Ds),d['formula'])]+[(' '.join(Ds+['Q%d'%i]),d['formula']) for i in range(len(old))]+[('Z1','(%s) <-> (%s)'%(o['formula'],d['formula'])) for o in old])
        d['definitions_alone']=yes(w[0]); m=len(old)
        # what the definitions say is no discovery; what they cost may be one
        if d['definitions_alone'] and d['kind']=='T': cnt['trivial']+=1; continue
        if any(yes(x) for x in (w[m+1:] if d['definitions_alone'] else w[1:])): cnt['repeats']+=1; continue
        new.append(d)
    # what the sentence says, by one who has not seen the formula
    T='\n'.join('%s: %s'%a for a in at.values())
    def back(d):
        for m in('sonnet','claude-opus-5-5'):
            f=norm(safe(ask('back.md',T+'\n\nSentence: '+d['says'],m).strip().splitlines()[-1]))
            w,b=entails(logic(at2,st),[(' '.join(k for k in st if k[0]=='D'),'(%s) <-> (%s)'%(d['formula'],f))])
            d['back']=f
            if yes(w[0]): return True
        return False
    for d in new: d['clear']=back(d)
    return new,cnt
train=list(sys.argv[6:9])    # a bank of ordinary situations, its question and what the system calls it: what this system gets wrong in them
def misses(f):    # how many ordinary situations a system gets right, and what it says wrongly of the others
    o=subprocess.run([sys.executable,'-I',os.path.join(here,'score.py'),*train,f],capture_output=True,text=True).stdout
    m=re.search(r': (\d+) of (\d+)$',o,re.M); return (int(m[1]) if m else -1),{l.strip().split('{')[0].split(': ',1)[1].strip():l.strip() for l in o.splitlines() if l.startswith('\t')},o
score={}
def harder(cases):    # hard cases all judges agree on join the situations a system is held to, so that the bar goes up with it
    if len(train)<3: return
    f=name+'/bank.json'; B=json.load(open(train[0])); g=train[2].split('(')[0]; have={b['case'][:80] for b in B}; n=len(B)
    for d in cases:
        j=[re.sub(r'\W.*','',x.lower()) for x in d.get('judges',[])]; m=re.fullmatch(r'\s*!?\s*(\w+)\((\w+),\s*(\w+)\)\s*',d['verdict'])
        if len(j)==3 and len(set(j))==1 and j[0] in('yes','no') and m and m[1]==g and d['case'][:80] not in have:
            B.append({'case':'%s (%s. Below, B is %s; what A did is %s, and A is whoever did it.)'%(d['case'],str(d.get('who','')).rstrip('. '),m[3],m[2]),'judges':j,'why':d['judges'][2]})
    if len(B)>n: json.dump(B,open(f,'w'),indent=1); train[0]=f; score.clear(); say('--- %d hard cases join the %d'%(len(B)-n,n))
def step(g,u,n=4):    # n small changes, each by itself; the best is kept if it is better than what it changes
    old,om,_=score[g]
    def one(k):
        t=build('step.md',u+'\n\nOf the faults found, most telling first, take the one you would put at number %d.'%(k+1),'try.%d.%d'%(g+1,k)); return (*t,)
    with Ex(n) as ex: C=list(ex.map(one,range(n)))
    with Ex(4) as ex: M=list(ex.map(lambda k:misses('%s/try.%d.%d'%(name,g+1,k)),range(n)))
    for k,((t,f),(c,nm,_)) in enumerate(zip(C,M)): say('--- change %d for system %d: %d right, was %d%s; %s'%(k+1,g+1,c,old,', FAULTY' if f else '',' '.join(re.findall(r'(?m)^# changed: (.*)',t))[:600]))
    ok=[(m[0],-len(t[0]),k) for k,(t,m) in enumerate(zip(C,M)) if not t[1] and m[0]>old]
    if not ok: say('--- none is better: system %d stands'%g); s0=open('%s/system.%d'%(name,g)).read(); new=s0; score[g+1]=score[g]
    else: k=max(ok)[2]; new=C[k][0]; score[g+1]=M[k]; say('--- change %d is kept'%(k+1))
    open('%s/system.%d'%(name,g+1),'w').write(new); return new,faults(new)
def ordinary(g):
    if len(train)<3: return ''
    if g not in score: score[g]=misses('%s/system.%d'%(name,g))
    o=score[g][2]; say('--- ordinary situations\n'+o)
    m=[l.strip() for l in o.splitlines() if l.startswith('\t')]
    return '' if not m else '\n\nThese are ordinary situations and the question "%s". Where the system goes against what everyone asked said, it is given here: what the system says, the situation {why people say otherwise}, [which basic terms held]. Look for what the ones it leaves out share, and what the ones it lets in share; one thing the theory has not seen may be behind several.\n'%train[1]+'\n'.join('- '+l for l in m)
#main
harder([d for f in os.environ.get('HARD','').split() for d in json.load(open(f))])
first=int(sys.argv[5]) if len(sys.argv)>5 else 1; s1=name+'/system.%d'%first
if os.path.exists(s1): s=open(s1).read(); f=faults(s)
elif os.environ.get('JOIN'):    # two systems it built, to be made one
    s,f=build('join.md','Subject: '+subject+''.join('\n\nA system on %s:\n%s'%tuple(x.split('=',1)[:1]+[''.join(l for l in open(x.split('=',1)[1]) if not l.startswith('# changed'))]) for x in os.environ['JOIN'].split(';')),'system.1')
else: s,f=build('define.md','Subject: '+subject,'system.1')
known=[]
for g in range(first,gens+1):
    say('=== system %d of %s'%(g,name),('STILL FAULTY '+str(f)) if f else 'sound'); say(s)
    known=[]; sm=smuggled(s)
    for l in sm: say(' SMUGGLED '+l)
    for r in range(rounds):
        new,cnt=hunt(s,known); known+=new; say('--- hunt %d: %s, kept %d'%(r+1,cnt,len(new)))
        for d in new: say(' %s %s [%s]%s\n     %s\n     %s'%(d['kind'],'says what is proved' if d['clear'] else 'WORDS DO NOT MATCH','+'.join(d['uses']),' by definition alone' if d.get('definitions_alone') else '',d['says'],d['formula']))
    aw,cnt=awkward(s); say('--- awkward cases: %s, awkward %d; second prover %s'%(cnt,sum(k=='awkward' for k,d in aw),second))
    for k,d in aw: say(' %s: %s %s The system says %s. Judges: %s'%(k.upper(),d['case'],d['question'],d['system_says'],' / '.join(d['judges'])))
    json.dump(known,open('%s/results.%d.json'%(name,g),'w'),indent=1)
    if g<gens: u=s+'\n\nFound in it:\n'+'\n'.join('- (%s) %s'%(d['kind'],d['says']) for d in known)+''.join('\n- (a basic term is not plain) '+l.replace('\t',': ') for l in sm)+''.join('\n- (%s) %s %s The system says %s. People who had not seen it said: %s'%('a case it gets wrong, or a price' if k=='awkward' else 'a case that turns on what a word means',d['case'],d['question'],d['system_says'],' / '.join(d['judges'])) for k,d in aw)+ordinary(g)+'\n\n'+open(here+'/define.md').read(); s,f=step(g,u) if len(train)==3 else build('revise.md',u,'system.%d'%(g+1))
say('END')
