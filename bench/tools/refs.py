#!/usr/bin/env python3
"""refs.py make out n [seed] entry ... | score out - phil/cite measured
on references scholars wrote: the bibliographies of the Stanford
Encyclopedia of Philosophy entries named, which are fetched and not kept
here.  make takes n books and articles at random as they are
(out/refs.txt, out/key.tsv), and beside them as many changed in one
known way, or made up of parts that do not belong together; score reads
phil/cite's findings, out/found."""
import collections, html, os, random, re, sys, urllib.error, urllib.request

def bibliography(entry):
    r = urllib.request.Request('https://plato.stanford.edu/entries/%s/' % entry, headers={'User-Agent': 'phil-cite/1'})
    try:
        t = urllib.request.urlopen(r, timeout=40).read().decode()
    except urllib.error.HTTPError as e:
        print(entry, e, file=sys.stderr)
        return
    b = re.search(r'<h2[^>]*>\s*(<a[^>]*>)?\s*Bibliography', t)
    if not b:
        return
    t = t[b.start():].split('Academic Tools')[0]
    who = ''
    for li in re.findall(r'<li[^>]*>(.*?)</li>', t, re.S):
        s = re.sub(r'</?(em|i)>', '*', li)
        s = ' '.join(html.unescape(re.sub(r'<[^>]+>', '', s)).split())
        m = re.match(r'([–—-]{2,}|[^\d“*]+?), (\d{4})[a-z]?, (.*)', s)
        if not re.match(r'[–—-]{2,}', s):
            who = m.group(1) if m else ''
        if not m or not who or ';' in s or re.search(r'reprint|forthcoming|\[', s):
            continue
        a = re.match(r'“([^”]{12,}?),?”,? \*([^*]+)\*,? (\d+)[^:]*: (\d+)', m.group(3))
        b = re.match(r'\*([^*]{8,})\*, [A-Z][^:]+: [A-Z]', m.group(3))
        if a:
            yield dict(who=who, year=int(m.group(2)), kind='article', title=a.group(1), box=a.group(2), vol=int(a.group(3)), page=a.group(4))
        elif b:
            yield dict(who=who, year=int(m.group(2)), kind='book', title=b.group(1))

def text(r):
    if r['kind'] == 'book':
        return '%(who)s, %(year)d, *%(title)s*.' % r
    return '%(who)s, %(year)d, “%(title)s”, *%(box)s*, %(vol)d: %(page)s.' % r

# what a change should be called; anything but found, not-indexed and
# unanswered has seen that something is wrong
CHANGES = ['year', 'author', 'word', 'journal', 'volume', 'made-up']

def make(out, n, seed, entries):
    rnd = random.Random(seed)
    os.makedirs(out, exist_ok=True)
    pool, seen = [], set()
    for e in entries:
        got = [r for r in bibliography(e) if (r['who'], r['title']) not in seen]
        seen |= {(r['who'], r['title']) for r in got}
        print(e, len(got), file=sys.stderr)
        pool += got
    real = rnd.sample(pool, n)
    arts = [r for r in pool if r['kind'] == 'article']
    refs = [('real-' + r['kind'], r) for r in real]
    for i, r in enumerate(rnd.sample(pool, len(pool))[:n]):
        r = dict(r)
        c = CHANGES[i % len(CHANGES)]
        if c in ('journal', 'volume') and r['kind'] == 'book':
            r = dict(rnd.choice(arts))
        others = [x for x in pool if x['who'].split(',')[0] not in r['who'] and r['who'].split(',')[0] not in x['who']]
        if c == 'year':
            r['year'] += rnd.choice([-7, -4, -3, 3, 4, 7])
        elif c == 'author':
            r['who'] = rnd.choice(others)['who']
        elif c == 'word':
            w = r['title'].split(); k = max(range(len(w)), key=lambda j: len(w[j]))
            w[k] = rnd.choice([x for x in rnd.choice(others)['title'].split() if len(x) > 4] or ['Reason']); r['title'] = ' '.join(w)
        elif c == 'journal':
            r['box'] = rnd.choice([x for x in arts if x['box'] != r['box']])['box']
        elif c == 'volume':
            r['vol'] += rnd.choice([-9, -5, 6, 11]) if r['vol'] > 9 else 13
        else:
            a, b = rnd.sample(others, 2)
            wa, wb = a['title'].split(), b['title'].split()
            r = dict(rnd.choice(arts), title=' '.join(wa[:max(3, len(wa) // 2)] + wb[len(wb) // 2:]))
        refs.append((c, r))
    rnd.shuffle(refs)
    with open(out + '/refs.txt', 'w') as f, open(out + '/key.tsv', 'w') as k:
        for i, (c, r) in enumerate(refs, 1):
            f.write(text(r) + '\n')
            k.write('%d\t%s\t%s\n' % (i, c, text(r)))

def score(out):
    rule = {}
    for l in open(out + '/found'):
        m = re.match(r'[^:]*:(\d+): cite/([\w-]+): (.*)', l)
        if m:
            rule.setdefault(int(m.group(1)), (m.group(2), m.group(3)))
    t = collections.defaultdict(collections.Counter)
    miss = open(out + '/missed', 'w')
    for l in open(out + '/key.tsv'):
        i, c, s = l.rstrip('\n').split('\t')
        r, m = rule.get(int(i), ('none', ''))
        t[c][r] += 1
        if (r != 'found') == c.startswith('real'):
            miss.write('%s\t%s\n\t%s: %s\n' % (c, s, r, m))
    for c in ['real-book', 'real-article'] + CHANGES:
        if t[c]:
            print('%-13s %3d  %s' % (c, sum(t[c].values()), ', '.join('%s %d' % x for x in t[c].most_common())))

if sys.argv[1] == 'make':
    a = sys.argv[4:]
    seed = int(a.pop(0)) if a[0].isdigit() else 1
    make(sys.argv[2], int(sys.argv[3]), seed, a)
else:
    score(sys.argv[2])
