implement Quote;

#
# phil/quote [-x] [-n words] [-d editions] [-e edition ...] [file ...] -
# a document's quotations held to the text they are quoted from, word by
# word and by rule.  With -e, to the editions given; without, each to the
# work and passage it is cited to (below).  A quotation is what stands between double quotation
# marks (“ ”, " ", `` ''), between curly single ones (‘ ’), or in a
# Markdown block quote; one of fewer than -n words (5) is a word used,
# not a passage quoted, and is passed over.  The editions are plain
# text.  A finding at the line the quotation begins on:
#
#	x.md:4: quote/found: "for one of two things ...": 1656.txt:1204
#	x.md:9: quote/differs: "the unexamined life is worth ...": 1656.txt:1100: leaves out "not"
#	x.md:12: quote/out-of-order: "...": the edition has "..." (1656.txt:80) before what is quoted before it (1656.txt:95)
#	x.md:15: quote/not-found: "...": nothing near it in 1656.txt
#
# Words are compared, not capitals, punctuation, emphasis or line ends.
# What a quoter may change and mark is no difference: an ellipsis (...,
# …, [...]) leaves words out, [words] put in stand for any few of the
# edition's, [t]he and think[s] are the word with a letter changed,
# [sic] and a note's mark are the quoter's.  Not-found is no charge: the
# words may be another work's, or another translation's.
#
# Without -e a quotation's citation is the one phil/canon finds first
# after it in its paragraph, before another quotation; or else the last
# before it.  A block quote's is its own, or the paragraph's before it.
# It is held to every edition of that work in -d (/lib/phil/editions,
# which phil/texts fills), and to the place:
#
#	x.md:4: quote/found: "...": Republic 514a: tlg0059.tlg030/perseus-eng2 514a
#	x.md:9: quote/misplaced: "...": Republic 514a: tlg0059.tlg030/perseus-eng2 has it at 517b
#	x.md:12: quote/uncited: "...": no citation near it
#	x.md:15: quote/no-edition: "...": Meno 80d: no edition of it in /lib/phil/editions
#
# A passage either side of the one cited will do, as translations
# divide them differently.  Greek is compared without accents and
# breathings.  With -d and -e both, -e's editions are for what is not
# cited.
#
# With no file, standard input; -x raises a status if anything but
# found is said.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;
include "arg.m";
include "readdir.m";
	readdir: Readdir;
include "sh.m";

Quote: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

Plain, Part, Wild: con iota;	# a quoted word; one with letters in brackets; words in brackets
Few: con 8;			# what words in brackets may stand for, at most
Bucket: con 8;			# places in an edition this near are tried as one
Common: con 600;		# a word found oftener says nothing of where a passage is
Tries: con 40;		# places looked at for a passage
Nhash: con 32749;

Tok: adt {
	s:	string;		# compared: lower case, letters and digits
	raw:	string;		# shown
	line:	int;		# or, in an edition with places, which place it is in
	kind:	int;
};

Entry: adt {
	s:	string;
	n:	int;
	at:	list of int;	# its places, last first
};

Edition: adt {
	name:	string;
	w:	array of ref Tok;
	tab:	array of list of ref Entry;
	places:	array of string;	# 514a, 1003a21; nil if it has none
	starts:	array of int;		# the word each begins at

	where:	fn(e: self ref Edition, p: int): string;
	open:	fn(name: string): ref Edition;
	look:	fn(e: self ref Edition, s: string): ref Entry;
};

# where a part of a quotation is in an edition
Place: adt {
	e:	ref Edition;
	p, q:	int;		# words p to q
	cost:	int;
	diff:	string;
};

# a citation phil/canon found
Cite: adt {
	at:	int;			# where, in the document
	text:	string;			# Republic 514a
	work:	string;			# tlg0059.tlg030, or nil
	first, last:	string;		# 514a, 515c
};

# a quotation in the document
Passage: adt {
	line:	int;
	text:	string;
	o0, o1:	int;			# its place in the document
	para:	int;
	block:	int;
	long:	int;			# not a word used
};

out: ref Iobuf;
minwords := 5;
editions: list of ref Edition;
shelf: list of (string, list of ref Edition);	# works' editions, opened once
dir := "/lib/phil/editions";
citing := 1;
seen: list of ref Passage;	# last first
bad := 0;

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	bufio = load Bufio Bufio->PATH;
	arg := load Arg Arg->PATH;
	if(bufio == nil || arg == nil)
		fatal(sys->sprint("cannot load: %r"));
	arg->init(args);
	arg->setusage("phil/quote [-x] [-n words] [-d editions] [-e edition ...] [file ...]");
	dflag := 0;
	xflag := 0;
	names: list of string;
	while((o := arg->opt()) != 0)
		case o {
		'd' =>
			dir = arg->earg();
			dflag = 1;
		'e' =>	names = arg->earg() :: names;
		'n' =>
			minwords = int arg->earg();
			if(minwords < 1)
				arg->usage();
		'x' =>	xflag = 1;
		* =>	arg->usage();
		}
	args = arg->argv();
	if(names != nil && !dflag)
		citing = 0;
	if(citing) {
		readdir = load Readdir Readdir->PATH;
		if(readdir == nil)
			fatal(sys->sprint("cannot load: %r"));
	}
	for(; names != nil; names = tl names)
		editions = Edition.open(hd names) :: editions;
	out = bufio->fopen(sys->fildes(1), Bufio->OWRITE);
	if(args == nil)
		check("-", readall("-"));
	for(; args != nil; args = tl args)
		check(hd args, readall(hd args));
	out.flush();
	if(xflag && bad)
		raise "fail:findings";
}

readall(f: string): string
{
	fd := sys->fildes(0);
	if(f != "-")
		fd = sys->open(f, Sys->OREAD);
	if(fd == nil)
		fatal(sys->sprint("cannot open %s: %r", f));
	l: list of array of byte;
	n := 0;
	for(;;) {
		b := array[65536] of byte;
		m := sys->read(fd, b, len b);
		if(m < 0)
			fatal(sys->sprint("cannot read %s: %r", f));
		if(m == 0)
			break;
		l = b[0:m] :: l;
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
# an edition: its words, and where each is
#
Edition.open(name: string): ref Edition
{
	s := readall(name);
	l: list of ref Tok;
	n := 0;
	line := 1;
	places, starts: list of string;
	np := 0;
	(placed, b) := hasplaces(s);
	for(i := b; i < len s; ) {
		if(placed && (i == 0 || s[i-1] == '\n')) {
			for(t := i; t < len s && s[t] != '\t' && s[t] != '\n'; t++)
				;
			if(t < len s && s[t] == '\t' && isplace(s[i:t])) {
				places = s[i:t] :: places;
				starts = string n :: starts;
				line = np++;
				i = t;
				continue;
			}
		}
		if(!wordc(s, i)) {
			if(s[i] == '\n' && !placed)
				line++;
			i++;
			continue;
		}
		j := endword(s, i);
		l = ref Tok(norm(s[i:j]), s[i:j], line, Plain) :: l;
		n++;
		i = j;
	}
	e := ref Edition(name, array[n] of ref Tok, array[Nhash] of list of ref Entry, nil, nil);
	if(np > 0) {
		e.places = array[np] of string;
		e.starts = array[np] of int;
		for(; places != nil; places = tl places) {
			e.places[--np] = hd places;
			e.starts[np] = int hd starts;
			starts = tl starts;
		}
	}
	for(; l != nil; l = tl l)
		e.w[--n] = hd l;
	for(i = 0; i < len e.w; i++) {
		x := e.look(e.w[i].s);
		if(x == nil) {
			x = ref Entry(e.w[i].s, 0, nil);
			h := hash(x.s);
			e.tab[h] = x :: e.tab[h];
		}
		x.n++;
		x.at = i :: x.at;
	}
	return e;
}

# is it an edition with places, a line to each?  Where its text begins
hasplaces(s: string): (int, int)
{
	i := 0;
	while(i < len s && s[i] == '#') {
		while(i < len s && s[i] != '\n')
			i++;
		i++;
	}
	for(t := i; t < len s && s[t] != '\t' && s[t] != '\n'; t++)
		;
	if(t < len s && s[t] == '\t' && isplace(s[i:t]))
		return (1, i);
	return (0, 0);
}

# 514a, 1003a21
isplace(s: string): int
{
	for(i := 0; i < len s && s[i] >= '0' && s[i] <= '9'; i++)
		;
	if(i == 0 || i == len s || i > 5 || s[i] < 'a' || s[i] > 'e')
		return 0;
	for(i++; i < len s; i++)
		if(s[i] < '0' || s[i] > '9')
			return 0;
	return 1;
}

# where word p is: a place, or a line
Edition.where(e: self ref Edition, p: int): string
{
	if(p >= len e.w)
		p = len e.w - 1;
	if(e.places != nil)
		return " " + e.places[e.w[p].line];
	return ":" + string e.w[p].line;
}

Edition.look(e: self ref Edition, s: string): ref Entry
{
	for(l := e.tab[hash(s)]; l != nil; l = tl l)
		if((hd l).s == s)
			return hd l;
	return nil;
}

hash(s: string): int
{
	h := 0;
	for(i := 0; i < len s; i++)
		h = (h * 31 + s[i]) & 16r7ffffff;
	return h % Nhash;
}

# is s[i] in a word?  An apostrophe is, between letters.
wordc(s: string, i: int): int
{
	c := s[i];
	if(letter(c))
		return 1;
	return apostrophe(c) && i > 0 && letter(s[i-1]) && i + 1 < len s && letter(s[i+1]);
}

endword(s: string, i: int): int
{
	while(i < len s && wordc(s, i))
		i++;
	return i;
}

apostrophe(c: int): int
{
	return c == '\'' || c == '’' || c == 16r2BC || c == 16r1FBD || c == 16r1FBF;
}

letter(c: int): int
{
	if(c < 16r80)
		return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9');
	if(apostrophe(c) || c == 16r387)	# nor Greek's semicolon
		return 0;
	# not Latin-1's signs, nor general punctuation and symbols
	return c >= 16rC0 && c != '×' && c != '÷' && !(c >= 16r2000 && c < 16r2C00) && !(c >= 16r3000 && c < 16r3005);
}

norm(s: string): string
{
	r := "";
	for(i := 0; i < len s; i++) {
		c := s[i];
		if(c >= 'A' && c <= 'Z')
			c += 'a' - 'A';
		else if(c >= 16rC0 && c <= 16rDE)
			c += 16r20;
		else if(c >= 16r370 && c < 16r400)
			c = GREEK[c - 16r370];
		else if(c >= 16r1F00 && c < 16r2000)
			c = POLYTONIC[c - 16r1F00];
		# nor an accent set apart from its letter
		if(apostrophe(c) || (c >= 16r300 && c < 16r370))
			continue;
		case c {
		'æ' =>	r += "ae";
		'œ' or 'Œ' =>	r += "oe";
		* =>	r[len r] = c;
		}
	}
	return r;
}

# Greek's letters, small and without accents
GREEK: con "ͱͱͳͳʹ ͷͷ  ͺͻͼͽ ϳ      α εηι ο υωιαβγδεζηθικλμνξοπρ στυφχψωιυαεηι" +
	"υαβγδεζηθικλμνξοπρσστυφχψωιυουωϗϐϑϒϒϒϕϖϗϙϙϛϛϝϝϟϟϡϡϣϣϥϥϧϧϩϩϫϫϭϭϯϯ" +
	"ϰϱϲϳθϵ ϸϸϲϻϻϼͻͼͽ";
POLYTONIC: con "ααααααααααααααααεεεεεε  εεεεεε  ηηηηηηηηηηηηηηηηιιιιιιιιιιιιιιιι" +
	"οοοοοο  οοοοοο  υυυυυυυυ υ υ υ υωωωωωωωωωωωωωωωωααεεηηιιοουυωω  " +
	"ααααααααααααααααηηηηηηηηηηηηηηηηωωωωωωωωωωωωωωωωααααα ααααααα ι " +
	"  ηηη ηηεεηηη   ιιιι  ιιιιιι    υυυυρρυυυυυυρ     ωωω ωωοοωωω   ";

#
# a document's quotations
#
check(file: string, s: string)
{
	line := 1;
	fence := 0;
	para := 0;
	seen = nil;
	begins: list of int;	# each paragraph's, last first
	for(i := 0; i < len s; ) {
		# a paragraph, or a run of > lines, from i to j
		start := line;
		j := i;
		block := quoted(s, i);
		text := "";
		while(j < len s) {
			e := j;
			while(e < len s && s[e] != '\n')
				e++;
			k := blanks(s, j);
			if(k + 3 <= e && s[k:k+3] == "```") {
				fence = !fence;
				if(j == i) {
					if(e < len s)
						e++;
					j = e;
					line++;
				} else
					fence = !fence;
				break;
			}
			if(fence) {
				if(e < len s)
					e++;
				j = e;
				line++;
				break;
			}
			if(k >= e || (j > i && quoted(s, j) != block)) {
				if(j == i) {
					if(e < len s)
						e++;
					j = e;
					line++;
				}
				break;
			}
			if(block)
				k = blanks(s, skipmark(s, k));
			else
				k = j;
			if(k < e)
				text += s[k:e];
			text[len text] = '\n';
			if(e < len s)
				e++;
			j = e;
			line++;
		}
		if(j == i)
			j = i + 1;
		o := i;
		i = j;
		if(text == nil)
			continue;
		para++;
		begins = o :: begins;
		if(block)
			keep(ref Passage(start, uncite(text), o, i, para, 1, 0));
		else
			marks(start, o, para, text);
	}
	l: list of ref Passage;
	for(; seen != nil; seen = tl seen)
		l = hd seen :: l;
	if(!citing) {
		for(; l != nil; l = tl l)
			if((hd l).long)
				passage(file, (hd l).line, (hd l).text);
		return;
	}
	cites := citations(s);
	bounds := array[para + 2] of { * => 0 };
	bounds[para+1] = len s;
	for(; begins != nil; begins = tl begins)
		bounds[para--] = hd begins;
	for(; l != nil; l = tl l) {
		p := hd l;
		if(!p.long)
			continue;
		next: ref Passage;
		for(m := tl l; m != nil && next == nil; m = tl m)
			if((hd m).long)
				next = hd m;
		cited(file, p, citation(p, next, cites, bounds));
	}
}

keep(p: ref Passage)
{
	n := 0;
	for(l := parse(p.text); l != nil; l = tl l)
		n += len hd l;
	p.long = n >= minwords;
	seen = p :: seen;
}

blanks(s: string, i: int): int
{
	while(i < len s && (s[i] == ' ' || s[i] == '\t' || s[i] == '\r'))
		i++;
	return i;
}

quoted(s: string, i: int): int
{
	i = blanks(s, i);
	return i < len s && s[i] == '>';
}

skipmark(s: string, i: int): int
{
	while(i < len s && (s[i] == '>' || s[i] == ' '))
		i++;
	return i;
}

# a block quote without the citation it ends with: (Meno 80d), or a
# last line that begins with a dash
uncite(s: string): string
{
	n := len s;
	while(n > 0 && (s[n-1] == '\n' || s[n-1] == ' ' || s[n-1] == '.'))
		n--;
	if(n > 0 && s[n-1] == ')') {
		digit := 0;
		for(i := n - 2; i >= 0 && s[i] != '('; i--)
			if(s[i] >= '0' && s[i] <= '9')
				digit = 1;
		if(i > 0 && digit)
			return s[0:i];
	}
	i := n;
	while(i > 0 && s[i-1] != '\n')
		i--;
	if(i > 0 && i < n && (s[i] == '—' || s[i] == '–' || (s[i] == '-' && i + 1 < n && s[i+1] == '-')))
		return s[0:i];
	return s;
}

# the quotations marked in a paragraph
marks(line, o, para: int, s: string)
{
	for(i := 0; i < len s; i++) {
		c := s[i];
		if(c == '\n')
			line++;
		e := -1;
		b := i + 1;
		n := 1;
		case c {
		'“' =>
			depth := 1;
			for(e = b; e < len s; e++)
				if(s[e] == '“')
					depth++;
				else if(s[e] == '”' && --depth == 0)
					break;
			# one that goes on in the next paragraph is not closed in this
			if(e == len s && blanks(s, 0) != i)
				e = -1;
		'"' =>
			for(e = b; e < len s && s[e] != '"'; e++)
				;
			if(e == len s)
				e = -1;
		'‘' =>
			for(e = b; e < len s; e++)
				if(s[e] == '’' && (e + 1 == len s || !letter(s[e+1])))
					break;
			if(e == len s)
				e = -1;
		'`' =>
			if(b < len s && s[b] == '`') {
				b++;
				n = 2;
				for(e = b; e + 1 < len s && s[e:e+2] != "''"; e++)
					;
				if(e + 1 >= len s)
					e = -1;
			}
		}
		if(e < 0)
			continue;
		keep(ref Passage(line, s[b:e], o + b, o + e, para, 0, 0));
		for(; i < e && i < len s; i++)
			if(s[i] == '\n')
				line++;
		i += n - 1;
	}
}

#
# one quotation
#
passage(file: string, line: int, s: string)
{
	parts := parse(s);
	show := clip(parts);
	best: list of ref Place;	# its parts, last first
	bestcost := -1;
	border := 0;
	for(el := editions; el != nil; el = tl el) {
		(p, cost, order) := inedition(hd el, parts, 0);
		if(p != nil && (bestcost < 0 || cost < bestcost)) {
			best = p;
			bestcost = cost;
			border = order;
		}
	}
	if(best == nil) {
		names := "";
		for(el = editions; el != nil; el = tl el) {
			if(names != nil)
				names += ", ";
			names += (hd el).name;
		}
		say(file, line, "not-found", show, "nothing near it in " + names);
		return;
	}
	(msg, first, nil) := told(parts, best, border);
	where := first.e.name + first.e.where(first.p);
	rule := "found";
	if(bestcost > 0)
		rule = "differs";
	else if(border)
		rule = "out-of-order";
	if(msg != nil)
		where += ": " + msg;
	say(file, line, rule, show, where);
}

# how a quotation's parts differ from their places (last first), and the
# first place and the last
told(parts: list of array of ref Tok, best: list of ref Place, border: int): (string, ref Place, ref Place)
{
	pl: list of ref Place;
	for(; best != nil; best = tl best)
		pl = hd best :: pl;
	first: ref Place;
	msg := "";
	last: ref Place;
	k := 0;
	for(; pl != nil; pl = tl pl) {
		p := hd pl;
		q := hd parts;
		parts = tl parts;
		k++;
		if(p == nil) {
			msg = add(msg, sys->sprint("\"%s\" is not there", words(q, 0, len q, 8)));
			continue;
		}
		if(first == nil)
			first = p;
		if(p.diff != nil)
			msg = add(msg, p.diff);
		if(border && last != nil && p.p < last.p)
			msg = add(msg, sys->sprint("\"%s\" (%s) comes before what is quoted before it (%s)",
				words(q, 0, len q, 8), at(p), at(last)));
		last = p;
	}
	return (msg, first, last);
}

at(p: ref Place): string
{
	if(p.e.places != nil)
		return "at" + p.e.where(p.p);
	return "line " + string p.e.w[p.p].line;
}

#
# quotations and their citations
#

# phil/canon's findings on the document, in its order
citations(s: string): list of ref Cite
{
	pin := array[2] of ref Sys->FD;
	pout := array[2] of ref Sys->FD;
	if(sys->pipe(pin) < 0 || sys->pipe(pout) < 0)
		fatal(sys->sprint("no pipe: %r"));
	ready := chan of string;
	spawn runcanon(pin[1], pout[1], ready);
	if((e := <-ready) != nil)
		fatal(e);
	pin[1] = pout[1] = nil;
	spawn feed(pin[0], array of byte s);
	pin[0] = nil;
	b := bufio->fopen(pout[0], Bufio->OREAD);
	l: list of ref Cite;
	line := 1;
	o := 0;		# past the citation before
	bol := 0;	# where line begins
	while((f := b.gets('\n')) != nil) {
		n := field(f, "-:", ":");
		name := field(f, ": canon/resolved: ", ": ");
		if(n == nil || name == nil)
			continue;
		while(line < int n) {
			while(s[bol++] != '\n')
				;
			line++;
			o = bol;
		}
		for(i := len name - 1; i > 0 && name[i] != ' '; i--)
			;
		place := name[i+1:];
		c := ref Cite(0, name, nil, place, place);
		for(j := 0; j < len place; j++)
			if(place[j] == '-') {
				c.first = place[0:j];
				c.last = place[j+1:];
			}
		# 1097b22-5 and 1097b22-c5 are of the page before
		if(c.last != c.first && c.last != nil) {
			(pn, pc, pl) := placeparts(c.first);
			if(c.last[0] >= 'a' && c.last[0] <= 'e')
				c.last = string pn + c.last;
			else if(isnumber(c.last)) {
				if(int c.last < pl && pl >= 10 && int c.last < 10)	# 22-5 is 22-25
					c.last = string (pl / 10) + c.last;
				c.last = sys->sprint("%d%c%s", pn, pc, c.last);
			}
		}
		c.work = field(f, "urn:cts:greekLit:", ":");
		c.at = placeof(s, o, c.first);
		o = c.at + 1;
		l = c :: l;
	}
	r: list of ref Cite;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

# what follows the first b in s, up to e or the line's end
field(s, b, e: string): string
{
	for(i := 0; i + len b <= len s; i++)
		if(s[i:i+len b] == b) {
			i += len b;
			for(j := i; j < len s && s[j] != '\n'; j++)
				if(j + len e <= len s && s[j:j+len e] == e)
					break;
			return s[i:j];
		}
	return nil;
}

# where in the line at o the citation's place is
placeof(s: string, o: int, place: string): int
{
	for(i := o; i < len s && s[i] != '\n'; i++) {
		# 514a may be written 514 a
		k := i;
		for(m := 0; m < len place && k < len s; k++)
			if(s[k] == place[m])
				m++;
			else if(s[k] != ' ' || m == 0)
				break;
		if(m == len place)
			break;
	}
	if(i < len s && s[i] != '\n')
		return i;
	return o;
}

# loaded here, not by the caller: a module's data keeps its files open
runcanon(in, res: ref Sys->FD, ready: chan of string)
{
	sys->pctl(Sys->FORKFD, nil);
	sys->dup(in.fd, 0);
	sys->dup(res.fd, 1);
	in = res = nil;
	sys->pctl(Sys->NEWFD, 0 :: 1 :: 2 :: nil);
	canon := load Command "/dis/phil/canon.dis";
	if(canon == nil) {
		ready <-= sys->sprint("cannot load phil/canon: %r");
		return;
	}
	ready <-= nil;
	{
		canon->init(nil, "phil/canon" :: nil);
	} exception {
	"*" =>
		;
	}
}

feed(fd: ref Sys->FD, a: array of byte)
{
	for(o := 0; o < len a; o += 8192) {
		n := len a - o;
		if(n > 8192)
			n = 8192;
		if(sys->write(fd, a[o:o+n], n) != n)
			return;
	}
}

# a quotation's citation: the one that follows it, or the one before it
# and the one it may share with the quotation after it, or none
citation(p, next: ref Passage, cites: list of ref Cite, bounds: array of int): list of ref Cite
{
	lo := bounds[p.para];
	hi := bounds[p.para+1];
	own, before, after, beyond, above: ref Cite;
	for(; cites != nil; cites = tl cites) {
		c := hd cites;
		if(p.block && c.at >= p.o0 && c.at < p.o1)
			own = c;
		else if(c.at < p.o0) {
			if(c.at >= lo)
				before = c;
			else if(p.para > 1 && c.at >= bounds[p.para-1])
				above = c;
		} else if(c.at >= p.o1 && c.at < hi) {
			if(after == nil && (next == nil || c.at < next.o0))
				after = c;
			if(beyond == nil)
				beyond = c;
		}
	}
	if(own != nil)
		return own :: nil;
	if(p.block) {
		if(above == nil)
			return nil;
		return above :: nil;
	}
	if(after != nil)
		return after :: nil;
	l: list of ref Cite;
	if(beyond != nil)
		l = beyond :: l;
	if(before != nil)
		l = before :: l;
	return l;
}

#
# a quotation held to the work and the passage it is cited to
#
cited(file: string, q: ref Passage, l: list of ref Cite)
{
	parts := parse(q.text);
	show := clip(parts);
	if(l == nil) {
		if(editions != nil)
			passage(file, q.line, q.text);
		else
			say(file, q.line, "uncited", show, "no citation near it");
		return;
	}
	(rule, msg, away) := held(parts, hd l);
	for(l = tl l; l != nil && rule != "found"; l = tl l) {
		(rule1, msg1, away1) := held(parts, hd l);
		if(rule1 == "found" || (rule1 == "differs" && (rule != "differs" || away > away1)))
			(rule, msg, away) = (rule1, msg1, away1);
	}
	say(file, q.line, rule, show, msg);
}

# a quotation held to one citation: the rule, what to say, and whether
# it is elsewhere in the work
held(parts: list of array of ref Tok, c: ref Cite): (string, string, int)
{
	eds := ofwork(c.work);
	if(eds == nil)
		return ("no-edition", c.text + ": no edition of it in " + dir, 0);
	best: list of ref Place;
	bestcost := -1;
	border := 0;
	off := 0;
	names := "";
	for(; eds != nil; eds = tl eds) {
		e := hd eds;
		if(names != nil)
			names += ", ";
		names += e.name;
		(lo, hi) := span(e, c);
		# first where it is cited, then anywhere
		(p, cost, order) := inedition(e, parts, lo);
		away := outside(p, lo, hi);
		if(p == nil || cost > 0 || away || order) {
			(p1, cost1, order1) := inedition(e, parts, 0);
			# a few words the same elsewhere are no evidence
			if(p1 != nil && outside(p1, lo, hi) && !telling(parts, cost1))
				p1 = nil;
			if(p != nil && away && !telling(parts, cost))
				p = nil;
			if(p1 != nil && (p == nil || cost1 < cost || (cost1 == cost && order1 < order))) {
				(p, cost, order) = (p1, cost1, order1);
				away = outside(p, lo, hi);
			}
		}
		if(p != nil && (bestcost < 0 || cost < bestcost || (cost == bestcost && away < off))) {
			best = p;
			bestcost = cost;
			border = order;
			off = away;
		}
	}
	if(best == nil)
		return ("not-found", c.text + ": nothing near it in " + names, 0);
	(msg, first, last) := told(parts, best, border);
	rule := "found";
	where := c.text + ": " + first.e.name;
	if(bestcost > 0)
		rule = "differs";
	else if(border)
		rule = "out-of-order";
	else if(off)
		rule = "misplaced";
	if(off)
		where += " has it at";
	where += first.e.where(first.p);
	if(first.e.where(last.q - 1) != first.e.where(first.p) && last.q > first.p)
		where += "-" + first.e.where(last.q - 1)[1:];
	if(msg != nil)
		where += ": " + msg;
	return (rule, where, off);
}

# Is a quotation found elsewhere than where it is cited too long, and
# too near what is there, to be so by chance, or another translation?
telling(parts: list of array of ref Tok, cost: int): int
{
	n := 0;
	for(; parts != nil; parts = tl parts)
		n += len hd parts;
	if(cost == 0)
		return n >= 6;
	return n >= 8 && cost * 6 <= n;
}

# the words of e the citation covers, and a place either side
span(e: ref Edition, c: ref Cite): (int, int)
{
	if(e.places == nil)
		return (0, len e.w);
	a := placed(e, c.first) - 1;
	b := placed(e, c.last) + 2;
	if(a < 0)
		a = 0;
	if(b >= len e.places)
		return (e.starts[a], len e.w);
	return (e.starts[a], e.starts[b]);
}

# the last place of e not after s
placed(e: ref Edition, s: string): int
{
	(pn, pc, pl) := placeparts(s);
	r := 0;
	for(i := 0; i < len e.places; i++) {
		(n, c, l) := placeparts(e.places[i]);
		if(n < pn || (n == pn && (c < pc || (c == pc && l <= pl))))
			r = i;
	}
	return r;
}

isnumber(s: string): int
{
	for(i := 0; i < len s; i++)
		if(s[i] < '0' || s[i] > '9')
			return 0;
	return len s > 0;
}

placeparts(s: string): (int, int, int)
{
	for(i := 0; i < len s && s[i] >= '0' && s[i] <= '9'; i++)
		;
	if(i == len s)
		return (int s, 0, 0);
	l := 0;
	if(i + 1 < len s)
		l = int s[i+1:];
	return (int s[0:i], s[i], l);
}

# is none of a quotation within the words lo to hi?
outside(pl: list of ref Place, lo, hi: int): int
{
	for(; pl != nil; pl = tl pl)
		if((p := hd pl) != nil && p.p < hi && p.q > lo)
			return 0;
	return 1;
}

# a work's editions, each file of its directory
ofwork(work: string): list of ref Edition
{
	if(work == nil)
		return nil;
	for(l := shelf; l != nil; l = tl l) {
		(w, eds) := hd l;
		if(w == work)
			return eds;
	}
	eds: list of ref Edition;
	(a, n) := readdir->init(dir + "/" + work, Readdir->NAME|Readdir->DESCENDING);
	for(i := 0; i < n; i++)
		if((a[i].mode & Sys->DMDIR) == 0) {
			f := work + "/" + a[i].name;
			e := Edition.open(dir + "/" + f);
			e.name = f;
			eds = e :: eds;
		}
	shelf = (work, eds) :: shelf;
	return eds;
}

add(a, b: string): string
{
	if(a == nil)
		return b;
	return a + "; " + b;
}

say(file: string, line: int, rule, show, msg: string)
{
	if(rule != "found" && rule != "uncited" && rule != "no-edition")
		bad = 1;
	out.puts(sys->sprint("%s:%d: quote/%s: \"%s\": %s\n", file, line, rule, show, msg));
}

clip(parts: list of array of ref Tok): string
{
	a := hd parts;
	s := words(a, 0, len a, 7);
	if(len a <= 7 && tl parts != nil)
		s += " ...";
	return s;
}

# words p to q as they were written, at most max of them
words(a: array of ref Tok, p, q, max: int): string
{
	s := "";
	for(i := p; i < q; i++) {
		if(i - p == max)
			return s + " ...";
		if(i > p)
			s += " ";
		s += a[i].raw;
	}
	return s;
}

# a quotation's parts, between ellipses; none empty
parse(s: string): list of array of ref Tok
{
	parts: list of array of ref Tok;
	cur: list of ref Tok;
	for(i := 0; i < len s; ) {
		if((j := ellipsis(s, i)) > i) {
			parts = part(cur, parts);
			cur = nil;
			i = j;
			continue;
		}
		if(s[i] != '[' && !wordc(s, i)) {
			i++;
			continue;
		}
		# a word, with any letters of it in brackets; or a bracket
		raw := "";
		full := "";
		bare := "";
		longest := "";
		br := 0;
		for(j = i; j < len s; )
			if(s[j] == '[') {
				for(k := j + 1; k < len s && letter(s[k]); k++)
					;
				if(k == len s || s[k] != ']')
					break;
				# a whole word in brackets is not a changed letter
				if(j == i && (k + 1 >= len s || !letter(s[k+1])))
					break;
				raw += s[j:k+1];
				full += s[j+1:k];
				if(len bare > len longest)
					longest = bare;
				bare = "";
				br = 1;
				j = k + 1;
			} else if(wordc(s, j)) {
				raw[len raw] = s[j];
				full[len full] = s[j];
				bare[len bare] = s[j];
				j++;
			} else
				break;
		if(len bare > len longest)
			longest = bare;
		if(j > i) {
			if(br && digits(full[len bare:]) == 0 && longest != nil)
				cur = ref Tok(norm(longest), raw, 0, Part) :: cur;
			else if(br && longest != nil)	# a note's mark after a word
				cur = ref Tok(norm(longest), longest, 0, Plain) :: cur;
			else
				cur = ref Tok(norm(full), raw, 0, Plain) :: cur;
			i = j;
			continue;
		}
		# [sic], [^3], [12]: the quoter's; other words in brackets
		for(j = i + 1; j < len s && s[j] != ']'; j++)
			;
		if(j == len s) {
			i++;
			continue;
		}
		in := s[i+1:j];
		if(in != "sic" && in != "sic." && in != nil && in[0] != '^' && !digits(in))
			cur = ref Tok("", s[i:j+1], 0, Wild) :: cur;
		i = j + 1;
	}
	parts = part(cur, parts);
	r: list of array of ref Tok;
	for(; parts != nil; parts = tl parts)
		r = hd parts :: r;
	return r;
}

part(l: list of ref Tok, parts: list of array of ref Tok): list of array of ref Tok
{
	# words put in at a part's end stand for nothing that can be looked for
	while(l != nil && (hd l).kind == Wild)
		l = tl l;
	r: list of ref Tok;
	n := 0;
	for(; l != nil; l = tl l) {
		r = hd l :: r;
		n++;
	}
	while(r != nil && (hd r).kind == Wild) {
		r = tl r;
		n--;
	}
	if(r == nil)
		return parts;
	a := array[n] of ref Tok;
	for(i := 0; i < n; i++) {
		a[i] = hd r;
		r = tl r;
	}
	return a :: parts;
}

digits(s: string): int
{
	for(i := 0; i < len s; i++)
		if((s[i] < '0' || s[i] > '9') && s[i] != ',' && s[i] != ' ' && s[i] != '-')
			return 0;
	return len s > 0;
}

# past an ellipsis at i: …, ..., . . ., and any of them in brackets
ellipsis(s: string, i: int): int
{
	j := i;
	b := s[j] == '[';
	if(b)
		j = blanks(s, j + 1);
	if(j < len s && s[j] == '…')
		j++;
	else {
		n := 0;
		k := j;
		while(k < len s && s[k] == '.') {
			n++;
			j = k + 1;
			k = blanks(s, j);
		}
		if(n < 3)
			return i;
	}
	if(b) {
		j = blanks(s, j);
		if(j == len s || s[j] != ']')
			return i;
		j++;
	}
	return j;
}

#
# where the parts are in an edition: a place each, last first, or nil
# for one that is nowhere; what they differ by in all; whether they are
# there only in another order.  None at all if no part of any length is
# there.
#
inedition(e: ref Edition, parts: list of array of ref Tok, from: int): (list of ref Place, int, int)
{
	pl: list of ref Place;
	cost := 0;
	order := 0;
	after := from;
	some := 0;
	for(; parts != nil; parts = tl parts) {
		q := hd parts;
		p := find(e, q, after);
		if(after > from && (p == nil || p.cost > 0)) {
			b := find(e, q, from);
			if(b != nil && (p == nil || b.cost < p.cost)) {
				p = b;
				if(b.p < after)
					order = 1;
			}
		}
		pl = p :: pl;
		if(p == nil) {
			cost += len q;
			continue;
		}
		if(len q >= 4 || tl parts == nil && !some)
			some = 1;
		cost += p.cost;
		after = p.q;
	}
	if(!some)
		return (nil, 0, 0);
	return (pl, cost, order);
}

# the nearest passage to q from word after on
find(e: ref Edition, q: array of ref Tok, after: int): ref Place
{
	if((p := exact(e, q, after)) >= 0)
		return ref Place(e, p, p + len q, 0, nil);
	if(len q < 4)
		return nil;
	# each word of q that is not common votes for where q would begin
	votes := array[len e.w / Bucket + 3] of { * => 0 };
	seen: list of int;
	most := common(e, q);
	for(i := 0; i < len q; i++) {
		if(q[i].kind != Plain)
			continue;
		x := e.look(q[i].s);
		if(x == nil || x.n > most)
			continue;
		v := 1;
		if(x.n <= 5)
			v = 8;
		else if(x.n <= 50)
			v = 4;
		for(l := x.at; l != nil && hd l >= after; l = tl l) {
			b := (hd l - i + len q) / Bucket;	# never negative
			if(b >= len votes)
				b = len votes - 1;
			if(votes[b] == 0)
				seen = b :: seen;
			votes[b] += v;
		}
	}
	best: ref Place;
	wild := 0;
	for(i = 0; i < len q; i++)
		if(q[i].kind == Wild)
			wild++;
	slack := Bucket + len q / 4 + Few * wild;
	for(t := 0; t < Tries && seen != nil && (best == nil || best.cost > 0); t++) {
		top := -1;
		sum := 0;
		for(l := seen; l != nil; l = tl l) {
			b := hd l;
			if(votes[b] <= 0)
				continue;
			v := votes[b];
			if(b + 1 < len votes && votes[b+1] > 0)
				v += votes[b+1];
			if(v > sum) {
				sum = v;
				top = b;
			}
		}
		if(top < 0)
			break;
		votes[top] = -1;
		if(top + 1 < len votes)
			votes[top+1] = -1;
		from := top * Bucket - len q - slack;
		if(from < after)
			from = after;
		till := top * Bucket + 2 * Bucket + slack;
		if(till > len e.w)
			till = len e.w;
		if(from >= till)
			continue;
		x := near(e, q, from, till);
		if(best == nil || x.cost < best.cost)
			best = x;
	}
	if(best == nil || best.cost > allowed(len q))
		return nil;
	return best;
}

# how often a word of q may be found and still vote: Common, or what it
# takes for six of them to
common(e: ref Edition, q: array of ref Tok): int
{
	most := 0;
	for(k := 0; k < 6; k++) {
		next := -1;
		for(i := 0; i < len q; i++)
			if(q[i].kind == Plain && (x := e.look(q[i].s)) != nil && x.n > most && (next < 0 || x.n < next))
				next = x.n;
		if(next < 0)
			break;
		most = next;
	}
	if(most < Common)
		most = Common;
	return most;
}

# how many words may differ in a quotation of n and it still be one
allowed(n: int): int
{
	if(n < 7)
		return 1;
	return n * 3 / 10;
}

exact(e: ref Edition, q: array of ref Tok, after: int): int
{
	rare: ref Entry;
	at := 0;
	for(i := 0; i < len q; i++) {
		if(q[i].kind == Wild)
			return -1;
		if(q[i].kind != Plain)
			continue;
		x := e.look(q[i].s);
		if(x == nil)
			return -1;
		if(rare == nil || x.n < rare.n) {
			rare = x;
			at = i;
		}
	}
	if(rare == nil)
		return -1;
	found := -1;
	for(l := rare.at; l != nil; l = tl l) {
		p := hd l - at;
		if(p < after)
			break;
		if(p + len q > len e.w)
			continue;
		for(i = 0; i < len q; i++)
			if(!same(q[i], e.w[p+i]))
				break;
		if(i == len q)
			found = p;
	}
	return found;
}

same(q, w: ref Tok): int
{
	if(q.kind == Plain)
		return q.s == w.s;
	if(q.kind == Part)
		for(i := 0; i + len q.s <= len w.s; i++)
			if(w.s[i:i+len q.s] == q.s)
				return 1;
	return 0;
}

# q against words from to to: the fewest words put in, left out or
# changed, beginning and ending where it is best
near(e: ref Edition, q: array of ref Tok, from, till: int): ref Place
{
	m := len q;
	n := till - from;
	d := array[(m + 1) * (n + 1)] of int;
	w := n + 1;
	for(j := 0; j <= n; j++)
		d[j] = 0;
	for(i := 1; i <= m; i++) {
		wild := q[i-1].kind == Wild;
		one := 1;
		if(wild)
			one = 0;
		d[i*w] = d[(i-1)*w] + one;
		for(j = 1; j <= n; j++) {
			c := d[(i-1)*w+j] + one;	# q's word is put in
			v := d[i*w+j-1] + one;		# the edition's is left out
			if(v < c)
				c = v;
			if(!wild) {
				v = d[(i-1)*w+j-1];
				if(!same(q[i-1], e.w[from+j-1]))
					v++;
				if(v < c)
					c = v;
			}
			d[i*w+j] = c;
		}
	}
	end := 0;
	for(j = 1; j <= n; j++)
		if(d[m*w+j] < d[m*w+end])
			end = j;
	# back from the end, gathering what differs
	diff: list of string;
	i = m;
	j = end;
	qi := -1;	# the end, in q and in the edition, of a run that differs
	ej := -1;
	while(i > 0) {
		c := d[i*w+j];
		wild := q[i-1].kind == Wild;
		op := 0;
		if(!wild && j > 0 && same(q[i-1], e.w[from+j-1]) && c == d[(i-1)*w+j-1])
			op = 'm';
		else if(wild) {
			if(c == d[(i-1)*w+j])
				op = 'w';
			else
				op = 'W';
		} else if(j > 0 && c == d[(i-1)*w+j-1] + 1)
			op = 's';
		else if(c == d[(i-1)*w+j] + 1)
			op = 'q';
		else
			op = 'e';
		if(op == 's' || op == 'q' || op == 'e') {
			if(qi < 0) {
				qi = i;
				ej = j;
			}
		} else if(qi >= 0) {
			diff = tell(e, q, i, qi, from + j, from + ej) :: diff;
			qi = -1;
		}
		case op {
		'm' or 's' =>
			i--;
			j--;
		'q' or 'w' =>
			i--;
		* =>
			j--;
		}
	}
	if(qi >= 0)
		diff = tell(e, q, 0, qi, from + j, from + ej) :: diff;
	s := "";
	for(k := 0; diff != nil; diff = tl diff) {
		if(k++ == 6) {
			s = add(s, "and more");
			break;
		}
		s = add(s, hd diff);
	}
	p := from + j;
	if(p >= len e.w)
		p = len e.w - 1;
	return ref Place(e, p, from + end, d[m*w+end], s);
}

# q's words a to b stand where the edition has its words p to r
tell(e: ref Edition, q: array of ref Tok, a, b, p, r: int): string
{
	if(a == b)
		return sys->sprint("leaves out \"%s\"", words(e.w, p, r, 12));
	if(p == r)
		return sys->sprint("adds \"%s\"", words(q, a, b, 12));
	return sys->sprint("has \"%s\" for \"%s\"", words(q, a, b, 12), words(e.w, p, r, 12));
}

fatal(s: string)
{
	sys->fprint(sys->fildes(2), "phil/quote: %s\n", s);
	raise "fail:error";
}
