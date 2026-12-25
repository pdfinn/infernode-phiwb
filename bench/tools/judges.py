#!/usr/bin/env python3
"""judges.py question verdicts [again] - how far judges of a question's
cases (phil/poll, phil/ballot -j) agree: each pair, on the judgement and on
the facts, over the cases both spoke of.  With again, a second poll of the
same judges, how far each agrees with itself."""
import collections, itertools, sys
q = open(sys.argv[1]).read().split('\n')
judged = [l for l in q if l.startswith('# judged: ')][0].split()[-1]
facts = [l.split('\t')[1] for l in q if l.startswith('atom\t') and l.split('\t')[1] != judged]
def read(f):
    d = collections.defaultdict(dict)
    for l in open(f):
        w = l.rstrip('\n').split('\t')
        if len(w) >= 3 and not l.startswith('#'): d[w[1]][w[0]] = set(w[2].split())
    return d
says = lambda s, a: 'yes' if a in s else 'no' if '!' + a in s else 'open'
def show(name, a, b):
    both = [c for c in a if c in b]
    j = sum(says(a[c], judged) == says(b[c], judged) for c in both)
    f = [says(a[c], x) == says(b[c], x) for c in both for x in facts if says(a[c], x) != 'open' != says(b[c], x)]
    print('%s judgement=%d/%d facts=%d/%d' % (name, j, len(both), sum(f), len(f)))
a = read(sys.argv[2])
if len(sys.argv) > 3:
    b = read(sys.argv[3])
    for w in a: show(w + ' again', a[w], b[w])
else:
    for v, w in itertools.combinations(a, 2): show(v + ' ' + w, a[v], a[w])
