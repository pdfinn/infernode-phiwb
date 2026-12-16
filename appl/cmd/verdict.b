implement PhilVerdict;

#
# phil/verdict dir a b - which of two positions on a problem (inquiry(2)'s
# files; a and b named in dir/positions) the rules refute, and a
# certificate for each refutation that a prover other than phil/prove
# can check.  A refutation is a valid argument whose premises the
# refuted side cannot refuse and whose conclusion denies a claim it
# keeps:
#
#	verdict/common	from claims both sides keep (and the story, held
#			fixed), a claim only one keeps is false: binding on
#			both, since each grants the premises
#	verdict/self	from the side's own claims (and the story), one of
#			its claims is false: it cannot hold them all
#	verdict/case	a case judged possible (by a person, by the problem
#			for its story, or by a model and a reader of its text
#			alone who agree), in which a general claim the side
#			keeps fails; the certificate says who judged.  Not a
#			case that settles, as the other side's theses do,
#			what the side's claims and the story deny: it
#			assumes the other side's answer (verdict/begs)
#
# A side no refutation reaches has its own certificate:
#
#	verdict/stands	the side's claims can all be true together (in the
#			story): a model of them, which the checker finds and
#			checks; the answer to a charge of inconsistency (as
#			Plantinga's free will defence is to Mackie's)
#
# None decides which side is true.  When neither side is refuted the
# verdict is verdict/undecided, and the claims they differ on are where
# the dispute lies: no premise both grant, and no case both accept,
# decides between them.
#
# Each refutation's certificate is a directory under
# dir/verdict/A-B/N:
#
#	argument.logic	the argument, as phil/prove reads it
#	source		the problem's text, which the premises quote
#	premises	each premise: its name, where it comes from (a
#			sentence of the problem, its file, line and characters,
#			and the sentence itself; or a case), its formula
#	proof		phil/prove -P's proof (a tableau, every branch closed)
#	argument.p	the argument in TPTP, for E, Vampire or Z3
#	check		phil/prove's verdict on it (argue/valid 1)
#	argument.cnf	the clauses it is decided on (phil/prove -D): the
#			premises with the conclusion denied, in DIMACS
#	sat		phil/sat's answer on them: unsatisfiable
#	argument.drat	phil/sat's DRAT proof of that answer
#	drat		drat's check of the proof (s VERIFIED)
#
# A side that stands has argument.cnf of its claims, and sat's answer
# (satisfiable, and the assignment: a model).
#
# tools/verify-certificate checks a certificate outside InferNode:
# the argument by Z3 from a parser of its own, the TPTP by an
# independent prover, the DRAT proof by a check of its own, that the
# clauses say what the argument says, each quoted sentence against its
# file.  What a certificate certifies: that the conclusion follows from
# the premises as written, and that each premise is pinned to the
# sentence it was read from.  Not that a premise is true, nor that the
# reading is faithful (the readers' records, beside it, are the
# evidence for that).
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "arg.m";
include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;
include "prose.m";
	prose: Prose;
	Sent: import prose;
include "inquiry.m";
	inq: Inquiry;
	Analysis, Case, Claim, Position: import inq;

PhilVerdict: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

PROVE: con "/dis/phil/prove.dis";
SAT: con "/dis/phil/sat.dis";
DRAT: con "/dis/phil/drat.dis";

dir: string;
a: ref Analysis;
sents: array of ref Sent;
docname: string;
ncert := 0;
certdir: string;

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	bufio = load Bufio Bufio->PATH;
	inq = load Inquiry Inquiry->PATH;
	if(inq == nil)
		fatal(sys->sprint("cannot load %s: %r", Inquiry->PATH));
	if((e := inq->init()) != nil)
		fatal(e);
	prose = load Prose Prose->PATH;
	if(prose == nil)
		fatal(sys->sprint("cannot load %s: %r", Prose->PATH));
	prose->init();
	arg := load Arg Arg->PATH;
	arg->init(args);
	arg->setusage("phil/verdict dir a b | phil/verdict -a dir");
	all := 0;
	while((o := arg->opt()) != 0)
		case o {
		'a' =>	all = 1;
		* =>	arg->usage();
		}
	args = arg->argv();
	if(!all && len args != 3 || all && len args != 1)
		arg->usage();
	dir = hd args;
	err: string;
	(a, err) = inq->analyse(dir);
	if(err != nil)
		fatal(err);
	for(pl := a.problems; pl != nil; pl = tl pl)
		print(hd pl);
	if((d := inq->document(dir)) != nil){
		(name, lines, rerr) := prose->readtext(d, Prose->Fauto);
		if(rerr == nil){
			docname = name;
			sents = prose->sentences(name, lines);
		}
	}
	if(all){
		# every pair of named positions, once
		total := 0;
		for(xl := a.named; xl != nil; xl = tl xl)
			for(yl := tl xl; yl != nil; yl = tl yl)
				total += pair(hd xl, hd yl);
		print(sys->sprint("%s: verdict/refutations %d", dir, total));
		return;
	}
	pair(position(hd tl args), position(hd tl tl args));
}

# The verdict between two positions: how many refutations certified.
pair(pa, pb: ref Position): int
{
	ncert = 0;
	certdir = dir + "/verdict/" + safe(pa.name) + "-" + safe(pb.name);
	mkdirs(certdir);
	ra := refute(pa, pb);
	rb := refute(pb, pa);
	if(ra == 0)
		stands(pa);
	if(rb == 0)
		stands(pb);
	what := "";
	if(ra > 0 && rb == 0)
		what = sys->sprint("%s is refuted and %s is not", pa.name, pb.name);
	else if(rb > 0 && ra == 0)
		what = sys->sprint("%s is refuted and %s is not", pb.name, pa.name);
	else if(ra > 0)
		what = "both are refuted";
	if(what != "")
		print(sys->sprint("%s: verdict/decided: %s; certificates in %s", dir, what, certdir));
	else{
		da := diff(pa.claims, pb.claims);
		db := diff(pb.claims, pa.claims);
		where: string;
		if(da == nil && db == nil)
			where = "they hold the same claims";
		else if(da == nil)
			where = sys->sprint("%s holds every claim of %s, and %s besides", pb.name, pa.name, names(db));
		else if(db == nil)
			where = sys->sprint("%s holds every claim of %s, and %s besides", pa.name, pb.name, names(da));
		else
			where = sys->sprint("they differ on %s (%s only) and %s (%s only)", names(da), pa.name, names(db), pb.name);
		print(sys->sprint("%s: verdict/undecided: %s %s: neither is refuted by a premise both grant, its own claims, or a case both can accept; %s: the dispute is there",
			dir, pa.name, pb.name, where));
	}
	return ra + rb;
}

# The refutations of x, its certificates written: how many.
refute(x, y: ref Position): int
{
	n := 0;
	both := inter(x.claims, y.claims);
	# what cannot all be true, in the story: a set within x
	for(il := a.impossible; il != nil; il = tl il){
		set := hd il;
		if(!subset(set, x.claims))
			continue;
		# deny, where it can, a claim x keeps and y does not
		target := "";
		for(sl := set; sl != nil; sl = tl sl)
			if(!inq->member(hd sl, y.claims) && target == "")
				target = hd sl;
		rule := "verdict/self";
		if(target != "" && subset(remove(set, target), both))
			rule = "verdict/common";
		if(target == "")
			target = hd set;
		premises := remove(set, target);
		if(certify(x, rule, premises, target, nil))
			n++;
	}
	# cases a reader read and that are judged possible beyond the author
	for(cl := a.cases; cl != nil; cl = tl cl){
		(c, vs) := hd cl;
		if(!inq->counted(c) || !(c.by == "hand" || c.by == "given") && !c.read)
			continue;
		if(c.by == "model" && !c.read)
			continue;
		if((b := begs(x, y, c)) != nil){
			print(sys->sprint("%s/logic: verdict/begs: case %s settles %s, which %s holds as a thesis and %s denies with the story: it assumes %s's answer to the question in dispute, and is not a case %s can accept",
				c.dir, c.id, b, y.name, x.name, y.name, x.name));
			continue;
		}
		for(ql := x.claims; ql != nil; ql = tl ql)
			if(inq->verdict(vs, hd ql) == Inquiry->Fails && !inq->categorical(claimtext(hd ql))){
				# y survives it?  the case counts against x alone
				ok := 1;
				for(yl := y.claims; yl != nil; yl = tl yl)
					if(inq->verdict(vs, hd yl) == Inquiry->Fails && !inq->categorical(claimtext(hd yl)))
						ok = 0;
				if(!ok)
					break;
				if(certify(x, "verdict/case", nil, hd ql, c))
					n++;
				break;
			}
	}
	return n;
}

# What a case settles that is y's thesis and x's denial: it follows from
# y's claims alone, in no situation (so y holds it whatever the case),
# and x's claims with the story deny it.  The case assumes y's answer to the
# question in dispute, and x need not grant that it could happen: a
# case that there is no universal man, though both are men, is the
# nominalist's thesis put as a situation.  A case that settles what no
# side holds as a thesis is a test, though the sides' general claims,
# with the story, answer it differently: that the man in Gettier's case
# does not know, or that Frankfurt's agent is responsible, is what a
# reader judges of the case, and is the point of it: neither theory
# says so but of the situation.
begs(x, y: ref Position, c: ref Case): string
{
	for(fl := situation(c); fl != nil; fl = tl fl){
		(nil, f) := hd fl;
		if(entails(ref Position(y.name + " (theses)", y.claims, "", "", 0), f) && entails(x, "!(" + f + ")"))
			return f;
	}
	return nil;
}

# The formulas a case (or the story) gives, each with its line.
situation(c: ref Case): list of (int, string)
{
	r: list of (int, string);
	if(c == nil || sys->stat(c.dir + "/logic").t0 < 0)
		return nil;
	(nil, vl) := sys->tokenize(readfile(c.dir + "/logic"), "\n");
	n := 0;
	for(; vl != nil; vl = tl vl){
		n++;
		(nf, fl) := sys->tokenize(hd vl, "\t");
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
	return revsit(r);
}

revsit(l: list of (int, string)): list of (int, string)
{
	r: list of (int, string);
	for(; l != nil; l = tl l)
		r = hd l :: r;
	return r;
}

# Whether x's claims, with the story, prove f; claims that contradict
# each other prove nothing here.
entailed: list of (string, string, int);
entails(x: ref Position, f: string): int
{
	for(el := entailed; el != nil; el = tl el){
		(n, g, v) := hd el;
		if(n == x.name && g == f)
			return v;
	}
	lines: list of string;
	for(al := inq->atoms(dir); al != nil; al = tl al){
		(name, nil) := hd al;
		lines = atomline(name) :: lines;
	}
	k := 0;
	for(pl := x.claims; pl != nil; pl = tl pl)
		if((cl := claim(hd pl)) != nil)
			lines = sys->sprint("P%d\t-\t%s", ++k, cl.text) :: lines;
	if(sys->stat(inq->storyfile(dir)).t0 >= 0 && !suffix(" (theses)", x.name)){
		story := ref Case(Inquiry->STORY, dir + "/cases/" + Inquiry->STORY, Inquiry->Yes, "given", 0, 0);
		for(sl := situation(story); sl != nil; sl = tl sl){
			(nil, g) := hd sl;
			lines = sys->sprint("A%d\t-\t%s", ++k, g) :: lines;
		}
	}
	lines = sys->sprint("C\t-\t%s", f) :: lines;
	tmp := sys->sprint("%s/.entails.logic", certdir);
	mkdirs(certdir);
	inq->writefile(tmp, rev(lines));
	(check, nil) := inq->run(PROVE, tmp :: nil);
	sys->remove(tmp);
	v := 0;
	for(l := check; l != nil; l = tl l){
		if(has(hd l, "argue/inconsistent")){
			v = 0;
			break;
		}
		# a conclusion that is a premise: circular as an argument, and
		# entailed all the same
		if(has(hd l, "argue/valid 1") || has(hd l, "argue/circular"))
			v = 1;
	}
	entailed = (x.name, f, v) :: entailed;
	return v;
}

# A side's claims, and the story, can all be true: the certificate
# holds them as premises with no conclusion, and the file consistent;
# prove's check is that it finds no contradiction among them.
stands(x: ref Position)
{
	ncert++;
	cd := sys->sprint("%s/%d", certdir, ncert);
	mkdirs(cd);
	lines: list of string;
	plist: list of string;
	for(al := inq->atoms(dir); al != nil; al = tl al){
		(name, nil) := hd al;
		lines = atomline(name) :: lines;
	}
	k := 0;
	for(pl := x.claims; pl != nil; pl = tl pl){
		cl := claim(hd pl);
		if(cl == nil)
			continue;
		lines = sys->sprint("P%d\t%s\t%s", ++k, cite(cl), cl.text) :: lines;
		plist = source(sys->sprint("P%d", k), cl) :: plist;
	}
	if(sys->stat(inq->storyfile(dir)).t0 >= 0){
		(nil, vl) := sys->tokenize(readfile(inq->storyfile(dir)), "\n");
		n := 0;
		for(; vl != nil; vl = tl vl){
			n++;
			(nf, fl) := sys->tokenize(hd vl, "\t");
			f := "";
			if(nf == 2 && hd tl fl == "1")
				f = hd fl;
			else if(nf == 2 && hd tl fl == "0")
				f = "!" + hd fl;
			else if(nf == 2 && hd fl == "holds")
				f = hd tl fl;
			if(f == "")
				continue;
			lines = sys->sprint("A%d\t-\t%s", ++k, f) :: lines;
			plist = sys->sprint("A%d\tcase story (%s:%d), given\t%s", k, inq->storyfile(dir), n, f) :: plist;
		}
	}
	inq->writefile(cd + "/argument.logic", rev(lines));
	inq->writefile(cd + "/premises", rev(plist));
	inq->writefile(cd + "/consistent", sys->sprint("%s's claims can all be true together", x.name) :: nil);
	if(docname != nil)
		copyfile(inq->document(dir), cd + "/source");
	# prove on them, with a conclusion that is beside the point: what it
	# says of the premises is the check
	probe := lines;
	pa := inq->atoms(dir);
	if(pa != nil){
		(a0, nil) := hd pa;
		probe = sys->sprint("C\t-\t%s", a0) :: probe;
	}
	inq->writefile(cd + "/probe.logic", rev(probe));
	(check, nil) := inq->run(PROVE, cd + "/probe.logic" :: nil);
	sys->remove(cd + "/probe.logic");
	inq->writefile(cd + "/check", check);
	for(l := check; l != nil; l = tl l)
		if(has(hd l, "argue/inconsistent")){
			print(sys->sprint("%s: verdict/unproved: %s's claims contradict each other after all; see %s/check", cd, x.name, cd));
			return;
		}
	if((why := clausal(cd, 1)) != nil){
		print(sys->sprint("%s: verdict/unproved: %s's claims: %s", cd, x.name, why));
		return;
	}
	within := "";
	if(sys->stat(inq->storyfile(dir)).t0 >= 0)
		within = " in the story";
	print(sys->sprint("%s: verdict/stands: %s: its claims can all be true together%s, and no refutation reaches it; certificate (a model of them) in %s", certdir, x.name, within, cd));
}

# The clauses the argument is decided on (prove -D, argument.cnf), and
# phil/sat's answer on them (sat): for an argument, unsatisfiable, with
# its DRAT proof (argument.drat) checked by drat (drat); for a side
# that stands, satisfiable, its assignment the model.  nil if so, else
# what is wrong.
clausal(cd: string, consistent: int): string
{
	logic := cd + "/argument.logic";
	(cnf, err) := inq->run(PROVE, "-D" :: logic :: nil);
	if(err != nil)
		return "prove -D: " + err;
	inq->writefile(cd + "/argument.cnf", cnf);
	(ans, serr) := inq->run(SAT, "-p" :: cd + "/argument.drat" :: cd + "/argument.cnf" :: nil);
	if(serr != nil || ans == nil)
		return sys->sprint("phil/sat did not run (%s): no answer on the clauses", errtext(serr));
	inq->writefile(cd + "/sat", ans);
	if(consistent){
		sys->remove(cd + "/argument.drat");
		for(; ans != nil; ans = tl ans)
			if(hd ans == "s SATISFIABLE")
				return nil;
		return sys->sprint("phil/sat finds the clauses unsatisfiable; see %s/sat", cd);
	}
	unsat := 0;
	for(; ans != nil; ans = tl ans)
		if(hd ans == "s UNSATISFIABLE")
			unsat = 1;
	if(!unsat)
		return sys->sprint("phil/sat finds the clauses satisfiable: the argument is not valid by them; see %s/sat", cd);
	(chk, derr) := inq->run(DRAT, cd + "/argument.cnf" :: cd + "/argument.drat" :: nil);
	if(chk == nil)
		return sys->sprint("drat did not run (%s): the proof is not checked", errtext(derr));
	inq->writefile(cd + "/drat", chk);
	for(; chk != nil; chk = tl chk)
		if(hd chk == "s VERIFIED")
			return nil;
	return sys->sprint("drat does not verify sat's proof; see %s/drat", cd);
}

errtext(e: string): string
{
	if(e == nil)
		return "no output";
	return e;
}

# Write the certificate: premises (claims, and the story's facts or
# the case's), the conclusion the denial of target; prove it.
certify(x: ref Position, rule: string, premises: list of string, target: string, c: ref Case): int
{
	ncert++;
	cd := sys->sprint("%s/%d", certdir, ncert);
	mkdirs(cd);
	lines: list of string;
	plist: list of string;
	for(al := inq->atoms(dir); al != nil; al = tl al){
		(name, nil) := hd al;
		lines = atomline(name) :: lines;
	}
	k := 0;
	for(pl := premises; pl != nil; pl = tl pl){
		cl := claim(hd pl);
		if(cl == nil)
			continue;
		lines = sys->sprint("P%d\t%s\t%s", ++k, cite(cl), cl.text) :: lines;
		plist = source(sys->sprint("P%d", k), cl) :: plist;
	}
	# the situation: the story, or the case
	sit := c;
	if(sit == nil && sys->stat(inq->storyfile(dir)).t0 >= 0)
		sit = ref Case(Inquiry->STORY, dir + "/cases/" + Inquiry->STORY, Inquiry->Yes, "given", 0, 0);
	if(sit != nil){
		(nil, vl) := sys->tokenize(readfile(sit.dir + "/logic"), "\n");
		n := 0;
		for(; vl != nil; vl = tl vl){
			n++;
			(nf, fl) := sys->tokenize(hd vl, "\t");
			f := "";
			if(nf == 2 && hd tl fl == "1")
				f = hd fl;
			else if(nf == 2 && hd tl fl == "0")
				f = "!" + hd fl;
			else if(nf == 2 && hd fl == "holds")
				f = hd tl fl;
			if(f == "")
				continue;
			lines = sys->sprint("A%d\t-\t%s", ++k, f) :: lines;
			plist = sys->sprint("A%d\tcase %s (%s/logic:%d), judged possible by %s\t%s", k, sit.id, sit.dir, n, sit.by, f) :: plist;
		}
	}
	t := claim(target);
	if(t == nil)
		return 0;
	lines = sys->sprint("C\t%s\t!(%s)", cite(t), t.text) :: lines;
	plist = sys->sprint("C\tdenies %s of %s: %s\t!(%s)", t.name, x.name, where(t), t.text) :: plist;
	lines = rev(lines);
	inq->writefile(cd + "/argument.logic", lines);
	# the text the premises quote, kept with them
	if(docname != nil)
		copyfile(inq->document(dir), cd + "/source");
	inq->writefile(cd + "/premises", rev(plist));
	args := cd + "/argument.logic" :: nil;
	if((d := inq->document(dir)) != nil)
		args = cd + "/argument.logic" :: d :: nil;
	(check, nil) := inq->run(PROVE, args);
	inq->writefile(cd + "/check", check);
	(proof, nil) := inq->run(PROVE, "-P" :: args);
	inq->writefile(cd + "/proof", proof);
	(tptp, nil) := inq->run(PROVE, "-t" :: cd + "/argument.logic" :: nil);
	inq->writefile(cd + "/argument.p", tptp);
	valid := 0;
	for(l := check; l != nil; l = tl l)
		if(has(hd l, "argue/valid 1"))
			valid = 1;
	if(!valid){
		print(sys->sprint("%s: verdict/unproved: %s's %s: phil/prove does not find the argument valid; see %s/check", cd, x.name, target, cd));
		return 0;
	}
	if((why := clausal(cd, 0)) != nil){
		print(sys->sprint("%s: verdict/unproved: %s's %s: %s", cd, x.name, target, why));
		return 0;
	}
	what := "";
	case rule {
	"verdict/common" =>
		what = sys->sprint("from claims %s and the other side both keep, %s is false", x.name, target);
	"verdict/self" =>
		what = sys->sprint("from %s's own claims, %s is false: it cannot keep them all", x.name, target);
	"verdict/case" =>
		what = sys->sprint("in case %s, judged possible by %s and read by a reader, %s fails", c.id, c.by, target);
	}
	if(sit != nil && rule != "verdict/case")
		what += " in case " + sit.id;
	print(sys->sprint("%s: %s: %s refuted: %s; proof and certificate in %s", where(t), rule, x.name, what, cd));
	return 1;
}

atomline(name: string): string
{
	b := bufio->open(inq->claimsfile(dir), Bufio->OREAD);
	if(b != nil)
		while((s := b.gets('\n')) != nil){
			(nf, fl) := sys->tokenize(s, "\t\n");
			if(nf >= 2 && hd fl == "atom"){
				n := hd tl fl;
				for(i := 0; i < len n; i++)
					if(n[i] == '('){
						n = n[0:i];
						break;
					}
				if(n == name){
					if(s[len s-1] == '\n')
						s = s[0:len s-1];
					return s;
				}
			}
		}
	return "atom\t" + name;
}

claimtext(name: string): string
{
	c := claim(name);
	if(c == nil)
		return "";
	return c.text;
}

claim(name: string): ref Claim
{
	for(cl := a.claims; cl != nil; cl = tl cl)
		if((hd cl).name == name)
			return hd cl;
	return nil;
}

# a claim's sentence, as the claims' file cites it (S3, or -)
cite(c: ref Claim): string
{
	b := bufio->open(inq->claimsfile(dir), Bufio->OREAD);
	if(b == nil)
		return "-";
	n := 0;
	while((s := b.gets('\n')) != nil){
		n++;
		if(n != c.line)
			continue;
		(nf, fl) := sys->tokenize(s, "\t\n");
		if(nf >= 2)
			return hd tl fl;
	}
	return "-";
}

# where a premise comes from, for the premises file: a sentence by
# file, line and characters, and the sentence itself; or the claims'
# file's line for one the text never states
source(name: string, c: ref Claim): string
{
	return name + "\t" + where(c) + "\t" + c.text;
}

where(c: ref Claim): string
{
	sn := cite(c);
	if(sn != "-" && len sn > 1 && sn[0] == 'S' && sents != nil){
		k := int sn[1:];
		if(k >= 1 && k <= len sents){
			st := sents[k-1];
			return sys->sprint("%s (%s, %s:%d, characters %d-%d: \"%s\")", c.name, sn, docname, st.line, st.q0, st.q1, st.s);
		}
	}
	return sys->sprint("%s (%s:%d, a premise the text does not state)", c.name, inq->claimsfile(dir), c.line);
}

position(name: string): ref Position
{
	for(pl := a.named; pl != nil; pl = tl pl)
		if((hd pl).name == name)
			return hd pl;
	fatal(sys->sprint("no position %s in %s/positions", name, dir));
	return nil;
}

subset(x, y: list of string): int
{
	for(; x != nil; x = tl x)
		if(!inq->member(hd x, y))
			return 0;
	return 1;
}

inter(x, y: list of string): list of string
{
	r: list of string;
	for(; x != nil; x = tl x)
		if(inq->member(hd x, y))
			r = hd x :: r;
	return r;
}

diff(x, y: list of string): list of string
{
	r: list of string;
	for(; x != nil; x = tl x)
		if(!inq->member(hd x, y))
			r = hd x :: r;
	return rev(r);
}

remove(x: list of string, s: string): list of string
{
	r: list of string;
	for(; x != nil; x = tl x)
		if(hd x != s)
			r = hd x :: r;
	return rev(r);
}

names(l: list of string): string
{
	if(l == nil)
		return "nothing";
	return inq->join(l, ", ");
}

suffix(t, s: string): int
{
	return len s >= len t && s[len s - len t:] == t;
}

has(s, t: string): int
{
	for(i := 0; i + len t <= len s; i++)
		if(s[i:i+len t] == t)
			return 1;
	return 0;
}

readfile(path: string): string
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return "";
	s := "";
	buf := array[8192] of byte;
	while((n := sys->read(fd, buf, len buf)) > 0)
		s += string buf[0:n];
	return s;
}

copyfile(src, dst: string)
{
	t := readfile(src);
	fd := sys->create(dst, Sys->OWRITE, 8r664);
	if(fd == nil)
		return;
	b := array of byte t;
	sys->write(fd, b, len b);
}

mkdirs(path: string)
{
	(nil, parts) := sys->tokenize(path, "/");
	p := "";
	if(len path > 0 && path[0] == '/')
		p = "/";
	for(; parts != nil; parts = tl parts){
		if(p != "" && p != "/")
			p += "/";
		p += hd parts;
		if(sys->stat(p).t0 < 0)
			sys->create(p, Sys->OREAD, Sys->DMDIR|8r775);
	}
}

# a position's name as one word of a path
safe(s: string): string
{
	for(i := 0; i < len s; i++){
		c := s[i];
		if(!(c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9' || c == '-' || c == '_' || c == '.'))
			s[i] = '_';
	}
	return s;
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
	sys->fprint(sys->fildes(2), "phil/verdict: %s\n", s);
	raise "fail:error";
}
