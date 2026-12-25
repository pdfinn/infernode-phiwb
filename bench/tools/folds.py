#!/usr/bin/env python3
"""folds.py question rulings dir [folds [builders]] - whether theories
say of new cases what the judges do.  The rulings (phil/rulings) are cut
into folds, all that share a combination of facts into one, so that no
case held back is like one told; for each, theories are built from the other rulings (cases), and from
the question's claims alone (claims), and weighed on the fold.  A line
for each theory, then the sums, beside the commoner judgement among the rulings
told (commoner).  Everything is kept in dir.  LLM and READERS as for ./phil."""
import collections, hashlib, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
phil = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), 'phil')
q, r, d = (os.path.abspath(x) for x in sys.argv[1:4]); K = int(sys.argv[4]) if len(sys.argv) > 4 else 3; N = sys.argv[5] if len(sys.argv) > 5 else '2'
os.makedirs(d, exist_ok=True); os.chdir(d)
rul = [l for l in open(r) if l.count('\t') == 2]
combos = sorted({l.split('\t')[1] for l in rul}, key=lambda c: hashlib.sha1(c.encode()).hexdigest())
of = lambda l: combos.index(l.split('\t')[1]) % K
run = lambda *a: subprocess.run([phil, *a], capture_output=True, text=True, timeout=600).stdout
def fold(x):
    k, arm = x; s = '%s.%d' % (arm, k)
    held = [l for l in rul if of(l) == k]; told = [l for l in rul if of(l) != k] if arm == 'cases' else []
    open(s + '.told', 'w').writelines(told); open(s + '.held', 'w').writelines(held)
    md = run('brief', q, s + '.told')
    if not told: md = md[:md.index('These cases have been judged')]
    open(s + '.md', 'w').write(md)
    run('theorize', '-n', N, *(['-r', s + '.told'] if told else []), '-o', s + '.t', s + '.md', q)
    ts = [s + '.t'] if N == '1' else ['%s.t.%d' % (s, i + 1) for i in range(int(N))]
    out = {}
    for name, f in (('held', '.held'), ('told', '.told')):
        w = run('weigh', '-r', s + f, q, *ts) if name == 'held' or told else ''
        for t in ts: out[t, name] = [int((re.search(r'%s: theory/%s (\d+)' % (re.escape(t), m), w) or [0, 0])[1]) for m in ('right', 'wrong', 'excludes', 'silent')]
    return arm, [(t, out[t, 'told'], out[t, 'held']) for t in ts]
sums = collections.defaultdict(lambda: [0] * 4)
with ThreadPoolExecutor(2 * K) as ex:
    for arm, ts in ex.map(fold, [(k, a) for a in ('cases', 'claims') for k in range(K)]):
        for t, told, held in ts:
            print(t, 'told right=%d wrong=%d excludes=%d silent=%d' % tuple(told), 'held right=%d wrong=%d excludes=%d silent=%d' % tuple(held))
            sums[arm] = [x + y for x, y in zip(sums[arm], held)]
no = lambda l: l.split('\t')[2].startswith('!')
for k in range(K):
    told = [l for l in rul if of(l) != k]; c = sum(map(no, told)) * 2 > len(told)
    for l in rul:
        if of(l) == k: sums['commoner'][no(l) != c] += 1
for a, v in sums.items(): print('held', a, 'right=%d wrong=%d excludes=%d silent=%d' % tuple(v), 'of', sum(v))
