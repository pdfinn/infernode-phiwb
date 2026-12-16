implement Agenda;

#
# phil/agenda dir - what a problem leaves open, by rule (inquiry(2)'s
# files), most valuable first: the frontier an inquiry works from.
# Written to dir/agenda and said as findings.  Each item has a value,
# a count of what closing it would bear on, and says what it counts:
#
#	agenda/inconsistent	a named position holds claims that cannot all
#				be true; value: the sets it holds
#	agenda/refuted		a named position fails counted cases; value:
#				the cases
#	agenda/disputed		a case its judges disagree on;
#	agenda/model-only	a case only a model says could happen;
#	agenda/unjudged		a case nobody has judged: each valued by the
#				positions it would refute if it could happen
#	agenda/untested		a claim in a set that cannot all be true that
#				no counted case tests; value: the coherent
#				positions that keep it
#	agenda/decisive		a counted case that some coherent positions
#				fail and others survive; value: those it fails
#	agenda/unoccupied	a coherent position no named one is; value:
#				the counted cases it survives
#	agenda/hinge		an atom every set that cannot all be true uses,
#				two or more of them, that dir/splits does not say
#				was weighed: one word doing two jobs is the
#				cheapest way out; value: the sets
#	agenda/unread		a counted case no reader but its author has
#				judged (phil/judge); value: the positions it refutes
#	agenda/misread		a case a reader has judged whose logic says what
#				its text, to the reader, does not (cases/ID/reading
#				against cases/ID/logic): write the text out, or the
#				logic down; value: the atoms
#	agenda/noposition	every coherent position fails a counted case:
#				nothing stands; refine a thesis (a narrower claim
#				beside the one a case refutes, the case's lesson
#				in it) or show a case cannot happen; value: the
#				positions
#	agenda/nodebate		no two named positions that cannot both be
#				true: the dispute is not there to judge (a
#				position reconciling the sides is one beside
#				them, not one in their place); value: 2
#	agenda/changed		a side is not what it was when first named: the
#				first time two named positions are in dispute,
#				each named position's claims are recorded in
#				dir/sides; a side since given other claims, or
#				no longer named, is an item (narrow beside it;
#				to correct a misreading, change dir/sides and
#				say why in dir/moves); value: 2
#	agenda/nostory		a problem stated in claims.md with no case
#				cases/story, its own scenario
#	agenda/unprobed		a position that survives every counted case and
#				has passed no test: no case judged possible and
#				read makes one of its general claims true, and not
#				only because a condition is false there (a test it
#				passed, not one that missed it); value: the claims
#				it keeps
#
# Ties keep that order.  What to do with an item is the inquirer's:
# a case to write, a verdict to give, a claim to give up or defend.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "arg.m";
include "inquiry.m";
	inq: Inquiry;
	Analysis, Case, Claim, Position, Verdict: import inq;

Agenda: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

Item: adt {
	value:	int;
	kind:	int;
	text:	string;
};

Kinconsistent, Knoposition, Knostory, Krefuted, Kdisputed, Khinge, Kmisread, Kunread, Kmodelonly, Kunjudged, Kuntested, Kunprobed, Kdecisive, Kunoccupied, Knodebate, Kchanged: con iota;
kindname := array[] of {
	"inconsistent", "noposition", "nostory", "refuted", "disputed", "hinge", "misread", "unread", "model-only", "unjudged",
	"untested", "unprobed", "decisive", "unoccupied", "nodebate", "changed",
};

items: list of ref Item;

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	inq = load Inquiry Inquiry->PATH;
	if(inq == nil)
		fatal(sys->sprint("cannot load %s: %r", Inquiry->PATH));
	if((e := inq->init()) != nil)
		fatal(e);
	arg := load Arg Arg->PATH;
	arg->init(args);
	arg->setusage("phil/agenda dir");
	while(arg->opt() != 0)
		arg->usage();
	args = arg->argv();
	if(len args != 1)
		arg->usage();
	dir := hd args;
	(a, err) := inq->analyse(dir);
	if(err != nil)
		fatal(err);
	for(prl := a.problems; prl != nil; prl = tl prl)
		print(hd prl);
	pl: list of ref Position;
	cf := inq->claimsfile(dir);
	all := appendp(a.coherent, a.named);

	# the dispute: two named positions that cannot both be true, so
	# that a verdict has sides to judge
	if(a.claims != nil){
		debate := 0;
		for(xl := a.named; xl != nil && !debate; xl = tl xl)
			for(yl := tl xl; yl != nil && !debate; yl = tl yl)
				for(il := a.impossible; il != nil; il = tl il)
					if(subset(hd il, union((hd xl).claims, (hd yl).claims)) && !subset(hd il, (hd xl).claims) && !subset(hd il, (hd yl).claims)){
						debate = 1;
						break;
					}
		if(!debate)
			add(2, Knodebate, sys->sprint("%s: no two named positions cannot both be true (%d named): the problem's dispute is not there for a verdict to judge.  Name the positions its sides hold, as the problem states them; a position that reconciles them goes beside them, not in their place", dir + "/positions", len a.named));
		sides(a, debate);
	}

	# named positions: inconsistent, refuted
	for(pl = a.named; pl != nil; pl = tl pl){
		p := hd pl;
		where := sys->sprint("%s:%d", p.file, p.line);
		n := 0;
		sets := "";
		for(il := a.impossible; il != nil; il = tl il)
			if(subset(hd il, p.claims)){
				n++;
				if(sets != "")
					sets += "; ";
				sets += inq->join(hd il, ", ");
			}
		if(n > 0)
			add(n, Kinconsistent, sys->sprint("%s: %s holds claims that cannot all be true (%s): which to give up?", where, p.name, sets));
		refuted: list of string;
		for(vl := a.cases; vl != nil; vl = tl vl){
			(c, nil) := hd vl;
			if(inq->counted(c) && inq->fails(a, p, c) != nil)
				refuted = c.id :: refuted;
		}
		if(refuted != nil)
			add(len refuted, Krefuted, sys->sprint("%s: %s fails case %s: give up a claim it keeps, or show the case cannot happen", where, p.name, inq->join(rev(refuted), ", ")));
	}

	# cases not yet settled
	for(vl := a.cases; vl != nil; vl = tl vl){
		(c, nil) := hd vl;
		would := 0;
		for(pl = all; pl != nil; pl = tl pl)
			if(inq->fails(a, hd pl, c) != nil)
				would++;
		where := c.dir + "/verdicts";
		case c.possible {
		Inquiry->Disputed =>
			add(would, Kdisputed, sys->sprint("%s: case %s: its judges disagree whether it could happen; it would refute %d position(s)", where, c.id, would));
		Inquiry->Unjudged =>
			add(would, Kunjudged, sys->sprint("%s: case %s: nobody has said whether it could happen; it would refute %d position(s)", where, c.id, would));
		Inquiry->Yes =>
			if(!c.read && c.id == Inquiry->STORY)
				add(1, Kunread, sys->sprint("%s/logic: the story: no reader has checked its logic against its text: phil judge %s %s", c.dir, dir, c.id));
			else if(!c.read)
				add(would, Kunread, sys->sprint("%s: case %s: only its author has said it could happen; it refutes %d position(s): have a reader judge it (phil judge %s %s)", where, c.id, would, dir, c.id));
			else if(c.by == "model")
				add(would, Kmodelonly, sys->sprint("%s: case %s: only models say it could happen; it refutes %d position(s): a person should judge it", where, c.id, would));
		}
	}

	# claims in dispute that no case tests
	for(cl := a.claims; cl != nil; cl = tl cl){
		c := hd cl;
		insets := 0;
		for(il := a.impossible; il != nil; il = tl il)
			if(inq->member(c.name, hd il))
				insets = 1;
		if(!insets || inq->categorical(c.text))
			continue;	# a case does not test a claim about how things are
		tested := 0;
		for(vl = a.cases; vl != nil; vl = tl vl){
			(k, vs) := hd vl;
			v := inq->verdict(vs, c.name);
			if(inq->counted(k) && (v == Inquiry->Fails || v == Inquiry->Holds))
				tested = 1;	# vacuous is no test
		}
		if(tested)
			continue;
		kept := 0;
		for(pl = a.coherent; pl != nil; pl = tl pl)
			if(inq->member(c.name, (hd pl).claims))
				kept++;
		add(kept, Kuntested, sys->sprint("%s:%d: %s: in dispute and no counted case tests it: a case in which it fails, or one in which it holds, would bear on %d coherent position(s)", cf, c.line, c.name, kept));
	}

	# nothing standing: every coherent position fails a counted case
	if(a.coherent != nil){
		standing := 0;
		for(pl = a.coherent; pl != nil; pl = tl pl){
			p := hd pl;
			fails := 0;
			for(nv := a.cases; nv != nil; nv = tl nv){
				(c, nil) := hd nv;
				if(inq->counted(c) && inq->fails(a, p, c) != nil)
					fails = 1;
			}
			if(!fails)
				standing++;
		}
		if(standing == 0)
			add(len a.coherent, Knoposition, sys->sprint("%s: every one of the %d coherent positions fails a counted case: nothing stands.  Refine a thesis a case refutes (a narrower claim beside it, the case's lesson in it, then a case against that), or show a case cannot happen", cf, len a.coherent));
	}

	# the problem's own scenario, as a case
	if(sys->stat(dir + "/claims.md").t0 >= 0 && sys->stat(inq->storyfile(dir)).t0 < 0)
		add(1, Knostory, sys->sprint("%s/claims.md: the problem has no case of its own scenario: write it as %s/cases/%s (text, logic), and the positions are worked out with it held fixed", dir, dir, Inquiry->STORY));

	# cases whose logic says more than, or other than, their text
	for(vl = a.cases; vl != nil; vl = tl vl){
		(c, nil) := hd vl;
		if(!c.read)
			continue;
		reading := valuation(c.dir + "/reading");
		odd: list of string;
		for(ll := inq->settles(c.dir + "/logic"); ll != nil; ll = tl ll){
			(nil, name, v) := hd ll;
			rv := find(reading, name);
			if(rv < 0)
				odd = sys->sprint("%s (the reader leaves it open)", name) :: odd;
			else if(rv != v)
				odd = sys->sprint("%s (the reader says %d)", name, rv) :: odd;
		}
		if(odd != nil)
			add(len odd, Kmisread, sys->sprint("%s/logic: case %s: its logic says what its text, to a reader, does not: %s: say it in the text, or take it out of the logic", c.dir, c.id, inq->join(rev(odd), ", ")));
	}

	# an atom every set uses: a word doing two jobs?
	if(len a.impossible >= 2){
		weighed := inq->splits(dir);
		for(al := inq->atoms(dir); al != nil; al = tl al){
			(atom, line) := hd al;
			if(inq->member(atom, weighed))
				continue;
			every := 1;
			for(il := a.impossible; il != nil && every; il = tl il){
				some := 0;
				for(ml := hd il; ml != nil && !some; ml = tl ml)
					for(cl2 := a.claims; cl2 != nil; cl2 = tl cl2)
						if((hd cl2).name == hd ml && inq->mentions(hd cl2, atom))
							some = 1;
				if(!some)
					every = 0;
			}
			if(every)
				add(len a.impossible, Khinge, sys->sprint("%s:%d: %s is in every one of the %d sets that cannot all be true: if it is one word doing two jobs, split it (two atoms, the claims rewritten over them) and see what prove -p says; either way say so in %s/splits", cf, line, atom, len a.impossible, dir));
		}
	}

	# positions nothing has tested
	for(pl = all; pl != nil; pl = tl pl){
		p := hd pl;
		if(tested(a, p))
			continue;
		failed := 0;
		for(vl = a.cases; vl != nil; vl = tl vl){
			(c, nil) := hd vl;
			if(inq->counted(c) && inq->fails(a, p, c) != nil)
				failed = 1;
		}
		if(failed)
			continue;
		where := cf;
		what := "the position that keeps every claim";
		if(p.line > 0){
			where = sys->sprint("%s:%d", p.file, p.line);
			what = p.name;
		}else if(p.name != "all")
			what = "the position that gives up " + p.name[len "give up ":];
		add(len p.claims, Kunprobed, sys->sprint("%s: %s survives every counted case: write the case that would refute it, if there is one", where, what));
	}

	# counted cases that split the coherent positions
	for(vl = a.cases; vl != nil; vl = tl vl){
		(c, nil) := hd vl;
		if(!inq->counted(c))
			continue;
		nf := 0;
		for(pl = a.coherent; pl != nil; pl = tl pl)
			if(inq->fails(a, hd pl, c) != nil)
				nf++;
		if(nf > 0 && nf < len a.coherent)
			add(nf, Kdecisive, sys->sprint("%s: case %s: %d of %d coherent positions fail it and the rest survive", c.dir, c.id, nf, len a.coherent));
	}

	# coherent positions nobody holds
	for(pl = a.coherent; pl != nil; pl = tl pl){
		p := hd pl;
		held := 0;
		for(nl := a.named; nl != nil; nl = tl nl)
			if(sameset(p.claims, (hd nl).claims))
				held = 1;
		if(held)
			continue;
		survives := 0;
		counted := 0;
		for(vl = a.cases; vl != nil; vl = tl vl){
			(c, nil) := hd vl;
			if(!inq->counted(c))
				continue;
			counted++;
			if(inq->fails(a, p, c) == nil)
				survives++;
		}
		what := "keeps every claim";
		if(p.name != "all")
			what = "gives up " + p.name[len "give up ":];
		add(survives, Kunoccupied, sys->sprint("%s: the position that %s is coherent and nobody holds it; it survives %d of %d counted case(s)", cf, what, survives, counted));
	}

	lines: list of string;
	for(il := sortitems(items); il != nil; il = tl il){
		it := hd il;
		# file[:line]: agenda/kind: value N: message
		(where, msg) := split(it.text);
		l := sys->sprint("%s: agenda/%s: value %d: %s", where, kindname[it.kind], it.value, msg);
		print(l);
		lines = l :: lines;
	}
	# each kind counted for the whole problem, as measures, for gate
	# (lib/phil/done): a policy held to findings would judge each file
	# they are addressed at apart
	for(k := 0; k < len kindname; k++){
		n := 0;
		for(il = items; il != nil; il = tl il)
			if((hd il).kind == k)
				n++;
		m := sys->sprint("%s: agenda/%s %d", dir, kindname[k], n);
		print(m);
		lines = m :: lines;
	}
	if((werr := inq->writefile(dir + "/agenda", rev(lines))) != nil)
		fatal(werr);
	print(sys->sprint("%s: agenda/open %d", dir, len items));
}

# a case's lines: atom and 1 or 0
valuation(path: string): list of (string, int)
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return nil;
	text := "";
	buf := array[8192] of byte;
	while((n := sys->read(fd, buf, len buf)) > 0)
		text += string buf[0:n];
	r: list of (string, int);
	(nil, lines) := sys->tokenize(text, "\n");
	for(; lines != nil; lines = tl lines){
		(nf, fl) := sys->tokenize(hd lines, "\t");
		if(nf == 2 && (hd tl fl == "1" || hd tl fl == "0"))
			r = (inq->squeeze(hd fl), int hd tl fl) :: r;
	}
	return r;
}

find(l: list of (string, int), name: string): int
{
	for(; l != nil; l = tl l)
		if((hd l).t0 == name)
			return (hd l).t1;
	return -1;
}

# Whether a case has tested the position and it passed: a case judged
# possible and read, that it does not fail, in which a general claim it
# keeps holds, and not only because its condition is false.
tested(a: ref Analysis, p: ref Position): int
{
	for(vl := a.cases; vl != nil; vl = tl vl){
		(c, vs) := hd vl;
		if(!inq->counted(c) || !c.read && c.by != "hand")
			continue;
		if(inq->fails(a, p, c) != nil)
			continue;
		for(ql := p.claims; ql != nil; ql = tl ql)
			if(inq->verdict(vs, hd ql) == Inquiry->Holds && !inq->categorical(claimtext(a, hd ql)))
				return 1;
	}
	return 0;
}

claimtext(a: ref Analysis, name: string): string
{
	for(cl := a.claims; cl != nil; cl = tl cl)
		if((hd cl).name == name)
			return (hd cl).text;
	return "";
}

union(x, y: list of string): list of string
{
	for(; y != nil; y = tl y)
		if(!inq->member(hd y, x))
			x = hd y :: x;
	return x;
}

add(value, kind: int, text: string)
{
	items = ref Item(value, kind, text) :: items;
}

# "file:line: message" at its first ": "
split(s: string): (string, string)
{
	for(i := 0; i + 1 < len s; i++)
		if(s[i] == ':' && s[i+1] == ' ')
			return (s[0:i], s[i+2:]);
	return (s, "");
}

sortitems(l: list of ref Item): list of ref Item
{
	a := array[len l] of ref Item;
	n := 0;
	for(; l != nil; l = tl l)
		a[n++] = hd l;
	# made in reverse; put back in the order made, then a stable sort
	for(i := 0; i < n/2; i++)
		(a[i], a[n-1-i]) = (a[n-1-i], a[i]);
	for(i = 1; i < n; i++)
		for(j := i; j > 0 && before(a[j], a[j-1]); j--)
			(a[j], a[j-1]) = (a[j-1], a[j]);
	r: list of ref Item;
	for(i = n-1; i >= 0; i--)
		r = a[i] :: r;
	return r;
}

before(x, y: ref Item): int
{
	if(x.value != y.value)
		return x.value > y.value;
	return x.kind < y.kind;
}

# The sides as first named, kept in dir/sides (a line each: side, its
# name, its claims' formulas joined by " ;; "), recorded the first time
# two named positions are in dispute; a side whose claims have changed
# since, or that is no longer named, an item.
sides(a: ref Analysis, debate: int)
{
	file := a.dir + "/sides";
	fd := sys->open(file, Sys->OREAD);
	if(fd == nil){
		if(!debate)
			return;
		lines: list of string;
		for(pl := a.named; pl != nil; pl = tl pl)
			lines = sys->sprint("side\t%s\t%s", (hd pl).name, inq->join(texts(a, (hd pl).claims), " ;; ")) :: lines;
		inq->writefile(file, rev(lines));
		return;
	}
	text := "";
	buf := array[8192] of byte;
	while((n := sys->read(fd, buf, len buf)) > 0)
		text += string buf[0:n];
	(nil, ls) := sys->tokenize(text, "\n");
	for(; ls != nil; ls = tl ls){
		(nf, fl) := sys->tokenize(hd ls, "\t");
		if(nf < 2 || hd fl != "side")
			continue;
		name := hd tl fl;
		was: list of string;
		if(nf > 2)
			was = splitsemi(hd tl tl fl);
		p: ref Position;
		for(pl := a.named; pl != nil; pl = tl pl)
			if((hd pl).name == name)
				p = hd pl;
		if(p == nil){
			add(2, Kchanged, sys->sprint("%s: the side %s, as first named, is no longer named in positions: keep the problem's sides as it states them", file, name));
			continue;
		}
		now := texts(a, p.claims);
		dropped, added: list of string;
		for(wl := was; wl != nil; wl = tl wl)
			if(!inq->member(hd wl, now))
				dropped = hd wl :: dropped;
		for(nl := now; nl != nil; nl = tl nl)
			if(!inq->member(hd nl, was))
				added = hd nl :: added;
		if(dropped == nil && added == nil)
			continue;
		what := "";
		if(dropped != nil)
			what = "dropped " + inq->join(rev(dropped), "; ");
		if(added != nil){
			if(what != "")
				what += "; ";
			what += "added " + inq->join(rev(added), "; ");
		}
		add(2, Kchanged, sys->sprint("%s:%d: %s's claims are not those it had when first named (%s): a side is kept as the problem states it; name a narrowed or changed position apart, beside it (to correct a misreading of the problem, change %s and say why in moves)", p.file, p.line, name, what, file));
	}
}

# The formulas of the claims named, blanks taken out, sorted.
texts(a: ref Analysis, names: list of string): list of string
{
	r: list of string;
	for(; names != nil; names = tl names)
		for(cl := a.claims; cl != nil; cl = tl cl)
			if((hd cl).name == hd names)
				r = inq->squeeze((hd cl).text) :: r;
	# sort, so a side's claims compare however they are ordered
	ra := array[len r] of string;
	i := 0;
	for(; r != nil; r = tl r)
		ra[i++] = hd r;
	for(i = 1; i < len ra; i++)
		for(j := i; j > 0 && ra[j] < ra[j-1]; j--)
			(ra[j], ra[j-1]) = (ra[j-1], ra[j]);
	for(i = len ra - 1; i >= 0; i--)
		r = ra[i] :: r;
	return r;
}

splitsemi(s: string): list of string
{
	r: list of string;
	start := 0;
	for(i := 0; i + 4 <= len s; i++)
		if(s[i:i+4] == " ;; "){
			r = s[start:i] :: r;
			start = i + 4;
			i += 3;
		}
	r = s[start:] :: r;
	return rev(r);
}

subset(a, b: list of string): int
{
	for(; a != nil; a = tl a)
		if(!inq->member(hd a, b))
			return 0;
	return 1;
}

sameset(a, b: list of string): int
{
	return subset(a, b) && subset(b, a);
}

appendp(a, b: list of ref Position): list of ref Position
{
	r: list of ref Position;
	for(; a != nil; a = tl a)
		r = hd a :: r;
	for(; r != nil; r = tl r)
		b = hd r :: b;
	return b;
}

rev(l: list of string): list of string
{
	r: list of string;
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

print(s: string)
{
	sys->print("%s\n", s);
}

fatal(s: string)
{
	sys->fprint(sys->fildes(2), "phil/agenda: %s\n", s);
	raise "fail:error";
}
