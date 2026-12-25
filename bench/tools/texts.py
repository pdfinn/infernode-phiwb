#!/usr/bin/env python3
"""texts.py clone - lib/phil/texts, the editions phil/texts fetches: for
each work of lib/phil/canon with a CTS URN, the Greek and English files of
a clone of PerseusDL/canonical-greekLit that mark sections or Bekker
pages, at the commit the clone is at."""
import os, re, subprocess, sys
clone = sys.argv[1]
here = os.path.dirname(os.path.abspath(__file__))
commit = subprocess.check_output(['git', '-C', clone, 'rev-parse', 'HEAD'], text=True).strip()
print("""# The editions phil/texts fetches: the work (as its CTS URN ends), the
# edition, and its file under the base, a tab between.  PerseusDL's
# canonical-greekLit (CC BY-SA 4.0) at a named commit, by
# bench/tools/texts.py: for each work of phil/canon's table, the Greek
# and the English that mark their passages.
base	https://raw.githubusercontent.com/PerseusDL/canonical-greekLit/%s/""" % commit)
seen = set()
for l in open(here + '/../../lib/phil/canon'):
    f = l.rstrip('\n').split('\t')
    w = f[1].split(':')[-1] if len(f) > 6 else ''
    if l[0] == '#' or not w.startswith('tlg') or w in seen:
        continue
    seen.add(w)
    d = 'data/' + w.replace('.', '/')
    for x in sorted(os.listdir(os.path.join(clone, d))):
        m = re.fullmatch(re.escape(w) + r'\.(perseus-(?:eng|grc)\d+)\.xml', x)
        if m and re.search(r'<milestone[^>]*n="\d+[a-e]"', open(os.path.join(clone, d, x), encoding='utf-8').read()):
            print('%s\t%s\t%s/%s' % (w, m.group(1), d, x))
