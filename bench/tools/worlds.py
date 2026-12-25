#!/usr/bin/env python3
"""worlds.py out [seed [count [told]]] - invented puzzles for phil/theorize, that
no model has read about: a people whose one word covers two notions.
Each depends on the features of a thing by a rule of its own; the
sayings, true of one notion or the other, all use the one word, and with
the rulings they cannot all be true.  out/wNN.md is the puzzle as told,
out/wNN.logic its atoms and sayings, out/wNN.shown the rulings told,
out/wNN.held those kept back, out/wNN.key the two rules, and
out/wNN.cases every case in words.  told cases are ruled on (default 8, and
then the rulings fix each rule: no other as short agrees with them)."""
import itertools, os, random, sys
out, seed, count = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 1, int(sys.argv[3]) if len(sys.argv) > 3 else 4
told_n = int(sys.argv[4]) if len(sys.argv) > 4 else 8
os.makedirs(out, exist_ok=True)
r = random.Random(seed)
SYL = ['va', 'ro', 'ke', 'lu', 'mi', 'tha', 'os', 'en', 'dri', 'pol', 'sa', 'gu', 'ne', 'fi', 'bor', 'zel']
FEATURES = [('was made by hand', 'made'), ('was given away', 'given'), ('has crossed water', 'crossed'), ('has been broken', 'broken'),
    ('was won in a game', 'won'), ('was found, not made', 'found'), ('has been named by a child', 'childnamed'), ('was finished at night', 'night'),
    ('has been in a fire', 'burnt'), ('was promised twice', 'promised'), ('has been worn at a burial', 'worn'), ('was borrowed', 'borrowed')]
ACTS = [('its owner bows to it', 'bow'), ('it is carried back', 'carried'), ('salt is put on it', 'salt'), ('it is kept covered', 'covered'),
    ('it is shown at the feast', 'shown'), ('it is weighed', 'weighed'), ('a debt is written for it', 'debt'), ('it is passed to the youngest', 'youngest')]
ROWS = list(itertools.product([0, 1], repeat=4))
LIT = [(i, v) for i in range(4) for v in (1, 0)]
def rules():
    """by length: the rules of one, two and three literals, as (text, table)"""
    seen = {}
    def add(f, n, tab):
        if tab not in seen and 0 < sum(tab) < 16:
            seen[tab] = (n, f)
    L = lambda l: ('%s' if l[1] else '!%s') % ('f%d' % l[0])
    T = lambda l: tuple(int(x[l[0]] == l[1]) for x in ROWS)
    for a in LIT: add(L(a), 1, T(a))
    pairs = [(a, b) for a, b in itertools.combinations(LIT, 2) if a[0] != b[0]]
    for a, b in pairs:
        add('%s & %s' % (L(a), L(b)), 2, tuple(x & y for x, y in zip(T(a), T(b))))
        add('%s | %s' % (L(a), L(b)), 2, tuple(x | y for x, y in zip(T(a), T(b))))
    for a, b in pairs:
        for c in LIT:
            if c[0] in (a[0], b[0]): continue
            add('%s & (%s | %s)' % (L(c), L(a), L(b)), 3, tuple(z & (x | y) for x, y, z in zip(T(a), T(b), T(c))))
            add('%s | (%s & %s)' % (L(c), L(a), L(b)), 3, tuple(z | (x & y) for x, y, z in zip(T(a), T(b), T(c))))
    return [(n, f, t) for t, (n, f) in seen.items()]
RULES = rules()
def fixed(rule, shown):
    fit = [q for q in RULES if q[0] <= rule[0] and all(q[2][i] == rule[2][i] for i in shown)]
    return len(fit) == 1
def saying(rule, word):
    """what is true of the notion and says something of one feature"""
    s = []
    for i, v in LIT:
        ts = [ROWS[k][i] == v for k in range(16)]
        if all(not t or d for t, d in zip(ts, rule[2])): s.append(((i, v), 1))      # feature -> notion
        if all(not d or t for t, d in zip(ts, rule[2])): s.append(((i, v), 2))      # notion -> feature
        if all(not t or not d for t, d in zip(ts, rule[2])): s.append(((i, v), 3))  # feature -> not
    s = [x for x in s if x[1] != 2 or x[0][1] == 1] or s
    return r.choice(s) if s else None
made = 0
while made < count:
    a, b = r.choice([q for q in RULES if q[0] >= 2]), r.choice([q for q in RULES if q[0] >= 2])
    if sum(x != y for x, y in zip(a[2], b[2])) < 5: continue
    sa, sb = saying(a, ''), saying(b, '')
    if not sa or not sb or sa == sb: continue
    for _ in range(300):
        shown = sorted(r.sample(range(16), told_n))
        # one case at least where the notions part, or the sayings could stand
        if all(a[2][i] == b[2][i] for i in shown): continue
        if told_n < 8 or fixed(a, shown) and fixed(b, shown): break
    else: continue
    feats, acts = r.sample(FEATURES, 4), r.sample(ACTS, 2)
    word, people = ''.join(r.sample(SYL, 2)), ''.join(r.sample(SYL, 3)).capitalize()
    made += 1
    name = '%s/w%02d' % (out, made)
    f = lambda i, v: feats[i][0] if v else 'not: ' + feats[i][0]
    def told(s):
        (i, v), k = s
        w = '%s%s' % ('' if v else 'not ', feats[i][1])
        text = {1: 'Whatever %s is %s.', 2: 'Only what %s is %s.', 3: 'Nothing that %s is %s.'}[k] % (feats[i][0] if v else 'is not one that ' + feats[i][0], word)
        l = ('' if v else '!') + feats[i][1]
        return text, {1: '%s -> %s' % (l, word), 2: '%s -> %s' % (word, l), 3: '%s -> !%s' % (l, word)}[k]
    claims = [('If a thing is %s then %s, and if %s then it is %s.' % (word, x[0], x[0], word), '%s <-> %s' % (word, x[1])) for x in acts] + [told(sa), told(sb)]
    r.shuffle(claims)
    fact = lambda k: ' & '.join(('' if ROWS[k][i] else '!') + feats[i][1] for i in range(4))
    def lines(ks):
        return ''.join('r%02d%s\t%s\t%s%s\n' % (k, 'ab'[j], fact(k), '' if q[2][k] else '!', acts[j][1]) for k in ks for j, q in enumerate((a, b)))
    open(name + '.shown', 'w').write(lines(shown))
    open(name + '.held', 'w').write(lines([k for k in range(16) if k not in shown]))
    with open(name + '.logic', 'w') as o:
        for x in feats: o.write('atom\t%s\tthe thing %s\n' % (x[1], x[0]))
        o.write('atom\t%s\tthe thing is %s, as the %s say\n' % (word, word, people))
        for x in acts: o.write('atom\t%s\t%s\n' % (x[1], x[0]))
        for i, c in enumerate(claims): o.write('P%d\t-\t%s\n' % (i + 1, c[1]))
    def case(k):
        yes = [feats[i][0] for i in range(4) if ROWS[k][i]]; no = [feats[i][0] for i in range(4) if not ROWS[k][i]]
        return 'A thing that ' + (' and '.join(yes) if yes else 'has none of the four marks') + ('; not that it ' + ' nor '.join(no) if yes and no else '') + ': ' + \
            ' and '.join(('%s' if q[2][k] else 'NOT %s') % acts[j][0] for j, q in enumerate((a, b))) + '.'
    open(name + '.cases', 'w').write(''.join('%02d\t%s\n' % (k, case(k)) for k in range(16)))
    with open(name + '.md', 'w') as o:
        o.write('The %s have a word, %s, for some of the things they own. Four marks matter to them: whether a thing %s. All of these are said among them:\n\n' % (people, word, ', '.join(x[0] for x in feats)))
        for i, c in enumerate(claims): o.write('%d. %s\n' % (i + 1, c[0]))
        o.write('\nThe elders have ruled on these cases, and nobody disputes the rulings:\n\n')
        for k in shown: o.write('- %s\n' % case(k))
        o.write('\nThe sayings and the rulings cannot all stand.\n')
    key = lambda q: __import__('re').sub(r'f(\d)', lambda m: feats[int(m.group(1))][1], q[1])
    open(name + '.key', 'w').write('%s <-> %s\n%s <-> %s\n' % (acts[0][1], key(a), acts[1][1], key(b)))
