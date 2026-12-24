# packet.py [-n reports] out gold results [gold results ...] - what a judge is given
# to say whether the tool found each fault (bench/judge/README.md): out/packet.md,
# in words only, each fault with the step it is about
# (bench/judge/steps.tsv), and out/answers.tsv to fill in; and out/key.tsv, which
# says which run each report is and is not for the judge.
#
# results is a bench/run.sh directory with, beside each reading
# (id.logic.rN) and its findings (id.logic.rN.out), the reading in words
# (id.logic.rN.says, from phil prove -e: bench/judge.sh makes them).
# Passages valid as they stand are left out: the prover's verdict settles
# those.  The runs of a passage are shuffled and lettered, and nothing says which
# model read, what the reader remarked in comments (the tool reports
# findings, not comments), or what anyone judged before.  A passage whose gold is marked
# disputed is left out, and said.  Fails if a run is missing: a packet is
# whole or it is not made.  With -n, so many of each passage's runs, drawn
# by lot: runs of one passage are much alike, so a judge's hours tell more
# spent on more passages.  A countermodel is left out where the finding
# before it tells the same case in words.
import os, random, re, sys

WORDING = ('negation', 'unfaithful', 'or', 'converse-wording', 'reported-as-premise')
COUNT = re.compile(r'^\S+: argue/[a-z-]+ -?\d+$')

def gfile(p):
    d = {}
    for l in open(p, encoding='utf-8'):
        k, _, v = l.rstrip('\n').partition('\t')
        d[k] = v
    return d

def words(says):
    w = {}
    for l in open(says, encoding='utf-8'):
        m = re.search(r'argue/says: (\w+)(?: \((S\d+)\))?: reads "(.*)"$', l.rstrip('\n'))
        if m:
            w[m.group(1)] = (m.group(2), m.group(3))
    return w

def report(base):
    w = words(base + '.says')
    if not w:
        sys.exit('%s.says: no statements: run bench/judge.sh' % base)
    lab = lambda k: 'statement ' + k
    out = ['How it understood the argument:', '']
    for k, (s, t) in w.items():
        if k[0] in 'PORA' and not k.startswith('A') or k[0] == 'C':
            what = 'concludes' if k == 'C' else 'draws on the way' if k[0] == 'C' else 'says'
            out.append('- %s (%s): the text %s: %s' % (k, s or 'no sentence', what, t))
    a = [k for k in w if k[0] == 'A']
    out += ['', 'What it says the text needs and never says:', '']
    out += ['- %s: %s' % (k, w[k][1]) for k in a] or ['- nothing']
    txt = open(base + '.out', encoding='utf-8', errors='replace').read()
    txt = txt.split('# argument written to')[-1].split('\n')[1:]
    said, wording = [], 0
    for l in txt:
        m = re.match(r'\S+?(?::\d+)?: argue/([a-z-]+): (.*)', l)
        if not m or COUNT.match(l):
            continue
        if m.group(1) in WORDING:
            wording += 1
            continue
        if m.group(1) == 'countermodel' and said and said[-1].startswith('- invalid: '):
            continue
        said.append('- %s: %s' % (m.group(1).replace('-', ' '), m.group(2)))
    out += ['', 'What it says is wrong, or asks:', ''] + (said or ['- nothing'])
    if wording:
        out.append('- (and %d remark%s on how closely its wording follows the text)' % (wording, 's' * (wording > 1)))
    v = re.findall(r'argue/valid (-?\d)', '\n'.join(txt))
    out += ['', 'Its verdict, granting what it added: the argument %s.' %
            {'1': 'holds', '0': 'does not hold'}.get(v[-1] if v else '', 'was not decided')]
    return '\n'.join(out)

def sentences(says):
    s = []
    for l in open(says, encoding='utf-8'):
        m = re.match(r'(S\d+) line \d+: (.*)', l.rstrip('\n'))
        if m:
            s.append('> **%s** %s' % m.groups())
    return '\n>\n'.join(s)

def main(out, sets, most):
    rnd = random.Random(20261224)
    steps = {}
    for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../judge/steps.tsv'), encoding='utf-8'):
        if l[0] != '#' and l.strip():
            i, a, b = l.rstrip('\n').split('\t')
            steps[i] = (a, b)
    md, ans, key, left, items = [], [], [], [], []
    for gold, res in sets:
        for f in sorted(os.listdir(gold)):
            if f.endswith('.gold'):
                d = gfile(os.path.join(gold, f)); g = f[:-5]
                if d['class'] == 'valid':
                    continue
                if 'disputed' in d:
                    left.append(g); continue
                items.append((g, d, res))
    rnd.shuffle(items)
    for g, d, res in items:
        rs = sorted(f for f in os.listdir(res) if re.fullmatch(re.escape(g) + r'\.logic\.r\d', f))
        if len(rs) < 2:
            sys.exit('%s: %d runs in %s, not the two or three a packet needs' % (g, len(rs), res))
        rnd.shuffle(rs)
        rs = rs[:most]
        sents = sentences(os.path.join(res, g + '.sents'))
        if not sents:
            sys.exit('%s: no numbered sentences: run bench/judge.sh' % g)
        if g not in steps:
            sys.exit('%s: bench/judge/steps.tsv does not say which step its fault is about' % g)
        md.append('## %s\n\n%s\n\n**The fault on record**: %s\n\n**The step it is about** (at %s): from "%s" to "%s"\n' %
                  (g, sents, d['fault'], d.get('at', '-').split('\t')[0], *steps[g]))
        ans.append('%s\t\t' % g)
        for c, r in zip('abc', rs):
            md.append('### %s/%s\n\n%s\n' % (g, c, report(os.path.join(res, r))))
            ans.append('%s/%s\t\t' % (g, c))
            key.append('%s/%s\t%s' % (g, c, os.path.join(res, r)))
    os.makedirs(out, exist_ok=True)
    w = lambda n, s: open(os.path.join(out, n), 'w', encoding='utf-8').write(s)
    w('packet.md', '# Task 1: did the tool find the fault?\n\nRead [README.md](README.md) first. Answers go in `answers.tsv`.\n\n' + '\n'.join(md))
    w('answers.tsv', '# item<TAB>answer<TAB>note.  A passage\'s own line: fair, unfair or unsure.\n# A report\'s line (passage/letter): found, partly or no.\n' + '\n'.join(ans) + '\n')
    w('key.tsv', '# Not for the judge: which run each report is.\n' + '\n'.join(key) + '\n')
    print('%d passages, %d reports%s' % (len(items), len(key), '; left out as disputed: ' + ' '.join(left) if left else ''))

if __name__ == '__main__':
    argv, most = sys.argv[1:], 3
    if argv[:1] == ['-n'] and argv[1:2] and argv[1] in ('1', '2', '3'):
        most = int(argv[1]); argv = argv[2:]
    if len(argv) < 3 or len(argv) % 2 == 0:
        sys.exit('usage: packet.py [-n reports] out gold results [gold results ...]')
    main(argv[0], list(zip(argv[1::2], argv[2::2])), most)
