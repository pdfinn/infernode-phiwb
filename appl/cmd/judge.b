implement Judge;

#
# phil/judge [-m model] dir id - a reader for a problem's case, apart
# from its author (inquiry(2)'s files): a session of its own at
# /mnt/llm is given the case's text and the problem's atoms with what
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

	# the atoms and what each means: the claims' file's atom lines
	atoms: list of string;
	what := "";
	for(al := inq->atoms(dir); al != nil; al = tl al){
		(name, nil) := hd al;
		atoms = name :: atoms;
		what += name + ": " + meaning(dir, name) + "\n";
	}
	if(atoms == nil)
		fatal(inq->claimsfile(dir) + " declares no atoms");

	# a session of its own
	sid := strip(readfile(LLM + "/new"));
	if(sid == "")
		fatal(sys->sprint("no model at %s: %r", LLM));
	s := LLM + "/" + sid;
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
		(n, ws) := sys->tokenize(l, " \t:=");
		if(n == 2 && inq->member(hd ws, atoms) && (hd tl ws == "1" || hd tl ws == "0"))
			reading = (hd ws, int hd tl ws) :: reading;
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
	b := bufio->open(cdir + "/logic", Bufio->OREAD);
	n := 0;
	if(b != nil)
		while((line := b.gets('\n')) != nil){
			n++;
			(nf, fl) := sys->tokenize(line, "\t\n");
			if(nf != 2 || (hd tl fl != "1" && hd tl fl != "0"))
				continue;
			v := int hd tl fl;
			rv := lookup(reading, hd fl);
			if(rv < 0){
				print(sys->sprint("%s/logic:%d: judge/unsettled: case %s sets %s to %d; to a reader of its text alone it is open", cdir, n, id, hd fl, v));
				differ++;
			}else if(rv != v){
				print(sys->sprint("%s/logic:%d: judge/differs: case %s sets %s to %d; a reader of its text alone says %d", cdir, n, id, hd fl, v, rv));
				differ++;
			}
		}
	if(possible == 1 && differ == 0)
		print(sys->sprint("%s: judge/agrees: case %s: a reader of its text alone says it could happen, and reads it as its logic does", vf, id));
	print(sys->sprint("%s: judge/possible %d", cdir, possible));
	print(sys->sprint("%s: judge/differs %d", cdir, differ));
}

meaning(dir, atom: string): string
{
	b := bufio->open(inq->claimsfile(dir), Bufio->OREAD);
	if(b == nil)
		return "";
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
				return hd tl tl fl;
		}
	}
	return "";
}

lookup(l: list of (string, int), name: string): int
{
	for(; l != nil; l = tl l)
		if((hd l).t0 == name)
			return (hd l).t1;
	return -1;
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
