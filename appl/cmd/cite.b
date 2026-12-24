implement Cite;

#
# phil/cite [-px] [-s sources] [-w web] [file ...] - references looked up
# in library catalogues, and compared with the record by rule.  A file is
# BibTeX, or free text: a reference to a line, or several on one with
# semicolons between.  A finding at the reference's line:
#
#	r.txt:1: cite/found: Kenny, The Five Ways (1969): openlibrary /works/OL6581223W
#	r.txt:2: cite/year-differs: Annas, ... (1980): openlibrary ... has 1981
#	r.txt:3: cite/not-indexed: ...: not in crossref, openlibrary, openalex
#
# The other rules: title-differs, author-differs, author-unnamed, journal-differs,
# volume-differs, page-differs (the record, but for that), retracted,
# doi-mismatch (the DOI is another work's), no-such-doi (registered
# nowhere), unanswered (not found, but a catalogue did not answer) and
# unparsed (no author and title could be made out).  Not-indexed is no
# finding that the work was made up: many old and small-press books are
# in no catalogue that answers programs.
#
# The catalogues are a table's, /lib/phil/sources or -s; each is asked
# through webfs(4), at /mnt/web or -w.  -p prints how each reference was
# read, a tab between: file:line, authors, title, year, container,
# volume, page, doi; and asks nothing.  -x raises a status if anything
# but found is said.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;
include "arg.m";
include "json.m";
	json: JSON;
	JValue: import json;

Cite: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

Ref: adt {
	file:	string;
	line:	int;
	text:	string;
	authors:	list of string;	# surnames
	title:	string;
	year:	string;
	box:	string;		# the journal or book it is in
	whole:	int;		# a book
	inbook:	int;		# box is a book, or title is of a book a part is in
	volume:	string;
	page:	string;
	doi:	string;
};

Rec: adt {
	src:	string;
	id:	string;
	title:	string;
	authors:	list of string;	# whole names
	years:	list of string;
	box:	string;
	volume:	string;
	page:	string;
	article:	int;
	retracted:	int;
};

Source: adt {
	name:	string;
	kind:	string;
	url:	string;
	last:	int;		# when it was last asked
	fails:	int;		# times in a row it has not answered; Tired is enough
};

Tired: con 3;

Asked: adt {
	url:	string;
	code:	int;
	body:	string;
};

out: ref Iobuf;
sources: list of ref Source;
asked: list of ref Asked;
web := "/mnt/web";
pflag, bad: int;

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	bufio = load Bufio Bufio->PATH;
	json = load JSON JSON->PATH;
	arg := load Arg Arg->PATH;
	if(bufio == nil || arg == nil || json == nil)
		fatal(sys->sprint("cannot load: %r"));
	json->init(bufio);
	arg->init(args);
	arg->setusage("phil/cite [-px] [-s sources] [-w web] [file ...]");
	table := "/lib/phil/sources";
	xflag := 0;
	while((o := arg->opt()) != 0)
		case o {
		'p' =>	pflag = 1;
		's' =>	table = arg->earg();
		'w' =>	web = arg->earg();
		'x' =>	xflag = 1;
		* =>	arg->usage();
		}
	args = arg->argv();
	if(!pflag) {
		readsources(table);
		if(sys->open(web + "/clone", Sys->OREAD) == nil)
			fatal(sys->sprint("no web at %s: %r (start webfs)", web));
	}
	out = bufio->fopen(sys->fildes(1), Bufio->OWRITE);
	if(args == nil)
		check("-");
	for(; args != nil; args = tl args)
		check(hd args);
	out.flush();
	if(xflag && bad)
		raise "fail:findings";
}

readsources(f: string)
{
	b := bufio->open(f, Bufio->OREAD);
	if(b == nil)
		fatal(sys->sprint("cannot open %s: %r", f));
	l: list of ref Source;
	while((s := b.gets('\n')) != nil) {
		if(s[0] == '#')
			continue;
		(n, fl) := sys->tokenize(s, "\t\n");
		if(n == 0)
			continue;
		if(n != 3)
			fatal(sys->sprint("%s: a source is a name, a kind and a request, a tab between: %s", f, s));
		k := hd tl fl;
		case k {
		"crossref" or "openlibrary" or "openalex" or "doi-crossref" or "doi-handle" =>
			;
		* =>
			fatal(sys->sprint("%s: no way to read a source of kind %s", f, k));
		}
		l = ref Source(hd fl, k, hd tl tl fl, 0, 0) :: l;
	}
	for(; l != nil; l = tl l)
		sources = hd l :: sources;
	if(sources == nil)
		fatal(f + " names no source");
}

check(file: string)
{
	b: ref Iobuf;
	if(file == "-")
		b = bufio->fopen(sys->fildes(0), Bufio->OREAD);
	else
		b = bufio->open(file, Bufio->OREAD);
	if(b == nil)
		fatal(sys->sprint("cannot open %s: %r", file));
	s := "";
	while((l := b.gets('\n')) != nil)
		s += l;
	refs: list of ref Ref;
	if(bibtex(s))
		refs = readbib(file, s);
	else
		refs = readtext(file, s);
	for(; refs != nil; refs = tl refs) {
		if(pflag)
			show(hd refs);
		else
			lookup(hd refs);
		out.flush();
	}
}

show(r: ref Ref)
{
	a := "";
	for(l := r.authors; l != nil; l = tl l) {
		if(a != nil)
			a += ", ";
		a += hd l;
	}
	out.puts(sys->sprint("%s:%d\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", r.file, r.line, dash(a), dash(r.title), dash(r.year),
		dash(r.box), dash(r.volume), dash(r.page), dash(r.doi)));
}

dash(s: string): string
{
	if(s == nil)
		return "-";
	return s;
}

say(r: ref Ref, rule, msg: string)
{
	if(rule != "found")
		bad = 1;
	out.puts(sys->sprint("%s:%d: cite/%s: %s: %s\n", r.file, r.line, rule, name(r), msg));
}

# the reference, short
name(r: ref Ref): string
{
	if(r.title == nil)
		return cut(r.text, 60);
	s := "";
	if(r.authors != nil) {
		s = hd r.authors;
		if(tl r.authors != nil)
			s += " et al.";
		s += ", ";
	}
	s += cut(r.title, 60);
	if(r.year != nil)
		s += " (" + r.year + ")";
	return s;
}

cut(s: string, n: int): string
{
	if(len s <= n)
		return s;
	while(n > 0 && s[n] != ' ')
		n--;
	return s[0:n] + " ...";
}

#
# reading references: free text
#
readtext(file, s: string): list of ref Ref
{
	l: list of ref Ref;
	line := 1;
	for(i := 0; i < len s; ) {
		for(e := i; e < len s && s[e] != '\n'; e++)
			;
		t := trim(s[i:e]);
		if(t != nil && t[0] != '#') {
			t = unlist(t);
			while(t != nil) {
				one: string;
				(one, t) = semicolon(t);
				one = trim(one);
				if(one == nil)
					continue;
				# ––– is the author of the reference before
				for(k := 0; k < len one && (one[k] == '–' || one[k] == '—' || one[k] == '-' || one[k] == '_'); k++)
					;
				again := "";
				if(k > 0 && l != nil)
					for(a := (hd l).authors; a != nil; a = tl a) {
						if(again != nil)
							again += " and ";
						again += hd a;
					}
				if(again != nil)
					one = again + one[k:];
				l = readref(file, line, one) :: l;
			}
		}
		line++;
		i = e + 1;
	}
	return rev(l);
}

rev(l: list of ref Ref): list of ref Ref
{
	r: list of ref Ref;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

# without a list's mark: - * [3] 3.
unlist(s: string): string
{
	i := 0;
	if(len s > 2 && (s[0] == '-' || s[0] == '*' || s[0] == '•') && s[1] == ' ')
		i = 2;
	else if(s[0] == '[') {
		for(i = 1; i < len s && digit(s[i]); i++)
			;
		if(i == 1 || i == len s || s[i] != ']')
			i = 0;
		else
			i++;
	} else {
		for(; i < len s && digit(s[i]); i++)
			;
		if(i == 0 || i > 3 || i + 1 >= len s || s[i] != '.' || s[i+1] != ' ')
			i = 0;
		else
			i++;
	}
	return trim(s[i:]);
}

# up to a semicolon outside quotation marks and brackets
semicolon(s: string): (string, string)
{
	q := 0;
	depth := 0;
	for(i := 0; i < len s; i++)
		case s[i] {
		'"' =>	q = !q;
		'“' or '(' or '[' =>	depth++;
		'”' or ')' or ']' =>
			if(depth > 0)
				depth--;
		';' =>
			if(!q && depth == 0)
				return (s[0:i], s[i+1:]);
		}
	return (s, nil);
}

readref(file: string, line: int, s: string): ref Ref
{
	r := ref Ref(file, line, s, nil, nil, nil, nil, 0, 0, nil, nil, nil);
	(s, r.doi) = takedoi(s);
	for(k := 0; k < 3; k++) {
		w := ("see " :: "e.g. " :: "cf. " :: "standard;" :: nil);
		for(; w != nil; w = tl w)
			if(prefix(lower(s), hd w))
				s = trim(s[len hd w:]);
	}
	# (ed.) among the names, before a year or a title
	for(b := 0; b < len s && !digit(s[b]) && s[b] != '"' && s[b] != '“' && s[b] != '*'; b++)
		;
	s = unbracket(s[0:b]) + s[b:];
	(yp, ye, year) := yearafter(s);
	if(yp < 0)
		(yp, ye, year) = findyear(s);
	r.year = year;
	# the title in quotation marks: an article or a part of a book
	(q0, q1, qe) := quotation(s);
	if(q0 >= 0 && emphatic(s, q0))
		q0 = -1;
	before := "";
	if(q0 >= 0) {
		before = trim(beforeyear(s[0:q0]));
		(a, n) := names(before, 1);
		# a remark in quotation marks is not a title: it does not
		# follow the names
		if(a != nil && n < len before - 2)
			q0 = -1;
		r.authors = a;
	}
	if(q0 >= 0 && r.authors != nil) {
		r.title = tidy(s[q0+1:q1]);
		aft := trim(s[qe:]);
		while(aft != nil && (aft[0] == ',' || aft[0] == '.'))
			aft = trim(aft[1:]);
		if(prefix(lower(aft), "in ") || prefix(lower(aft), "in: ")) {
			r.inbook = 1;
			aft = trim(aft[3:]);
		}
		where(r, aft);
		return r;
	}
	# Kenny, A. (1969). The Five Ways. ...
	# or Kenny, A., 1969, The Five Ways, ...
	if(yp > 0 && ye < len s && (s[ye] == '.' || s[ye] == ':' || s[ye] == ',') && titled1(rest := trim(s[ye+1:]))) {
		head := trim(s[0:yp]);
		(a, n) := names(head, 1);
		if(a != nil && n >= len head - 1) {
			r.authors = a;
			(t, more) := titleof(rest);
			r.title = tidy(t);
			more = trim(more);
			if(prefix(more, "In ")) {
				r.inbook = 1;
				more = nil;
			}
			where(r, more);
			r.whole = r.volume == nil && !r.inbook;
			return r;
		}
	}
	(a, n) := names(s, 0);
	r.authors = nil;
	if(a == nil)
		return r;
	r.authors = a;
	rest = s[n:];
	while(rest != nil && (rest[0] == ',' || rest[0] == '.' || rest[0] == ':' || rest[0] == ' '))
		rest = rest[1:];
	if(prefix(rest, "in ")) {
		r.inbook = 1;
		rest = trim(rest[3:]);
	}
	end := yp - n - (len s - n - len rest);
	if(yp >= 0 && s[yp] == '(' && end > 0)
		rest = rest[0:end];
	else
		(rest, nil) = sentence(rest);
	r.title = tidy(locator(rest));
	r.whole = !r.inbook;
	# an abbreviation and a passage is no title
	up := 0;
	low := 0;
	for(i := 0; i < len r.title; i++)
		if(r.title[i] >= 'a' && r.title[i] <= 'z')
			low++;
		else if(r.title[i] >= 'A' && r.title[i] <= 'Z')
			up++;
	if(low < 4 || low < up)
		r.title = nil;
	return r;
}

# could a title begin s?  A capital, a figure or emphasis, and not a
# chapter's or a page's number
titled1(s: string): int
{
	if(s == nil)
		return 0;
	if(s[0] == '*' || s[0] == '_')
		return 1;
	(nil, w) := blankword(s, 0);
	return (cap(s) || digit(s[0])) && !passage(w);
}

# the title s begins with, and what follows: to the end of its
# emphasis, to where a place and publisher begin (, Oxford: Clarendon
# Press), or to a full stop
titleof(s: string): (string, string)
{
	if(s[0] == '*' || s[0] == '_') {
		for(i := 1; i < len s; i++)
			if(s[i] == s[0])
				return (s[1:i], s[i+1:]);
	}
	(t, more) := sentence(s);
	for(i := 0; i < len t; i++)
		if(t[i] == ',' && place(t[i+1:]))
			return (t[0:i], nil);
	return (t, more);
}

# Oxford: Clarendon Press; New York: Harper
place(s: string): int
{
	n := 0;
	for(i := blanks(s, 0); i < len s && n < 4; n++) {
		(w, j) := word(s, i);
		if(w == nil || !cap(w))
			return 0;
		if(j < len s && s[j] == ':')
			return 1;
		while(j < len s && (s[j] == ' ' || s[j] == ',' || s[j] == '.' || s[j] == '&'))
			j++;
		i = j;
	}
	return 0;
}

# without what is in brackets and has no figure in it: (ed.), (trans.)
unbracket(s: string): string
{
	r := "";
	for(i := 0; i < len s; i++) {
		if(s[i] == '(') {
			num := 0;
			for(j := i; j < len s && s[j] != ')'; j++)
				if(digit(s[j]))
					num = 1;
			if(!num && j < len s) {
				i = j;
				r = trim(r);
				continue;
			}
		}
		r[len r] = s[i];
	}
	return r;
}

# is s[i] inside emphasis?  *Morality and the 'Ought'*
emphatic(s: string, i: int): int
{
	n := 0;
	for(k := 0; k < i; k++)
		if(s[k] == '*' || s[k] == '_')
			n++;
	return n % 2;
}

# a DOI, and the reference without it
takedoi(s: string): (string, string)
{
	for(i := 0; i + 8 < len s; i++) {
		if(s[i:i+3] != "10." || !digit(s[i+3]) || (i > 0 && (digit(s[i-1]) || letter(s[i-1]))))
			continue;
		for(j := i + 3; j < len s && digit(s[j]); j++)
			;
		if(j - i < 7 || j == len s || s[j] != '/')
			continue;
		for(e := j; e < len s && s[e] != ' ' && s[e] != '\t' && s[e] != '"' && s[e] != '>' && s[e] != '}'; e++)
			;
		d := s[i:e];
		while(d != nil && ((c := d[len d - 1]) == '.' || c == ',' || c == ';' || (c == ')' && !has(d, '('))))
			d = d[0:len d - 1];
		b := i;
		while(b > 0 && s[b-1] != ' ')
			b--;
		if(b >= 5 && lower(s[b-5:b]) == "doi: ")
			b -= 5;
		return (trim(s[0:b]) + s[i+len d:], d);
	}
	return (s, nil);
}

has(s: string, c: int): int
{
	for(i := 0; i < len s; i++)
		if(s[i] == c)
			return 1;
	return 0;
}

# the year: in brackets if any is, or the last; where it begins and ends
# (the brackets with it)
findyear(s: string): (int, int, string)
{
	b := -1;
	e := -1;
	y := "";
	for(i := 0; i + 4 <= len s; i++) {
		if(!isyear(s, i))
			continue;
		for(o := i - 1; o >= 0 && s[o] != '(' && s[o] != ')'; o--)
			;
		if(o >= 0 && s[o] == '(' && i - o < 14) {
			for(c := i; c < len s && s[c] != ')'; c++)
				;
			if(c < len s && c - i < 14)
				return (o, c + 1, s[i:i+4]);
		}
		b = i;
		e = i + 4;
		y = s[i:i+4];
	}
	return (b, e, y);
}

# the year that comes after the names, before the title: Tuck, R., 1993,
# Philosophy and Government 1572–1651
yearafter(s: string): (int, int, string)
{
	for(i := 4; i + 4 <= len s; i++)
		if(isyear(s, i)) {
			head := trim(s[0:i]);
			(a, n) := names(head, 1);
			if(s[i-1] != '(' && a != nil && n >= len head - 1)
				return (i, i + 4, s[i:i+4]);
			break;
		}
	return (-1, -1, nil);
}

isyear(s: string, i: int): int
{
	for(k := 0; k < 4; k++)
		if(!digit(s[i+k]))
			return 0;
	if(i > 0 && (digit(s[i-1]) || letter(s[i-1]) || s[i-1] == '-' || s[i-1] == '–' || s[i-1] == ':'))
		return 0;
	if(i + 4 < len s && (digit(s[i+4]) || (letter(s[i+4]) && !(s[i+4] >= 'a' && s[i+4] <= 'd' && (i + 5 == len s || !letter(s[i+5]))))))
		return 0;
	n := int s[i:i+4];
	return n >= 1450 && n < 2100;
}

beforeyear(s: string): string
{
	(b, nil, nil) := findyear(s);
	if(b > 0)
		return s[0:b];
	return s;
}

# a quotation of the title: its marks' places, and past the second
quotation(s: string): (int, int, int)
{
	for(i := 0; i < len s; i++) {
		c := 0;
		case s[i] {
		'"' =>	c = '"';
		'“' =>	c = '”';
		'‘' =>	c = '’';
		* =>	continue;
		}
		for(j := i + 1; j < len s; j++)
			if(s[j] == c && !(c == '’' && j + 1 < len s && letter(s[j+1]))) {
				if(j - i > 4)
					return (i, j, j + 1);
				break;
			}
	}
	return (-1, -1, -1);
}

#
# the names s begins with, as surnames, and where they end: A. Kenny;
# G. E. M. Anscombe and P. Geach; Kenny, A., & Geach, P.; Kenny,
# Anthony.; Anthony Kenny; Kenny.  All is set when s is names alone.
#
names(s: string, all: int): (list of string, int)
{
	l: list of string;
	i := blanks(s, 0);
	end := i;
	for(;;) {
		(sur, j) := onename(s, i, all, l != nil);
		if(sur == nil)
			break;
		l = sur :: l;
		end = j;
		k := blanks(s, j);
		if(k < len s && s[k] == ',')
			k = blanks(s, k + 1);
		sep := k > blanks(s, j);
		if(prefix(s[k:], "et al")) {
			for(end = k + 5; end < len s && s[end] == '.'; end++)
				;
			break;
		}
		if(prefix(s[k:], "and ") || prefix(s[k:], "und ") || prefix(s[k:], "et ")) {
			while(s[k] != ' ')
				k++;
			sep = 2;
		} else if(k < len s && s[k] == '&') {
			k++;
			sep = 2;
		}
		k = blanks(s, k);
		if(!sep || k == len s)
			break;
		# after a comma, only another name with initials: A. Kenny, P. Geach
		if(sep == 1 && !all) {
			(nil, m) := initials(s, k);
			if(m == k)
				break;
		}
		i = k;
	}
	r: list of string;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return (r, end);
}

onename(s: string, i, all, more: int): (string, int)
{
	(n, j) := initials(s, i);
	if(n > 0) {
		(w, k) := surname(s, j);
		if(w == nil)
			return (nil, i);
		return (w, k);
	}
	(w, k) := surname(s, i);
	if(w == nil)
		return (nil, i);
	# Kenny A.
	(n, j) = initials(s, blanks(s, k));
	if(n > 0) {
		(x, nil) := surname(s, j);
		if(x == nil)
			return (w, j);
	}
	# Kenny, A. or Kenny, Anthony. or Kenny, Anthony J. P.
	if(k < len s && s[k] == ',') {
		m := blanks(s, k + 1);
		(n, j) = initials(s, m);
		if(n > 0) {
			# Kenny, A. Kenny: the initials are the next name's
			(y, ye) := surname(s, j);
			if(y == nil)
				return (w, j);
			if(!more && all)	# Velleman, J. David
				return (w, ye);
			return (w, k);
		}
		(g, e) := word(s, m);
		if(g != nil && cap(g) && e < len s) {
			(n, j) = initials(s, blanks(s, e));
			if(n > 0)
				e = j;
			# McCallum, James Ramsay
			for(t := 0; all && t < 3 && e < len s && s[e] == ' '; t++) {
				(g, j) = word(s, blanks(s, e));
				if(!cap(g))
					break;
				e = j;
			}
			if(all || s[e] == '.' || s[e-1] == '.')
				return (w, e);
		}
		return (w, k);
	}
	# Anthony Kenny; Anthony J. P. Kenny
	last := w;
	at := k;
	for(t := 0; t < 3; t++) {
		m := blanks(s, at);
		(nil, m) = initials(s, m);
		(g, e) := surname(s, m);
		if(g == nil || m == at)
			break;
		last = g;
		at = e;
		# González Quintero, C.: a surname of two words
		if(all && at < len s && s[at] == ',') {
			(n, j) = initials(s, blanks(s, at + 1));
			if(n > 0) {
				(z, nil) := surname(s, j);
				if(z == nil)
					return (s[i:at], j);
			}
		}
	}
	if(at < len s && s[at] == '.')
		return (last, at);
	if(at < len s && s[at] != ',' && s[at] != ':' && !prefix(s[at:], " and ") && !prefix(s[at:], " &") && !all)
		return (nil, i);
	return (last, at);
}

# A. J. P. and J.-P.: how many, and past them
initials(s: string, i: int): (int, int)
{
	n := 0;
	while(i + 1 < len s && s[i] >= 'A' && s[i] <= 'Z' && s[i+1] == '.') {
		n++;
		i += 2;
		if(i < len s && s[i] == '-')
			i++;
		else
			i = blanks(s, i);
	}
	return (n, i);
}

# a surname with what goes before it: van Fraassen, de la Mettrie
surname(s: string, i: int): (string, int)
{
	b := i;
	for(;;) {
		(w, j) := word(s, i);
		if(w == nil)
			return (nil, b);
		case w {
		"van" or "von" or "de" or "der" or "den" or "la" or "le" or "du" or "di" or "da" or "ter" =>
			i = blanks(s, j);
		* =>
			if(!cap(w) || article(w) || len w < 2)
				return (nil, b);
			return (s[b:j], j);
		}
	}
}

article(w: string): int
{
	case w {
	"The" or "An" or "On" or "In" or "Of" or "Reply" or "See" =>
		return 1;
	}
	return 0;
}

word(s: string, i: int): (string, int)
{
	for(j := i; j < len s && (letter(s[j]) || ((s[j] == '-' || s[j] == '\'' || s[j] == '’') && j > i && j + 1 < len s && letter(s[j+1]))); j++)
		;
	if(j == i)
		return (nil, i);
	return (s[i:j], j);
}

cap(s: string): int
{
	return s != nil && ((s[0] >= 'A' && s[0] <= 'Z') || (s[0] >= 16rC0 && s[0] <= 16rDE) || (s[0] >= 16r100 && fold(s[0]) != s[0]));
}

# up to a full stop that ends a sentence, and what follows
sentence(s: string): (string, string)
{
	for(i := 1; i < len s; i++)
		if((s[i] == '.' || s[i] == '?') && (i + 1 == len s || s[i+1] == ' ') && !(s[i-1] >= 'A' && s[i-1] <= 'Z' && (i < 2 || !letter(s[i-2])))) {
			e := i;
			if(s[i] == '?')
				e++;
			return (s[0:e], s[i+1:]);
		}
	return (s, nil);
}

# a title without what follows it: a passage, a chapter, an editor
locator(s: string): string
{
	for(i := 0; i < len s; i++) {
		if(s[i] == '(' && i > 3)
			return s[0:i];
		if(s[i] != ' ' && s[i] != ',')
			continue;
		t := lower(trim(s[i+1:]));
		if(t == nil)
			break;
		for(w := "ch. " :: "chap" :: "sect" :: "pp. " :: "p. " :: "pt. " :: "vol. " :: "bk. " :: "§" :: "tr. " :: "trans. " :: "ed. " :: "eds. " :: "edited by" :: "translated by" :: "q." :: nil; w != nil; w = tl w)
			if(prefix(t, hd w))
				return s[0:i];
		# III.xiii, I.67, 293c, 22: but not a title's own 1984 at its start
		(nil, x) := blankword(s, i + 1);
		if(x != nil && i > 0 && passage(x))
			return s[0:i];
	}
	return s;
}

blankword(s: string, i: int): (int, string)
{
	i = blanks(s, i);
	for(j := i; j < len s && s[j] != ' ' && s[j] != ','; j++)
		;
	return (j, s[i:j]);
}

passage(w: string): int
{
	num := 0;
	dot := 0;
	for(i := 0; i < len w; i++)
		case w[i] {
		'0' to '9' =>	num = 1;
		'.' or ':' =>	dot = 1;
		'I' or 'V' or 'X' or 'L' or 'i' or 'v' or 'x' or 'l' or 'a' to 'e' or '-' or '–' =>	;
		* =>	return 0;
		}
	return num || dot && w[0] >= 'A' && w[0] <= 'Z' && len w > 2;
}

# journal, volume and page: The Philosophical Review 71 (1962), 3-32
where(r: ref Ref, s: string)
{
	# in R. Kraut (ed.), *The Cambridge Companion to Plato*
	if(r.inbook)
		for(m := 0; m < len s; m++)
			if(s[m] == '*' || s[m] == '_') {
				(t, nil) := titleof(s[m:]);
				r.box = tidy(t);
				return;
			}
	s = strip(s);
	i := 0;
	while(i < len s && !digit(s[i]) && s[i] != '(' && s[i] != ':')
		i++;
	b := tidy(s[0:i]);
	for(w := ", vol" :: ", Vol" :: ", no" :: ", pp" :: ", ed" :: ", p" :: nil; w != nil; w = tl w)
		for(k := 0; k + len hd w <= len b; k++)
			if(b[k:k+len hd w] == hd w && (k + len hd w == len b || b[k+len hd w] == '.' || b[k+len hd w] == ' ')) {
				b = b[0:k];
				break;
			}
	r.box = b;
	if(r.inbook || i == len s || !digit(s[i]))
		return;
	(n, j) := number(s, i);
	if(n != r.year || len n != 4)
		r.volume = n;
	# past an issue, a year, pp.: the first page
	for(depth := 0; j < len s; j++) {
		if(s[j] == '(')
			depth++;
		else if(s[j] == ')')
			depth--;
		else if(depth == 0 && s[j] == '.' && j + 1 < len s && digit(s[j+1]))	# 88.4
			(nil, j) = number(s, j + 1);
		if(j < len s && depth == 0 && digit(s[j]) && !isyearat(s, j, r.year)) {
			(r.page, nil) = number(s, j);
			return;
		}
	}
}

isyearat(s: string, i: int, y: string): int
{
	return y != nil && i + 4 <= len s && s[i:i+4] == y && (i + 4 == len s || !digit(s[i+4]));
}

number(s: string, i: int): (string, int)
{
	for(j := i; j < len s && digit(s[j]); j++)
		;
	return (s[i:j], j);
}

# without emphasis marks
strip(s: string): string
{
	r := "";
	for(i := 0; i < len s; i++)
		if(s[i] != '*' && s[i] != '_')
			r[len r] = s[i];
	return r;
}

tidy(s: string): string
{
	s = trim(strip(s));
	while(s != nil && ((c := s[len s - 1]) == ',' || c == '.' || c == ':' || c == ' ' || c == ';'))
		s = s[0:len s - 1];
	while(s != nil && (s[0] == ',' || s[0] == '.' || s[0] == ' '))
		s = s[1:];
	return s;
}

#
# reading references: BibTeX
#
bibtex(s: string): int
{
	for(i := 0; i < len s; i++)
		if(s[i] == '@' && (i == 0 || s[i-1] == '\n')) {
			(w, j) := word(s, i + 1);
			j = blanks(s, j);
			if(w != nil && j < len s && s[j] == '{')
				return 1;
		}
	return 0;
}

readbib(file, s: string): list of ref Ref
{
	l: list of ref Ref;
	line := 1;
	for(i := 0; i < len s; i++) {
		if(s[i] == '\n')
			line++;
		if(s[i] != '@')
			continue;
		(kind, j) := word(s, i + 1);
		j = blanks(s, j);
		if(kind == nil || j == len s || s[j] != '{')
			continue;
		start := line;
		e := matching(s, j);
		body := s[j+1:e];
		for(; i < e && i < len s - 1; i++)
			if(s[i] == '\n')
				line++;
		kind = lower(kind);
		if(kind == "comment" || kind == "string" || kind == "preamble")
			continue;
		r := ref Ref(file, start, nil, nil, nil, nil, nil, kind == "book", 0, nil, nil, nil);
		k := 0;
		while(k < len body && body[k] != ',')
			k++;
		r.text = "@" + kind + " " + trim(body[0:k]);
		booktitle := "";
		sub := "";
		editors: list of string;
		while(k < len body) {
			while(k < len body && !letter(body[k]))
				k++;
			b := k;
			while(k < len body && body[k] != '=' && body[k] != ',')
				k++;
			if(k == len body || body[k] == ',')
				continue;
			f := lower(trim(body[b:k]));
			v: string;
			(v, k) = value(body, k + 1);
			case f {
			"author" =>	r.authors = bibnames(v);
			"editor" =>	editors = bibnames(v);
			"title" =>	r.title = v;
			"subtitle" =>	sub = v;
			"year" or "date" =>
				if(len v >= 4 && isyear(v[0:4], 0))
					r.year = v[0:4];
			"journal" or "journaltitle" =>	r.box = v;
			"booktitle" =>	booktitle = v;
			"volume" =>	r.volume = v;
			"pages" =>	(r.page, nil) = number(v, 0);
			"doi" =>	(nil, r.doi) = takedoi(v);
			}
		}
		if(sub != nil && r.title != nil)
			r.title += ": " + sub;
		if(r.authors == nil)
			r.authors = editors;
		if(r.box == nil && booktitle != nil) {
			r.box = booktitle;
			r.inbook = 1;
		}
		l = r :: l;
	}
	return rev(l);
}

matching(s: string, i: int): int
{
	depth := 0;
	for(; i < len s; i++)
		if(s[i] == '{')
			depth++;
		else if(s[i] == '}' && --depth == 0)
			return i;
	return len s;
}

# a field's value, without braces and TeX's accents
value(s: string, i: int): (string, int)
{
	while(i < len s && space(s[i]))
		i++;
	if(i == len s)
		return (nil, i);
	v: string;
	if(s[i] == '{') {
		e := matching(s, i);
		v = s[i+1:e];
		i = e + 1;
	} else if(s[i] == '"') {
		depth := 0;
		for(e := i + 1; e < len s && (s[e] != '"' || depth > 0); e++)
			if(s[e] == '{')
				depth++;
			else if(s[e] == '}')
				depth--;
		v = s[i+1:e];
		i = e + 1;
	} else {
		for(e := i; e < len s && s[e] != ',' && s[e] != '\n'; e++)
			;
		v = s[i:e];
		i = e;
	}
	r := "";
	for(k := 0; k < len v; k++) {
		c := v[k];
		if(c == '{' || c == '}')
			continue;
		if(c == '\\') {
			if(k + 1 < len v && v[k+1] == '&') {
				r[len r] = '&';
				k++;
			} else if(k + 1 < len v && letter(v[k+1])) {
				(w, e) := word(v, k + 1);
				case w {
				"ss" or "ae" or "oe" or "AE" or "OE" or "o" or "O" or "l" or "L" or "i" or "j" =>
					r += w;
				}
				k = e - 1;
			} else
				k++;
			continue;
		}
		if(c == '~' || space(c))
			c = ' ';
		if(c == ' ' && (r == nil || r[len r - 1] == ' '))
			continue;
		r[len r] = c;
	}
	return (trim(r), i);
}

bibnames(s: string): list of string
{
	l: list of string;
	while(s != nil) {
		for(i := 0; i + 5 <= len s && s[i:i+5] != " and "; i++)
			;
		one := s;
		s = nil;
		if(i + 5 <= len one) {
			s = one[i+5:];
			one = one[0:i];
		}
		one = trim(one);
		if(one == nil || one == "others")
			continue;
		for(i = 0; i < len one && one[i] != ','; i++)
			;
		if(i < len one)
			one = one[0:i];
		else
			for(i = len one - 1; i >= 0; i--)
				if(one[i] == ' ') {
					one = one[i+1:];
					break;
				}
		l = one :: l;
	}
	r: list of string;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

#
# looking a reference up
#

# how well a record is the reference's: best first
Same, Year, Title, Unnamed, Author, Other: con iota;

lookup(r: ref Ref)
{
	if(r.doi != nil && bydoi(r))
		return;
	if(r.title == nil) {
		say(r, "unparsed", "no title could be made out; a passage of a classical work is phil/canon's");
		return;
	}
	if(r.authors == nil) {
		say(r, "unparsed", "no author could be made out before the title");
		return;
	}
	best: ref Rec;
	bestc := Other;
	nearest: ref Rec;
	nears := 0;
	in := "";
	silent := "";
	for(sl := sources; sl != nil; sl = tl sl) {
		src := hd sl;
		if(prefix(src.kind, "doi-"))
			continue;
		(code, body) := ask(src, fill(src.url, r));
		if(code != 200 && code != 404) {
			silent = join(silent, answered(src.name, code));
			continue;
		}
		recs: list of ref Rec;
		if(code == 200) {
			err: string;
			(recs, err) = records(src, body);
			if(err != nil) {
				silent = join(silent, src.name + " (" + err + ")");
				continue;
			}
		}
		in = join(in, src.name);
		for(; recs != nil; recs = tl recs) {
			if(review((hd recs).title))
				continue;
			c := compare(r, hd recs);
			if(c < bestc || (c == Same && bestc == Same && details(r, best) != nil && details(r, hd recs) == nil)) {
				bestc = c;
				best = hd recs;
			}
			if(c == Other) {
				n := likeness(r.title, (hd recs).title);
				if(!isauthor(r, hd recs))
					n -= 30;
				if(n > nears) {
					nears = n;
					nearest = hd recs;
				}
			}
		}
		if(bestc == Same && details(r, best) == nil)
			break;
	}
	if(best != nil) {
		verdict(r, best, bestc);
		return;
	}
	more := "";
	if(nears >= 50)
		more = "; the nearest there is " + cited(nearest);
	if(silent != nil) {
		if(in != nil)
			in = "not in " + in + "; ";
		say(r, "unanswered", in + "no answer from " + silent + more);
	} else
		say(r, "not-indexed", "not in " + in + more);
}

# "The Liberal Self" by Wendy Donner (review)
review(t: string): int
{
	t = lower(t);
	return prefix(t, "review of") || prefix(t, "book review") || (len t > 8 && t[len t - 8:] == "(review)");
}

join(a, b: string): string
{
	if(a == nil)
		return b;
	return a + ", " + b;
}

answered(name: string, code: int): string
{
	if(code < 0)
		return name;
	return sys->sprint("%s (%d)", name, code);
}

verdict(r: ref Ref, rec: ref Rec, c: int)
{
	id := rec.src + " " + rec.id;
	if(rec.retracted) {
		say(r, "retracted", id + " says it was retracted");
		return;
	}
	case c {
	Same =>
		d := details(r, rec);
		if(d != nil) {
			say(r, hd d, id + " has " + hd tl d);
			return;
		}
		if(r.year == nil && rec.years != nil)
			id += ", " + hd rec.years;
		if(len words(rec.title) < len words(r.title))
			id += ", there only \"" + rec.title + "\"";
		say(r, "found", id);
	Year =>
		id += " has it in " + years(rec);
		if(rec.article && r.volume != nil && r.volume == rec.volume && details(r, rec) == nil)
			id += "; the journal and volume agree: perhaps the year it was first online";
		say(r, "year-differs", id);
	Title =>
		say(r, "title-differs", id + " has \"" + rec.title + "\"");
	Unnamed =>
		say(r, "author-unnamed", id + " has the title and year, and names no author");
	Author =>
		say(r, "author-differs", id + " has " + people(rec));
	}
}

# a rule and the record's value, where a found article is otherwise not
# as the reference has it
details(r: ref Ref, rec: ref Rec): list of string
{
	if(!rec.article || r.inbook)
		return nil;
	if(r.box != nil && rec.box != nil && !samebox(r.box, rec.box))
		return "journal-differs" :: rec.box :: nil;
	if(r.volume != nil && rec.volume != nil && arabic(r.volume) != arabic(rec.volume))
		return "volume-differs" :: "volume " + rec.volume :: nil;
	if(r.page != nil && rec.page != nil) {
		(p, nil) := number(rec.page, 0);
		if(p != nil && p != r.page)
			return "page-differs" :: "page " + rec.page :: nil;
	}
	return nil;
}

years(rec: ref Rec): string
{
	s := "";
	n := 0;
	for(l := rec.years; l != nil; l = tl l) {
		if(n++ == 6)
			return s + " ...";
		s = join(s, hd l);
	}
	if(s == nil)
		return "no year";
	return s;
}

people(rec: ref Rec): string
{
	s := "";
	n := 0;
	for(l := rec.authors; l != nil; l = tl l) {
		if(n++ == 4)
			return s + " ...";
		s = join(s, hd l);
	}
	return s;
}

cited(rec: ref Rec): string
{
	s := people(rec);
	if(s != nil)
		s += ", ";
	return s + "\"" + cut(rec.title, 80) + "\" (" + years(rec) + "), " + rec.src + " " + rec.id;
}

compare(r: ref Ref, rec: ref Rec): int
{
	t := likeness(r.title, rec.title);
	if(t < 70 || (r.whole && rec.article))	# a book's review has its title
		return Other;
	a := isauthor(r, rec);
	y := r.year == nil || rec.years == nil;
	for(l := rec.years; l != nil; l = tl l)
		if(hd l == r.year)
			y = 1;
	if(rec.authors == nil) {
		if(t == 100 && y && r.year != nil && rec.years != nil)
			return Unnamed;
		return Other;	# a title alone
	}
	if(t == 100 && a && y)
		return Same;
	if(t == 100 && a)
		return Year;
	if(a && y && r.year != nil && rec.years != nil)
		return Title;
	if(t == 100 && y && r.year != nil && rec.years != nil && len words(r.title) > 1)
		return Author;
	return Other;
}

# the record has the reference's authors: each, unless it has only one
isauthor(r: ref Ref, rec: ref Rec): int
{
	if(rec.authors == nil)
		return 0;
	n := 0;
	some := 0;
	for(l := r.authors; l != nil; l = tl l) {
		for(m := rec.authors; m != nil; m = tl m)
			if(within(words(hd l), words(hd m)))
				break;
		if(m != nil)
			some++;
		n++;
	}
	return some == n || (some > 0 && tl rec.authors == nil);
}

within(a, b: list of string): int
{
	for(; b != nil; b = tl b) {
		y := b;
		for(x := a; x != nil && y != nil && hd x == hd y; x = tl x)
			y = tl y;
		if(x == nil)
			return 1;
	}
	return a == nil;
}

# 100 when one title is the other, or the other before its subtitle;
# else the share of words they have in common
likeness(a, b: string): int
{
	wa := words(a);
	wb := words(b);
	if(eq(wa, wb) || eq(wa, words(main(b))) || eq(words(main(a)), wb))
		return 100;
	# one goes on where the other ends
	if(len wa >= 4 && (starts(wb, wa) || within(wa, wb)) || (len wb >= 4 && starts(wa, wb)))
		return 100;
	na := len wa;
	nb := len wb;
	if(na + nb == 0)
		return 0;
	common := 0;
	for(; wa != nil; wa = tl wa) {
		left: list of string;
		hit := 0;
		for(; wb != nil; wb = tl wb)
			if(!hit && hd wb == hd wa)
				hit = 1;
			else
				left = hd wb :: left;
		common += hit;
		wb = left;
	}
	n := 200 * common / (na + nb);
	if(n > 99)
		n = 99;
	return n;
}

starts(a, b: list of string): int
{
	for(; a != nil && b != nil && hd a == hd b; a = tl a)
		b = tl b;
	return b == nil;
}

main(s: string): string
{
	for(i := 4; i < len s; i++)
		if(s[i] == ':' || (s[i] == '.' && i + 1 < len s && s[i+1] == ' ') || s[i] == ';' || s[i] == '—' || (s[i] == '-' && s[i-1] == ' '))
			return s[0:i];
	return s;
}

eq(a, b: list of string): int
{
	for(; a != nil && b != nil; a = tl a) {
		if(hd a != hd b)
			return 0;
		b = tl b;
	}
	return a == nil && b == nil;
}

# compared: small letters without accents, no article before them
words(s: string): list of string
{
	l: list of string;
	w := "";
	for(i := 0; i <= len s; i++) {
		# no apostrophe, nor an accent set apart from its letter
		if(i < len s && (s[i] == '\'' || s[i] == '’' || (s[i] >= 16r300 && s[i] < 16r370)))
			continue;
		if(i < len s && (letter(s[i]) || digit(s[i]))) {
			w[len w] = fold(s[i]);
			continue;
		}
		if(w != nil && !(l == nil && (w == "the" || w == "a" || w == "an" || (w == "on" && i < len s)))) {
			if(w == "and")
				w = "&";
			w = numeral(w);
			l = w :: l;
		}
		w = "";
		if(i < len s && s[i] == '&')
			l = "&" :: l;
	}
	r: list of string;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

# volume XCVI is volume 96
arabic(s: string): string
{
	n := 0;
	was := 0;
	for(i := len s - 1; i >= 0; i--) {
		v := 0;
		case s[i] {
		'I' or 'i' =>	v = 1;
		'V' or 'v' =>	v = 5;
		'X' or 'x' =>	v = 10;
		'L' or 'l' =>	v = 50;
		'C' or 'c' =>	v = 100;
		'D' or 'd' =>	v = 500;
		'M' or 'm' =>	v = 1000;
		* =>	return s;
		}
		if(v < was)
			n -= v;
		else {
			n += v;
			was = v;
		}
	}
	return string n;
}

# Nicomachean Ethics I is Nicomachean Ethics 1
numeral(w: string): string
{
	case w {
	"i" =>	return "1";
	"ii" =>	return "2";
	"iii" =>	return "3";
	"iv" =>	return "4";
	"v" =>	return "5";
	"vi" =>	return "6";
	"vii" =>	return "7";
	"viii" =>	return "8";
	"ix" =>	return "9";
	"x" =>	return "10";
	}
	return w;
}

# one journal by two names: a word in common that says something, or an
# abbreviation (Phil. Rev., JP) of the other
samebox(a, b: string): int
{
	wa := words(main(a));
	wb := words(main(b));
	return eq(wa, wb) || short(wa, wb) || short(wb, wa);
}

short(a, b: list of string): int
{
	if(a != nil && tl a == nil) {
		s := "";
		for(l := b; l != nil; l = tl l)
			if(!small(hd l))
				s[len s] = (hd l)[0];
		if(s == hd a)
			return 1;
	}
	for(; a != nil; a = tl a) {
		if(small(hd a))
			continue;
		while(b != nil && small(hd b) && !prefix(hd b, hd a))
			b = tl b;
		if(b == nil || !prefix(hd b, hd a))
			return 0;
		b = tl b;
	}
	for(; b != nil; b = tl b)
		if(!small(hd b))
			return 0;
	return 1;
}

small(w: string): int
{
	case w {
	"of" or "the" or "and" or "&" or "for" or "in" or "a" or "on" or "der" or "die" or "fur" or "de" or "la" =>
		return 1;
	}
	return 0;
}

#
# a reference with a DOI: 1 if that settled it
#
bydoi(r: ref Ref): int
{
	for(l := sources; l != nil; l = tl l) {
		src := hd l;
		case src.kind {
		"doi-crossref" =>
			(code, body) := ask(src, fill(src.url, r));
			if(code != 200)
				continue;
			(recs, nil) := records(src, body);
			if(recs == nil)
				continue;
			rec := hd recs;
			if(r.title == nil) {
				if(rec.retracted)
					verdict(r, rec, Same);
				else
					say(r, "found", "the DOI is " + cited(rec));
				return 1;
			}
			c := compare(r, rec);
			if(c == Other) {
				say(r, "doi-mismatch", "the DOI is " + cited(rec));
				return 1;
			}
			verdict(r, rec, c);
			return 1;
		"doi-handle" =>
			(code, body) := ask(src, fill(src.url, r));
			if(code != 200 && code != 404)
				continue;
			(jv, nil) := parse(body);
			if(jv != nil && field(jv, "responseCode") == "100") {
				say(r, "no-such-doi", r.doi + " is registered nowhere, says " + src.name);
				return 1;
			}
		}
	}
	if(r.title == nil) {
		say(r, "unanswered", "nothing says what " + r.doi + " is");
		return 1;
	}
	return 0;
}

fill(url: string, r: ref Ref): string
{
	s := "";
	for(i := 0; i < len url; i++) {
		if(prefix(url[i:], "{title}")) {
			s += escape(bare(r.title));
			i += 6;
		} else if(prefix(url[i:], "{main}")) {
			s += escape(bare(main(r.title)));
			i += 5;
		} else if(prefix(url[i:], "{author}")) {
			if(r.authors != nil)
				s += escape(hd r.authors);
			i += 7;
		} else if(prefix(url[i:], "{year}")) {
			s += r.year;
			i += 5;
		} else if(prefix(url[i:], "{doi}")) {
			s += escape(r.doi);
			i += 4;
		} else
			s[len s] = url[i];
	}
	return s;
}

# a title's words, without marks a catalogue's search would read as its own
bare(s: string): string
{
	r := "";
	for(i := 0; i < len s; i++)
		if(letter(s[i]) || digit(s[i]))
			r[len r] = s[i];
		else if((s[i] == '\'' || s[i] == '’') && i > 0 && letter(s[i-1]) && i + 1 < len s && letter(s[i+1]))
			r[len r] = '\'';	# without it Locke's is not found
		else if(r != nil && r[len r - 1] != ' ')
			r[len r] = ' ';
	return trim(r);
}

escape(s: string): string
{
	a := array of byte s;
	r := "";
	for(i := 0; i < len a; i++) {
		c := int a[i];
		if(c < 16r80 && (letter(c) || digit(c) || c == '.' || c == '-' || c == '/'))
			r[len r] = c;
		else if(c == ' ')
			r[len r] = '+';
		else
			r += sys->sprint("%%%.2X", c);
	}
	return r;
}

# one request, through webfs: its status, and the body.  -1 for none.
# One refused for asking too fast is asked again, once; a catalogue
# that has not answered three references running is asked no more.
ask(src: ref Source, url: string): (int, string)
{
	for(l := asked; l != nil; l = tl l)
		if((hd l).url == url)
			return ((hd l).code, (hd l).body);
	if(src.fails >= Tired)
		return (-1, nil);
	# one a second of each, as they ask
	t := sys->millisec();
	if(src.last != 0 && t - src.last < 1000)
		sys->sleep(1000 - (t - src.last));
	src.last = sys->millisec();
	(code, body) := get(url);
	if(code < 0 || code == 429 || code >= 500) {
		sys->sleep(5000);
		(code, body) = get(url);
	}
	if(code == 200 || code == 404)
		src.fails = 0;
	else if(++src.fails == Tired)
		sys->fprint(sys->fildes(2), "phil/cite: %s does not answer: not asked again\n", src.name);
	asked = ref Asked(url, code, body) :: asked;
	return (code, body);
}

get(url: string): (int, string)
{
	fd := sys->open(web + "/clone", Sys->OREAD);
	if(fd == nil)
		return (-1, nil);
	b := array[64] of byte;
	n := sys->read(fd, b, len b);
	if(n <= 0)
		return (-1, nil);
	(nil, f) := sys->tokenize(string b[0:n], " \n");
	dir := web + "/" + hd f;
	ctl := sys->open(dir + "/ctl", Sys->OWRITE);
	if(ctl == nil || sys->fprint(ctl, "url %s", url) < 0)
		return (-1, nil);
	(nil, f) = sys->tokenize(read(dir + "/status"), " \n");
	if(f == nil || !digit((hd f)[0]))
		return (-1, nil);
	return (int hd f, read(dir + "/body"));
}

read(f: string): string
{
	b := bufio->open(f, Bufio->OREAD);
	if(b == nil)
		return nil;
	l: list of array of byte;
	n := 0;
	for(;;) {
		a := array[32768] of byte;
		m := b.read(a, len a);
		if(m <= 0)
			break;
		l = a[0:m] :: l;
		n += m;
	}
	a := array[n] of byte;
	for(; l != nil; l = tl l) {
		n -= len hd l;
		a[n:] = hd l;
	}
	return string a;
}

#
# the catalogues' answers
#
parse(s: string): (ref JValue, string)
{
	b := bufio->sopen(s);
	return json->readjson(b);
}

records(src: ref Source, body: string): (list of ref Rec, string)
{
	(j, err) := parse(body);
	if(j == nil)
		return (nil, "an answer that is not JSON: " + err);
	l: list of ref Rec;
	case src.kind {
	"doi-crossref" =>
		m := j.get("message");
		if(m != nil)
			l = crossref(src, m) :: nil;
	"crossref" =>
		m := j.get("message");
		if(m != nil)
			for(a := items(m, "items"); a != nil; a = tl a)
				l = crossref(src, hd a) :: l;
	"openlibrary" =>
		for(a := items(j, "docs"); a != nil; a = tl a) {
			d := hd a;
			rec := ref Rec(src.name, field(d, "key"), titled(d), strings(d, "author_name"), nil, nil, nil, nil, 0, 0);
			rec.years = sorted(strings(d, "publish_year"));
			if(rec.years == nil && (y := field(d, "first_publish_year")) != nil)
				rec.years = y :: nil;
			l = rec :: l;
		}
	"openalex" =>
		for(a := items(j, "results"); a != nil; a = tl a) {
			d := hd a;
			id := field(d, "doi");
			if(id == nil)
				id = field(d, "id");
			rec := ref Rec(src.name, id, plain(field(d, "display_name")), nil, nil, nil, nil, nil, 0, 0);
			for(p := items(d, "authorships"); p != nil; p = tl p)
				if((w := (hd p).get("author")) != nil && (n := field(w, "display_name")) != nil)
					rec.authors = n :: rec.authors;
			rec.authors = revs(rec.authors);
			if((y := field(d, "publication_year")) != nil)
				rec.years = y :: nil;
			if((b := d.get("biblio")) != nil) {
				rec.volume = field(b, "volume");
				rec.page = field(b, "first_page");
			}
			if((loc := d.get("primary_location")) != nil && !loc.isnull() && (q := loc.get("source")) != nil && !q.isnull())
				rec.box = plain(field(q, "display_name"));
			rec.article = field(d, "type") == "article";
			rec.retracted = (t := d.get("is_retracted")) != nil && t.istrue();
			l = rec :: l;
		}
	}
	# in the catalogue's order
	r: list of ref Rec;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return (r, nil);
}

crossref(src: ref Source, d: ref JValue): ref Rec
{
	rec := ref Rec(src.name, field(d, "DOI"), nil, nil, nil, nil, nil, nil, 0, 0);
	rec.title = plain(first(d, "title"));
	if((s := first(d, "subtitle")) != nil)
		rec.title += ": " + plain(s);
	for(k := "author" :: "editor" :: nil; k != nil; k = tl k)
		for(l := items(d, hd k); l != nil; l = tl l) {
			n := field(hd l, "family");
			if(n == nil)
				n = field(hd l, "name");
			else if((g := field(hd l, "given")) != nil)
				n = g + " " + n;
			if(n != nil)
				rec.authors = n :: rec.authors;
		}
	rec.authors = revs(rec.authors);
	# the year it came out, and the printed volume's if that was later
	for(k = "published-print" :: "issued" :: nil; k != nil; k = tl k)
		if((i := d.get(hd k)) != nil)
			for(dp := items(i, "date-parts"); dp != nil; dp = tl dp)
				pick a := hd dp {
				Array =>
					if(len a.a > 0 && (y := scalar(a.a[0])) != nil && (rec.years == nil || hd rec.years != y))
						rec.years = y :: rec.years;
				}
	rec.box = plain(first(d, "container-title"));
	rec.volume = field(d, "volume");
	rec.page = field(d, "page");
	rec.article = field(d, "type") == "journal-article";
	for(u := items(d, "updated-by"); u != nil; u = tl u)
		if(field(hd u, "type") == "retraction")
			rec.retracted = 1;
	return rec;
}

titled(d: ref JValue): string
{
	t := plain(field(d, "title"));
	if((s := field(d, "subtitle")) != nil)
		t += ": " + plain(s);
	return t;
}

items(j: ref JValue, n: string): list of ref JValue
{
	v := j.get(n);
	l: list of ref JValue;
	if(v != nil)
		pick a := v {
		Array =>
			for(i := len a.a - 1; i >= 0; i--)
				l = a.a[i] :: l;
		}
	return l;
}

strings(j: ref JValue, n: string): list of string
{
	r: list of string;
	for(l := items(j, n); l != nil; l = tl l)
		if((s := scalar(hd l)) != nil)
			r = s :: r;
	return revs(r);
}

revs(l: list of string): list of string
{
	r: list of string;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

sorted(l: list of string): list of string
{
	r: list of string;
	for(; l != nil; l = tl l) {
		before: list of string;
		for(; r != nil && hd r < hd l; r = tl r)
			before = hd r :: before;
		r = hd l :: r;
		for(; before != nil; before = tl before)
			r = hd before :: r;
	}
	return r;
}

first(j: ref JValue, n: string): string
{
	l := strings(j, n);
	if(l == nil)
		return nil;
	return hd l;
}

field(j: ref JValue, n: string): string
{
	v := j.get(n);
	if(v == nil)
		return nil;
	return scalar(v);
}

scalar(v: ref JValue): string
{
	pick x := v {
	String =>	return x.s;
	Int =>		return string x.value;
	}
	return nil;
}

# a title as a catalogue has it, without markup and on one line
plain(s: string): string
{
	r := "";
	for(i := 0; i < len s; i++) {
		c := s[i];
		if(c == '<') {
			for(j := i; j < len s && s[j] != '>'; j++)
				;
			if(j < len s) {
				i = j;
				continue;
			}
		}
		if(c == '&' && prefix(s[i:], "&amp;"))
			i += 4;
		if(c < ' ' || c == 16r7f)
			c = ' ';
		if(c == ' ' && (r == nil || r[len r - 1] == ' '))
			continue;
		r[len r] = c;
	}
	return trim(r);
}

#
# characters
#
digit(c: int): int
{
	return c >= '0' && c <= '9';
}

letter(c: int): int
{
	return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= 16rC0 && c < 16r2000 && c != '×' && c != '÷');
}

space(c: int): int
{
	return c == ' ' || c == '\t' || c == '\n' || c == '\r';
}

blanks(s: string, i: int): int
{
	while(i < len s && space(s[i]))
		i++;
	return i;
}

trim(s: string): string
{
	i := blanks(s, 0);
	j := len s;
	while(j > i && space(s[j-1]))
		j--;
	return s[i:j];
}

prefix(s, p: string): int
{
	return len s >= len p && s[0:len p] == p;
}

lower(s: string): string
{
	for(i := 0; i < len s; i++)
		if(s[i] >= 'A' && s[i] <= 'Z')
			s[i] += 'a' - 'A';
	return s;
}

# a letter small and without its accent
fold(c: int): int
{
	if(c >= 'A' && c <= 'Z')
		return c + 'a' - 'A';
	if(c < 16rC0)
		return c;
	if(c >= 16rC0 && c <= 16r17F) {
		c = LATIN[c - 16rC0];
		return c;
	}
	return c;
}

LATIN: con "aaaaaaaceeeeiiiidnooooo×ouuuuytsaaaaaaaceeeeiiiidnooooo÷ouuuuyty" +
	"aaaaaaccccccccddddeeeeeeeeeegggggggghhhhiiiiiiiiiiiijjkkklllllll" +
	"lllnnnnnnnnnoooooooorrrrrrssssssssttttttuuuuuuuuuuuuwwyyyzzzzzzs";

fatal(s: string)
{
	sys->fprint(sys->fildes(2), "phil/cite: %s\n", s);
	raise "fail:error";
}
