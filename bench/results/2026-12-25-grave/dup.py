import os,json,re,hashlib
from concurrent.futures import ProcessPoolExecutor as Ex
from collections import defaultdict,Counter
P=os.path.expanduser('~/.claude/projects'); D=[e.name for e in os.scandir(P) if e.is_dir() and not e.name.startswith('-home-user')]
h=lambda s:hashlib.blake2b(s.encode(),digest_size=8).digest()
def one(ds):
    out=[]
    for d in ds:
        for e in os.scandir(P+'/'+d):
            if not e.name.endswith('.jsonl'): continue
            u='';use={};ts=''
            for l in open(e.path,errors='replace'):
                try: r=json.loads(l)
                except ValueError: continue
                m=r.get('message') or {}
                if r.get('type')=='user' and not u:
                    c=m.get('content'); u=c if isinstance(c,str) else ''.join(x.get('text','') for x in c if isinstance(x,dict)); ts=r.get('timestamp','')
                if r.get('type')=='assistant' and m.get('usage'): use[m['id']]=(m.get('model'),m['usage'])
            if not use: continue
            mod=list(use.values())[0][0]; i=sum((x.get('input_tokens')or 0)+(x.get('cache_creation_input_tokens')or 0)+(x.get('cache_read_input_tokens')or 0) for _,x in use.values()); o=sum(x.get('output_tokens')or 0 for _,x in use.values())
            st=re.findall(r'(?m)^\d+ (.*, where .*)$',u); view=u.startswith('Answer as someone of this outlook')
            kind='apply terms, as someone of an outlook' if st and view else 'apply terms to a case' if st else 'judge a case' if len(u)<1500 and u.rstrip().endswith('?') else 'write, revise, attack, prove'
            case=u.split('\n1 ')[0] if st else ''
            out.append((kind,mod,i,o,len(u),h(mod+u),[h(case+'|'+x) for x in st] if st else [],ts))
    return out
if __name__=='__main__':
    ch=[D[i::120] for i in range(120)]; K=defaultdict(lambda:[0,0,0,0]); full=Counter(); pairs=set(); np=Counter(); first=set(); new=0
    with Ex(3) as ex:
        for o in ex.map(one,ch):
            for kind,mod,i,ou,n,hh,st,ts in o:
                k=K[kind]; k[0]+=1;k[1]+=i;k[2]+=ou;k[3]+=n; full[hh]+=1
                if kind=='apply terms to a case':
                    np['asked']+=len(st); pairs.update(st)
    for k,v in sorted(K.items(),key=lambda x:-x[1][0]): print('%-40s calls %6d  in %9d  out %9d  mean prompt %5d chars, %4d tokens in, %4d out'%(k,v[0],v[1],v[2],v[3]/v[0],v[1]/v[0],v[2]/v[0]))
    print('calls',sum(full.values()),'of which the very same prompt had been sent before:',sum(full.values())-len(full)); print('statement-about-a-case asked',np['asked'],'different ones',len(pairs))
