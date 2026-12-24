# entails_z3.py seed n dir - n random theories of all and some with
# questions of them, dir/tN.logic and dir/qN, and Z3's answers in
# dir/expected, for tests/entails_z3_test.sh.  From seed 20 on the
# statements begin with an all or a some and seldom name anybody, which
# is where trying a few individuals goes wrong.
import random, sys, z3
seed, N, d = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
R = random.Random(seed); BARE = seed >= 20
D = z3.DeclareSort('D'); B = z3.BoolSort()
g, h, r = z3.Function('g', D, B), z3.Function('h', D, B), z3.Function('r', D, D, B)
a, b = z3.Consts('a b', D); s = z3.Bool('s')
def form(depth, vs):
    k = R.random()
    if BARE and not vs and depth: k = .22 + .3*R.random()
    if depth == 0 or k < .22:
        t = [('a', a), ('b', b)] if (not vs and not BARE) or R.random() < (.03 if BARE else .25) else vs
        x, y = R.choice(t), R.choice(t)
        c = R.randrange(7)
        if c < 2: return 'g(%s)' % x[0], g(x[1])
        if c < 3: return 'h(%s)' % x[0], h(x[1])
        if c < 6: return 'r(%s,%s)' % (x[0], y[0]), r(x[1], y[1])
        return 's', s
    if (k < .55 or BARE and not vs) and len(vs) < 3 and depth:
        n = 'xyz'[len(vs)]; v = z3.Const(n, D); f, z = form(depth-1, vs + [(n, v)]); al = R.random() < .62
        return '(%s %s: %s)' % ('all' if al else 'some', n, f), (z3.ForAll if al else z3.Exists)([v], z)
    if k < .67:
        f, z = form(depth-1, vs); return '!' + (f if f[0] == '(' or f[-1] == ')' and ' ' not in f or f == 's' else '(%s)' % f), z3.Not(z)
    f, z = form(depth-1, vs); p, q = form(depth-1, vs); o = R.choice('& | -> <->'.split())
    return '(%s %s %s)' % (f, o, p), {'&': z3.And, '|': z3.Or, '->': z3.Implies, '<->': lambda x, y: x == y}[o](z, q)
def uni():
    m, z = form(2, [('x', z3.Const('x', D)), ('y', z3.Const('y', D)), ('z', z3.Const('z', D))])
    return 'all x: all y: all z: ' + m, z3.ForAll(z3.Consts('x y z', D), z)
def sat(fs):
    S = z3.Solver(); S.set('timeout', 1500); S.add(*fs); return str(S.check())
exp = open(d + '/expected', 'w')
for i in range(1, N+1):
    n = R.randint(1, 3); u = R.random() < .5
    P = [uni() if u and R.random() < .9 else form(3, []) for _ in range(n)]
    f = open('%s/t%d.logic' % (d, i), 'w'); f.write('atom\tg(x)\tx is good\natom\th(x)\tx is here\natom\tr(x,y)\tx trusts y\natom\ts\tit is so\n')
    for j, p in enumerate(P): f.write('P%d\t-\t%s\n' % (j+1, p[0]))
    f.close(); f = open('%s/q%d' % (d, i), 'w')
    for j in range(1 if BARE else 4):
        on = sorted(R.sample(range(n), R.randint(1, n))); q = form(R.choice([1, 2, 3] if BARE else [0, 1, 2, 3]), [])
        f.write('%d.%d\t%s\t%s\n' % (i, j, ' '.join('P%d' % (k+1) for k in on), q[0]))
        T = [P[k][1] for k in on]; c, e = sat(T), sat(T + [z3.Not(q[1])])
        exp.write('%d.%d %s\n' % (i, j, 'inconsistent' if c == 'unsat' else 'no' if e == 'sat' else 'yes' if e == 'unsat' and c == 'sat' else 'z3-unsure'))
    f.close()
