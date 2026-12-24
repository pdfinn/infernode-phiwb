implement Judge;

#
# phil/judge [-m model] dir id - a reader for a problem's case, apart
# from its author (inquiry(2)'s files): a session of its own at
# /mnt/reader, if a model service is mounted there (another family's
# model, so that the case's author and its reader do not share one
# model's habits; of a directory of them, as phil/read's readers have,
# the first), else at /mnt/llm, is given the case's text and the problem's atoms with what
# each means, and nothing else: not the claims, not the case's logic,
# not who wrote it or what they said of it (the instructions are
# /lib/phil/judge).  It says whether the situation could happen, and
# what is true and false in it.
#
# Its verdict is added to cases/ID/verdicts as a reader's
# (possible 1|0 reader model why), its reading of the case written to
# cases/ID/reading, and the two readings set side by side:
#
#	judge/differs	the case's logic and the reader's disagree on an atom
#	judge/unsettled	the case sets an atom the text, to the reader,
#			leaves open
#	judge/doubts	the reader says the situation could not happen
#	judge/agrees	the reader's reading is the case's, and it could happen
#
# A case whose author and reader disagree on whether it could happen is
# disputed (phil/cases), and a person settles it.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "arg.m";
include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;
include "inquiry.m";
	inq: Inquiry;

Judge: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

LLM: con "/mnt/llm";
READER: con "/mnt/reader";
INSTRUCTIONS: con "/lib/phil/judge";

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	bufio = load Bufio Bufio->PATH;
	inq = load Inquiry Inquiry->PATH;
	if(inq == nil)
		fatal(sys->sprint("cannot load %s: %r", Inquiry->PATH));
	if((e := inq->init()) != nil)
		fatal(e);
	arg := load Arg Arg->PATH;
	arg->init(args);
	arg->setusage("phil/judge [-m model] dir id");
	model := "";
	while((o := arg->opt()) != 0)
		case o {
		'm' =>	model = arg->earg();
		* =>	arg->usage();
		}
	args = arg->argv();
	if(len args != 2)
		arg->usage();
	dir := hd args;
	id := hd tl args;
	for(i := 0; i < len id; i++)
		if(id[i] == '/' || id == "." || id == "..")
			fatal(sys->sprint("%s is not a case's name", id));
	cdir := dir + "/cases/" + id;
	text := readfile(cdir + "/text");
	if(text == nil)
		fatal(sys->sprint("case %s has no text (%s/text): a reader is given the text alone", id, cdir));
	instructions := readfile(INSTRUCTIONS);
	if(instructions == nil)
		fatal(sys->sprint("cannot read %s: %r", INSTRUCTIONS));

	# the atoms and what each means: the claims' file's atom lines, an
	# atom with places as written (in(x, p)), and the individuals they
	# are about from its domain line
	atoms: list of string;
	what := "";
	for(al := inq->atoms(dir); al != nil; al = tl al){
		(name, nil) := hd al;
		atoms = name :: atoms;
		(pat, m) := meaning(dir, name);
		what += pat + ": " + m + "\n";
	}
	if(atoms == nil)
		fatal(inq->claimsfile(dir) + " declares no atoms");
	domain := domainof(dir);
	if(domain != nil){
		ds := "";
		for(d := domain; d != nil; d = tl d){
			if(ds != "")
				ds += ", ";
			ds += hd d;
		}
		what += "\nThe individuals (a proposition with places is about these, its places filled with their names): " + ds + "\n";
	}

	# a session of its own, on the reader's model service if one is
	# mounted for it
	llm := service();
	sid := strip(readfile(llm + "/new"));
	if(sid == "")
		fatal(sys->sprint("no model at %s: %r", llm));
	s := llm + "/" + sid;
	writefile(s + "/system", instructions);
	if(model != "")
		writefile(s + "/model", model);
	q := "The situation:\n\n" + text + "\nThe propositions:\n\n" + what;
	if(writefile(s + "/ask", q) != nil)
		fatal(sys->sprint("cannot ask the model: %r"));
	answer := readfile(s + "/ask");
	used := strip(readfile(s + "/model"));
	writefile(s + "/ctl", "close");
	if(answer == nil)
		fatal("the model gave no answer");
	if(used == "")
		used = "unknown";

	# its answer
	possible := -1;
	why := "";
	reading: list of (string, int);
	(nil, lines) := sys->tokenize(answer, "\n");
	for(; lines != nil; lines = tl lines){
		l := strip(hd lines);
		if(len l >= 8 && lower(l[0:8]) == "possible"){
			r := strip(l[8:]);
			if(len r >= 3 && lower(r[0:3]) == "yes")
				possible = 1;
			else if(len r >= 2 && lower(r[0:2]) == "no")
				possible = 0;
			for(k := 0; k < len r; k++)
				if(r[k] == ':'){
					why = strip(r[k+1:]);
					break;
				}
			continue;
		}
		(key, v) := readingline(l, atoms, domain);
		if(key != nil)
			reading = (key, v) :: reading;
	}
	if(possible < 0)
		fatal("the model's answer has no possible line: " + firstline(answer));
	for(k := 0; k < len why; k++)
		if(why[k] == '\t' || why[k] == '\n')
			why[k] = ' ';
	appendline(cdir + "/verdicts", sys->sprint("possible\t%d\treader\t%s\t%s", possible, used, why));
	rl: list of string;
	for(r := reading; r != nil; r = tl r)
		rl = sys->sprint("%s\t%d", (hd r).t0, (hd r).t1) :: rl;
	if((werr := inq->writefile(cdir + "/reading", rl)) != nil)
		fatal(werr);

	# beside the case's own logic
	vf := sys->sprint("%s/verdicts", cdir);
	if(possible == 0)
		print(sys->sprint("%s: judge/doubts: case %s: the reader says it could not happen: %s", vf, id, why));
	differ := 0;
	# a claim and its value; or holds and a formula, whose parts are
	# compared when it is atoms and their denials joined by and (else
	# the formula is not compared)
	for(sets := inq->settles(cdir + "/logic"); sets != nil; sets = tl sets){
				(n, a, v) := hd sets;
				rv := lookup(reading, a);
				if(rv < 0){
					print(sys->sprint("%s/logic:%d: judge/unsettled: case %s sets %s to %d; to a reader of its text alone it is open", cdir, n, id, a, v));
					differ++;
				}else if(rv != v){
					print(sys->sprint("%s/logic:%d: judge/differs: case %s sets %s to %d; a reader of its text alone says %d", cdir, n, id, a, v, rv));
					differ++;
				}
	}
	if(possible == 1 && differ == 0)
		print(sys->sprint("%s: judge/agrees: case %s: a reader of its text alone says it could happen, and reads it as its logic does", vf, id));
	print(sys->sprint("%s: judge/possible %d", cdir, possible));
	print(sys->sprint("%s: judge/differs %d", cdir, differ));
}

# the reader's model service: the one at READER; the first of a
# directory of them there, by name; else LLM
service(): string
{
	if(sys->stat(READER + "/new").t0 >= 0)
		return READER;
	first := "";
	fd := sys->open(READER, Sys->OREAD);
	if(fd != nil) {
		for(;;) {
			(n, d) := sys->dirread(fd);
			if(n <= 0)
				break;
			for(j := 0; j < n; j++)
				if((first == "" || d[j].name < first) && sys->stat(READER + "/" + d[j].name + "/new").t0 >= 0)
					first = d[j].name;
		}
	}
	if(first != "")
		return READER + "/" + first;
	return LLM;
}

# An atom's line: as written (with its places), and what it means.
meaning(dir, atom: string): (string, string)
{
	b := bufio->open(inq->claimsfile(dir), Bufio->OREAD);
	if(b == nil)
		return (atom, "");
	while((s := b.gets('\n')) != nil){
		(nf, fl) := sys->tokenize(s, "\t\n");
		if(nf >= 3 && hd fl == "atom"){
			n := hd tl fl;
			for(i := 0; i < len n; i++)
				if(n[i] == '('){
					n = n[0:i];
					break;
				}
			if(n == atom)
				return (hd tl fl, hd tl tl fl);
		}
	}
	return (atom, "");
}

# The claims' domain line: the individuals, or nil.
domainof(dir: string): list of string
{
	b := bufio->open(inq->claimsfile(dir), Bufio->OREAD);
	if(b == nil)
		return nil;
	while((s := b.gets('\n')) != nil){
		(nf, fl) := sys->tokenize(s, "\t\n");
		if(nf >= 2 && hd fl == "domain"){
			(nil, ds) := sys->tokenize(hd tl fl, ", ");
			return ds;
		}
	}
	return nil;
}

# A line of the reader's: a proposition (an atom, or an atom with its
# places filled by individuals) and 1 or 0.  A name not an atom, or a
# place not an individual, is no reading.
readingline(l: string, atoms, domain: list of string): (string, int)
{
	l = strip(l);
	if(len l < 3)
		return (nil, 0);
	c := l[len l-1];
	if(c != '0' && c != '1')
		return (nil, 0);
	k := strip(l[0:len l-1]);
	while(len k > 0 && (k[len k-1] == ':' || k[len k-1] == '=' || k[len k-1] == ' '))
		k = k[0:len k-1];
	k = inq->squeeze(k);
	name := k;
	args: list of string;
	for(i := 0; i < len k; i++)
		if(k[i] == '('){
			if(k[len k-1] != ')')
				return (nil, 0);
			name = k[0:i];
			(nil, args) = sys->tokenize(k[i+1:len k-1], ",");
			if(args == nil)
				return (nil, 0);
			break;
		}
	if(!inq->member(name, atoms))
		return (nil, 0);
	for(; args != nil; args = tl args)
		if(domain != nil && !inq->member(hd args, domain))
			return (nil, 0);
	return (k, c - '0');
}

readfile(path: string): string
{
	fd := sys->open(path, Sys->OREAD);
	if(fd == nil)
		return nil;
	s := "";
	buf := array[8192] of byte;
	while((n := sys->read(fd, buf, len buf)) > 0)
		s += string buf[0:n];
	return s;
}

writefile(path, s: string): string
{
	fd := sys->open(path, Sys->OWRITE);
	if(fd == nil)
		return sys->sprint("cannot open %s: %r", path);
	b := array of byte s;
	if(sys->write(fd, b, len b) != len b)
		return sys->sprint("cannot write %s: %r", path);
	return nil;
}

appendline(path, s: string)
{
	fd := sys->open(path, Sys->OWRITE);
	if(fd == nil)
		fd = sys->create(path, Sys->OWRITE, 8r664);
	if(fd == nil)
		fatal(sys->sprint("cannot write %s: %r", path));
	sys->seek(fd, big 0, Sys->SEEKEND);
	b := array of byte (s + "\n");
	if(sys->write(fd, b, len b) != len b)
		fatal(sys->sprint("cannot write %s: %r", path));
}

strip(s: string): string
{
	while(len s > 0 && (s[0] == ' ' || s[0] == '\t' || s[0] == '\n' || s[0] == '\r'))
		s = s[1:];
	while(len s > 0 && (s[len s-1] == ' ' || s[len s-1] == '\t' || s[len s-1] == '\n' || s[len s-1] == '\r'))
		s = s[0:len s-1];
	return s;
}

lower(s: string): string
{
	for(i := 0; i < len s; i++)
		if(s[i] >= 'A' && s[i] <= 'Z')
			s[i] += 'a' - 'A';
	return s;
}

firstline(s: string): string
{
	for(i := 0; i < len s; i++)
		if(s[i] == '\n')
			return s[0:i];
	return s;
}

print(s: string)
{
	sys->print("%s\n", s);
}

fatal(s: string)
{
	sys->fprint(sys->fildes(2), "phil/judge: %s\n", s);
	raise "fail:error";
}

lookup(l: list of (string, int), name: string): int
{
	for(; l != nil; l = tl l)
		if((hd l).t0 == name)
			return (hd l).t1;
	return -1;
}
