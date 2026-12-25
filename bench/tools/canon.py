# canon.py out - lib/phil/canon, the canonical works phil/canon reads
# citations of, built from PerseusDL's canonical-greekLit (CC BY-SA 4.0):
# for each work of Plato (tlg0059) and Aristotle (tlg0086) its English
# title from the catalogue (__cts__.xml), its CTS URN, and the first and
# last passage its Greek edition marks (Stephanus section, or Bekker page,
# column and line), with the abbreviations scholars use beside the title.
# The commit read is named in the file's head.  Kant and Aquinas, whose
# citations are by edition volume and page or by part, question and
# article, are given by hand at the end, with what bounds them.
import re, sys, urllib.error, urllib.request
BASE = 'https://raw.githubusercontent.com/PerseusDL/canonical-greekLit/%s/data/'
REF = 'master'
def get(path):
    with urllib.request.urlopen((BASE % REF) + path) as r:
        return r.read().decode('utf-8', 'replace')
ABBR = {
    'Republic': ['Rep.', 'Resp.', 'R.'], 'Phaedo': ['Phd.', 'Phdo.'], 'Apology': ['Ap.', 'Apol.'], 'Meno': ['Men.', 'Me.'],
    'Symposium': ['Symp.', 'Smp.'], 'Phaedrus': ['Phdr.'], 'Theaetetus': ['Tht.'], 'Gorgias': ['Grg.', 'Gorg.'],
    'Euthyphro': ['Euthphr.'], 'Crito': ['Cri.'], 'Protagoras': ['Prt.', 'Prot.'], 'Timaeus': ['Ti.', 'Tim.'],
    'Laws': ['Leg.', 'Lg.'], 'Sophist': ['Sph.', 'Soph.'], 'Statesman': ['Plt.', 'Politicus'], 'Parmenides': ['Prm.', 'Parm.'],
    'Philebus': ['Phlb.', 'Phil.'], 'Euthydemus': ['Euthd.'], 'Cratylus': ['Cra.', 'Crat.'],
    'Charmides': ['Chrm.'], 'Laches': ['La.'], 'Lysis': ['Ly.'], 'Critias': ['Criti.'], 'Menexenus': ['Menex.', 'Mx.'],
    'Alcibiades 1': ['Alcibiades I', 'First Alcibiades', 'Alc. I', 'Alc. 1'],
    'Alcibiades 2': ['Alcibiades II', 'Second Alcibiades', 'Alc. II', 'Alc. 2'],
    'Greater Hippias': ['Hippias Major', 'Hp. Ma.'], 'Lesser Hippias': ['Hippias Minor', 'Hp. Mi.'],
    'Letters': ['Seventh Letter', 'Ep.'],
    'Metaphysics': ['Met.', 'Meta.', 'Metaph.'], 'Nicomachean Ethics': ['NE', 'EN', 'Eth. Nic.', 'Nic. Eth.'],
    'Politics': ['Pol.'], 
    'Rhetoric': ['Rhet.'], 'Poetics': ['Poet.'],
    'Eudemian Ethics': ['EE', 'Eth. Eud.'],
}
def work(auth, n):
    cts = get('%s/tlg%03d/__cts__.xml' % (auth, n))
    t = re.search(r'<ti:title xml:lang="eng">([^<]*)', cts) or re.search(r'<ti:title[^>]*>([^<]*)', cts)
    eds = re.findall(r'urn="(urn:cts:greekLit:%s\.tlg%03d\.perseus-grc\d)"' % (auth, n), cts)
    if not t or not eds:
        return None
    title = re.sub(r'\s+', ' ', t.group(1)).strip()
    ed = eds[-1]
    xml = get('%s/tlg%03d/%s.xml' % (auth, n, ed.split(':')[-1]))
    if auth == 'tlg0059':
        # the attributes come in any order
        s = [v.group(1) for m in re.findall(r'<milestone[^>]*>', xml)
             if 'unit="section"' in m and 'Stephanus' in m and (v := re.search(r'\bn="(\d+[a-e])"', m))]
        if not s:
            return None
        return title, 'urn:cts:greekLit:%s.tlg%03d' % (auth, n), 'stephanus', s[0], s[-1]
    # Bekker: a page (980a) and the lines on it
    first = last = None
    page = None
    for m in re.finditer(r'<milestone[^>]*>', xml):
        tag = m.group(0)
        if 'Bekker' not in tag:
            continue
        v = re.search(r'n="([^"]*)"', tag)
        if not v:
            continue
        if 'unit="page"' in tag:
            page = v.group(1)
            if first is None:
                first = page
            last = page
        elif 'unit="line"' in tag and page:
            if first == page and not re.search(r'\d+[ab]\d', first):
                first = page + v.group(1)
            last = page + v.group(1)
    if not first:
        return None
    return title, 'urn:cts:greekLit:%s.tlg%03d' % (auth, n), 'bekker', first, last
out = open(sys.argv[1], 'w')
out.write('# phil/canon\'s works: name, urn, system, first, last, author, title; a tab between.\n')
out.write('# Plato and Aristotle from PerseusDL canonical-greekLit (CC BY-SA 4.0), %s, by bench/tools/canon.py;\n' % REF)
out.write('# first and last are the first and last passage the Greek edition marks.\n')
for auth, who, rng in (('tlg0059', 'Plato', range(1, 37)), ('tlg0086', 'Aristotle', range(1, 60))):
    for n in rng:
        try:
            w = work(auth, n)
        except urllib.error.HTTPError:
            continue        # no such work
        if not w:
            sys.stderr.write('left out, no passages marked: %s.tlg%03d\n' % (auth, n))
            continue
        title, urn, sysname, f, l = w
        for name in [title] + ABBR.get(title, []):
            out.write('\t'.join((name, urn, sysname, f, l, who, title)) + '\n')
        sys.stderr.write('%s %s %s %s-%s\n' % (who, title, sysname, f, l))
# works of Aristotle the collection has no text of, by Bekker's pages
out.write("""Categories	-	bekker	1a1	15b33	Aristotle	Categories
Cat.	-	bekker	1a1	15b33	Aristotle	Categories
On Interpretation	-	bekker	16a1	24b9	Aristotle	On Interpretation
De Interpretatione	-	bekker	16a1	24b9	Aristotle	On Interpretation
De Int.	-	bekker	16a1	24b9	Aristotle	On Interpretation
Int.	-	bekker	16a1	24b9	Aristotle	On Interpretation
Prior Analytics	-	bekker	24a10	70b38	Aristotle	Prior Analytics
APr.	-	bekker	24a10	70b38	Aristotle	Prior Analytics
An. Pr.	-	bekker	24a10	70b38	Aristotle	Prior Analytics
Posterior Analytics	-	bekker	71a1	100b17	Aristotle	Posterior Analytics
APo.	-	bekker	71a1	100b17	Aristotle	Posterior Analytics
An. Post.	-	bekker	71a1	100b17	Aristotle	Posterior Analytics
Topics	-	bekker	100a18	164b19	Aristotle	Topics
Top.	-	bekker	100a18	164b19	Aristotle	Topics
Sophistical Refutations	-	bekker	164a20	184b8	Aristotle	Sophistical Refutations
SE	-	bekker	164a20	184b8	Aristotle	Sophistical Refutations
Soph. El.	-	bekker	164a20	184b8	Aristotle	Sophistical Refutations
Physics	-	bekker	184a10	267b26	Aristotle	Physics
Phys.	-	bekker	184a10	267b26	Aristotle	Physics
Ph.	-	bekker	184a10	267b26	Aristotle	Physics
On the Heavens	-	bekker	268a1	313b23	Aristotle	On the Heavens
De Caelo	-	bekker	268a1	313b23	Aristotle	On the Heavens
Cael.	-	bekker	268a1	313b23	Aristotle	On the Heavens
On Generation and Corruption	-	bekker	314a1	338b19	Aristotle	On Generation and Corruption
De Generatione et Corruptione	-	bekker	314a1	338b19	Aristotle	On Generation and Corruption
GC	-	bekker	314a1	338b19	Aristotle	On Generation and Corruption
Meteorology	-	bekker	338a20	390b22	Aristotle	Meteorology
Meteorologica	-	bekker	338a20	390b22	Aristotle	Meteorology
Mete.	-	bekker	338a20	390b22	Aristotle	Meteorology
On the Soul	-	bekker	402a1	435b25	Aristotle	On the Soul
De Anima	-	bekker	402a1	435b25	Aristotle	On the Soul
DA	-	bekker	402a1	435b25	Aristotle	On the Soul
De An.	-	bekker	402a1	435b25	Aristotle	On the Soul
History of Animals	-	bekker	486a5	638b37	Aristotle	History of Animals
Historia Animalium	-	bekker	486a5	638b37	Aristotle	History of Animals
HA	-	bekker	486a5	638b37	Aristotle	History of Animals
Parts of Animals	-	bekker	639a1	697b30	Aristotle	Parts of Animals
De Partibus Animalium	-	bekker	639a1	697b30	Aristotle	Parts of Animals
PA	-	bekker	639a1	697b30	Aristotle	Parts of Animals
Movement of Animals	-	bekker	698a1	704b3	Aristotle	Movement of Animals
De Motu Animalium	-	bekker	698a1	704b3	Aristotle	Movement of Animals
MA	-	bekker	698a1	704b3	Aristotle	Movement of Animals
Generation of Animals	-	bekker	715a1	789b20	Aristotle	Generation of Animals
De Generatione Animalium	-	bekker	715a1	789b20	Aristotle	Generation of Animals
GA	-	bekker	715a1	789b20	Aristotle	Generation of Animals
Sense and Sensibilia	-	bekker	436a1	449b4	Aristotle	Sense and Sensibilia
De Sensu	-	bekker	436a1	449b4	Aristotle	Sense and Sensibilia
Sens.	-	bekker	436a1	449b4	Aristotle	Sense and Sensibilia
On Memory	-	bekker	449b4	453b11	Aristotle	On Memory
De Memoria	-	bekker	449b4	453b11	Aristotle	On Memory
Mem.	-	bekker	449b4	453b11	Aristotle	On Memory
On Sleep	-	bekker	453b11	458a32	Aristotle	On Sleep
De Somno	-	bekker	453b11	458a32	Aristotle	On Sleep
Somn.	-	bekker	453b11	458a32	Aristotle	On Sleep
On Dreams	-	bekker	458a33	462b11	Aristotle	On Dreams
De Insomniis	-	bekker	458a33	462b11	Aristotle	On Dreams
Insomn.	-	bekker	458a33	462b11	Aristotle	On Dreams
On Divination in Sleep	-	bekker	462b12	464b18	Aristotle	On Divination in Sleep
De Divinatione per Somnum	-	bekker	462b12	464b18	Aristotle	On Divination in Sleep
Div. Somn.	-	bekker	462b12	464b18	Aristotle	On Divination in Sleep
On the soul	-	bekker	402a1	435b25	Aristotle	On the Soul
De anima	-	bekker	402a1	435b25	Aristotle	On the Soul
De caelo	-	bekker	268a1	313b23	Aristotle	On the Heavens
On the generation of animals	-	bekker	715a1	789b20	Aristotle	Generation of Animals
Magna Moralia	-	bekker	1181a24	1213b30	Aristotle	Magna Moralia
MM	-	bekker	1181a24	1213b30	Aristotle	Magna Moralia
""")
out.write("""Critique of Pure Reason	-	krv	A1/B1	A856/B884	Kant	Critique of Pure Reason
KrV	-	krv	A1/B1	A856/B884	Kant	Critique of Pure Reason
CPR	-	krv	A1/B1	A856/B884	Kant	Critique of Pure Reason
AA	-	aa	1:1	29:1	Kant	Gesammelte Schriften (Akademie-Ausgabe)
Ak	-	aa	1:1	29:1	Kant	Gesammelte Schriften (Akademie-Ausgabe)
Ak.	-	aa	1:1	29:1	Kant	Gesammelte Schriften (Akademie-Ausgabe)
Groundwork	-	aa	4:385	4:463	Kant	Groundwork of the Metaphysics of Morals
GMS	-	aa	4:385	4:463	Kant	Groundwork of the Metaphysics of Morals
Summa Theologica	-	summa	I q.1	III q.90	Aquinas	Summa Theologiae
Summa Theologiae	-	summa	I q.1	III q.90	Aquinas	Summa Theologiae
ST	-	summa	I q.1	III q.90	Aquinas	Summa Theologiae
DK	-	dk	1	90	Diels-Kranz	Die Fragmente der Vorsokratiker
""")
