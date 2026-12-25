import os,json,sys,time
from concurrent.futures import ProcessPoolExecutor as Ex
from collections import defaultdict
P=os.path.expanduser('~/.claude/projects'); D=[e.name for e in os.scandir(P) if e.is_dir()]
mine=[d for d in D if d in('-home-user',)or d.startswith('-home-user')]; D=[d for d in D if d not in mine]
def one(ds):
    T=defaultdict(lambda:[0]*6); n=0
    for d in ds:
        try: fs=[e.path for e in os.scandir(P+'/'+d) if e.name.endswith('.jsonl')]
        except OSError: continue
        for f in fs:
            seen={}; day=''
            for l in open(f,errors='replace'):
                if '"usage"' not in l: continue
                try: r=json.loads(l)
                except ValueError: continue
                m=r.get('message') or {}
                if r.get('type')=='assistant' and m.get('usage'): seen[m.get('id')]=(m.get('model'),m['usage'],r.get('timestamp','')[:10])
            for mod,u,day in seen.values():
                t=T[mod]; t[0]+=1; t[1]+=u.get('input_tokens') or 0; t[2]+=u.get('cache_creation_input_tokens') or 0; t[3]+=u.get('cache_read_input_tokens') or 0; t[4]+=u.get('output_tokens') or 0
            n+=1
    return dict(T),n
if __name__=='__main__':
    t0=time.time(); ch=[D[i::200] for i in range(200)]; T=defaultdict(lambda:[0]*6); n=0
    with Ex(3) as ex:
        for t,k in ex.map(one,ch):
            n+=k
            for m,v in t.items(): T[m]=[a+b for a,b in zip(T[m],v)]
    print(len(D),'session directories,',n,'transcripts read in %.0f s; own directories left out: %s'%(time.time()-t0,mine))
    print('model\tcalls\tinput\tcache written\tcache read\toutput')
    for m,v in sorted(T.items(),key=lambda x:-x[1][0]): print(m,*('%d'%x for x in v[:5]),sep='\t')
