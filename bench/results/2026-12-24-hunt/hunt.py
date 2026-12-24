import json,re,subprocess,sys,urllib.request
from concurrent.futures import ThreadPoolExecutor
P=sys.argv[1]; sysm=open('hunt.md').read(); lg=open('hobbes.logic').read()
def ask(m):
    b=json.dumps({'model':m,'messages':[{'role':'system','content':sysm},{'role':'user','content':lg}],'max_tokens':8000}).encode()
    r=urllib.request.Request('http://localhost:11435/v1/chat/completions',b,{'Content-Type':'application/json','Authorization':'Bearer none'})
    return json.load(urllib.request.build_opener(urllib.request.ProxyHandler({})).open(r,timeout=400))['choices'][0]['message']['content']
ms=['claude-opus-5-5','claude-opus-5-5','sonnet']
with ThreadPoolExecutor(3) as ex: got=list(ex.map(ask,ms))
res=[]
for m,g in zip(ms,got):
    for l in g.splitlines():
        l=l.strip().strip('`')
        if l.startswith('{'):
            try: d=json.loads(l); d['by']=m; res.append(d)
            except Exception as e: print('unreadable',l[:80])
json.dump(res,open('raw.json','w'),indent=1)
q=[];lines=[lg]; allp=re.findall(r'^(P\d+)\t',lg,re.M)
for n,d in enumerate(res):
    c=[]
    for k,f in enumerate(d.get('claims',[])): i='O%d'%(100*n+k); c.append(i); lines.append('%s\t-\t%s\n'%(i,f))
    d['c']=c; use=d['uses']+c
    F=d['formula'] if d['kind']=='T' else 'all x: (kills(x,x) & !kills(x,x))'
    q.append('%d.all\t%s\t%s'%(n,' '.join(use),F))
    for u in use:
        rest=[v for v in use if v!=u]
        if rest: q.append('%d.no%s\t%s\t%s'%(n,u,' '.join(rest),F))
open('all.logic','w').write(re.sub(r'^O','P9',''.join(lines),flags=re.M)); open('q','w').write(re.sub(r'\bO(?=\d)','P9','\n'.join(q))+'\n')
a=dict(reversed(l.split()[:2]) for l in subprocess.run([P,'entails','q','all.logic'],capture_output=True,text=True).stdout.splitlines() if l.startswith('entails/'))
keep=[]
for n,d in enumerate(res):
    ok=lambda v: v in('entails/yes','entails/inconsistent')
    full=a.get('%d.all'%n); idle=[u for u in d['uses']+d['c'] if ok(a.get(('%d.no%s'%(n,u)).replace('.noO','.noP9')))]
    v='PROVED' if ok(full) and not idle and len(d['uses']+d['c'])>1 else 'not proved' if not ok(full) else 'padded: '+','.join(idle)
    if d['kind']=='T' and full=='entails/inconsistent': v='premises clash'
    d['v']=v; print('%s | %s %s | %s'%(v,d['kind'],'+'.join(d['uses']),d['says']))
    if d['kind']=='I':
        for f in d['claims']: print('      claim:',f)
json.dump(res,open('checked.json','w'),indent=1)
