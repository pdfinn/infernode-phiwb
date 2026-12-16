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

Kinconsistent, Krefuted, Kdisputed, Kmodelonly, Kunjudged, Kuntested, Kdecisive, Kunoccupied: con iota;
kindname := array[] of {
	"inconsistent", "refuted", "disputed", "model-only", "unjudged",
	"untested", "decisive", "unoccupied",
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
			if(c.by == "model")
				add(would, Kmodelonly, sys->sprint("%s: case %s: only a model says it could happen; it refutes %d position(s): a person should judge it", where, c.id, would));
		}
	}

	# claims in dispute that no case tests
	for(cl := a.claims; cl != nil; cl = tl cl){
		c := hd cl;
		insets := 0;
		for(il := a.impossible; il != nil; il = tl il)
			if(inq->member(c.name, hd il))
				insets = 1;
		if(!insets)
			continue;
		tested := 0;
		for(vl = a.cases; vl != nil; vl = tl vl){
			(k, vs) := hd vl;
			v := inq->verdict(vs, c.name);
			if(inq->counted(k) && (v == Inquiry->Fails || v == Inquiry->Holds))
				tested = 1;
		}
		if(tested)
			continue;
		kept := 0;
		for(pl = a.coherent; pl != nil; pl = tl pl)
			if(inq->member(c.name, (hd pl).claims))
				kept++;
		add(kept, Kuntested, sys->sprint("%s:%d: %s: in dispute and no counted case tests it: a case in which it fails, or one in which it holds, would bear on %d coherent position(s)", cf, c.line, c.name, kept));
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
	if((werr := inq->writefile(dir + "/agenda", rev(lines))) != nil)
		fatal(werr);
	print(sys->sprint("%s: agenda/open %d", dir, len items));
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
