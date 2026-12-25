# alpha.py a.tsv b.tsv [c.tsv ...] - how far judges agree: Krippendorff's
# alpha for nominal answers, with the percentage alike and a 95% interval
# (2000 draws of whole groups with replacement, since reports on one
# passage are not independent of each other).  Each file is lines of item<TAB>answer[<TAB>note];
# # begins a comment, and an item with no answer is not judged.  An item's
# group is what is before its last "/", or the item itself.  Items only
# one judge answered count for nothing.  Prints one line,
#	alpha=0.71 low=0.52 high=0.86 alike=0.81 items=54 judges=2
# and with two files, the items they differ on, to be talked over.
# 0.80 and 0.667 are the customary bands for reliable and tentative;
# they are customs, so give the number and its interval.
import random, sys

def read(p):
    d = {}
    for l in open(p, encoding='utf-8'):
        if l.startswith('#') or not l.strip():
            continue
        f = l.rstrip('\n').split('\t')
        if len(f) > 1 and f[1].strip():
            if f[0] in d:
                sys.exit('%s: %s is answered twice' % (p, f[0]))
            d[f[0]] = f[1].strip().lower()
    return d

def alpha(units):
    units = [u for u in units if len(u) > 1]
    n = sum(len(u) for u in units)
    if not n:
        return None
    tot, do = {}, 0.0
    for u in units:
        c = {}
        for v in u:
            c[v] = c.get(v, 0) + 1
            tot[v] = tot.get(v, 0) + 1
        do += (len(u) ** 2 - sum(k * k for k in c.values())) / (len(u) - 1)
    de = (n * n - sum(k * k for k in tot.values())) / (n - 1)
    return 1 - do / de if de else None     # one answer throughout: undefined

def main(paths):
    js = [read(p) for p in paths]
    both = [i for i in dict.fromkeys(i for j in js for i in j) if sum(i in j for j in js) > 1]
    if not both:
        sys.exit('no item was answered by two judges')
    # a packet's passages (fair, unfair) are another question than its reports
    reports = [i for i in both if '/' in i]
    if reports and len(reports) < len(both):
        print('passages: ', end=''); measure(js, [i for i in both if '/' not in i])
        print('reports: ', end='')
    measure(js, reports or both)

def measure(js, items):
    un = {i: [j[i] for j in js if i in j] for i in items}
    a = alpha(un.values())
    groups = {}
    for i in items:
        groups.setdefault(i.rsplit('/', 1)[0], []).append(un[i])
    rnd, g, bs = random.Random(1), list(groups.values()), []
    for _ in range(2000):
        x = alpha([u for _ in g for u in rnd.choice(g)])
        if x is not None:
            bs.append(x)
    bs.sort()
    pairs = [(x, y) for u in un.values() for k, x in enumerate(u) for y in u[k+1:]]
    s = lambda x: 'undefined' if x is None else '%.2f' % x
    print('alpha=%s low=%s high=%s alike=%.2f items=%d judges=%d' % (s(a), s(bs[int(.025 * len(bs))] if bs else None),
        s(bs[int(.975 * len(bs)) - 1] if bs else None), sum(x == y for x, y in pairs) / len(pairs), len(items), len(js)))
    if len(js) == 2:
        for i in items:
            if un[i][0] != un[i][1]:
                print('%s\t%s\t%s' % (i, *un[i]))

if __name__ == '__main__':
    if len(sys.argv) < 3:
        sys.exit('usage: alpha.py a.tsv b.tsv [c.tsv ...]')
    main(sys.argv[1:])
