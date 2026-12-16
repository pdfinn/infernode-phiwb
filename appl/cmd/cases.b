implement Cases;

#
# phil/cases [-v] dir - run a problem's cases against its claims and
# positions: the method of cases as a test suite (inquiry(2)'s files).
#
# Each case a person or a model has said could happen is decided by
# prove -k: a claim that cannot be true in it fails it.  A position
# fails a case when a claim it keeps fails there; it survives when it
# fails none.  The positions are the coherent ones prove -p finds (what
# to give up) and those the positions file names.  A case nobody has
# judged, or that its judges disagree on, is not counted, and is said;
# one only a model has judged is counted, and said.
#
#	cases/fails		a claim fails a case (prove's line)
#	cases/beside		a claim about how things are (no condition,
#				generality or mode) false in a case: a case that
#				could be does not refute it, and it is not counted
#	cases/position-fails	a position fails a case, and which claim
#	cases/begged		a claim fails a case only by its begging the
#				question against every position holding it:
#				not counted
#	cases/begs		a case a position fails settles what a rival
#				named in positions holds as a thesis and the
#				position denies with the story: it assumes the
#				rival's answer, and is not counted against it
#	cases/unjudged, cases/disputed, cases/model-only
#	cases/counted N, cases/fails N, cases/positions N, cases/survives N
#
# With -v, the claims that hold and those a case leaves open too.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "arg.m";
include "inquiry.m";
	inq: Inquiry;
	Analysis, Case, Position: import inq;

Cases: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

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
	arg->setusage("phil/cases [-v] dir");
	vflag := 0;
	while((o := arg->opt()) != 0)
		case o {
		'v' =>	vflag = 1;
		* =>	arg->usage();
		}
	args = arg->argv();
	if(len args != 1)
		arg->usage();
	dir := hd args;
	(a, err) := inq->analyse(dir);
	if(err != nil)
		fatal(err);
	for(pl := a.problems; pl != nil; pl = tl pl)
		print(hd pl);
	counted := 0;
	nfails := 0;
	for(cl := a.cases; cl != nil; cl = tl cl){
		(c, nil) := hd cl;
		where := sys->sprint("%s/verdicts", c.dir);
		if(c.line > 0)
			where += sys->sprint(":%d", c.line);
		case c.possible {
		Inquiry->Unjudged =>
			print(sys->sprint("%s: cases/unjudged: case %s: nobody has said whether it could happen (possible 1 or 0 in verdicts); not counted", where, c.id));
			continue;
		Inquiry->Disputed =>
			print(sys->sprint("%s: cases/disputed: case %s: its %s judges differ on whether it could happen; not counted until they agree", where, c.id, who(c.by)));
			continue;
		Inquiry->No =>
			if(vflag)
				print(sys->sprint("%s: cases/not-possible: case %s: judged not to be possible (%s); not counted", where, c.id, who(c.by)));
			continue;
		}
		counted++;
		if(c.by == "model")
			print(sys->sprint("%s: cases/model-only: case %s: only a model has said it could happen; counted, until a person's line (hand) in verdicts settles it", where, c.id));
		for(ll := lines(a, c.id); ll != nil; ll = tl ll){
			l := hd ll;
			if(has(l, "cases/fails: ") && categoricalfail(a, l))
				print(sub(l, "cases/fails: ", "cases/beside: ") + ": a claim about how things are, false in a situation that could be: the case does not refute it");
			else if(has(l, "cases/fails: ") && (bf := claimbegs(a, l, c)) != nil)
				print(sub(l, "cases/fails: ", "cases/begged: ") + ": " + bf);
			else if(has(l, "cases/fails: ")){
				nfails++;
				print(l);
			}else if(vflag && (has(l, "cases/holds: ") || has(l, "cases/open: ")))
				print(l);
		}
	}
	all := appendp(a.coherent, a.named);
	survives := 0;
	for(apl := all; apl != nil; apl = tl apl){
		p := hd apl;
		failed := "";
		for(cl = a.cases; cl != nil; cl = tl cl){
			(c, nil) := hd cl;
			if(!inq->counted(c))
				continue;
			f := inq->fails(a, p, c);
			if(f == nil){
				(bf, by) := inq->begging(a, p, c);
				if(bf != nil)
					print(sys->sprint("%s/logic: cases/begs: case %s settles %s, which %s holds as a thesis and %s denies with the story: it assumes %s's answer, and is not counted against %s", c.dir, c.id, bf, by, posname(p), by, posname(p)));
				continue;
			}
			if(failed != "")
				failed += "; ";
			failed += sys->sprint("case %s (%s fails there)", c.id, inq->join(f, ", "));
		}
		if(failed == "")
			survives++;
		else
			print(sys->sprint("%s: cases/position-fails: %s: fails %s", where(p), posname(p), failed));
	}
	print(sys->sprint("%s: cases/counted %d", dir, counted));
	print(sys->sprint("%s: cases/fails %d", dir, nfails));
	print(sys->sprint("%s: cases/positions %d", dir, len all));
	print(sys->sprint("%s: cases/survives %d", dir, survives));
}

who(by: string): string
{
	if(by == "hand")
		return "human";
	return "model";
}

lines(a: ref Analysis, id: string): list of string
{
	for(l := a.proven; l != nil; l = tl l)
		if((hd l).t0 == id)
			return (hd l).t1;
	return nil;
}

where(p: ref Position): string
{
	if(p.line > 0)
		return sys->sprint("%s:%d", p.file, p.line);
	return p.file;
}

posname(p: ref Position): string
{
	if(p.line == 0)
		return "the position that " + coherentname(p.name);
	if(p.holder != nil && p.holder != "")
		return p.name + " (" + p.holder + ")";
	return p.name;
}

coherentname(s: string): string
{
	if(s == "all")
		return "keeps every claim";
	return "gives up" + s[len "give up":];
}

# prove's line for a claim that is categorical: P2 (S2): fails in case x
# A claim's failure in case c that begs the question for every position
# holding it: why, or nil.
claimbegs(a: ref Analysis, l: string, c: ref Case): string
{
	i := 0;
	for(; i + 13 <= len l; i++)
		if(l[i:i+13] == "cases/fails: ")
			break;
	m := l[i+13:];
	for(j := 0; j < len m; j++)
		if(m[j] == ' ' || m[j] == ':'){
			m = m[0:j];
			break;
		}
	(f, by) := inq->claimbegs(a, m, c);
	if(f == nil)
		return nil;
	return sys->sprint("it settles %s, %s's thesis, which every position holding %s denies with the story: the case assumes the answer in dispute, and does not refute %s", f, by, m, m);
}

categoricalfail(a: ref Analysis, l: string): int
{
	i := 0;
	for(; i + 13 <= len l; i++)
		if(l[i:i+13] == "cases/fails: ")
			break;
	m := l[i+13:];
	for(j := 0; j < len m; j++)
		if(m[j] == ' ' || m[j] == ':'){
			m = m[0:j];
			break;
		}
	for(cl := a.claims; cl != nil; cl = tl cl)
		if((hd cl).name == m)
			return inq->categorical((hd cl).text);
	return 0;
}

sub(s, t, u: string): string
{
	for(i := 0; i + len t <= len s; i++)
		if(s[i:i+len t] == t)
			return s[0:i] + u + s[i+len t:];
	return s;
}

has(s, t: string): int
{
	for(i := 0; i + len t <= len s; i++)
		if(s[i:i+len t] == t)
			return 1;
	return 0;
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

print(s: string)
{
	sys->print("%s\n", s);
}

fatal(s: string)
{
	sys->fprint(sys->fildes(2), "phil/cases: %s\n", s);
	raise "fail:error";
}
