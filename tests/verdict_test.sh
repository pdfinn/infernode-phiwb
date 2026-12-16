#!/bin/sh
# tests/verdict_test.sh - phil/verdict and tools/verify-certificate, from
# the host through ./phil: two coherent positions in the story are
# undecided, and the verdict names the claims they differ on; a position
# holding all three theses is refuted from claims the other side also
# keeps (verdict/common), its certificate written; the certificate
# checked outside InferNode (argument.logic read and decided by Z3 apart
# from phil/prove, the TPTP decided too, the premises matched, the
# quoted sentence found in the source at its characters); and a
# certificate tampered with (a premise changed, the source changed)
# refused; the side no refutation reaches stands, its certificate a
# model of its claims that the checker finds and checks, and refused
# once a claim contradicting them is added; the clauses the argument is
# decided on (prove -D), sat's answer, its DRAT proof checked by drat and
# again by the checker, and the clauses linked to the argument by Z3 (a
# proof cut short refused; clauses saying more than the argument
# refused, though a proof refutes them); a case that settles what the
# two sides, each with the story, settle oppositely refutes neither, and
# phil/cases does not count it either; in S5 the same, the certificates
# read in the claims' logic.  Needs python3 and z3-solver for the
# checker's half.
here=$(cd "$(dirname "$0")/.." && pwd)
[ -n "$ROOT" ] && [ -f "$ROOT/mkconfig" ] || { echo 'tests/verdict_test.sh: set ROOT' >&2; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -r "$here/tests/data/inquiry/verdict" "$tmp/v"
cd "$tmp"
fail=0
want() {	# file text what
	if grep -qF -- "$2" "$1"; then echo "PASS: $3"; else echo "FAIL: $3"; sed 's/^/	/' "$1" | head -20; fail=1; fi
}
"$here/phil" verdict v pap frankfurt > undecided 2>&1
want undecided 'verdict/undecided' 'two coherent positions are undecided'
want undecided 'they differ on P1 (pap only) and A1 (frankfurt only): the dispute is there' 'the verdict says where the dispute lies'
"$here/phil" verdict v naive frankfurt > decided 2>&1
want decided 'verdict/common: naive refuted' 'a position holding all three theses is refuted from what the other side keeps too'
want decided 'verdict/decided: naive is refuted and frankfurt is not' 'the verdict'
want decided 'verdict/stands: frankfurt: its claims can all be true together in the story' 'the side no refutation reaches stands, with a certificate'
cp -r "$here/tests/data/inquiry/universals" u
"$here/phil" verdict u realist nominalist > begs 2>&1
want begs 'verdict/begs: case brute settles !universal, which nominalist holds as a thesis and realist denies with the story' 'a case that assumes one side'"'"'s answer to the question in dispute is not counted against the other'
want begs 'verdict/undecided: realist nominalist' 'with that case set aside, realist and nominalist are undecided'
if grep -q 'verdict/case: realist refuted' begs; then echo 'FAIL: the begging case refuted the realist'; fail=1; else echo 'PASS: the begging case refutes no one'; fi
# Frankfurt's case settles that the agent is responsible, which pap and
# frankfurt, with the story, answer differently; but neither holds it
# whatever the situation: it is a test, not a thesis
cp -r v f; mkdir -p f/cases/lena; rm -rf f/verdict
printf 'own\t1\nguard\t1\nacted\t0\nresp\t1\ncould\t0\n' > f/cases/lena/logic
printf 'Lena decides on her own; a device would have made her act had she wavered; it did nothing. She is responsible.\n' > f/cases/lena/text
printf 'possible\t1\thand\ttester\tFrankfurt\n' > f/cases/lena/verdicts
"$here/phil" verdict f pap frankfurt > frank 2>&1
want frank 'verdict/case: pap refuted: in case lena' 'a case settling what neither side holds whatever the situation still refutes'
if grep -q 'verdict/begs' frank; then echo 'FAIL: Frankfurt'"'"'s case taken for begging'; fail=1; else echo 'PASS: Frankfurt'"'"'s case is not taken for begging'; fi
# properties as things: instantiates(x, f), quantifiers over the
# individuals named, properties among them.  Abelard against William of
# Champeaux's material-essence realism: one thing wholly in Socrates in
# Rome and Plato in Athens is in two places, which both sides deny; the
# realist refuted from what both keep, the certificate's clauses linked
# grounded over the five individuals.  And realist against nominalist,
# reified: a case with no universal man is the nominalist's thesis.
cp -r "$here/tests/data/inquiry/abelard" ab
"$here/phil" verdict ab material-realist nominalist > abelard 2>&1
want abelard 'verdict/common: material-realist refuted' 'Abelard: material-essence realism refuted from claims both sides keep'
want abelard 'verdict/decided: material-realist is refuted and nominalist is not' 'Abelard: the verdict'
if python3 -c 'import z3' 2>/dev/null; then
	python3 "$here/tools/verify-certificate" ab/verdict > abverify 2>&1 || { echo 'FAIL: Abelard'"'"'s certificates do not verify'; cat abverify; fail=1; }
	want abverify 'argument.cnf says what argument.logic says (all and some over socrates, plato, man, rome, athens)' 'Abelard'"'"'s certificate linked to its clauses over its individuals, properties among them'
fi
cp -r "$here/tests/data/inquiry/reified" re
"$here/phil" verdict re realist nominalist > reified 2>&1
want reified 'verdict/begs: case brute settles !universal(man), which nominalist holds as a thesis' 'reified: a case with no universal man is the nominalist'"'"'s thesis put as a situation'
want reified 'verdict/undecided: realist nominalist' 'reified: realist and nominalist undecided'
# the same rule while the work goes on: phil/cases does not count the
# begging case against the realist, and says why
"$here/phil" cases re > recases 2>&1
want recases 'cases/begs: case brute settles !universal(man), which nominalist holds as a thesis and realist (the realist) denies with the story' 'reified: phil/cases sets the begging case aside, saying why'
want recases 'cases/begged: P2 (S2): fails in case brute: it settles !universal(man), nominalist'"'"'s thesis' 'reified: the claim'"'"'s own failure marked as begging too, not counted'
"$here/phil" ledger re > reledger 2>&1
want reledger 'fails, only by begging the question (not counted), case brute' 'reified: the ledger sets the begging case apart from the claim'"'"'s failures'
if grep -q 'cases/position-fails: realist' recases; then echo 'FAIL: the begging case counted against the realist'; fail=1; else echo 'PASS: the begging case not counted against the realist'; fi
# prove -Q: the begging test's questions of entailment, all in one run
printf 'a\tP2\tinst(socrates, man) & inst(plato, man) -> universal(man)\nb\tP3\t!universal(man)\nc\tP2\tuniversal(man)\nd\tP1 P2 P3\tuniversal(man)\ne\tP1 P2\tuniversal(man)\n' > qs
"$here/phil" prove -Q qs re/claims.logic > qans 2>&1
for x in 'entails/yes a' 'entails/yes b' 'entails/no c' 'entails/inconsistent d' 'entails/yes e'; do
	want qans "$x" "prove -Q: $x"
done
# in S5: the claims' logic line goes with every argument put to prove,
# so begging is found there and the certificates read in S5 (they were
# written without it, and the theist's could not be read)
cp -r "$here/tests/data/inquiry/modalbeg" mb
"$here/phil" verdict mb theist atheist > modalbeg 2>&1
want modalbeg 'verdict/begs: case god settles w & ![]g, which atheist holds as a thesis and theist denies' 'S5: a case that is the atheist'"'"'s thesis put as a situation begs'
want modalbeg 'verdict/stands: theist' 'S5: the theist'"'"'s claims stand, their certificate made'
want mb/verdict/theist-atheist/1/argument.logic 'logic	s5' 'S5: the certificate carries the claims'"'"' logic line'
if command -v python3 >/dev/null && python3 -c 'import z3' 2>/dev/null; then
	python3 "$here/tools/verify-certificate" mb/verdict > mbverify 2>&1
	want mbverify '2 certificate(s): all pass' 'S5: both sides'"'"' certificates checked outside InferNode, one with no modal operator'
fi
# a live run's Abelard case: man, a natural kind, wholly in Socrates and
# wholly in Plato.  The realist's own claims give each part; the
# nominalist denies them only together, so the parts are taken together
# and the case begs the question against the nominalist
cp -r "$here/tests/data/inquiry/wholly" wh
"$here/phil" cases wh > whcases 2>&1
want whcases 'cases/begs: case abel settles (natural(man)) & (kindof(man)) & (wholly(man, socrates)) & (wholly(man, plato)), which realist holds as a thesis and nominalist (the nominalist) denies' 'wholly: a case whose parts the realist'"'"'s claims give, denied only together, begs'
# a side changed after it was first named: the agenda records the sides
# the first time two named positions are in dispute, and says when one
# is no longer what it was, or no longer named
"$here/phil" agenda wh > whagenda 2>&1
want wh/sides 'side	realist	' 'the sides recorded the first time they are in dispute'
want whagenda 'agenda/changed 0' 'the sides as first named: nothing changed'
sed -i.o 's/^position	realist	P1 P3 P9 A1 A2 A3/position	realist	P1 P3 P9 A1 A3/' wh/positions
"$here/phil" agenda wh > whagenda2 2>&1
want whagenda2 "realist's claims are not those it had when first named (dropped natural(man))" 'a side narrowed in place: agenda/changed names what it dropped'
sed -i.o 's/^position	nominalist/position	nomi/' wh/positions
"$here/phil" agenda wh > whagenda3 2>&1
want whagenda3 'the side nominalist, as first named, is no longer named in positions' 'a side renamed: agenda/changed'
# the sides replaced by one position that reconciles them, as a live
# run did: no dispute is left to judge, and the agenda says so
"$here/phil" agenda re > debate 2>&1
want debate 'agenda/nodebate 0' 'realist and nominalist named: the dispute is there'
cp -r re one; printf 'position\tscoped\tP1\tthe agent: each thesis narrowed until all agree\n' > one/positions
"$here/phil" agenda one > nodebate 2>&1
want nodebate 'agenda/nodebate: value 2' 'the sides replaced by one reconciling position: agenda/nodebate'
c=v/verdict/naive-frankfurt/1
want $c/check 'argue/valid 1' 'phil/prove finds the certificate'"'"'s argument valid'
want $c/proof 'every branch closes' 'the certificate holds a closed tableau'
want $c/premises 'A person is morally responsible for what they have done only if they could have done otherwise.' 'the premises quote the sentence the denied claim came from'
if ! python3 -c 'import z3' 2>/dev/null; then
	echo 'SKIP: no z3 for python3: the independent check (pip install z3-solver)'
	exit $fail
fi
python3 "$here/tools/verify-certificate" v/verdict > verify 2>&1 || { echo 'FAIL: the certificate does not verify'; cat verify; fail=1; }
want verify 'all pass' 'the certificate verifies outside InferNode'
want verify 'read here, decided by Z3: valid' 'the argument read apart from phil/prove and decided by Z3'
want verify 'have a model, every premise true in it' 'the standing side'"'"'s model found and checked outside InferNode'
cp -r v/verdict/naive-frankfurt/2 bad3; printf 'P9\t-\t!resp\n' >> bad3/argument.logic; printf 'P9\t-\t!resp\n' >> bad3/premises
cp -r $c bad1; sed -i.o 's/!acted$/acted/' bad1/argument.logic
cp -r $c bad2; sed -i.o 's/morally responsible/legally responsible/' bad2/source
for b in bad1 bad2 bad3; do
	if python3 "$here/tools/verify-certificate" $b > $b.out 2>&1; then echo "FAIL: $b verified"; fail=1; else echo "PASS: $b refused"; fi
done
want bad1.out 'decided by Z3: invalid' 'a changed premise makes the argument invalid, and is caught'
want bad2.out 'FAIL: bad2: C'"'"'s sentence S1' 'a changed source no longer has the quoted sentence'
want bad3.out 'no model' 'a standing side given a claim that contradicts it has no model, and is caught'
# the clauses: a proof cut short, and clauses that say more than the
# argument (own false: a clause no premise gives), which a proof refutes
# all the same and only the link to argument.logic catches
want $c/drat 's VERIFIED' 'drat verifies sat'"'"'s proof of the certificate'"'"'s clauses'
want verify 'argument.drat, checked here step by step' 'the DRAT proof checked again outside InferNode'
want verify 'argument.cnf says what argument.logic says' 'the clauses linked to the argument outside InferNode'
want verify 'makes every premise of argument.logic, grounded here, true' 'the standing side'"'"'s model from sat is a model of its claims'
# (clauses a proof must work for, x or not x either way: unit
# propagation alone finds no conflict, and a proof cut to nothing has
# no step to make one)
cp -r $c bad4; printf 'p cnf 2 4\n1 2 0\n-1 2 0\n1 -2 0\n-1 -2 0\n' > bad4/argument.cnf; : > bad4/argument.drat
cp -r $c bad5; sed -i.o 's/^p cnf \([0-9]*\) \([0-9]*\)$/p cnf \1 X\2/' bad5/argument.cnf
n=$(grep -c ' 0$' bad5/argument.cnf); sed -i.o "s/^p cnf \([0-9]*\) X.*/p cnf \1 $((n+1))/" bad5/argument.cnf; printf -- '-3 0\n' >> bad5/argument.cnf
for b in bad4 bad5; do
	if python3 "$here/tools/verify-certificate" $b > $b.out 2>&1; then echo "FAIL: $b verified"; fail=1; else echo "PASS: $b refused"; fi
done
want bad4.out 'the proof does not reach the empty clause' 'a proof cut short is refused'
want bad5.out 'a case of it does not extend to its clauses (Z3: sat)' 'clauses saying more than the argument are refused, though a proof refutes them'
exit $fail
