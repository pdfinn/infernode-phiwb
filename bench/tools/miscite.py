#!/usr/bin/env python3
"""miscite.py make lib/phil out [seed] | score out - phil/quote measured on
quotations that say where they are from: sentences of the editions in
lib/phil/editions, cited in the ways scholars cite, to the right passage
or another, as they are or changed.  make writes out/NN.md, a quotation
or two to a paragraph, and out/key.tsv; the findings go in out/NN.found
(bench/cited.sh); score compares."""
import collections, glob, os, random, re, sys

KINDS = {
    'right': 'found', 'next-door': 'found', 'short': 'found', 'greek': 'found',
    'wrong-page': 'misplaced', 'greek-wrong-page': 'misplaced',
    'drops-not': 'differs', 'changes-word': 'differs',
    'another-work': 'not-found', 'no-citation': 'uncited',
}
STYLES = ['after', 'before', 'bare', 'pair', 'block', 'range']
DOCS, EACH = 20, 5      # a document's quotations of each kind

def canon(lib):
    names = collections.defaultdict(list)
    for l in open(lib + '/canon', encoding='utf-8'):
        f = l.rstrip('\n').split('\t')
        if l[0] != '#' and 'greekLit' in f[1]:
            names[f[1].split(':')[-1]].append(f[0])
    return names

def edition(path):
    """(places, sentences): a sentence is (words, index of its place)"""
    places, toks = [], []
    for l in open(path, encoding='utf-8'):
        if l[0] == '#' or '\t' not in l:
            continue
        p, t = l.rstrip('\n').split('\t', 1)
        toks += [(w, len(places)) for w in t.split()]
        places.append(p)
    out, cur = [], []
    for w, p in toks:
        cur.append((w, p))
        if re.search(r'[.?!;·][”’"]*$', w):
            ws = [x for x, _ in cur]
            if 10 <= len(ws) <= 40 and not re.search(r'["“”‘\[\]<>_*{}|()\d…]|\.\.', ' '.join(ws)):
                out.append((ws, cur[0][1], cur[-1][1]))
            cur = []
    return places, out

def make(lib, out, seed):
    r = random.Random(seed)
    os.makedirs(out, exist_ok=True)
    names = canon(lib)
    eds = {}
    for w in sorted(names):
        for f in glob.glob('%s/editions/%s/perseus-*' % (lib, w)):
            places, ss = edition(f)
            if len(ss) > 30 and len(places) > 20:
                eds[w, 'grc' if 'grc' in f else 'eng'] = (places, ss)
    works = {l: sorted(w for w, k in eds if k == l) for l in ('eng', 'grc')}
    vocab = sorted({x.lower() for w in works['eng'] for s in eds[w, 'eng'][1][:200] for x in s[0] if x.isalpha() and len(x) > 4})
    key = open(out + '/key.tsv', 'w', encoding='utf-8')

    def one(kind):
        """work, words, the place cited, the place it is at"""
        lang = 'grc' if kind.startswith('greek') else 'eng'
        w = r.choice(works[lang])
        places, ss = eds[w, lang]
        if kind == 'drops-not':
            while True:
                ws, a, b = r.choice(ss)
                if 'not' in ws[2:-2]:
                    break
                w = r.choice(works[lang]); places, ss = eds[w, lang]
            ws = list(ws); del ws[ws.index('not', 2)]
        else:
            ws, a, b = r.choice(ss)
            ws = list(ws)
        at = a
        if kind == 'changes-word':
            i = r.randrange(3, len(ws) - 2)
            ws[i] = r.choice([v for v in r.sample(vocab, 5) if v != ws[i].lower().strip('.,;:?!')])
        elif kind == 'short':
            i = r.randrange(0, len(ws) - 7)
            ws = ws[i:i + r.randrange(5, 8)]
        elif kind == 'next-door':
            at = min(len(places) - 1, a + 1) if r.random() < .5 else max(0, a - 1)
        elif kind.endswith('wrong-page'):
            at = r.choice([i for i in range(len(places)) if i < a - 3 or i > b + 3])
        elif kind == 'another-work':
            w = r.choice([x for x in works[lang] if x != w])
            places = eds[w, lang][0]
            at = r.randrange(len(places))
        return w, ws, places[at], places[min(len(places) - 1, at + 2)], eds_place(eds, kind, w, lang, a, places)

    def eds_place(eds, kind, w, lang, a, places):
        return places[a] if kind != 'another-work' else '-'

    lead = ['The point is made plainly.', 'Much has been written on this.', 'Consider what is said next.', 'This is where the difficulty lies.']
    for d in range(DOCS):
        doc = open('%s/%02d.md' % (out, d), 'w', encoding='utf-8')
        line = 1
        jobs = [k for k in KINDS for _ in range(EACH)]
        r.shuffle(jobs)
        while jobs:
            k = jobs.pop()
            style = r.choice(STYLES)
            w, ws, p, p2, true = one(k)
            q = ' '.join(ws).rstrip('.,;:')
            n = r.choice(names[w])
            title = names[w][0]
            if k == 'no-citation':
                style = 'none'
                t = '%s “%s” That is all.' % (r.choice(lead), q)
            elif style == 'after':
                t = '%s “%s” (%s %s).' % (r.choice(lead), q, n, p)
            elif style == 'before':
                t = '%s At %s %s we read: “%s”.' % (r.choice(lead), n, p, q)
            elif style == 'bare':
                t = 'In the *%s* it is put so: “%s” (%s).' % (title, q, p)
            elif style == 'range':
                t = '%s “%s” (*%s* %s–%s).' % (r.choice(lead), q, n, p, p2)
            elif style == 'block':
                t = '%s\n\n> %s (%s %s)' % (r.choice(lead), q, n, p)
            elif style == 'pair':
                w2, ws2, p3, _, true2 = one('right')
                t = '“%s” (%s %s), and in another place “%s” (%s %s).' % (q, n, p, ' '.join(ws2).rstrip('.,;:'), r.choice(names[w2]), p3)
                key.write('%02d\t%d\t1\tright\tpair-second\t%s\t%s\n' % (d, line, p3, true2))
            doc.write(t + '\n\n')
            at = line + (2 if style == 'block' else 0)
            key.write('%02d\t%d\t0\t%s\t%s\t%s\t%s\n' % (d, at, k, style, p, true))
            line += t.count('\n') + 2

def score(out):
    found = collections.defaultdict(list)
    for f in glob.glob(out + '/*.found'):
        for l in open(f, encoding='utf-8'):
            m = re.match(r'[^:]*:(\d+): quote/([\w-]+): (.*)', l)
            if m:
                found[os.path.basename(f)[:-6], int(m.group(1))].append((m.group(2), m.group(3)))
    t, by, placed = collections.defaultdict(collections.Counter), collections.defaultdict(collections.Counter), collections.Counter()
    miss = open(out + '/missed', 'w', encoding='utf-8')
    for l in open(out + '/key.tsv', encoding='utf-8'):
        d, line, n, kind, style, cited, true = l.rstrip('\n').split('\t')
        fs = found[d, int(line)]
        rule, msg = fs[int(n)] if int(n) < len(fs) else ('none', '')
        t[kind][rule] += 1
        ok = rule == KINDS[kind]
        by[style][ok] += 1
        if rule == 'misplaced':
            placed[kind, bool(re.search(r'has it at %s\b' % true, msg))] += 1
        if not ok:
            miss.write('%s.md:%s: %s, %s, cited %s, is at %s: %s: %s\n' % (d, line, kind, style, cited, true, rule, msg))
    rules = ['found', 'misplaced', 'differs', 'out-of-order', 'not-found', 'uncited', 'none']
    print('| Quotation | of | ' + ' | '.join(rules) + ' | its place told |\n|---|' + '---|' * 9)
    for k in KINDS:
        c = t[k]
        print('| %s | %d | %s | %s |' % (k, sum(c.values()), ' | '.join(str(c[x]) for x in rules), placed[k, True] if KINDS[k] == 'misplaced' else '-'))
    print('right: %d of %d' % (sum(t[k][KINDS[k]] for k in KINDS), sum(sum(c.values()) for c in t.values())))
    print('by the way it is cited: ' + ', '.join('%s %d of %d' % (s, c[True], sum(c.values())) for s, c in sorted(by.items())))

if sys.argv[1] == 'make':
    make(sys.argv[2], sys.argv[3], int(sys.argv[4]) if len(sys.argv) > 4 else 1)
else:
    score(sys.argv[2])
