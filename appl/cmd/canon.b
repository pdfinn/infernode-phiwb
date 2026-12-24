implement Canon;

#
# phil/canon [-t table] [file ...] - canonical citations in prose, read
# by rule and checked against the works they cite: Plato by Stephanus
# page and section (Republic 514a, Rep. I 349b-350c, Apology 40c-e),
# Aristotle by Bekker page, column and line (Metaphysics 1003a21,
# Sophistical Refutations 4, 165b32), the Critique of Pure Reason by its
# first and second editions (KrV A51/B75), Kant's other works by the
# Akademie edition's volume and page (Ak 4:421, GMS 4:421), the Summa by
# part, question and article (ST I q.2 a.3), the Presocratics by
# Diels-Kranz (DK 22 B 30).  The works, their names and abbreviations,
# and the first and last passage of each are the table's (-t, by default
# /lib/phil/canon: name, urn, system, first, last, author, title, a tab
# between; Plato's and Aristotle's from PerseusDL).  A finding at the
# citation's line:
#
#	x.md:4: canon/resolved: Republic 514a: Plato, Republic, Stephanus 514a, urn:cts:greekLit:tlg0059.tlg030:514a
#	x.md:9: canon/no-such-passage: Apology 52a: Plato, Apology runs from 17a to 42a
#	x.md:12: canon/unknown: Xen. 23a: an abbreviation the table does not have
#
# A Bekker citation is checked by page and column (the edition marks a
# line in five).  A title with no passage after it is not a citation,
# but it says whose a page with no title is, after it: (515c), cf.
# 1098a16, VII.14.1325b38, of the work last cited or in italics that has
# such a page, or else the last named.
# A title may be in italics (*Republic* 514a, *Rep.* 514a) and have a
# comma, a book or a chapter after it (NE I.7, 1097b24).
# With no file, standard input.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;
include "arg.m";

Canon: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

Work: adt {
	name:	string;
	urn:	string;
	sys:	string;
	first:	string;
	last:	string;
	author:	string;
	title:	string;
};

works: list of ref Work;	# longest name first
out: ref Iobuf;

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	bufio = load Bufio Bufio->PATH;
	arg := load Arg Arg->PATH;
	if(bufio == nil || arg == nil)
		fatal(sys->sprint("cannot load: %r"));
	arg->init(args);
	arg->setusage("phil/canon [-t table] [file ...]");
	table := "/lib/phil/canon";
	while((o := arg->opt()) != 0)
		case o {
		't' =>	table = arg->earg();
		* =>	arg->usage();
		}
	args = arg->argv();
	readtable(table);
	out = bufio->fopen(sys->fildes(1), Bufio->OWRITE);
	if(args == nil)
		scan("-", bufio->fopen(sys->fildes(0), Bufio->OREAD));
	for(; args != nil; args = tl args) {
		b := bufio->open(hd args, Bufio->OREAD);
		if(b == nil)
			fatal(sys->sprint("cannot open %s: %r", hd args));
		scan(hd args, b);
	}
	out.flush();
}

readtable(f: string)
{
	b := bufio->open(f, Bufio->OREAD);
	if(b == nil)
		fatal(sys->sprint("cannot open %s: %r", f));
	l: list of ref Work;
	while((s := b.gets('\n')) != nil) {
		if(s[0] == '#')
			continue;
		if(s[len s - 1] == '\n')
			s = s[0:len s - 1];
		(n, fl) := sys->tokenize(s, "\t");
		if(n < 7)
			continue;
		a := array[7] of string;
		for(i := 0; i < 7; i++) {
			a[i] = hd fl;
			fl = tl fl;
		}
		l = ref Work(a[0], a[1], a[2], a[3], a[4], a[5], a[6]) :: l;
	}
	# longest name first, so that Nicomachean Ethics is found before Ethics
	for(;;) {
		best: ref Work;
		rest: list of ref Work;
		for(m := l; m != nil; m = tl m)
			if(best == nil || len (hd m).name > len best.name)
				best = hd m;
		if(best == nil)
			break;
		for(m = l; m != nil; m = tl m)
			if(hd m != best)
				rest = hd m :: rest;
		works = best :: works;
		l = rest;
	}
	r: list of ref Work;
	for(m := works; m != nil; m = tl m)
		r = hd m :: r;
	works = r;
}

scan(file: string, b: ref Iobuf)
{
	n := 0;
	named: list of ref Work;	# cited, or in italics, last first
	plain: list of ref Work;	# named otherwise: Gorgias may be the man
	while((s := b.gets('\n')) != nil) {
		n++;
		last := -1;	# the end of the citation before, on this line
		for(i := 0; i < len s; ) {
			if(isdigit(s[i]) && (alone(s, i) || another(s, last, i))) {
				(bare, cite, msg, j) := ofnamed(named, s, i);
				if(bare == nil)
					(bare, cite, msg, j) = ofnamed(plain, s, i);
				if(bare == nil)
					(bare, cite, msg, j) = bypage(s, i);
				if(bare != nil) {
					out.puts(sys->sprint("%s:%d: canon/resolved: %s %s: %s\n", file, n, bare.name, cite, msg));
					last = i = j;
				} else
					while(i < len s && isdigit(s[i]))
						i++;
				continue;
			}
			# a name at a word's start
			if(i > 0 && letter(s[i-1])) {
				i++;
				continue;
			}
			(w, e) := match(s, i);
			if(w == nil) {
				j := unknown(s, i);
				if(j > i) {
					out.puts(sys->sprint("%s:%d: canon/unknown: %s: an abbreviation the table does not have\n", file, n, s[i:j]));
					i = j;
				} else
					i++;
				continue;
			}
			(ok, cite, msg, j) := locate(w, s, e);
			if(w.sys == "stephanus" || w.sys == "bekker")
				if(ok || (i > 0 && (s[i-1] == '*' || s[i-1] == '_')))
					named = w :: named;
				else if(w.name[len w.name-1] != '.')
					plain = w :: plain;
			if(ok == 0) {
				i = e;
				continue;
			}
			rule := "canon/resolved";
			if(ok < 0)
				rule = "canon/no-such-passage";
			out.puts(sys->sprint("%s:%d: %s: %s %s: %s\n", file, n, rule, w.name, cite, msg));
			last = i = j;
		}
	}
}

# Is the page at i one with no title: (515c), cf. 343c, VII.14.1325b38?
# Not if a title or a name the table does not have, or a word that says
# it is some other number, is before it.
alone(s: string, i: int): int
{
	if(!ispage(s, i) || i > 0 && (letter(s[i-1]) || dash(s[i-1])))
		return 0;
	(nil, j) := number(s, i);
	if(!letter(s[j]) || (j - i < 2 && !(i > 0 && s[i-1] == '(')))
		return 0;
	for(n := 0; n < 4; n++) {
		while(i > 0 && (s[i-1] == ' ' || s[i-1] == '*' || s[i-1] == '_' || s[i-1] == '.' || s[i-1] == ','))
			i--;
		for(j = i; j > 0 && (letter(s[j-1]) || isdigit(s[j-1]) || greek(s[j-1])); j--)
			;
		if(j == i)
			return 1;	# a bracket, a dash, or the line's beginning
		w := s[j:i];
		if(isbook(w)) {
			i = j;
			continue;
		}
		if(isdigit(w[0]) || len w == 1 && w[0] >= 'a' && w[0] <= 'e')
			return 1;	# another page
		return isin(w, OTHERWISE) == (w[0] >= 'A' && w[0] <= 'Z');
	}
	return 0;
}

# words with capitals that may stand before a page, and small ones that
# say it is no passage's
OTHERWISE := array[] of {
	"At", "In", "See", "Cf", "From", "Also", "And", "As", "Compare", "But", "Yet", "Thus", "So", "Then", "By",
	"With", "On", "Book", "Bk", "Books",
	"section", "sections", "page", "pages", "p", "pp", "note", "notes", "n", "nn", "figure", "fig", "table",
	"line", "lines", "number", "no", "chapter", "ch", "room", "appendix", "step", "part", "vol",
};

isin(w: string, a: array of string): int
{
	for(i := 0; i < len a; i++)
		if(a[i] == w)
			return 1;
	return 0;
}

# VII, 14, E, G3, Γ
isbook(w: string): int
{
	n := 0;
	if((w[0] >= 'A' && w[0] <= 'Z') || greek(w[0]))
		n = 1;
	for(i := n; i < len w && isdigit(w[i]); i++)
		;
	if(i == len w)
		return 1;
	for(i = 0; i < len w && roman(w[i]); i++)
		;
	return i == len w;
}

# a Bekker page of four figures is in one work only
bypage(s: string, i: int): (ref Work, string, string, int)
{
	(p, nil) := number(s, i);
	if(p >= 1000)
		for(l := works; l != nil; l = tl l)
			if((w := hd l).sys == "bekker" && w.name == w.title) {
				(ok, cite, msg, j) := bekker(w, s, i);
				if(ok > 0)
					return (w, cite, msg, j);
			}
	return (nil, nil, nil, i);
}

# does the page at i go on from the citation that ended at last: 100c-d,
# 101a; 514a and 515c?
another(s: string, last, i: int): int
{
	if(last < 0 || i <= last || i - last > 6)
		return 0;
	t := s[last:i];
	return t == ", " || t == "; " || t == " and " || t == " & " || t == ", cf. ";
}

# the work last named that has the page at i
ofnamed(l: list of ref Work, s: string, i: int): (ref Work, string, string, int)
{
	for(; l != nil; l = tl l) {
		w := hd l;
		(nil, m) := number(s, i);
		if(!ispage(s, i) || !letter(s[m]))
			break;
		ok, j: int;
		cite, msg: string;
		if(w.sys == "stephanus")
			(ok, cite, msg, j) = stephanus(w, s, i);
		else
			(ok, cite, msg, j) = bekker(w, s, i);
		if(ok > 0)
			return (w, cite, msg, j);
	}
	return (nil, nil, nil, i);
}

# the work whose name begins s at i, ending at a word's end
match(s: string, i: int): (ref Work, int)
{
	for(l := works; l != nil; l = tl l) {
		w := hd l;
		n := len w.name;
		dot := w.name[n - 1] == '.';
		e := i + n;
		if(e <= len s && s[i:e] == w.name) {
			if(e < len s && letter(s[e]) && !dot)
				continue;
			return (w, e);
		}
	}
	# Rep. as Rep before a page, or as *Rep*.
	for(l = works; l != nil; l = tl l) {
		w := hd l;
		n := len w.name;
		e := i + n - 1;
		if(w.name[n - 1] != '.' || e >= len s || s[i:e] != w.name[0:n-1])
			continue;
		if(s[e] == '*' || s[e] == '_') {
			if(e + 1 < len s && (s[e+1] == '.' || (s[e+1] == ' ' && e + 2 < len s && isdigit(s[e+2]))))
				return (w, e + 1);
		} else if(s[e] == ' ' && e + 1 < len s && isdigit(s[e+1]))
			return (w, e);
	}
	return (nil, i);
}

# the citation after work w's name, from e: 1 resolved, -1 no such
# passage, 0 none; what it cites, the finding's words, where it ends
locate(w: ref Work, s: string, e: int): (int, string, string, int)
{
	i := skipbook(s, e, w.sys);
	case w.sys {
	"stephanus" =>
		return stephanus(w, s, i);
	"bekker" =>
		return bekker(w, s, i);
	"krv" =>
		return krv(w, s, i);
	"aa" =>
		return aa(w, s, i);
	"summa" =>
		return summa(w, s, e);
	"dk" =>
		return dk(w, s, i);
	}
	return (0, nil, nil, e);
}

# past what may stand between a title and its passage: the end of its
# italics, a comma, and for Plato and Aristotle a book and a chapter
# (VII, I.1, Book II, Γ 4), to where a page with its letter begins
skipbook(s: string, i: int, system: string): int
{
	for(b := i; b < len s && (s[b] == '*' || s[b] == '_' || s[b] == ',' || s[b] == ' ' || s[b] == '\t'); b++)
		;
	if(system != "stephanus" && system != "bekker")
		return b;
	words := array[] of {"Book", "book", "Books", "books", "Bk.", "bk.", "Chapter", "chapter", "Ch.", "ch.", "at"};
	n := 0;		# books and chapters gone past
	for(j := i; j < len s && j - i < 40; ) {
		c := s[j];
		if(isdigit(c)) {
			if(ispage(s, j))
				return j;
			(nil, j) = number(s, j);
			if(j < len s && letter(s[j]) || ++n > 2)
				return b;
			continue;
		}
		if(letter(c) || greek(c)) {
			for(k := j; k < len s && (letter(s[k]) || greek(s[k])); k++)
				;
			if(k < len s && s[k] == '.')
				k++;
			w := s[j:k];
			for(m := 0; m < len words && words[m] != w; m++)
				;
			if(m == len words) {
				if(w[len w - 1] == '.')
					w = w[0:len w - 1];
				for(m = 0; m < len w && roman(w[m]); m++)
					;
				if((m < len w && !(len w == 1 && (greek(c) || c >= 'A' && c <= 'Z'))) || ++n > 2)
					return b;
			}
			j = k;
			continue;
		}
		case c {
		'*' or '_' or ',' or '.' or ' ' or '\t' or ':' =>
			j++;
		* =>
			return b;
		}
	}
	return b;
}

# does a page and its letter begin at i: 514a, 1003a21, 1003 a 21?
ispage(s: string, i: int): int
{
	(nil, j) := number(s, i);
	k := blanks(s, j);
	if(k >= len s || s[k] < 'a' || s[k] > 'e')
		return 0;
	if(k + 1 < len s && letter(s[k+1]))
		return 0;
	if(k == j)
		return 1;
	# apart, it is a page only if a line or the citation's end follows
	if(j - i < 2)
		return 0;
	if(k + 1 >= len s)
		return 1;
	case s[k+1] {
	')' or ';' or ',' or '.' or '\n' or '-' or '–' =>
		return 1;
	' ' =>
		return k + 2 < len s && isdigit(s[k+2]);
	}
	return isdigit(s[k+1]);
}

stephanus(w: ref Work, s: string, i: int): (int, string, string, int)
{
	(p, j) := number(s, i);
	if(p < 0 || !ispage(s, i))
		return (0, nil, nil, i);
	j = blanks(s, j);
	sec := s[j];
	j++;
	(nil, j) = number(s, j);	# a line
	start := string p + sec2(sec);
	cite := start;
	# a range: -e, -350c, 70c-72a
	k := j;
	if(k < len s && dash(s[k])) {
		(p2, k2) := number(s, k + 1);
		if(k2 < len s && s[k2] >= 'a' && s[k2] <= 'e') {
			if(p2 < 0) {
				p2 = p;
				if(s[k2] < sec)	# 255e-b is to 256b
					p2++;
			}
			cite = start + "-" + string p2 + sec2(s[k2]);
			k2++;
			(nil, k2) = number(s, k2);
			j = k2;
		}
	}
	(fp, fs) := page(w.first);
	(lp, ls) := page(w.last);
	if(p < fp || p > lp || (p == fp && sec < fs) || (p == lp && sec > ls))
		return (-1, cite, sys->sprint("%s, %s runs from %s to %s", w.author, w.title, w.first, w.last), j);
	return (1, cite, sys->sprint("%s, %s, Stephanus %s, %s:%s", w.author, w.title, cite, w.urn, start), j);
}

sec2(c: int): string
{
	r := "";
	r[0] = c;
	return r;
}

bekker(w: ref Work, s: string, i: int): (int, string, string, int)
{
	(p, j) := number(s, i);
	if(p < 0 || !ispage(s, i))
		return (0, nil, nil, i);
	j = blanks(s, j);
	if(s[j] != 'a' && s[j] != 'b')
		return (0, nil, nil, i);
	col := s[j];
	j++;
	if(j + 1 < len s && s[j] == ' ' && isdigit(s[j+1]) && !ispage(s, j + 1))
		j++;
	(ln, j2) := number(s, j);
	cite := string p + sec2(col);
	if(ln >= 0)
		cite += string ln;
	j = j2;
	if(j < len s && dash(s[j])) {
		k := j + 1;
		while(k < len s && (isdigit(s[k]) || s[k] == 'a' || s[k] == 'b'))
			k++;
		if(k > j + 1) {
			cite += "-" + s[j+1:k];
			j = k;
		}
	}
	(fp, fc) := page(w.first);
	(lp, lc) := page(w.last);
	if(p < fp || p > lp || (p == fp && col < fc) || (p == lp && col > lc))
		return (-1, cite, sys->sprint("%s, %s runs from %s to %s", w.author, w.title, w.first, w.last), j);
	msg := sys->sprint("%s, %s, Bekker %s", w.author, w.title, cite);
	if(w.urn != "-")
		msg += ", " + w.urn;
	return (1, cite, msg, j);
}

# KrV A51/B75, A 51/B 75, B75
krv(w: ref Work, s: string, i: int): (int, string, string, int)
{
	a := -1;
	b := -1;
	j := i;
	if(j < len s && s[j] == 'A') {
		(a, j) = number(s, blanks(s, j + 1));
		if(a < 0)
			return (0, nil, nil, i);
		j = blanks(s, j);
		if(j < len s && s[j] == '/')
			j = blanks(s, j + 1);
	}
	if(j < len s && s[j] == 'B') {
		k := j;
		(b, j) = number(s, blanks(s, j + 1));
		if(b < 0)
			j = k;
	}
	if(a < 0 && b < 0)
		return (0, nil, nil, i);
	cite := "";
	if(a >= 0)
		cite = "A" + string a;
	if(b >= 0) {
		if(cite != "")
			cite += "/";
		cite += "B" + string b;
	}
	if(a > 856 || b > 884 || a == 0 || b == 0)
		return (-1, cite, "the first edition runs to A856, the second to B884", j);
	return (1, cite, sys->sprint("%s, %s, %s", w.author, w.title, cite), j);
}

# Ak 4:421, GMS 4:421
aa(w: ref Work, s: string, i: int): (int, string, string, int)
{
	(v, j) := number(s, i);
	if(v < 0 || j >= len s || s[j] != ':')
		return (0, nil, nil, i);
	(p, k) := number(s, j + 1);
	if(p < 0)
		return (0, nil, nil, i);
	cite := string v + ":" + string p;
	(fv, fp) := volpage(w.first);
	(lv, lp) := volpage(w.last);
	if(v < fv || v > lv || (v == fv && p < fp) || (w.name != "AA" && w.name != "Ak" && w.name != "Ak." && v == lv && p > lp))
		return (-1, cite, sys->sprint("%s, %s runs from %s to %s", w.author, w.title, w.first, w.last), k);
	return (1, cite, sys->sprint("%s, %s, Akademie-Ausgabe %s", w.author, w.title, cite), k);
}

# ST I q.2 a.3, Summa Theologica I, tr. ..., q.2 a.3: the part after the
# name, then a question and an article on the same line
summa(w: ref Work, s: string, e: int): (int, string, string, int)
{
	i := blanks(s, e);
	part := "";
	for(;;) {
		if(prefix(s, i, "I-II") || prefix(s, i, "II-II")) {
			j := i;
			while(j < len s && (s[j] == 'I' || s[j] == '-'))
				j++;
			part = s[i:j];
			i = j;
			break;
		}
		j := i;
		while(j < len s && (s[j] == 'I'))
			j++;
		if(j > i && (j >= len s || !letter(s[j]))) {
			part = s[i:j];
			i = j;
		}
		break;
	}
	if(part == "")
		return (0, nil, nil, e);
	q := -1;
	a := -1;
	end := i;
	for(k := i; k < len s && k < i + 160; k++) {
		if(q < 0 && s[k] == 'q' && (k == 0 || !letter(s[k-1]))) {
			m := k + 1;
			if(m < len s && s[m] == '.')
				m++;
			(q, end) = number(s, blanks(s, m));
			if(q >= 0)
				k = end - 1;
			continue;
		}
		if(q >= 0 && s[k] == 'a' && (k == 0 || !letter(s[k-1])) && k + 1 < len s && (s[k+1] == '.' || isdigit(s[k+1]) || s[k+1] == ' ')) {
			m := k + 1;
			if(m < len s && s[m] == '.')
				m++;
			(a, end) = number(s, blanks(s, m));
			if(a >= 0)
				break;
		}
	}
	if(q < 0)
		return (0, nil, nil, e);
	cite := part + " q." + string q;
	if(a >= 0)
		cite += " a." + string a;
	max := 0;
	case part {
	"I" =>	max = 119;
	"I-II" =>	max = 114;
	"II-II" =>	max = 189;
	"III" =>	max = 90;
	}
	if(max == 0 || q < 1 || q > max)
		return (-1, cite, sys->sprint("%s, %s: part %s has %d questions", w.author, w.title, part, max), end);
	return (1, cite, sys->sprint("%s, %s, %s", w.author, w.title, cite), end);
}

# DK 22 B 30
dk(w: ref Work, s: string, i: int): (int, string, string, int)
{
	(c, j) := number(s, i);
	if(c < 0)
		return (0, nil, nil, i);
	j = blanks(s, j);
	if(j >= len s || (s[j] != 'A' && s[j] != 'B' && s[j] != 'C'))
		return (0, nil, nil, i);
	kind := s[j];
	(f, k) := number(s, blanks(s, j + 1));
	if(f < 0)
		return (0, nil, nil, i);
	cite := string c + " " + sec2(kind) + " " + string f;
	if(c < 1 || c > 90)
		return (-1, cite, "Diels-Kranz has 90 chapters", k);
	return (1, cite, sys->sprint("%s, %s, %s", w.author, w.title, cite), k);
}

# an abbreviation the table lacks, before what reads as a Stephanus or
# Bekker number: a capital, up to six letters, a full stop, a page
unknown(s: string, i: int): int
{
	if(i >= len s || s[i] < 'A' || s[i] > 'Z')
		return i;
	j := i + 1;
	while(j < len s && s[j] >= 'a' && s[j] <= 'z' && j - i <= 6)
		j++;
	if(j - i < 2 || j >= len s || s[j] != '.')
		return i;
	k := blanks(s, j + 1);
	(p, m) := number(s, k);
	if(p < 0 || p > 1500 || m >= len s || m - k < 2)
		return i;
	if(s[m] < 'a' || s[m] > 'e')
		return i;
	if(m + 1 < len s && letter(s[m+1]))
		return i;
	return m + 1;
}

page(s: string): (int, int)
{
	(p, j) := number(s, 0);
	c := 0;
	if(j < len s)
		c = s[j];
	return (p, c);
}

volpage(s: string): (int, int)
{
	(v, j) := number(s, 0);
	p := 0;
	if(j < len s && s[j] == ':')
		(p, nil) = number(s, j + 1);
	return (v, p);
}

number(s: string, i: int): (int, int)
{
	j := i;
	while(j < len s && isdigit(s[j]))
		j++;
	if(j == i)
		return (-1, i);
	return (int s[i:j], j);
}

blanks(s: string, i: int): int
{
	while(i < len s && (s[i] == ' ' || s[i] == '\t'))
		i++;
	return i;
}

prefix(s: string, i: int, p: string): int
{
	return i + len p <= len s && s[i:i+len p] == p;
}

dash(c: int): int
{
	return c == '-' || c == '–' || c == '—';
}

isdigit(c: int): int
{
	return c >= '0' && c <= '9';
}

letter(c: int): int
{
	return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
}

roman(c: int): int
{
	case c {
	'I' or 'V' or 'X' or 'L' or 'i' or 'v' or 'x' =>
		return 1;
	}
	return 0;
}

greek(c: int): int
{
	return c >= 16r391 && c <= 16r3C9;
}

fatal(s: string)
{
	sys->fprint(sys->fildes(2), "phil/canon: %s\n", s);
	raise "fail:error";
}
