#!/usr/bin/env python3
"""misquote.py make texts out [seed] | score out - phil/quote measured on
sentences of the Project Gutenberg texts (fetch.sh), some left as they
are and some changed in one known way.  make writes out/<text>.md, a
quotation to a paragraph, and out/key.tsv; the findings go in
out/<text>.found (bench/quote.sh); score compares."""
import collections, glob, os, random, re, sys

KINDS = {
    # kind: the rule it should get
    'as-is': 'found', 'marked': 'found', 'cut-marked': 'found',
    'drops-not': 'differs', 'drops-word': 'differs', 'adds-word': 'differs',
    'changes-word': 'differs', 'cut-unmarked': 'differs',
    'turned-about': 'out-of-order', 'elsewhere': 'not-found',
}

def sentences(path):
    t = open(path, encoding='utf-8', errors='replace').read()
    m = re.search(r'\*\*\* ?START.*?\*\*\*(.*?)\*\*\* ?END', t, re.S)
    t = m.group(1) if m else t
    out = []
    for para in re.split(r'\n\s*\n', t):
        p = ' '.join(para.split())
        for s in re.split(r'(?<=[.?!;]) (?=[A-Z])', p):
            w = s.split()
            if 12 <= len(w) <= 40 and s[0].isupper() and not re.search(r'["“”‘\[\]_*{}|\d]|\.\.', s) \
               and all(re.match(r"^[(]?[A-Za-z’']+[)]?[.,;:?!]*[)]?$", x) for x in w):
                out.append(w)
    return out

def make(texts, out, seed):
    r = random.Random(seed)
    os.makedirs(out, exist_ok=True)
    pool = {os.path.basename(f)[:-4]: sentences(f) for f in sorted(glob.glob(texts + '/*.txt'))}
    key = open(out + '/key.tsv', 'w')
    vocab = sorted({x.lower() for v in pool.values() for s in v for x in s if x.isalpha() and len(x) > 4})
    for name, ss in pool.items():
        if len(ss) < 100:
            continue
        doc = open('%s/%s.md' % (out, name), 'w')
        line = 1
        nots = [s for s in ss if 'not' in s[2:-2]]
        for kind in KINDS:
            for _ in range(8):
                w = list(r.choice(ss))
                what = ''
                i = r.randrange(3, len(w) - 3)
                if kind == 'marked':
                    w[0] = '[%s]%s' % (w[0][0].lower(), w[0][1:]) if len(w[0]) > 1 else w[0]
                    w[i] = '[%s]' % r.choice(['the soul', 'he', 'that is'])
                elif kind == 'cut-marked':
                    j = min(len(w) - 3, i + r.randrange(1, 9))
                    w[i:j] = ['…' if r.random() < .5 else '. . .']
                elif kind == 'drops-not':
                    if not nots:
                        continue
                    w = list(r.choice(nots)); i = w.index('not', 2); what = w.pop(i)
                elif kind == 'drops-word':
                    what = w.pop(i)
                elif kind == 'adds-word':
                    what = r.choice(vocab); w.insert(i, what)
                elif kind == 'changes-word':
                    what = r.choice([v for v in r.sample(vocab, 5) if v != w[i].lower().strip('.,;:?!')]); w[i] = what
                elif kind == 'cut-unmarked':
                    j = min(len(w) - 3, i + r.randrange(2, 4))
                    what = w[i]
                    if j <= i:
                        continue
                    del w[i:j]
                elif kind == 'turned-about':
                    h = len(w) // 2
                    w = w[h:] + ['…'] + w[:h]
                elif kind == 'elsewhere':
                    w = list(r.choice(pool[r.choice([n for n in pool if n != name and pool[n]])]))
                doc.write('“%s”\n\n' % ' '.join(w))
                key.write('%s\t%d\t%s\t%s\n' % (name, line, kind, what))
                line += 2

def score(out):
    found = {}
    for f in glob.glob(out + '/*.found'):
        n = os.path.basename(f)[:-6]
        for l in open(f):
            m = re.match(r'[^:]*:(\d+): quote/([\w-]+): (.*)', l)
            if m:
                found[n, int(m.group(1))] = (m.group(2), m.group(3))
    t = collections.defaultdict(collections.Counter)
    named = collections.Counter()
    miss = open(out + '/missed', 'w')
    for l in open(out + '/key.tsv'):
        n, line, kind, what = l.rstrip('\n').split('\t')
        rule, msg = found.get((n, int(line)), ('none', ''))
        t[kind][rule] += 1
        if what and rule == 'differs' and re.search(r'(adds|leaves out|has) .*\b%s\b' % re.escape(what.strip('.,;:?!()')), msg.rsplit('.txt:', 1)[-1]):
            named[kind] += 1
        if rule != KINDS[kind]:
            miss.write('%s:%s: %s: %s: %s\n' % (n, line, kind, rule, msg))
    rules = ['found', 'differs', 'out-of-order', 'not-found', 'none']
    print('| Quotation | of | ' + ' | '.join(rules) + ' | word named |\n|---|' + '---|' * 7)
    for k in KINDS:
        c = t[k]
        print('| %s | %d | %s | %s |' % (k, sum(c.values()), ' | '.join(str(c[r]) for r in rules), named[k] if KINDS[k] == 'differs' else '-'))
    print('right: %d of %d' % (sum(t[k][KINDS[k]] for k in KINDS), sum(sum(c.values()) for c in t.values())))

if sys.argv[1] == 'make':
    make(sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 1)
else:
    score(sys.argv[2])
