#!/usr/bin/env python3
"""carry.py [-t] dir list - whether what a theory says of its own question carries over to
another (phil/carry), whose rulings it was not built on.

List has a line for each question, fields separated by tabs: a name, the groups it is in (words), its
question file, its rulings, and a theory of it.  Each theory is carried
to every other question of a group it is in, three ways: as it is; turned
round (-x), so that it says of its own question the contrary of what it did; and,
in its place, the shortest rule that gives its question's rulings (phil/rules
-t).  The one who writes the links is told none of this.  A pair prints
the rulings each has right, wrong and nothing to say of; what is in dir already is
not asked for again.  LLM as for ./phil.

With -t theories are of questions taken together: for each question a theory is
built of the rulings of all the others that share a group with it (phil/merge, phil/theorize -n 2), and
those two are carried to it, as they are and turned round, what a law of theirs (theory/law) decides turned too."""
import collections, os, re, signal, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
phil = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'phil')
together = sys.argv[1] == '-t'
if together: del sys.argv[1]
d = os.path.abspath(sys.argv[1]); os.makedirs(d, exist_ok=True); base = os.path.dirname(os.path.abspath(sys.argv[2]))
Q = {}
for l in open(sys.argv[2]):
    if l.strip() and l[0] != '#':
        n, g, q, r, t = l.rstrip('\n').split('\t'); Q[n] = [set(g.split())] + [os.path.join(base, x) for x in (q, r, t)]
def run(*a):
    # one that has not ended in 40 minutes is stopped, with all it started, and has said nothing
    p = subprocess.Popen([phil, *a], cwd=d, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, start_new_session=True)
    try: return p.communicate(timeout=2400)[0]
    except subprocess.TimeoutExpired:
        os.killpg(p.pid, signal.SIGKILL); print('stopped: %s' % ' '.join(a[:3]), file=sys.stderr); return p.communicate()[0] or ''
for n, (g, q, r, t) in Q.items():
    for s, f in (('q', q), ('r', r), ('t', t)): open('%s/%s.%s' % (d, n, s), 'w').write(open(f).read())
    open('%s/%s.s' % (d, n), 'w').write(run('rules', '-t', n + '.q', n + '.r'))
def judged(n): return re.search(r'^# judged:\s*(\w+)', open('%s/%s.q' % (d, n)).read(), re.M)[1]
def one(x):
    a, b, arm = x; out = '%s.%s.%s' % (a, b, arm)
    if not os.path.exists(d + '/' + out):
        run('carry', *(['-x', judged(a)] if arm == 'turned' else []), '-o', out, a + ('.s' if arm == 'rule' else '.t'), b + '.q')
    if not os.path.exists(d + '/' + out): return x, None
    s = run('weigh', '-r', b + '.r', b + '.q', out); open('%s/%s.weighed' % (d, out), 'w').write(s)
    m = {k: int(v) for k, v in re.findall(r'theory/(right|wrong|silent|excludes|undecided|coherent) (-?\d+)$', s, re.M)}
    return x, m if m.get('coherent') == 1 else None
if together:
    def build(b):
        others = [a for a in Q if a != b and Q[a][0] & Q[b][0]]; m = 'not-' + b
        if not os.path.exists(d + '/' + m + '.t.2'):
            run('merge', '-o', m, *[x for a in others for x in (a + '.q', a + '.r')])
            run('theorize', '-n', '2', *[x for i in range(len(others)) for x in ('-r', '%s.%d.rulings' % (m, i + 1))], '-o', m + '.t', m + '.md', m + '.logic')
        s = run('weigh', *[x for i in range(len(others)) for x in ('-r', '%s.%d.rulings' % (m, i + 1))], m + '.logic', m + '.t.1', m + '.t.2'); open('%s/%s.weighed' % (d, m), 'w').write(s)
        turn = [x for j in re.findall(r'^# judged:\s*(\w+)', open('%s/%s.logic' % (d, m)).read(), re.M) for x in ('-x', j)]
        for i in '12':
            print('%s.t.%s of %d questions: %s' % (m, i, len(others), ', '.join('%s %s' % (k, (re.search(r't\.%s: theory/%s (\S+)$' % (i, k), s, re.M) or [0, '?'])[1]) for k in ('coherent', 'postulates', 'terms', 'shared-terms', 'laws', 'right', 'wrong', 'silent'))), flush=True)
        def law(i):    # what its laws decide: the atom before <->
            t = open('%s/%s.t.%s' % (d, m, i)).read()
            for p in re.findall(r't\.%s: theory/law: (P\d+)' % i, s):
                h = re.search(r'^%s\t-\t(?:all \w+: )*\(*(\w+)(?:\([^)]*\))? <->' % p, t, re.M)
                if h: yield h[1]
                h = re.search(r'^%s\t-\t.*<-> *(\w+)(?:\([^()]*\))?\)*$' % p, t, re.M)    # or after it, alone
                if h: yield h[1]
        has = lambda i, j: re.search(r'^P\d+\t.*\b%s\b' % j, open('%s/%s.t.%s' % (d, m, i)).read(), re.M)
        return b, m, {i: [x for j in dict.fromkeys(turn[1::2] + list(law(i))) if has(i, j) for x in ('-x', j)] for i in '12'}
    sums = collections.defaultdict(lambda: [0] * 5)
    def test(x):
        b, m, turn, i, arm = x; out = '%s.%s.%s' % (m, i, arm)
        if not os.path.exists(d + '/' + out): run('carry', *(turn[i] if arm == 'turned' else []), '-o', out, '%s.t.%s' % (m, i), b + '.q')
        if not os.path.exists(d + '/' + out): return x, None
        s = run('weigh', '-r', b + '.r', b + '.q', out); open('%s/%s.weighed' % (d, out), 'w').write(s)
        return x, {k: int(v) for k, v in re.findall(r'theory/(right|wrong|silent|excludes|undecided|coherent) (-?\d+)$', s, re.M)}
    with ThreadPoolExecutor(4) as ex: built = list(ex.map(build, Q))
    with ThreadPoolExecutor(4) as ex:
        for x, m in ex.map(test, [(*b, i, arm) for b in built for i in '12' for arm in ('theory', 'turned')]):
            s = sums[x[4]]
            if not m or m.get('coherent') != 1: s[4] += 1; print('to %s\t%s %s\tnone' % (x[0], x[3], x[4])); continue
            w = m['wrong'] + m['excludes']; q = m['silent'] + m.get('undecided', 0); s[0] += m['right']; s[1] += w; s[2] += q; s[3] += m['right'] + w > 0
            print('to %s\t%s %s\t%d right %d wrong %d silent' % (x[0], x[3], x[4], m['right'], w, q))
    for arm, s in sums.items(): print('sum\t%s\tright %d\twrong %d\tsilent %d\tspoke in %d of %d\tno links %d' % (arm, *s[:4], 2 * len(built), s[4]))
    sys.exit()
pairs = [(a, b) for a in Q for b in Q if a != b and Q[a][0] & Q[b][0]]
sums = collections.defaultdict(lambda: [0] * 5)
with ThreadPoolExecutor(4) as ex:
    got = dict(ex.map(one, [(a, b, arm) for a, b in pairs for arm in ('theory', 'turned', 'rule')]))
for a, b in pairs:
    o = []
    for arm in ('theory', 'turned', 'rule'):
        m = got[a, b, arm]; s = sums[arm]
        if m is None: o.append('%s none' % arm); s[4] += 1; continue
        w = m['wrong'] + m['excludes']; q = m['silent'] + m.get('undecided', 0)
        o.append('%s %d right %d wrong %d silent' % (arm, m['right'], w, q)); s[0] += m['right']; s[1] += w; s[2] += q; s[3] += m['right'] + w > 0
    print('%s to %s\t%s' % (a, b, '\t'.join(o)))
for arm, s in sums.items(): print('sum\t%s\tright %d\twrong %d\tsilent %d\tspoke in %d of %d pairs\tno links %d' % (arm, *s[:4], len(pairs), s[4]))
