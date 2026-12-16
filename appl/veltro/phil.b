implement ToolPhil;

#
# phil - the Philosopher's Workbench as a Veltro tool.
#
# A call is one command of the workbench and its arguments, as at the
# shell:
#
#	phil prove -p /n/work/evil/claims.logic
#	phil agenda /n/work/evil
#	phil map /n/work/argument.logic
#
# The command is run in the call's name space (tools9p(8)), which holds
# the agent's grants and what this tool's authority manifest names: the
# workbench (/dis/phil, /lib/phil) and the Writer's Workbench it reads
# prose through.  What it prints, findings and errors alike, is the
# result, and its exit status last.  Only the workbench's commands run,
# and of them only those in Limbo: its shell scripts (argue, read,
# settle, senses, claims, ...) start processes, each of which sh waits
# for through its own /prog/N/wait, and a call's /prog is its own
# process's alone.  They are the readers that ask a model; in an agent,
# the agent reads.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "sh.m";

ToolPhil: module {
	init:	fn(): string;
	name:	fn(): string;
	doc:	fn(): string;
	exec:	fn(args: string): string;
	schema:	fn(): string;
};

PHILDIR: con "/dis/phil";
MAXOUT: con 32768;	# kept of what a command prints
HEAD: con 8192;		# of it, from the start; the rest from the end

init(): string
{
	sys = load Sys Sys->PATH;
	return nil;
}

name(): string
{
	return "phil";
}

doc(): string
{
	return "phil - the Philosopher's Workbench: phil <command> <args>; see /lib/veltro/tools/phil.txt";
}

schema(): string
{
	return "{\"name\":\"phil\"," +
		"\"description\":\"Run a Philosopher's Workbench command (prove, cases, ledger, agenda, argue, map, ...) as at the shell: the command, then its arguments. Paths are absolute. The result is what it prints, findings one to a line (file:line: rule: message), and its exit status.\"," +
		"\"parameters\":{\"type\":\"object\"," +
		"\"properties\":{\"args\":{\"type\":\"string\"," +
		"\"description\":\"The command and its arguments, e.g. 'agenda /n/work/evil' or 'prove -p /n/work/evil/claims.logic'. Quote an argument with a blank in it in single quotes.\"}}," +
		"\"required\":[\"args\"]}}";
}

exec(args: string): string
{
	(words, err) := splitwords(args);
	if(err != nil)
		return "error: " + err;
	if(words == nil)
		return "error: no command: phil <command> <args> (prove, cases, ledger, agenda, argue, map, ...)";
	cmd := hd words;
	if(len cmd > 5 && cmd[0:5] == "phil/")
		cmd = cmd[5:];
	if(!plainname(cmd))
		return sys->sprint("error: %s is not a command of the workbench", cmd);
	path: string;
	argv: list of string;
	if(sys->stat(PHILDIR + "/" + cmd + ".dis").t0 >= 0){
		path = PHILDIR + "/" + cmd + ".dis";
		argv = "phil/" + cmd :: tl words;
	}else if(sys->stat(PHILDIR + "/" + cmd).t0 >= 0){
		# sh opens /prog/N/wait for every process it starts, and a call's
		# name space shows /prog for the call's own process alone
		return sys->sprint("error: phil/%s is a shell script, and a tool call cannot run one: sh needs /prog for every process it starts, and a call has its own alone.  " +
			"Write the logic yourself (you are the reader), or ask the user to run phil/%s at a shell.  The commands a call runs are %s", cmd, cmd, commands());
	}else
		return sys->sprint("error: no command %s in %s: the workbench's commands are %s", cmd, PHILDIR, commands());
	return run(path, argv);
}

# The command runs in the call's own process, its output and errors to
# a pipe that a reader of our own drains.  The module is loaded here and held
# nowhere else: its data holds its standard output (bufio's Iobuf), and
# the pipe ends only once nothing holds the module.
run(path: string, argv: list of string): string
{
	mod := load Command path;
	if(mod == nil)
		return sys->sprint("error: cannot load %s: %r", path);
	p := array[2] of ref Sys->FD;
	if(sys->pipe(p) < 0)
		return sys->sprint("error: cannot make a pipe: %r");
	text := chan of string;
	spawn reader(p[0], text);
	p[0] = nil;
	out := sys->dup(1, -1);
	err := sys->dup(2, -1);
	if(out == -1 || err == -1 || sys->dup(p[1].fd, 1) < 0 || sys->dup(p[1].fd, 2) < 0){
		p[1] = nil;
		restore(out, err);
		<-text;
		return sys->sprint("error: cannot take the command's output: %r");
	}
	p[1] = nil;
	status: string;
	{
		mod->init(nil, argv);
	} exception e {
	"fail:*" =>
		status = e[5:];
	"*" =>
		status = e;
	}
	mod = nil;
	restore(out, err);
	s := <-text;
	if(status == nil)
		status = "ok";
	return s + "exit: " + status;
}

restore(out, err: int)
{
	if(out >= 0){
		sys->dup(out, 1);
		sys->fildes(out);	# closed when this goes
	}
	if(err >= 0){
		sys->dup(err, 2);
		sys->fildes(err);
	}
}

# what the command prints: its head, and its end
reader(fd: ref Sys->FD, text: chan of string)
{
	head := array[0] of byte;
	tail := array[0] of byte;
	total := 0;
	buf := array[8192] of byte;
	while((n := sys->read(fd, buf, len buf)) > 0){
		total += n;
		if(len head < HEAD){
			k := n;
			if(len head + k > HEAD)
				k = HEAD - len head;
			head = cat(head, buf[0:k]);
			if(k < n)
				tail = cat(tail, buf[k:n]);
		}else
			tail = cat(tail, buf[0:n]);
		if(len tail > MAXOUT - HEAD)
			tail = tail[len tail - (MAXOUT - HEAD):];
	}
	s := string head;
	if(total > len head + len tail)
		s += sys->sprint("\n... (%d bytes left out) ...\n", total - len head - len tail);
	text <-= s + string tail;
}

cat(a, b: array of byte): array of byte
{
	c := array[len a + len b] of byte;
	c[0:] = a;
	c[len a:] = b;
	return c;
}

plainname(s: string): int
{
	if(s == nil)
		return 0;
	for(i := 0; i < len s; i++){
		c := s[i];
		if(!(c >= 'a' && c <= 'z' || c >= '0' && c <= '9' || c == '-' || c == '_'))
			return 0;
	}
	return 1;
}

commands(): string
{
	fd := sys->open(PHILDIR, Sys->OREAD);
	if(fd == nil)
		return "(none: /dis/phil is not here)";
	names := "";
	for(;;){
		(n, d) := sys->dirread(fd);
		if(n <= 0)
			break;
		for(i := 0; i < n; i++){
			nm := d[i].name;
			if(d[i].mode & Sys->DMDIR || len nm > 4 && nm[len nm-4:] == ".sbl")
				continue;
			if(len nm <= 4 || nm[len nm-4:] != ".dis")
				continue;	# a shell script: see exec
			nm = nm[0:len nm-4];
			if(names != "")
				names += " ";
			names += nm;
		}
	}
	return names;
}

# words as the shell takes them: blanks between, a word in single quotes
# kept whole, '' in it a quote
splitwords(s: string): (list of string, string)
{
	words: list of string;
	i := 0;
	for(;;){
		while(i < len s && (s[i] == ' ' || s[i] == '\t' || s[i] == '\n' || s[i] == '\r'))
			i++;
		if(i >= len s)
			break;
		w := "";
		while(i < len s && s[i] != ' ' && s[i] != '\t' && s[i] != '\n' && s[i] != '\r'){
			if(s[i] == '\''){
				i++;
				for(;;){
					if(i >= len s)
						return (nil, "a quote is not closed");
					if(s[i] == '\''){
						if(i+1 < len s && s[i+1] == '\''){
							w[len w] = '\'';
							i += 2;
							continue;
						}
						i++;
						break;
					}
					w[len w] = s[i++];
				}
			}else
				w[len w] = s[i++];
		}
		words = w :: words;
	}
	r: list of string;
	for(; words != nil; words = tl words)
		r = hd words :: r;
	return (r, nil);
}
