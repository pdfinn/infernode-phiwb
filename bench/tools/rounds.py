#!/usr/bin/env python3
"""rounds.py dir world crucial|random|dissent - theories of an invented
puzzle (worlds.py) built, and more cases ruled on, a round at a time:
	random	two builders, and a case at random after each round
	crucial	the same, and the case that parts them, until they agree
	dissent	one theory held, another built that must differ (phil/theorize
		-a), the case that parts them ruled on, and the survivor kept
Each line gives the cases told and, of all 32 judgements, how many the
theory gets right.  BASE is an OpenAI-compatible service, MODELS the two
models, LLM as for ./phil; build and ROOT as for tests/run.sh."""
import subprocess, sys, os, re, random, time
from concurrent.futures import ThreadPoolExecutor
here = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
d, w, arm = sys.argv[1:4]; os.chdir(d); phil = os.path.join(here, 'phil')
rnd = random.Random(w + arm)
rul = [l for f in ('shown', 'held') for l in open('%s.%s' % (w, f))]
row = lambda l: l[1:3]
known = sorted({row(l) for l in open(w + '.shown')}); cases = dict(l.rstrip('\n').split('\t') for l in open(w + '.cases'))
head = open(w + '.md').read(); pre, rest = head.split('disputes the rulings:\n\n'); tail = '\nThe sayings and the rulings cannot all stand.\n'
feats = re.findall(r'!?(\w+)', rul[0].split('\t')[1]); acts = sorted({l.split('\t')[2].strip().lstrip('!') for l in rul})
base = os.environ.get('BASE', 'http://localhost:11435/v1'); models = os.environ.get('MODELS', 'claude-opus-5-5 sonnet').split()
who = dict(zip(models, models))
open('%s.%s.all' % (w, arm), 'w').writelines(sorted(rul))
def run(*a, env=None, t=400):
    return subprocess.run([phil, *a], capture_output=True, text=True, timeout=t, env=dict(os.environ, **(env or {}))).stdout
def build(m, n):
    b = '%s.%s.%d.%s' % (w, arm, n, m)
    try: run('theorize', '-r', b[:-len(m)] + 'r', '-o', b, b[:-len(m)] + 'md', w + '.logic', env={'READERS': 'openai %s %s' % (base, who[m])})
    except subprocess.TimeoutExpired: open(b, 'w')
    return b
t0 = time.time()
def two():
    global known
    for n in range(5):
        stem = '%s.%s.%d.' % (w, arm, n)
        open(stem + 'md', 'w').write(pre + 'disputes the rulings:\n\n' + ''.join('- %s\n' % cases[k] for k in known) + tail)
        open(stem + 'r', 'w').writelines(l for l in rul if row(l) in known)
        with ThreadPoolExecutor(2) as ex: bs = list(ex.map(lambda m: build(m, n), who))
        res = []
        for b in bs:
            a = re.search(r'theory/answers \S{4}(\S*)', run('weigh', '-r', '%s.%s.all' % (w, arm), w + '.logic', b) or '')
            res.append(a.group(1) if a else '')
        print(w, arm, n, len(known), ' '.join('%s=%d' % (m, x.count('1')) for m, x in zip(who, res)), '%ds' % (time.time() - t0), flush=True)
        left = [k for k in cases if k not in known]
        if arm == 'random' or not all(res): nxt = rnd.choice(left)
        else:
            o = run('rival', '-a', ' '.join(feats + acts), w + '.logic', *bs)
            c = re.search(r'the case where (.*?) (?:and (\S.*) false|true$)', o)
            if 'rival/same 1' in o: print(w, arm, n, 'agreed'); break
            m = re.search(r'the case where (.*)', o).group(1).split(';')[0]
            tr = m.split(' true')[0] if ' true' in m else ''
            on = {x.strip() for x in tr.split(',')}
            nxt = '%02d' % sum((f in on) << (3 - i) for i, f in enumerate(feats))
            if nxt in known: print(w, arm, n, 'odd', o[:300]); nxt = rnd.choice(left)
        known = sorted(known + [nxt])
    print(w, arm, 'END', flush=True)
def make(name, held=()):
    a = ['theorize', '-r', w + '.dissent.r'] + [x for h in held for x in ('-a', h)] + ['-o', name, w + '.dissent.md', w + '.logic']
    try: run(*a, env={'READERS': 'openai %s %s' % (base, models[0])})
    except subprocess.TimeoutExpired: open(name, 'w')
def judge(b):
    a = re.search(r'theory/answers \S{4}(\S*)', run('weigh', '-r', '%s.%s.all' % (w, arm), w + '.logic', b) or ''); return a.group(1) if a else ''
def fits(a): return bool(a) and all(a[2 * int(k)] == '1' and a[2 * int(k) + 1] == '1' for k in known)
def write():
    open(w + '.dissent.md', 'w').write(pre + 'disputes the rulings:\n\n' + ''.join('- %s\n' % cases[k] for k in known) + tail)
    open(w + '.dissent.r', 'w').writelines(l for l in rul if row(l) in known)
def dissent():
    global known
    write(); T = w + '.dissent.0'; make(T); aT = judge(T); print(w, 'dissent', 0, len(known), 'held=%d' % aT.count('1'), '%ds' % (time.time() - t0), flush=True)
    refuted = []
    for n in range(1, 7):
        D = '%s.dissent.%d' % (w, n); make(D, [T] if aT else []); aD = judge(D)
        if not fits(aT): T, aT = D, aD; print(w, 'dissent', n, len(known), 'held=%d' % aT.count('1'), 'replaced', '%ds' % (time.time() - t0), flush=True); continue
        part = [k for k in cases if k not in known and aD[2 * int(k):2 * int(k) + 2] != aT[2 * int(k):2 * int(k) + 2]] if aD else []
        if not part: print(w, 'dissent', n, len(known), 'held=%d' % aT.count('1'), 'no dissent (fits %s)' % fits(aD), '%ds' % (time.time() - t0), flush=True); continue
        known = sorted(known + [part[0]]); write()
        if not fits(aT) and fits(aD): T, aT = D, aD; v = 'dissenter kept'
        elif fits(aT): v = 'held survives'
        else: v = 'both refuted'
        print(w, 'dissent', n, len(known), 'held=%d' % aT.count('1'), v, '%ds' % (time.time() - t0), flush=True)
    print(w, 'dissent END', flush=True)
dissent() if arm == 'dissent' else two()
