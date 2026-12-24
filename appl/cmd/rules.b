implement Rules;

#
# phil/rules [-n count] question rulings - the shortest rules that give the
# rulings (phil/rulings) of a question (phil/vary), of all rules that
# speak of four facts or fewer, joined by and and or: what a theory has to do
# better than.  The first line says how many fit; then the count shortest
# (10), the number of facts each speaks of and the rule, in a formula:
#
#	# 14 rules fit 9 rulings
#	2	owed <-> (late | !small)
#
# Where none gives every ruling, those that miss the fewest are meant, and the
# first line says how many that is.  With no rulings every rule does.
#
# phil/rules -t question rulings - the first of them as a theory (phil/weigh),
# in the question's atoms, of everyone its cases are about.  A theory
# that does no better than this on cases neither was given has only its reasons to
# commend it.
#
# phil/rules -d [-n count] question rulings - the cases that would tell most
# between those rules: combinations of the question's facts that have no
# ruling, each a line, with how the rules divide on it, a rule counting for a
# quarter of one that is shorter by a fact:
#
#	!late & !small	yes: 48%; no: 52%
#
# The first divides them most evenly, and each after it does most to divide
# them further, so that the first few are worth asking together.  With no
# line, all the rules agree.  phil/vary -x writes cases of such lines.
# phil/crucial finds where theories part; theories built from the same rulings are often
# wrong together, and these are the cases that show it.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;
include "math.m";
	math: Math;
include "arg.m";

Rules: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

Maxfacts: con 7;	# 128 combinations: two bigs
Hsize: con 4096;

# what a rule says of each combination, a bit for each
Set: adt {
	lo, hi:	big;
};

Rule: adt {
	says:	Set;
	size:	int;		# facts it speaks of
	op:	int;		# of the last join: '&', '|', or 0
	text:	string;
	miss:	int;
	next:	cyclic ref Rule;	# of the same hash
};

stderr: ref Sys->FD;
who: list of string;		# whom its cases are about
atoms: list of string;		# its atom lines, the last first
facts: array of string;		# as the question has them
nrow: int;
full: Set;
table: array of ref Rule;
rules: array of ref Rule;	# in the order made: by size
nrules := 0;
some := 0;			# whether the rulings say anything

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	bufio = load Bufio Bufio->PATH;
	math = load Math Math->PATH;
	arg := load Arg Arg->PATH;
	stderr = sys->fildes(2);
	divide := 0;
	theory := 0;
	count := 0;
	arg->init(args);
	arg->setusage("phil/rules [-d | -t] [-n count] question rulings");
	while((c := arg->opt()) != 0)
		case c {
		'd' =>	divide = 1;
		't' =>	theory = 1;
		'n' =>	count = int arg->earg();
		* =>	arg->usage();
		}
	args = arg->argv();
	if(len args != 2 || count < 0)
		arg->usage();
	if(count == 0)
		count = 10;

	(judged, given) := question(hd args);
	(row, yes) := rulings(hd tl args, judged);
	if(len row == 0 && some)
		fail(hd tl args + ": no rulings of " + judged);
	make();

	least := len row + 1;
	for(i := 0; i < nrules; i++){
		r := rules[i];
		r.miss = 0;
		for(j := 0; j < len row; j++)
			if(has(r.says, row[j]) != yes[j])
				r.miss++;
		if(r.miss < least)
			least = r.miss;
	}
	fit := array[nrules] of ref Rule;
	n := 0;
	for(i = 0; i < nrules; i++)
		if(rules[i].miss == least)
			fit[n++] = rules[i];
	fit = fit[0:n];

	out := bufio->fopen(sys->fildes(1), Bufio->OWRITE);
	if(divide)
		cases(out, fit, row, given, count);
	else if(theory)
		astheory(out, judged, given, fit[0].text);
	else {
		out.puts(sys->sprint("# %d rule%s %d ruling%s", n, verb(n), len row, plural(len row)));
		if(least > 0)
			out.puts(sys->sprint(" but %d", least));
		out.puts("\n");
		for(i = 0; i < n && i < count; i++)
			out.puts(sys->sprint("%d\t%s <-> %s\n", fit[i].size, judged, fit[i].text));
	}
	out.flush();
}

astheory(out: ref Iobuf, judged, given, rule: string)
{
	l: list of string;
	for(; atoms != nil; atoms = tl atoms)
		l = hd atoms :: l;
	for(; l != nil; l = tl l)
		out.puts(hd l);
	f := judged + " <-> " + rule;
	if(given != nil)
		f = given[0:len given - len " & "] + " -> (" + f + ")";
	if(who != nil)
		f = "(" + f + ")";
	for(; who != nil; who = tl who)
		f = "all " + hd who + ": " + f;
	out.puts("# name: the shortest rule that gives the rulings\nP1\t-\t" + f + "\n");
}

verb(n: int): string
{
	if(n == 1)
		return " fits";
	return "s fit";
}

plural(n: int): string
{
	if(n == 1)
		return "";
	return "s";
}

fail(s: string)
{
	sys->fprint(stderr, "phil/rules: %s\n", s);
	raise "fail:error";
}

# the facts of a question, what is judged, and what is given of every case, as
# phil/rulings puts it before the facts
question(f: string): (string, string)
{
	b := bufio->open(f, Bufio->OREAD);
	if(b == nil)
		fail(sys->sprint("%s: %r", f));
	names, ask: list of string;
	judged, given: string;
	while((s := b.gets('\n')) != nil){
		if((t := after(s, "# judged:")) != nil)
			judged = t;
		else if((t = after(s, "# ask:")) != nil)
			ask = t :: ask;
		else if((t = after(s, "# given:")) != nil)
			given += t + " & ";
		else if((t = after(s, "# who ")) != nil){
			(nil, w) := sys->tokenize(t, ":");
			who = hd w :: who;
		}
		else {
			(nil, fl) := sys->tokenize(s, "\t\n");
			if(len fl >= 2 && hd fl == "atom"){
				names = squeeze(hd tl fl) :: names;
				atoms = s :: atoms;
			}
		}
	}
	if(judged == nil)
		fail(f + ": no # judged: line: it is not a question");
	if(ask != nil)
		names = ask;
	l: list of string;
	for(; names != nil; names = tl names)
		if(hd names != judged)
			l = hd names :: l;
	if(l == nil || len l > Maxfacts)
		fail(sys->sprint("%s: %d facts: from 1 to %d can be tried", f, len l, Maxfacts));
	facts = array[len l] of string;
	for(i := 0; l != nil; l = tl l)
		facts[i++] = hd l;
	nrow = 1 << len facts;
	return (judged, given);
}

after(s, p: string): string
{
	if(len s <= len p || s[0:len p] != p)
		return nil;
	return squeeze(s[len p:]);
}

# without its blanks: promised_to(a, b) is promised_to(a,b)
squeeze(s: string): string
{
	t := "";
	for(i := 0; i < len s; i++)
		if(s[i] != ' ' && s[i] != '\t' && s[i] != '\n' && s[i] != '\r')
			t[len t] = s[i];
	return t;
}

# each ruling that says how every fact stands: its combination, and the
# judgement
rulings(f, judged: string): (array of int, array of int)
{
	b := bufio->open(f, Bufio->OREAD);
	if(b == nil)
		fail(sys->sprint("%s: %r", f));
	l: list of (int, int);
	while((s := b.gets('\n')) != nil){
		if(s[0] == '#')
			continue;
		(nil, fl) := sys->tokenize(s, "\t\n\r");
		if(len fl < 3)
			continue;
		some = 1;
		v := squeeze(hd tl tl fl);
		y := 1;
		if(v != nil && v[0] == '!'){
			y = 0;
			v = v[1:];
		}
		if(v != judged)
			continue;
		said := 0;
		k := 0;
		(nil, w) := sys->tokenize(hd tl fl, "&");
		for(; w != nil; w = tl w){
			t := squeeze(hd w);
			on := 1;
			if(t != nil && t[0] == '!'){
				on = 0;
				t = t[1:];
			}
			for(i := 0; i < len facts; i++)
				if(facts[i] == t){
					said |= 1 << i;
					k |= on << i;
				}
		}
		if(said == nrow - 1)
			l = (k, y) :: l;
	}
	n := len l;
	row := array[n] of int;
	yes := array[n] of int;
	for(; l != nil; l = tl l)
		(row[--n], yes[n]) = hd l;
	return (row, yes);
}

has(s: Set, k: int): int
{
	if(k < 64)
		return int ((s.lo >> k) & big 1);
	return int ((s.hi >> (k-64)) & big 1);
}

# every rule of up to four facts, the shortest there is of each that says
# something of its own
make()
{
	table = array[Hsize] of ref Rule;
	rules = array[1024] of ref Rule;
	for(k := 0; k < nrow; k++)
		if(k < 64)
			full.lo |= big 1 << k;
		else
			full.hi |= big 1 << (k-64);
	for(i := 0; i < len facts; i++){
		s := Set(big 0, big 0);
		for(k = 0; k < nrow; k++)
			if((k >> i) & 1)
				if(k < 64)
					s.lo |= big 1 << k;
				else
					s.hi |= big 1 << (k-64);
		add(s, 1, 0, facts[i]);
		add(Set(full.lo & ~s.lo, full.hi & ~s.hi), 1, 0, "!" + facts[i]);
	}
	one := nrules;
	join(0, one, 0, one, 2);
	two := nrules;
	join(one, two, 0, one, 3);
	three := nrules;
	join(two, three, 0, one, 4);
	join(one, two, one, two, 4);
}

join(a, b, c, d, size: int)
{
	for(i := a; i < b; i++)
		for(j := c; j < d; j++){
			x := rules[i];
			y := rules[j];
			if(a == c && j <= i)
				continue;
			p := x.says;
			q := y.says;
			add2(Set(p.lo & q.lo, p.hi & q.hi), size, '&', x, y);
			add2(Set(p.lo | q.lo, p.hi | q.hi), size, '|', x, y);
		}
}

hash(s: Set): int
{
	v := s.lo ^ (s.lo >> 29) ^ (s.hi * big 31) ^ (s.hi >> 17);
	v ^= v >> 13;
	return int (v & big (Hsize-1));
}

known(s: Set): int
{
	# always so, or never: no rule
	if(s.lo == big 0 && s.hi == big 0 || s.lo == full.lo && s.hi == full.hi)
		return 1;
	for(r := table[hash(s)]; r != nil; r = r.next)
		if(r.says.lo == s.lo && r.says.hi == s.hi)
			return 1;
	return 0;
}

add2(s: Set, size, op: int, x, y: ref Rule)
{
	if(!known(s))
		add(s, size, op, part(x, op) + sys->sprint(" %c ", op) + part(y, op));
}

part(r: ref Rule, op: int): string
{
	if(r.op == 0 || r.op == op)
		return r.text;
	return "(" + r.text + ")";
}

add(s: Set, size, op: int, text: string)
{
	if(known(s))
		return;
	if(nrules == len rules){
		a := array[2*nrules] of ref Rule;
		a[0:] = rules;
		rules = a;
	}
	h := hash(s);
	r := ref Rule(s, size, op, text, 0, table[h]);
	table[h] = r;
	rules[nrules++] = r;
}

# the combinations that divide the rules, the best first: each is the one
# after which most is known of which rule it is, those before it being answered
cases(out: ref Iobuf, fit: array of ref Rule, row: array of int, given: string, count: int)
{
	n := len fit;
	w := array[n] of real;
	sum := 0.0;
	for(i := 0; i < n; i++){
		w[i] = 1.0;
		for(j := 1; j < fit[i].size; j++)
			w[i] /= 4.0;
		sum += w[i];
	}
	done := array[nrow] of {* => 0};
	for(i = 0; i < len row; i++)
		done[row[i]] = 1;
	group := array[n] of {* => 0};	# rules that answer alike so far
	ngroup := 1;
	for(; count > 0; count--){
		best := -1;
		most := 1e-9;
		for(k := 0; k < nrow; k++){
			if(done[k])
				continue;
			yes := array[ngroup] of {* => 0.0};
			all := array[ngroup] of {* => 0.0};
			for(i = 0; i < n; i++){
				all[group[i]] += w[i];
				if(has(fit[i].says, k))
					yes[group[i]] += w[i];
			}
			h := 0.0;
			for(i = 0; i < ngroup; i++)
				h += part2(yes[i], all[i]) + part2(all[i]-yes[i], all[i]);
			if(h > most + 1e-9){
				most = h;
				best = k;
			}
		}
		if(best < 0)
			break;
		done[best] = 1;
		y := 0.0;
		into := array[2*ngroup] of {* => -1};
		m := 0;
		for(i = 0; i < n; i++){
			v := has(fit[i].says, best);
			if(v)
				y += w[i];
			g := 2*group[i] + v;
			if(into[g] < 0)
				into[g] = m++;
			group[i] = into[g];
		}
		ngroup = m;
		s := given;
		for(i = 0; i < len facts; i++){
			if(i > 0)
				s += " & ";
			if(((best >> i) & 1) == 0)
				s += "!";
			s += facts[i];
		}
		p := int (100.0*y/sum);
		out.puts(sys->sprint("%s\tyes: %d%%; no: %d%%\n", s, p, 100-p));
	}
}

part2(p, all: real): real
{
	if(p <= 1e-12 || all <= 0.0)
		return 0.0;
	return -p * math->log(p/all);
}
