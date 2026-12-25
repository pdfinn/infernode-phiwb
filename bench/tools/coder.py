# coder.py url model packet answers - a model as a trial judge: each
# passage of packet, a packet.md, with Task 1 of bench/judge/README.md as
# its instructions, put afresh to the OpenAI-compatible API at url, and
# what it answers written as a judge's answers.tsv; or the claims of a
# kind.tsv, twenty at a time, with Task 2.  For finding out
# whether the instructions can be followed before a person's time is
# spent on them.  It is not a judge: models agree with one another where
# they are wrong together (docs/STATUS.md, "Independence of readings").
import concurrent.futures as cf, json, os, re, sys, urllib.request
url, model, packet, out = sys.argv[1:5]
here = os.path.dirname(os.path.abspath(__file__))
one, two = open(os.path.join(here, '../judge/README.md'), encoding='utf-8').read().split('## Task 2')
text = open(packet, encoding='utf-8').read()
kinds = packet.endswith('.tsv')
if kinds:
    book = one.split('## Task 1')[0] + '## Task 2' + two
    ls = [l.split('\t') for l in text.split('\n') if l and l[0] != '#']
    parts = ['\n'.join('%s\tclaim: %s\n\tits sentence: %s' % (l[0], l[3], l[4]) for l in ls[i:i+20]) for i in range(0, len(ls), 20)]
    OK = [('empirical', 'normative', 'conceptual', 'metaphysical', 'mixed')] * 2
else:
    book = one
    parts = re.split(r'(?m)^## ', text)[1:]
    OK = [('fair', 'unfair', 'unsure'), ('found', 'partly', 'no')]

def ask(p):
    items = re.findall(r'(?m)^(k\d+)\t', p) if kinds else [p.split('\n', 1)[0].strip()] + re.findall(r'(?m)^### (\S+)', p)
    q = (('' if kinds else '## ') + p + '\n\nAnswer with one line for each of these, in this order, and nothing else: '
         'the item, a TAB, the answer, a TAB, a note of a few words.\n' + '\n'.join(items))
    body = json.dumps({'model': model, 'max_tokens': 4000, 'messages': [
        {'role': 'system', 'content': book}, {'role': 'user', 'content': q}]}).encode()
    r = urllib.request.Request(url + '/chat/completions', body, {'Content-Type': 'application/json'})
    t = json.load(urllib.request.urlopen(r, timeout=600))['choices'][0]['message']['content']
    got = {}
    for l in t.split('\n'):
        m = re.match(r'\W*(\S+?)\W*\t+\s*\**(\w+)\**\s*(?:\t+\s*(.*))?$', l) or re.match(r'\W*([\w/-]+)\s+\|?\s*(' + '|'.join(OK[0] + OK[1]) + r')\b[\s|]*(.*)$', l)
        if m and m.group(1) in items:
            got[m.group(1)] = (m.group(2).lower(), (m.group(3) or '').strip())
    ok = lambda i: got.get(i, ('',))[0] in OK['/' in i]
    miss = [i for i in items if not ok(i)]
    if miss:
        print('%s: no answer to %s: %r' % (items[0], ' '.join(miss), t[:300]), file=sys.stderr)
    return ['%s\t%s\t%s' % (i, *got[i]) for i in items if ok(i)]

with cf.ThreadPoolExecutor(3) as ex:
    rows = [l for r in ex.map(ask, parts) for l in r]
open(out, 'w', encoding='utf-8').write('# answers by %s, a trial judge\n' % model + '\n'.join(rows) + '\n')
print(len(rows), 'answers')
