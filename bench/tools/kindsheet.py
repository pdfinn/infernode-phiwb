# kindsheet.py readings kinds out [n] - claims for a person to sort by
# kind (bench/judge/README.md, Task 2), drawn from readings of the gold
# set and the breadth sample: out/kind.tsv, the claim in words and the
# sentence it was taken from, and nothing of what anyone made of it; and
# out/kind.key.tsv, not for the judge, with the reader's kind, the
# rule's (phil/kind), and the stratum with how many claims it was drawn
# from, so that a measure over the sheet can be weighted back to them.
#
# readings holds id.logic.rN (g/ for the gold set) with, beside each,
# the statements in words (.says, phil prove -e) and id.md.sents
# (wwb sentences -t); kinds the .kind files phil/kind wrote.  n (100) is
# shared over the strata as below: most where the reader and the rule
# differ, since that is what the judging decides.  At most one claim in
# the same words, and two from one passage.
import os, random, re, sys
src, kinds, out = sys.argv[1:4]
n = int(sys.argv[4]) if len(sys.argv) > 4 else 100
SHARE = {'agree': .25, 'differ': .35, 'rule': .15, 'reader': .15, 'neither': .10}
rnd = random.Random(20261224)
pool = {k: [] for k in SHARE}
seen = set()
norm = lambda s: re.sub(r'\W+', ' ', s.lower()).strip()
for sub, tag in (('', 'breadth-'), ('g', 'gold2-')):
    d = os.path.join(src, sub)
    for f in sorted(os.listdir(d)):
        m = re.fullmatch(r'(.+)\.logic\.r\d', f)
        if not m:
            continue
        p, kf = os.path.join(d, f), os.path.join(kinds, tag + f + '.kind')
        if not (os.path.exists(kf) and os.path.exists(p + '.says')):
            sys.exit('%s: no words or kinds for it' % p)
        says = dict((a, (b, c)) for a, b, c in re.findall(r'argue/says: (\w+) \((S\d+)\): reads "(.*)"', open(p + '.says', encoding='utf-8').read()))
        rule = dict(re.findall(r'kind/rule: (\w+) \(S\d+\): (\w+)', open(kf, encoding='utf-8').read()))
        sents = dict(re.findall(r'(?m)^(S\d+) line \d+: (.*)$', open(os.path.join(d, m.group(1) + '.md.sents'), encoding='utf-8').read()))
        for l in open(p, encoding='utf-8'):
            w = l.rstrip('\n').split('\t')
            if not re.fullmatch(r'P\d+', w[0]) or w[0] not in says:
                continue
            s, claim = says[w[0]]
            if norm(claim) in seen or s not in sents or len(claim) > 320:
                continue
            seen.add(norm(claim))
            rd = next((x[5:] for x in w if x.startswith('kind ')), '')
            ru = rule.get(w[0], '')
            st = 'neither' if not rd and not ru else 'rule' if not rd else 'reader' if not ru else 'agree' if rd == ru else 'differ'
            clean = re.sub(r'\s*\{\d+\}|\[\d+\]', '', sents[s])
            pool[st].append((tag + m.group(1), claim, clean, rd or '-', ru or '-', st, f + ':' + w[0]))
used, pick = {}, []
for st, sh in SHARE.items():
    c = pool[st][:]; rnd.shuffle(c); k = 0
    for x in c:
        if k == round(n * sh):
            break
        if used.get(x[0], 0) < 2:
            used[x[0]] = used.get(x[0], 0) + 1; pick.append(x); k += 1
    if k < round(n * sh):
        print('only %d of %d for %s' % (k, round(n * sh), st), file=sys.stderr)
rnd.shuffle(pick)
os.makedirs(out, exist_ok=True)
with open(os.path.join(out, 'kind.tsv'), 'w', encoding='utf-8') as a, open(os.path.join(out, 'kind.key.tsv'), 'w', encoding='utf-8') as b:
    a.write('# Task 2 of README.md: what kind of claim is it?  Fill in the second column:\n# empirical, normative, conceptual, metaphysical or mixed; a note after it if you like.\n# item\tanswer\tnote\tthe claim\tthe sentence it was taken from\n')
    b.write('# Not for the judge.  item, the reader\'s kind, the rule\'s, stratum, claims in it, where from\n')
    for i, x in enumerate(pick, 1):
        a.write('k%03d\t\t\t%s\t%s\n' % (i, x[1], x[2]))
        b.write('k%03d\t%s\t%s\t%s\t%d\t%s\n' % (i, x[3], x[4], x[5], len(pool[x[5]]), x[6]))
print(len(pick), 'claims from', sum(map(len, pool.values())), {k: len(v) for k, v in pool.items()})
