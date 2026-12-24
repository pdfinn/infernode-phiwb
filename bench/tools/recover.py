#!/usr/bin/env python3
"""recover.py dir [seed [worlds [rounds [more [arm ...]]]]] - whether building theories,
trying them and building again finds a rule that is there to be found.

A world is a custom of an invented people: whether a thing is honoured
turns on five marks by a hidden rule of three or four parts, and the judge
is a program that goes by it, so every answer is known.  Theories
are built (phil/theorize, two and a dissenter) from eight rulings; then, rounds
times, `more' rulings are added (default 4) and theories are built again.  The arms
differ in how the new cases are chosen: crucial, where the theories part
(phil/crucial); rules, what would tell most between the short rules that fit
(phil/rules -d); both, two of each; random; shown, as both, and the builders are
shown the shortest rules that give the rulings (phil/brief -s).  All begin from the same theories and
have the same number, any short made up at random.  Theories a dir has already are
not built again, so an arm can be added later.  Each theory is held to all 32 cases
(phil/weigh).  A line an arm and round of each world, then the sums:
right, the share of the cases not told that a theory gets right; exact, theories right of
all 32.  LLM and READERS as for ./phil.  ODD=1 hides rules that phil/rules has no short
form of: most of three marks, or just one of two marks, with a fourth that
overrides.  WRONG=n has the rulings on n combinations in a hundred wrong, the same ones in every arm;
theories are still scored by the rule.  The last words of a line are what the shortest rule
(phil/rules -t) scores on the same rulings, with no model."""
import collections, itertools, os, random, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
phil = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), 'phil')
arg = lambda i, d: int(sys.argv[i]) if len(sys.argv) > i else d
out, seed, count, rounds, more = os.path.abspath(sys.argv[1]), arg(2, 1), arg(3, 4), arg(4, 2), arg(5, 4)
ARMS = sys.argv[6:] or ['crucial', 'rules', 'random']
MARKS = [('made', 'the thing was made by hand'), ('given', 'the thing was given away'), ('crossed', 'the thing has crossed water'), ('broken', 'the thing has been broken'),
    ('won', 'the thing was won in a game'), ('night', 'the thing was finished at night'), ('burnt', 'the thing has been in a fire'),
    ('promised', 'the thing was promised twice'), ('worn', 'the thing has been worn at a burial'), ('borrowed', 'the thing was borrowed')]
ROWS = list(itertools.product([0, 1], repeat=5))
def rule(r):
    """three or four different marks, joined two and two or one and two"""
    if os.environ.get('ODD'):
        a, b, c, e = r.sample(range(5), 4); v = r.randint(0, 1); w = r.randint(0, 1)
        if r.randint(0, 1): f = lambda x: w if x[e] == v else x[a] + x[b] + x[c] >= 2; t = 'most of %s %s %s'
        else: f = lambda x: w if x[e] == v else x[a] != x[b]; t = 'just one of %s %s'
        return (lambda x: bool(f(x))), lambda n: (t % tuple(n[i] for i in ((a, b, c) if 'most' in t else (a, b)))) + ', but %s if %s%s' % ('always' if w else 'never', '' if v else '!', n[e])
    n = r.choice([3, 4]); ix = r.sample(range(5), n); v = [r.randint(0, 1) for _ in ix]
    lit = lambda k: lambda x: x[ix[k]] == v[k]
    inner, outer = r.choice([(any, all), (all, any)])
    parts = [[0, 1], [2]] if n == 3 else [[0, 1], [2, 3]]
    f = lambda x: outer([inner([lit(k)(x) for k in p]) for p in parts])
    j = {any: ' | ', all: ' & '}
    return f, lambda names: j[outer].join('(' + j[inner].join(('' if v[k] else '!') + names[ix[k]] for k in p) + ')' for p in parts)
def run(d, *a):
    return subprocess.run([phil, *a], cwd=d, capture_output=True, text=True, timeout=900).stdout
def world(w):
    r = random.Random('%d.%d' % (seed, w)); d = '%s/w%02d' % (out, w); os.makedirs(d, exist_ok=True)
    while 1:
        f, text = rule(r); marks = r.sample(MARKS, 5); told = r.sample(range(32), 8)
        if 8 <= sum(map(f, ROWS)) <= 24 and 2 <= sum(f(ROWS[k]) for k in told) <= 6: break
    names = [m[0] for m in marks]
    fact = lambda k: ' & '.join(('' if b else '!') + n for b, n in zip(ROWS[k], names))
    of = {fact(k): k for k in range(32)}
    wrong = random.Random('%d.%d.wrong' % (seed, w)); wrong = {k for k in range(32) if wrong.random() < int(os.environ.get('WRONG', 0)) / 100}
    line = lambda k, true=False: 'c%d\t%s\t%shonoured\n' % (k + 1, fact(k), '' if f(ROWS[k]) ^ (k in wrong and not true) else '!')
    case = lambda k: '; '.join(m[1] if b else m[1].replace('was ', 'was not ', 1).replace('has ', 'has not ', 1) for b, m in zip(ROWS[k], marks))
    open(d + '/key', 'w').write(text(names) + '\n')
    open(d + '/all', 'w').writelines(line(k, True) for k in range(32))
    first = names[0]
    with open(d + '/q.logic', 'w') as o:
        o.write('# question: When do the Oskelu honour a thing? Whatever they do they do by a rule, and nobody will say what it is.\n')
        for m in marks: o.write('atom\t%s\t%s\n' % m)
        o.write('atom\thonoured\tthe Oskelu honour the thing\n# judged: honoured\n')
        # two sayings that cannot both be right, so that it is a puzzle
        o.write('P1\t-\t%s -> honoured\nP2\t-\thonoured -> !%s\nP3\t-\t%s\n' % (first, first, first))
        for k in range(32): o.write('# case c%d: %s.\n' % (k + 1, case(k)))
    def build(name, ks, shown=()):
        open('%s/%s.told' % (d, name), 'w').writelines(map(line, sorted(ks)))
        kept = os.path.exists('%s/%s.weighed' % (d, name))
        if not kept:
            open('%s/%s.md' % (d, name), 'w').write(run(d, 'brief', *shown, 'q.logic', name + '.told'))
            run(d, 'theorize', '-n', '2', '-r', name + '.told', '-o', name, name + '.md', 'q.logic')
        ts = [t for t in (name + '.1', name + '.2') if os.path.getsize(d + '/' + t) > 0] if os.path.exists(d + '/' + name + '.1') else []
        if ts:
            if not kept: run(d, 'theorize', '-a', ts[0], '-r', name + '.told', '-o', name + '.other', name + '.md', 'q.logic')
            if os.path.exists(d + '/' + name + '.other') and os.path.getsize(d + '/' + name + '.other') > 0: ts.append(name + '.other')
        open('%s/%s.rule' % (d, name), 'w').write(run(d, 'rules', '-t', 'q.logic', name + '.told'))
        s = run(d, 'weigh', '-r', 'all', 'q.logic', *ts, name + '.rule')
        open('%s/%s.weighed' % (d, name), 'w').write(s)
        got = []
        for t in ts + [name + '.rule']:
            m = re.search(r'%s: theory/answers \S*?([1.0x?-]{32})$' % re.escape(t), s, re.M)
            n = int((re.search(r'%s: theory/right (\d+)' % re.escape(t), s) or [0, 0])[1])
            got.append((n, m and sum(m[1][k] == '1' for k in range(32) if k not in ks)))
        return ts, got[:-1], got[-1]
    start = build('t0', told); res = [('start', 0, 8, 0) + start[1:]]
    def arm(a):
        ks, ts, rr, o = list(told), start[0], random.Random('%d.%d.%s' % (seed, w, a)), []
        for i in range(1, rounds + 1):
            new = []
            ruled = '%s%d.ruled' % (a, i); open(d + '/' + ruled, 'w').writelines(map(line, sorted(ks)))
            asked = lambda s: [of[l.split('\t')[0]] for l in s.splitlines() if '\t' in l]
            if a in ('crucial', 'both', 'shown') and len(ts) > 1:
                new = asked(run(d, 'crucial', '-r', ruled, 'q.logic', *ts))[:more if a == 'crucial' else more // 2]
            if a in ('rules', 'both', 'shown'):
                new += [k for k in asked(run(d, 'rules', '-d', '-n', str(2 * more), 'q.logic', ruled)) if k not in new][:more - len(new)]
            chosen = len(new); left = [k for k in range(32) if k not in ks and k not in new]
            new += rr.sample(left, min(len(left), more - len(new)))
            ks += new; ts, got, short = build('%s%d' % (a, i), ks, ('-s',) if a == 'shown' else ()); o.append((a, i, len(ks), chosen, got, short))
        return o
    with ThreadPoolExecutor(len(ARMS)) as ex:
        for o in ex.map(arm, ARMS): res += o
    return w, text(names), res
sums = collections.defaultdict(lambda: [0] * 8)
with ThreadPoolExecutor(6) as ex:
    for w, key, res in ex.map(world, range(1, count + 1)):
        print('w%02d\thonoured <-> %s' % (w, key))
        for a, i, n, chosen, got, short in res:
            print('w%02d\t%s %d\ttold %d (%d chosen)\tright of 32: %s; the shortest rule %d' % (w, a, i, n, chosen, ' '.join(str(g[0]) for g in got) or 'none', short[0]), flush=True)
            s = sums[a, i]
            for g in got:
                s[0] += 1; s[1] += g[0] - n if g[1] is None else g[1]; s[2] += 32 - n; s[3] += g[0] == 32
            s[4] += any(g[0] == 32 for g in got); s[5] += short[0] - n if short[1] is None else short[1]; s[6] += short[0] == 32; s[7] += 32 - n
for (a, i), s in sums.items():
    print('sum\t%s %d\ttheories %d\tright of cases not told %d of %d (%.0f%%)\texact %d\tworlds with one exact %d of %d\tthe shortest rule %.0f%%, exact %d' % (a, i, s[0], s[1], s[2], 100 * s[1] / max(1, s[2]), s[3], s[4], count, 100 * s[5] / max(1, s[7]), s[6]))
