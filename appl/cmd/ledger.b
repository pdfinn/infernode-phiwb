implement Ledger;

#
# phil/ledger dir - what each claim of a problem costs, by rule
# (inquiry(2)'s files): the sets it is in that cannot all be true, the
# counted cases it fails and holds in, and those that leave it open, how
# many of the coherent positions keep it, and who holds it.  Written to
# dir/ledger, a line a claim, and said as findings at the claim.
#
#	P1	sets=1	fails=gettier-1	holds=	open=	kept=4/5	held=jtb
#
# It decides nothing prove has not: a claim's worth is theory choice,
# and the ledger is what that choice is made over.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "arg.m";
include "inquiry.m";
	inq: Inquiry;
	Analysis, Case, Claim, Position, Verdict: import inq;

Ledger: module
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
	arg->setusage("phil/ledger dir");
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
	records: list of string;
	for(cl := a.claims; cl != nil; cl = tl cl){
		c := hd cl;
		nsets := 0;
		for(il := a.impossible; il != nil; il = tl il)
			if(inq->member(c.name, hd il))
				nsets++;
		fails, holds, open, begged: list of string;
		for(vl := a.cases; vl != nil; vl = tl vl){
			(k, vs) := hd vl;
			if(!inq->counted(k))
				continue;
			case inq->verdict(vs, c.name) {
			Inquiry->Fails =>
				(bf, nil) := inq->claimbegs(a, c.name, k);
				if(bf != nil)
					begged = k.id :: begged;
				else
					fails = k.id :: fails;
			Inquiry->Holds =>	holds = k.id :: holds;
			Inquiry->Open or Inquiry->Vacuous =>	open = k.id :: open;
			}
		}
		(fails, holds, open, begged) = (rev(fails), rev(holds), rev(open), rev(begged));
		kept := 0;
		for(pl = a.coherent; pl != nil; pl = tl pl)
			if(inq->member(c.name, (hd pl).claims))
				kept++;
		held: list of string;
		for(pl = a.named; pl != nil; pl = tl pl)
			if(inq->member(c.name, (hd pl).claims))
				held = (hd pl).name :: held;
		held = rev(held);
		records = sys->sprint("%s\tsets=%d\tfails=%s\tholds=%s\topen=%s\tkept=%d/%d\theld=%s",
			c.name, nsets, inq->join(fails, ","), inq->join(holds, ","), inq->join(open, ","),
			kept, len a.coherent, inq->join(held, ",")) :: records;
		msg := sys->sprint("%s: ", c.name);
		if(nsets == 0)
			msg += "in no set that cannot all be true";
		else if(nsets == 1)
			msg += "in 1 set that cannot all be true";
		else
			msg += sys->sprint("in %d sets that cannot all be true", nsets);
		if(fails != nil)
			msg += "; fails case " + inq->join(fails, ", ");
		if(begged != nil)
			msg += "; fails, only by begging the question (not counted), case " + inq->join(begged, ", ");
		if(holds != nil)
			msg += "; holds in case " + inq->join(holds, ", ");
		if(fails == nil && holds == nil)
			msg += "; no counted case tests it";
		msg += sys->sprint("; kept by %d of %d coherent positions", kept, len a.coherent);
		if(held != nil)
			msg += "; held by " + inq->join(held, ", ");
		print(sys->sprint("%s:%d: ledger/claim: %s", inq->claimsfile(dir), c.line, msg));
	}
	if((werr := inq->writefile(dir + "/ledger", rev(records))) != nil)
		fatal(werr);
	print(sys->sprint("%s: ledger/claims %d", dir, len a.claims));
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
	sys->fprint(sys->fildes(2), "phil/ledger: %s\n", s);
	raise "fail:error";
}
