#!/usr/bin/env python3
"""rules.py phil dir [seed [n]] - phil/rules against the same thing done another
way: on random rulings, how many rules of four facts or fewer fit, or miss
fewest; that each rule printed gives what it is said to; and that the first case
it would ask divides the rules as evenly as any."""
import random, re, subprocess, sys
phil, d = sys.argv[1:3]; r = random.Random(int(sys.argv[3]) if len(sys.argv) > 3 else 1); N = int(sys.argv[4]) if len(sys.argv) > 4 else 12
def every(m):
    R = 1 << m; full = (1 << R) - 1
    one = {}
    for i in range(m):
        t = sum(1 << k for k in range(R) if k >> i & 1); one[t] = 1; one[full & ~t] = 1
    def more(old, A, B):
        out = dict(old)
        for a, x in A.items():
            for b, y in B.items():
                for t in (a & b, a | b):
                    if 0 < t < full and out.get(t, 99) > x + y: out[t] = x + y
        return out
    two = more(one, one, one); three = more(two, two, one); return more(more(three, three, one), two, two)
bad = 0; made = {}
for case in range(N):
    m = r.choice([2, 3, 4, 5]); R = 1 << m; made.setdefault(m, every(m)); C = made[m]
    names = r.sample(['late', 'small', 'asked', 'cold', 'paid'], m)
    truth = r.choice(sorted(C)) if case % 3 else r.getrandbits(R)
    known = r.sample(range(R), r.randint(1, min(12, R - 1)))
    fact = lambda k: ' & '.join(('' if k >> i & 1 else '!') + n for i, n in enumerate(names))
    open(d + '/q.logic', 'w').write(''.join('atom\t%s\tx\n' % n for n in names) + 'atom\towed\tx\n# judged: owed\n')
    open(d + '/rulings', 'w').write(''.join('c%d\t%s\t%sowed\n' % (k, fact(k), '' if truth >> k & 1 else '!') for k in known))
    run = lambda *a: subprocess.run([phil, 'rules', *a, 'q.logic', 'rulings'], cwd=d, capture_output=True, text=True).stdout.splitlines()
    miss = {t: sum((t >> k & 1) != (truth >> k & 1) for k in known) for t in C}; e = min(miss.values()); fit = [t for t in C if miss[t] == e]
    out = run('-n', '1000'); want = '# %d rule' % len(fit)
    if not out or not out[0].startswith(want) or (' but %d' % e in out[0]) != (e > 0): print('case', case, 'wanted', want, 'missing', e, 'got', out[:1]); bad += 1; continue
    for l in out[1:]:
        n, f = l.split('\t'); f = f.split(' <-> ', 1)[1]
        py = re.sub(r'!', ' not ', f).replace('&', ' and ').replace('|', ' or ')
        t = sum(1 << k for k in range(R) if eval(py, {n: bool(k >> i & 1) for i, n in enumerate(names)}))
        if t not in C or miss[t] != e or C[t] != int(n): print('case', case, 'rule', l); bad += 1
    w = {t: 4.0 ** -C[t] for t in fit}; tot = sum(w.values()); share = lambda k: sum(w[t] for t in fit if t >> k & 1) / tot
    left = {k: min(share(k), 1 - share(k)) for k in range(R) if k not in known}; best = max(left.values(), default=0)
    out = run('-d', '-n', '3')
    if best < 1e-6:
        if out: print('case', case, 'all agree, and it asks', out[0]); bad += 1
        continue
    got = {fact(k): k for k in range(R)}.get(out[0].split('\t')[0]) if out else None
    if got not in left or left[got] < best - 1e-6: print('case', case, 'first asked', out[:1], 'and the most even is', best); bad += 1
print('rules: %d cases, %d wrong' % (N, bad)); sys.exit(bad > 0)
