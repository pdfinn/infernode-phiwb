implement Inquiry;

#
# inquiry - a problem's files, and what prove decides of them.  See
# module/inquiry.m.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;
include "sh.m";
include "inquiry.m";

PROVE: con "/dis/phil/prove.dis";

init(): string
{
	sys = load Sys Sys->PATH;
	bufio = load Bufio Bufio->PATH;
	if(bufio == nil)
		return sys->sprint("cannot load %s: %r", Bufio->PATH);
	return nil;
}

analyse(dir: string): (ref Analysis, string)
{
	(cl, err) := claims(dir);
	if(err != nil)
		return (nil, err);
	if(cl == nil)
		return (nil, claimsfile(dir) + " has no claims (P and A lines)");
	a := ref Analysis(dir, cl, nil, nil, nil, nil, nil, nil);
	names: list of string;
	for(l := cl; l != nil; l = tl l)
		names = (hd l).name :: names;
	(imp, coh, ferr) := family(dir);
	if(ferr != nil)
		a.problems = claimsfile(dir) + ": positions/failed: " + ferr :: a.problems;
	a.impossible = imp;
	a.coherent = coh;
	(named, perrs) := positions(dir);
	for(; perrs != nil; perrs = tl perrs)
		a.problems = hd perrs :: a.problems;
	for(pl := named; pl != nil; pl = tl pl){
		p := hd pl;
		for(ql := p.claims; ql != nil; ql = tl ql)
			if(!member(hd ql, names))
				a.problems = sys->sprint("%s:%d: positions/unknown-claim: %s holds %s, which is not a claim of %s", p.file, p.line, p.name, hd ql, claimsfile(dir)) :: a.problems;
	}
	a.named = named;
	for(csl := cases(dir); csl != nil; csl = tl csl){
		c := hd csl;
		if(sys->stat(c.dir + "/logic").t0 < 0){
			a.problems = sys->sprint("%s: cases/no-logic: case %s has no logic file: what is true and false in it", c.dir, c.id) :: a.problems;
			continue;
		}
		(vs, lines, derr) := decide(dir, c);
		if(derr != nil){
			a.problems = derr :: a.problems;
			continue;
		}
		a.cases = (c, vs) :: a.cases;
		a.proven = (c.id, lines) :: a.proven;
	}
	a.cases = revcv(a.cases);
	a.proven = revpl(a.proven);
	a.problems = reverse(a.problems);
	return (a, nil);
}

counted(c: ref Case): int
{
	return c.possible == Yes;
}

fails(a: ref Analysis, p: ref Position, c: ref Case): list of string
{
	r := refutes(a, p, c);
	if(r != nil && c.id != STORY){
		(f, nil) := begging(a, p, c);
		if(f != nil)
			return nil;
	}
	return r;
}

refutes(a: ref Analysis, p: ref Position, c: ref Case): list of string
{
	for(cl := a.cases; cl != nil; cl = tl cl){
		(cc, vs) := hd cl;
		if(cc != c)
			continue;
		r: list of string;
		for(ql := p.claims; ql != nil; ql = tl ql)
			if(verdict(vs, hd ql) == Fails && !categorical(claimtext(a, hd ql)))
				r = hd ql :: r;
		return reverse(r);
	}
	return nil;
}

# Whether case c begs the question against p, as the rivals the
# positions file names have it: the first formula it settles that a
# rival's theses give and p, with the story, denies; and that rival.
begcache: list of (string, string, string);
begging(a: ref Analysis, p: ref Position, c: ref Case): (string, string)
{
	if(c.id == STORY || refutes(a, p, c) == nil)
		return (nil, nil);
	key := a.dir + "|" + c.id + "|" + p.name + "|" + join(p.claims, " ");
	for(bl := begcache; bl != nil; bl = tl bl)
		if((hd bl).t0 == key)
			return ((hd bl).t1, (hd bl).t2);
	prepare(a);
	(f, by) := (string nil, string nil);
	for(yl := a.named; yl != nil && f == nil; yl = tl yl){
		y := hd yl;
		if(y.name == p.name || samelist(y.claims, p.claims))
			continue;
		if((f = begs(a, p, y, c)) != nil)
			by = y.name;
	}
	begcache = (key, f, by) :: begcache;
	return (f, by);
}

claimbegs(a: ref Analysis, claim: string, c: ref Case): (string, string)
{
	(f, by) := (string nil, string nil);
	for(pl := appendpos(a.coherent, a.named); pl != nil; pl = tl pl){
		p := hd pl;
		if(!member(claim, p.claims) || !member(claim, refutes(a, p, c)))
			continue;
		(bf, bby) := begging(a, p, c);
		if(bf == nil)
			return (nil, nil);
		if(f == nil)
			(f, by) = (bf, bby);
	}
	return (f, by);
}

appendpos(a, b: list of ref Position): list of ref Position
{
	r := b;
	for(l := revp(a); l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

# The case begs the question against x, as y has it, when what it says
# that y's theses give, taken together, x with the story denies: the
# case puts y's answer as a situation.  Its parts are taken together
# because a side may deny only their meeting (that one thing is wholly
# in Socrates and wholly in Plato) and not either alone.
begs(a: ref Analysis, x, y: ref Position, c: ref Case): string
{
	prepare(a);
	f := given(a, y, c);
	if(f != nil && entails(a, x.claims, 1, "!(" + f + ")"))
		return f;
	return nil;
}

# What case c says that y's theses alone give: its parts so given,
# joined by and; nil if none.
given(a: ref Analysis, y: ref Position, c: ref Case): string
{
	story: list of string;
	for(sl := situation(storyfile(a.dir)); sl != nil; sl = tl sl)
		story = squeeze((hd sl).t1) :: story;
	parts: list of string;
	for(fl := situation(c.dir + "/logic"); fl != nil; fl = tl fl){
		(nil, f) := hd fl;
		# what the story already says is no part of what the case adds
		if(member(squeeze(f), story) || !entails(a, y.claims, 0, f))
			continue;
		parts = f :: parts;
	}
	if(parts == nil)
		return nil;
	if(tl parts == nil)
		return hd parts;
	r := "";
	for(parts = reverse(parts); parts != nil; parts = tl parts){
		if(r != "")
			r += " & ";
		r += "(" + hd parts + ")";
	}
	return r;
}

samelist(a, b: list of string): int
{
	if(len a != len b)
		return 0;
	for(; a != nil; a = tl a)
		if(!member(hd a, b))
			return 0;
	return 1;
}

# The formulas a case or the story gives, each with its line.
situation(file: string): list of (int, string)
{
	b := bufio->open(file, Bufio->OREAD);
	if(b == nil)
		return nil;
	r: list of (int, string);
	n := 0;
	while((s := b.gets('\n')) != nil){
		n++;
		(nf, fl) := sys->tokenize(s, "\t\n");
		f := "";
		if(nf == 2 && hd tl fl == "1")
			f = hd fl;
		else if(nf == 2 && hd tl fl == "0")
			f = "!" + hd fl;
		else if(nf == 2 && hd fl == "holds")
			f = hd tl fl;
		if(f != "")
			r = (n, f) :: r;
	}
	rr: list of (int, string);
	for(; r != nil; r = tl r)
		rr = hd r :: rr;
	return rr;
}

# Every question of entailment the test of begging can ask of a, put
# to prove -Q in one run, and the answers kept for entails: for each
# position (coherent or named) a counted case refutes, each rival named
# in positions and each formula the case gives, whether the rival's
# claims give it and whether the position's, with the story, deny it.
prepared: list of string;
prepare(a: ref Analysis)
{
	key := a.dir + "|" + string len a.claims;
	if(member(key, prepared))
		return;
	prepared = key :: prepared;
	# the pairs to ask about: a position a counted case refutes, and a
	# rival named in positions
	pairs: list of (ref Position, ref Position, ref Case);
	for(pl := appendpos(a.coherent, a.named); pl != nil; pl = tl pl){
		p := hd pl;
		for(cl := a.cases; cl != nil; cl = tl cl){
			(c, nil) := hd cl;
			if(c.id == STORY || !counted(c) || refutes(a, p, c) == nil)
				continue;
			for(yl := a.named; yl != nil; yl = tl yl){
				y := hd yl;
				if(y.name != p.name && !samelist(y.claims, p.claims))
					pairs = (p, y, c) :: pairs;
			}
		}
	}
	# first what each rival's theses give of each case, then whether the
	# position, with the story, denies that
	qs: list of (list of string, int, string);
	for(l := pairs; l != nil; l = tl l){
		(nil, y, c) := hd l;
		for(fl := situation(c.dir + "/logic"); fl != nil; fl = tl fl)
			qs = (y.claims, 0, (hd fl).t1) :: qs;
	}
	batch(a, qs);
	qs = nil;
	for(l = pairs; l != nil; l = tl l){
		(p, y, c) := hd l;
		if((f := given(a, y, c)) != nil)
			qs = (p.claims, 1, "!(" + f + ")") :: qs;
	}
	batch(a, qs);
}

# Questions of entailment put to prove -Q in one run, the answers kept
# for entails.
batch(a: ref Analysis, qs: list of (list of string, int, string))
{
	if(qs == nil)
		return;
	# the file: the claims' atoms, logic and domain, every claim, the
	# story's formulas as statements of their own
	lines := headerlines(a.dir);
	for(cl := a.claims; cl != nil; cl = tl cl)
		lines = sys->sprint("%s\t-\t%s", (hd cl).name, (hd cl).text) :: lines;
	k := 0;
	snames: list of string;
	for(sl := situation(storyfile(a.dir)); sl != nil; sl = tl sl){
		nm := sys->sprint("STORY%d", ++k);
		snames = nm :: snames;
		lines = sys->sprint("%s\t-\t%s", nm, (hd sl).t1) :: lines;
	}
	keys: list of string;
	qlines: list of string;
	n := 0;
	for(ql := qs; ql != nil; ql = tl ql){
		(claims, st, f) := hd ql;
		qk := entkey(a, claims, st, f);
		if(member(qk, keys) || cached(qk) >= 0)
			continue;
		keys = qk :: keys;
		names := join(claims, " ");
		if(st)
			names += " " + join(snames, " ");
		qlines = sys->sprint("%d\t%s\t%s", n++, names, f) :: qlines;
	}
	if(qlines == nil)
		return;
	# prove -Q tries the individuals named, which decides statements that
	# say only what holds of all, and questions of those named; what has
	# a some in it entails asks by itself, as an argument
	for(ll := lines; ll != nil; ll = tl ll){
		(nil, fl) := sys->tokenize(hd ll, "\t");
		if(len fl == 3 && hd fl != "atom" && hd fl != "domain" && hd fl != "logic" && !plain(hd tl tl fl))
			return;
	}
	for(ll = qlines; ll != nil; ll = tl ll){
		(nil, fl) := sys->tokenize(hd ll, "\t");
		if(len fl == 3 && quantified(hd tl tl fl))
			return;
	}
	pid := sys->pctl(0, nil);
	(lf, qf) := (sys->sprint("%s/.entails%d.logic", a.dir, pid), sys->sprint("%s/.entails%d.q", a.dir, pid));
	if(writefile(lf, reverse(lines)) != nil || writefile(qf, reverse(qlines)) != nil){
		sys->remove(lf);
		sys->remove(qf);
		return;
	}
	(out, nil) := run(PROVE, "-Q" :: qf :: lf :: nil);
	sys->remove(lf);
	sys->remove(qf);
	ka := array[n] of string;
	i := n;
	for(kl := keys; kl != nil; kl = tl kl)
		ka[--i] = hd kl;
	for(; out != nil; out = tl out){
		(nw, w) := sys->tokenize(hd out, " ");
		if(nw != 2)
			continue;
		v := -1;
		case hd w {
		"entails/yes" =>	v = 1;
		"entails/no" or "entails/inconsistent" =>	v = 0;
		}
		j := int hd tl w;
		if(v >= 0 && j >= 0 && j < n)
			entcache = (ka[j], v) :: entcache;
	}
}

# Whether a formula has an all or a some.
quantified(f: string): int
{
	(nil, ws) := sys->tokenize(f, " \t()&|!¬∧∨→↔<>-~");
	for(; ws != nil; ws = tl ws)
		case hd ws {
		"all" or "some" or "every" or "each" or "forall" or "exists" =>
			return 1;
		* =>
			if((hd ws)[0] == '∀' || (hd ws)[0] == '∃')
				return 1;
		}
	return 0;
}

# Whether it is all x: all y: ... and nothing quantified after, or
# has no all or some.
plain(f: string): int
{
	for(;;){
		(nil, ws) := sys->tokenize(f, " \t");
		if(ws == nil)
			return 1;
		w := hd ws;
		if(w != "all" && w != "every" && w != "each" && w != "forall" && w[0] != '∀')
			return !quantified(f);
		for(i := 0; i < len f && f[i] != ':' && f[i] != '.'; i++)
			;
		if(i == len f)
			return 0;
		f = f[i+1:];
	}
}

entkey(a: ref Analysis, cl: list of string, story: int, f: string): string
{
	return a.dir + "|" + join(cl, " ") + "|" + string story + "|" + f;
}

cached(key: string): int
{
	for(el := entcache; el != nil; el = tl el)
		if((hd el).t0 == key)
			return (hd el).t1;
	return -1;
}

headerlines(dir: string): list of string
{
	lines: list of string;
	b := bufio->open(claimsfile(dir), Bufio->OREAD);
	if(b != nil)
		while((s := b.gets('\n')) != nil){
			(nf, fl) := sys->tokenize(s, "\t\n");
			if(nf >= 2 && (hd fl == "atom" || hd fl == "domain" || hd fl == "logic")){
				if(s[len s-1] == '\n')
					s = s[0:len s-1];
				lines = s :: lines;
			}
		}
	return lines;
}

# Whether the claims named (and the story, if story) prove f: an
# argument of them, its atoms, logic and domain the claims' file's, put
# to prove.  Claims that contradict each other prove nothing here.
entcache: list of (string, int);
entails(a: ref Analysis, cl: list of string, story: int, f: string): int
{
	key := entkey(a, cl, story, f);
	if((v := cached(key)) >= 0)
		return v;
	lines := headerlines(a.dir);
	k := 0;
	for(; cl != nil; cl = tl cl)
		if((t := claimtext(a, hd cl)) != "")
			lines = sys->sprint("P%d\t-\t%s", ++k, t) :: lines;
	if(story)
		for(sl := situation(storyfile(a.dir)); sl != nil; sl = tl sl)
			lines = sys->sprint("A%d\t-\t%s", ++k, (hd sl).t1) :: lines;
	lines = sys->sprint("C\t-\t%s", f) :: lines;
	tmp := sys->sprint("%s/.entails%d.logic", a.dir, sys->pctl(0, nil));
	if(writefile(tmp, reverse(lines)) != nil)
		return 0;
	(check, nil) := run(PROVE, tmp :: nil);
	sys->remove(tmp);
	v = 0;
	for(l := check; l != nil; l = tl l){
		if(after(hd l, "argue/inconsistent") != nil || has(hd l, "argue/inconsistent")){
			v = 0;
			break;
		}
		# a conclusion that is a premise: circular as an argument, and
		# entailed all the same
		if(has(hd l, "argue/valid 1") || has(hd l, "argue/circular"))
			v = 1;
	}
	entcache = (key, v) :: entcache;
	return v;
}

has(s, t: string): int
{
	for(i := 0; i + len t <= len s; i++)
		if(s[i:i+len t] == t)
			return 1;
	return 0;
}

claimtext(a: ref Analysis, name: string): string
{
	for(cl := a.claims; cl != nil; cl = tl cl)
		if((hd cl).name == name)
			return (hd cl).text;
	return "";
}

# A case is a situation that could be, not the one that is: it refutes
# what is meant to hold in every situation (a condition, a choice, all,
# some, a necessity or an obligation), not a plain claim about how things
# are, which is false in many a possible situation and none the worse.
categorical(t: string): int
{
	if(t == "")
		return 0;
	(nil, ws) := sys->tokenize(t, " \t()&!∧¬");
	for(; ws != nil; ws = tl ws){
		w := hd ws;
		case w {
		"all" or "some" or "ought" or "permitted" or "O" or "P" =>
			return 0;
		}
		for(i := 0; i < len w; i++){
			c := w[i];
			if(!(c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9' || c == '_' || c == ',' || c == '.'))
				return 0;
		}
	}
	return 1;
}

revcv(l: list of (ref Case, list of ref Verdict)): list of (ref Case, list of ref Verdict)
{
	r: list of (ref Case, list of ref Verdict);
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

revpl(l: list of (string, list of string)): list of (string, list of string)
{
	r: list of (string, list of string);
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

storyfile(dir: string): string
{
	return dir + "/cases/" + STORY + "/logic";
}

claimsfile(dir: string): string
{
	return dir + "/claims.logic";
}

document(dir: string): string
{
	f := dir + "/claims.md";
	if(sys->stat(f).t0 < 0)
		return nil;
	return f;
}

# The claims: what prove -p and -k take as the family, its P and A
# lines (a premise that only reports another's claim is not one).
claims(dir: string): (list of ref Claim, string)
{
	f := claimsfile(dir);
	b := bufio->open(f, Bufio->OREAD);
	if(b == nil)
		return (nil, sys->sprint("cannot open %s: %r", f));
	r: list of ref Claim;
	n := 0;
	while((s := b.gets('\n')) != nil){
		n++;
		if(s[len s-1] == '\n')
			s = s[0:len s-1];
		(nf, fl) := sys->tokenize(s, "\t");
		if(nf < 3)
			continue;
		name := hd fl;
		if(name == nil || (name[0] != 'P' && name[0] != 'A') || !digits(name[1:]))
			continue;
		says := 0;
		for(xl := tl tl tl fl; xl != nil; xl = tl xl)
			if(len hd xl > 5 && (hd xl)[0:5] == "says ")
				says = 1;
		if(!says)
			r = ref Claim(name, n, hd tl tl fl) :: r;
	}
	return (revc(r), nil);
}

# The atoms the claims declare, a name each (a predicate's without its
# parameters), with the line of its declaration.
atoms(dir: string): list of (string, int)
{
	b := bufio->open(claimsfile(dir), Bufio->OREAD);
	if(b == nil)
		return nil;
	r: list of (string, int);
	n := 0;
	while((s := b.gets('\n')) != nil){
		n++;
		(nf, fl) := sys->tokenize(s, "\t\n");
		if(nf < 2 || hd fl != "atom")
			continue;
		name := hd tl fl;
		for(i := 0; i < len name; i++)
			if(name[i] == '(' || name[i] == ' '){
				name = name[0:i];
				break;
			}
		r = (name, n) :: r;
	}
	rr: list of (string, int);
	for(; r != nil; r = tl r)
		rr = hd r :: rr;
	return rr;
}

# Whether a claim's formula names the atom (as a word of it).
mentions(c: ref Claim, atom: string): int
{
	t := c.text;
	for(i := 0; i + len atom <= len t; i++){
		if(t[i:i+len atom] != atom)
			continue;
		if(i > 0 && isword(t[i-1]))
			continue;
		if(i + len atom < len t && isword(t[i+len atom]))
			continue;
		return 1;
	}
	return 0;
}

isword(c: int): int
{
	return c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9' || c == '_';
}

# dir/splits: a line for each atom whose two senses were weighed, split
# or not:
#	split	could	could_alt could_choose	why
#	nosplit	could	why
splits(dir: string): list of string
{
	b := bufio->open(dir + "/splits", Bufio->OREAD);
	if(b == nil)
		return nil;
	r: list of string;
	while((s := b.gets('\n')) != nil){
		(nf, fl) := sys->tokenize(s, "\t\n");
		if(nf >= 2 && (hd fl == "split" || hd fl == "nosplit"))
			r = hd tl fl :: r;
	}
	return r;
}

digits(s: string): int
{
	if(s == nil)
		return 0;
	for(i := 0; i < len s; i++)
		if(s[i] < '0' || s[i] > '9')
			return 0;
	return 1;
}

# The cases, in the order of their names, each with whether it is
# possible: a person's lines (hand) decide when there are any, and
# disagreeing they make it disputed; otherwise the models' lines, which
# a person has not checked.
cases(dir: string): list of ref Case
{
	cd := dir + "/cases";
	fd := sys->open(cd, Sys->OREAD);
	if(fd == nil)
		return nil;
	ids: list of string;
	for(;;){
		(n, d) := sys->dirread(fd);
		if(n <= 0)
			break;
		for(i := 0; i < n; i++)
			if(d[i].mode & Sys->DMDIR)
				ids = d[i].name :: ids;
	}
	r: list of ref Case;
	for(il := sortstr(ids); il != nil; il = tl il){
		c := ref Case(hd il, cd + "/" + hd il, Unjudged, nil, 0, 0);
		judge(c);
		# the problem's own scenario could happen: the problem says so
		if(c.id == STORY && c.possible != No && c.possible != Disputed){
			c.possible = Yes;
			c.by = "given";
		}
		# a reading of an earlier text, or of earlier logic, is no reading
		if(c.read){
			(rok, rd) := sys->stat(c.dir + "/reading");
			(tok, td) := sys->stat(c.dir + "/text");
			(lok, ld) := sys->stat(c.dir + "/logic");
			if(rok < 0 || tok >= 0 && td.mtime > rd.mtime || lok >= 0 && ld.mtime > rd.mtime)
				c.read = 0;
		}
		r = c :: r;
	}
	return revcase(r);
}

judge(c: ref Case)
{
	b := bufio->open(c.dir + "/verdicts", Bufio->OREAD);
	if(b == nil)
		return;
	(hv, mv) := (-1, -1);
	(hline, mline) := (0, 0);
	(hsplit, msplit) := (0, 0);
	n := 0;
	while((s := b.gets('\n')) != nil){
		n++;
		(nf, fl) := sys->tokenize(s, "\t\n");
		if(nf < 3 || hd fl != "possible")
			continue;
		v := -1;
		case hd tl fl {
		"1" =>	v = 1;
		"0" =>	v = 0;
		* =>	continue;
		}
		if(hd tl tl fl == "reader")
			c.read = 1;
		if(hd tl tl fl == "hand"){
			if(hv >= 0 && hv != v)
				hsplit = 1;
			if(hv < 0)
				hline = n;
			hv = v;
		}else{
			if(mv >= 0 && mv != v)
				msplit = 1;
			if(mv < 0)
				mline = n;
			mv = v;
		}
	}
	if(hv >= 0){
		c.by = "hand";
		c.line = hline;
		if(hsplit)
			c.possible = Disputed;
		else if(hv)
			c.possible = Yes;
		else
			c.possible = No;
	}else if(mv >= 0){
		c.by = "model";
		c.line = mline;
		if(msplit)
			c.possible = Disputed;
		else if(mv)
			c.possible = Yes;
		else
			c.possible = No;
	}
}

# Named positions: position, its name, the claims it holds (blank or
# comma separated), and who holds it.
positions(dir: string): (list of ref Position, list of string)
{
	f := dir + "/positions";
	b := bufio->open(f, Bufio->OREAD);
	if(b == nil)
		return (nil, nil);
	r: list of ref Position;
	errs: list of string;
	n := 0;
	while((s := b.gets('\n')) != nil){
		n++;
		(nf, fl) := sys->tokenize(s, "\t\n");
		if(nf == 0 || (hd fl)[0] == '#')
			continue;
		if(hd fl != "position" || nf < 3){
			errs = sys->sprint("%s:%d: positions/syntax: a position is: position, its name, its claims, who holds it", f, n) :: errs;
			continue;
		}
		(nil, cl) := sys->tokenize(hd tl tl fl, " ,");
		holder := "";
		if(nf > 3)
			holder = hd tl tl tl fl;
		r = ref Position(hd tl fl, cl, holder, f, n) :: r;
	}
	return (revp(r), reverse(errs));
}

family(dir: string): (list of list of string, list of ref Position, string)
{
	# the positions are over the theses, the problem's own story held
	# fixed (prove -p -k): what cannot all be true in it
	args := "-p" :: claimsfile(dir) :: nil;
	if(sys->stat(storyfile(dir)).t0 >= 0)
		args = "-p" :: "-k" :: storyfile(dir) :: claimsfile(dir) :: nil;
	(lines, err) := run(PROVE, args);
	if(err != nil)
		return (nil, nil, err);
	(all, cerr) := claims(dir);
	if(cerr != nil)
		return (nil, nil, cerr);
	names: list of string;
	for(al := all; al != nil; al = tl al)
		names = (hd al).name :: names;
	impossible: list of list of string;
	coherent: list of ref Position;
	for(; lines != nil; lines = tl lines){
		l := hd lines;
		if((m := after(l, "positions/impossible: ")) != nil){
			# P1 (S1): P1, P2 and P4 cannot all be true
			m = after(m, ": ");
			set: list of string;
			if((x := before(m, " cannot all be true")) != nil)
				set = namelist(x);
			else if((x = before(m, " can never be true")) != nil)
				set = x :: nil;
			if(set != nil)
				impossible = set :: impossible;
		}else if((m = after(l, "positions/coherent: ")) != nil){
			dropped: list of string;
			if((x := before(m, ": ")) != nil)
				m = x;
			if((x = after(m, "give up ")) != nil)
				dropped = namelist(x);
			kept: list of string;
			for(nl := names; nl != nil; nl = tl nl)
				if(!member(hd nl, dropped))
					kept = hd nl :: kept;
			what := "all";
			if(dropped != nil)
				what = "give up " + andlist(dropped);
			coherent = ref Position(what, kept, nil, claimsfile(dir), 0) :: coherent;
		}else if((m = after(l, "positions/too-many: ")) != nil)
			return (nil, nil, m);
		else if(after(l, "argue/syntax: ") != nil || after(l, "cases/syntax: ") != nil || after(l, "cases/impossible: ") != nil)
			return (nil, nil, l);
	}
	return (reverse2(impossible), revp(coherent), nil);
}

decide(dir: string, c: ref Case): (list of ref Verdict, list of string, string)
{
	args := "-k" :: c.dir + "/logic" :: claimsfile(dir) :: nil;
	if((d := document(dir)) != nil)
		args = appends(args, d :: nil);
	(lines, err) := run(PROVE, args);
	if(err != nil)
		return (nil, nil, err);
	vs: list of ref Verdict;
	for(l := lines; l != nil; l = tl l){
		s := hd l;
		v := -1;
		m: string;
		if((m = after(s, "cases/holds: ")) != nil)
			v = Holds;
		else if((m = after(s, "cases/fails: ")) != nil)
			v = Fails;
		else if((m = after(s, "cases/open: ")) != nil)
			v = Open;
		else if((m = after(s, "cases/vacuous: ")) != nil)
			v = Vacuous;
		else if(after(s, "cases/syntax: ") != nil || after(s, "cases/impossible: ") != nil)
			return (nil, lines, s);
		if(v < 0)
			continue;
		# P4 (S4): fails in case x
		name := m;
		for(i := 0; i < len m; i++)
			if(m[i] == ':' || m[i] == ' '){
				name = m[0:i];
				break;
			}
		vs = ref Verdict(name, v) :: vs;
	}
	return (revv(vs), lines, nil);
}

verdict(l: list of ref Verdict, claim: string): int
{
	for(; l != nil; l = tl l)
		if((hd l).claim == claim)
			return (hd l).v;
	return -1;
}

run(cmd: string, args: list of string): (list of string, string)
{
	mod := load Command cmd;
	if(mod == nil)
		return (nil, sys->sprint("cannot load %s: %r", cmd));
	p := array[2] of ref Sys->FD;
	if(sys->pipe(p) < 0)
		return (nil, sys->sprint("cannot make a pipe: %r"));
	done := chan of string;
	spawn runit(mod, cmd :: args, p[1], done);
	# the module's data holds its standard output (bufio's Iobuf): the
	# pipe ends only when nothing holds the module
	mod = nil;
	p[1] = nil;
	b := bufio->fopen(p[0], Bufio->OREAD);
	lines: list of string;
	while((s := b.gets('\n')) != nil){
		if(s[len s-1] == '\n')
			s = s[0:len s-1];
		lines = s :: lines;
	}
	err := <-done;
	if(err != nil && lines == nil)
		return (nil, cmd + ": " + err);
	return (reverse(lines), nil);
}

runit(mod: Command, argv: list of string, fd: ref Sys->FD, done: chan of string)
{
	sys->pctl(Sys->NEWFD, fd.fd :: 2 :: nil);
	sys->dup(fd.fd, 1);
	fd = nil;
	err: string;
	{
		mod->init(nil, argv);
	} exception e {
	"fail:findings" or "fail:syntax" =>
		;
	"fail:*" =>
		err = e[5:];
	"*" =>
		err = e;
	}
	# close the pipe before telling: the reader is waiting for its end,
	# and the module's own output buffer holds it as long as the module
	mod = nil;
	sys->pctl(Sys->NEWFD, 2 :: nil);
	done <-= err;
}

# Written in place: an agent's grant is staged (cowfs), where a file
# cannot be renamed over another.  ledger and agenda are outputs, made
# again from the rest at every run.
writefile(path: string, lines: list of string): string
{
	fd := sys->create(path, Sys->OWRITE, 8r664);
	if(fd == nil)
		return sys->sprint("cannot create %s: %r", path);
	b := bufio->fopen(fd, Bufio->OWRITE);
	for(; lines != nil; lines = tl lines)
		b.puts(hd lines + "\n");
	if(b.flush() < 0)
		return sys->sprint("cannot write %s: %r", path);
	return nil;
}

after(s, t: string): string
{
	for(i := 0; i + len t <= len s; i++)
		if(s[i:i+len t] == t)
			return s[i+len t:];
	return nil;
}

before(s, t: string): string
{
	for(i := 0; i + len t <= len s; i++)
		if(s[i:i+len t] == t)
			return s[0:i];
	return nil;
}

# "P1, P2 and P4" as a list
namelist(s: string): list of string
{
	(nil, ws) := sys->tokenize(s, " ,");
	r: list of string;
	for(; ws != nil; ws = tl ws)
		if(hd ws != "and")
			r = hd ws :: r;
	return reverse(r);
}

# P1, P2 and P4
andlist(l: list of string): string
{
	s := "";
	for(; l != nil; l = tl l){
		if(s != ""){
			if(tl l == nil)
				s += " and ";
			else
				s += ", ";
		}
		s += hd l;
	}
	return s;
}

member(s: string, l: list of string): int
{
	for(; l != nil; l = tl l)
		if(hd l == s)
			return 1;
	return 0;
}

join(l: list of string, sep: string): string
{
	s := "";
	for(; l != nil; l = tl l){
		if(s != "")
			s += sep;
		s += hd l;
	}
	return s;
}

appends(a, b: list of string): list of string
{
	return reverse2s(reverse(a), b);
}

reverse2s(ra, b: list of string): list of string
{
	for(; ra != nil; ra = tl ra)
		b = hd ra :: b;
	return b;
}

sortstr(l: list of string): list of string
{
	a := array[len l] of string;
	n := 0;
	for(; l != nil; l = tl l)
		a[n++] = hd l;
	for(i := 1; i < n; i++)
		for(j := i; j > 0 && a[j] < a[j-1]; j--)
			(a[j], a[j-1]) = (a[j-1], a[j]);
	r: list of string;
	for(i = n-1; i >= 0; i--)
		r = a[i] :: r;
	return r;
}

reverse(l: list of string): list of string
{
	r: list of string;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

reverse2(l: list of list of string): list of list of string
{
	r: list of list of string;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

revc(l: list of ref Claim): list of ref Claim
{
	r: list of ref Claim;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

revcase(l: list of ref Case): list of ref Case
{
	r: list of ref Case;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

revp(l: list of ref Position): list of ref Position
{
	r: list of ref Position;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

revv(l: list of ref Verdict): list of ref Verdict
{
	r: list of ref Verdict;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

settles(file: string): list of (int, string, int)
{
	b := bufio->open(file, Bufio->OREAD);
	if(b == nil)
		return nil;
	r: list of (int, string, int);
	n := 0;
	while((line := b.gets('\n')) != nil){
		n++;
		(nf, fl) := sys->tokenize(line, "\t\n");
		if(nf == 2 && hd fl == "holds"){
			for(ll := literals(hd tl fl); ll != nil; ll = tl ll)
				r = (n, (hd ll).t0, (hd ll).t1) :: r;
		}else if(nf == 2 && (hd tl fl == "1" || hd tl fl == "0"))
			r = (n, squeeze(hd fl), int hd tl fl) :: r;
	}
	rr: list of (int, string, int);
	for(; r != nil; r = tl r)
		rr = hd r :: rr;
	return rr;
}

squeeze(s: string): string
{
	r := "";
	for(i := 0; i < len s; i++)
		if(s[i] != ' ' && s[i] != '\t')
			r[len r] = s[i];
	return r;
}

# A formula of atoms and their denials joined by and: each atom and
# its value.  Anything else (or, ->, a quantifier, parentheses round
# more than a denial) gives nil: not compared.
literals(f: string): list of (string, int)
{
	r: list of (string, int);
	f = squeeze(f);
	depth := 0;
	start := 0;
	for(i := 0; i <= len f; i++){
		if(i < len f){
			case f[i] {
			'(' =>	depth++;
			')' =>	depth--;
			}
			if(depth > 0 || f[i] != '&')
				continue;
		}
		p := f[start:i];
		if(i < len f && i+1 < len f && f[i+1] == '&')
			i++;
		start = i+1;
		v := 1;
		while(len p > 0 && (p[0] == '!' || p[0] == '~')){
			v = 1 - v;
			p = p[1:];
		}
		if(len p > 2 && p[0] == '(' && p[len p-1] == ')')
			return nil;
		if(p == "")
			return nil;
		for(j := 0; j < len p; j++)
			if(p[j] == '|' || p[j] == '-' || p[j] == '<' || p[j] == '>' || p[j] == ':' || p[j] == '[')
				return nil;
		r = (p, v) :: r;
	}
	return r;
}
