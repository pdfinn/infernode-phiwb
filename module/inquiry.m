#
# inquiry - a problem worked on: its claims, its cases, who holds what,
# as files in one directory, and what prove decides of them.
#
#	dir/claims.logic	the claims, as prove reads a family (-p): atom
#				lines, P and A lines, rivals
#	dir/claims.md		the problem as stated, if its claims cite sentences
#	dir/cases/ID/text	a case, in English
#	dir/cases/ID/logic	the case as prove -k reads it: what is true and
#				false in it
#	dir/cases/story/	the problem's own scenario, a case: given as
#				possible, and held fixed for the positions
#	dir/cases/ID/verdicts	who says the case is possible, a line each:
#				possible 1|0 hand|model who [why]
#	dir/positions		named positions: position name claims... holder
#
# Nothing here decides anything: prove does, and this runs it and reads
# what it says.  phil/cases, phil/ledger and phil/agenda are built on it.
#
Inquiry: module
{
	PATH:	con "/dis/phil/lib/inquiry.dis";

	# the case that is the problem's own scenario: possible because the
	# problem says so, and held fixed when the positions are worked out
	STORY:	con "story";

	Claim: adt {
		name:	string;	# P1, A2
		line:	int;	# in claims.logic
		text:	string;	# its formula, as written
	};

	# whether a case is possible, as its verdicts have it
	Yes, No, Unjudged, Disputed: con iota;
	Case: adt {
		id:	string;
		dir:	string;
		possible:	int;
		by:	string;	# "hand" when a person's lines decide, else "model"
		line:	int;	# the verdicts line that decides, or 0
		read:	int;	# a reader (phil/judge) has judged it, apart from its author,
				# since its text and logic last changed
	};

	Position: adt {
		name:	string;
		claims:	list of string;
		holder:	string;
		file:	string;
		line:	int;	# in positions; 0 for one prove -p found
	};

	# a claim in a case
	Holds, Fails, Open, Vacuous: con iota;	# Vacuous: true only as its condition is false
	Verdict: adt {
		claim:	string;
		v:	int;
	};

	# everything the commands read, decided once: every case with a
	# logic file decided (counted or not: counted is the caller's
	# question), the family's sets and coherent positions, the named
	# positions, and each problem found as a finding line
	Analysis: adt {
		dir:	string;
		claims:	list of ref Claim;
		cases:	list of (ref Case, list of ref Verdict);
		impossible:	list of list of string;
		coherent:	list of ref Position;
		named:	list of ref Position;
		problems:	list of string;
		proven:	list of (string, list of string);	# a case's id and prove's lines
	};
	analyse:	fn(dir: string): (ref Analysis, string);
	counted:	fn(c: ref Case): int;	# possible, by a person or a model
	fails:	fn(a: ref Analysis, p: ref Position, c: ref Case): list of string;	# its claims a case refutes
	# a case begs the question against x when it settles f, which a
	# rival's theses alone give and x's claims with the story deny: it
	# assumes the rival's answer, and x need not accept it.  fails does
	# not count a case that begs against p; begging says which and why
	# (f and the rival), nil where the case fails none of p's claims or
	# begs nothing
	begs:	fn(a: ref Analysis, x, y: ref Position, c: ref Case): string;
	begging:	fn(a: ref Analysis, p: ref Position, c: ref Case): (string, string);
	# the same for a claim: a case it fails begs the question when every
	# position that holds the claim and fails the case (coherent or
	# named, one at least) fails it only by begging; what it settles and
	# whose thesis that is, or nil
	claimbegs:	fn(a: ref Analysis, claim: string, c: ref Case): (string, string);
	# whether the claims named, with the story if story, prove f
	entails:	fn(a: ref Analysis, claims: list of string, story: int, f: string): int;
	situation:	fn(file: string): list of (int, string);	# a case's or the story's formulas, with their lines
	# what a case's logic sets, atom by atom: a claim and its value, and
	# a holds line of atoms and their denials joined by and (any other
	# formula sets nothing here); each with its line, an atom with
	# places written without blanks (in(socrates,rome))
	settles:	fn(file: string): list of (int, string, int);
	squeeze:	fn(s: string): string;	# blanks taken out
	# a claim with no condition, choice, generality or mode: one about
	# how things actually are, which a merely possible case, false in
	# it, does not refute
	categorical:	fn(text: string): int;

	init:	fn(): string;

	claimsfile:	fn(dir: string): string;
	storyfile:	fn(dir: string): string;
	document:	fn(dir: string): string;	# nil if there is none
	claims:	fn(dir: string): (list of ref Claim, string);
	atoms:	fn(dir: string): list of (string, int);	# declared atoms, with their lines
	mentions:	fn(c: ref Claim, atom: string): int;
	splits:	fn(dir: string): list of string;	# atoms dir/splits says were weighed
	cases:	fn(dir: string): list of ref Case;
	positions:	fn(dir: string): (list of ref Position, list of string);

	# prove -p: the smallest sets that cannot all be true, and each
	# coherent position as the claims it keeps
	family:	fn(dir: string): (list of list of string, list of ref Position, string);

	# prove -k: each claim in a case; and prove's own lines, to pass on
	decide:	fn(dir: string, c: ref Case): (list of ref Verdict, list of string, string);

	verdict:	fn(l: list of ref Verdict, claim: string): int;	# -1 if none

	# a command of the workbench, run with its standard output read
	run:	fn(cmd: string, args: list of string): (list of string, string);

	member:	fn(s: string, l: list of string): int;
	join:	fn(l: list of string, sep: string): string;
	writefile:	fn(path: string, lines: list of string): string;
};
