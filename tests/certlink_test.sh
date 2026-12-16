#!/bin/sh
# tests/certlink_test.sh - tools/verify-certificate's link from an
# argument to the clauses it is decided on, past propositional logic:
# certificates made as phil/verdict makes them (prove -D, phil/sat -p,
# phil/drat)
# for a quantified argument (Socrates), an S5 one, a consistent S5 set
# and one in K; the checker grounds each statement itself, all and some
# over the individuals argument.cnf names and [] and <> over its worlds,
# and passes the quantified and S5 ones, saying over what; refuses
# individuals that leave out one the argument names, a clause no
# statement gives, fewer worlds than the clauses use, and S5's
# definitions cut so they no longer fix what they define; says plainly
# that K is not linked; with drat-trim on PATH, the proofs checked by
# it too.  Needs python3 and z3-solver.
here=$(cd "$(dirname "$0")/.." && pwd)
[ -n "$ROOT" ] && [ -f "$ROOT/mkconfig" ] || { echo 'tests/certlink_test.sh: set ROOT' >&2; exit 1; }
python3 -c 'import z3' 2>/dev/null || { echo 'SKIP: no z3 for python3'; exit 0; }
case $(uname -s) in Darwin) host=MacOSX;; *) host=$(uname -s);; esac
emu=$ROOT/emu/$host/o.emu
wwb=${WWB:-$(cd "$here/.." && pwd)/infernode-wwb}
[ -f "$here/dis/phil/sat.dis" ] || { echo 'FAIL: phil/sat not built (mk install)'; exit 1; }
tmp=$(mktemp -d)
trap '[ -n "$KEEP" ] || rm -rf "$tmp"' EXIT
fail=0
pass() { echo "PASS: $1"; }
bad() { echo "FAIL: $1"; fail=1; }
want() {	# file text what
	if grep -qF -- "$2" "$1"; then pass "$3"; else bad "$3"; sed 's/^/	/' "$1" | head -20; fi
}

# each certificate: argument.logic and premises; the rest made in InferNode
mk() {	# name logic-lines
	d=$tmp/$1; mkdir -p "$d"; printf '%b' "$2" > "$d/argument.logic"
	awk -F'\t' '$1 ~ /^(P|A)[0-9]/ {print $1 "\t-\t" $3} $1 == "C" {print "C\tdenies it\t" $3}' "$d/argument.logic" > "$d/premises"
}
mk socrates 'atom\tman(x)\tx is a man\natom\tmortal(x)\tx is mortal\nP1\t-\tall x: man(x) -> mortal(x)\nP2\t-\tman(socrates)\nC\t-\tmortal(socrates)\n'
mk s5 'logic\ts5\natom\tp\tp\natom\tq\tq\nP1\t-\t[](p -> q)\nP2\t-\t[]p\nC\t-\t[]q\n'
mk s5set 'logic\ts5\natom\tp\tp\natom\tq\tq\nP1\t-\t<>p\nP2\t-\t<>!p\nP3\t-\t[](p | q)\n'
touch "$tmp/s5set/consistent"
mk k 'logic\tk\natom\tp\tp\natom\tq\tq\nP1\t-\t[](p -> q)\nP2\t-\t[]p\nC\t-\t[]q\n'
cat > "$tmp/run" <<'E'
load std
run $1/philns $1 $2
cd $3
for d in socrates s5 s5set k {
	phil/prove -D $d/argument.logic > $d/argument.cnf
	phil/prove -t $d/argument.logic > $d/argument.p >[2] /dev/null
	phil/sat -p $d/argument.drat $d/argument.cnf > $d/sat
	if {grep -s UNSAT $d/sat} {phil/drat $d/argument.cnf $d/argument.drat > $d/drat} {rm -f $d/argument.drat}
}
echo halt > /dev/sysctl
E
"$emu" -c1 -r"$ROOT" sh "#U*$tmp/run" "#U*$here" "#U*$wwb" "#U*$tmp" > "$tmp/emu" 2>&1
want "$tmp/socrates/argument.cnf" 'c domain socrates' 'prove -D names the individuals a quantified argument is grounded over'
want "$tmp/s5/argument.cnf" 'c worlds 4' 'prove -D names the worlds of an S5 argument'
v() { python3 -I "$here/tools/verify-certificate" "$tmp/$1" > "$tmp/$1.out" 2>&1; }
v socrates; v s5; v s5set; v k
want "$tmp/socrates.out" 'decided by Z3: valid' 'the quantified argument read with its body running to the end, and valid'
want "$tmp/socrates.out" 'argument.cnf says what argument.logic says (all and some over socrates)' 'the quantified argument'"'"'s clauses linked, grounded over its individual'
want "$tmp/s5.out" 'argument.cnf says what argument.logic says (over 4 worlds, enough for S5 (3 modal operators))' 'the S5 argument'"'"'s clauses linked over its worlds, enough for S5'
want "$tmp/s5set.out" 'makes every premise of argument.logic, grounded here, true' 'sat'"'"'s model of a consistent S5 set a model of its claims'
want "$tmp/k.out" 'in k prove makes worlds as the formulas ask for them' 'K said not to be linked'
for x in socrates s5 s5set; do grep -q '^FAIL' "$tmp/$x.out" && bad "$x: $(grep '^FAIL' "$tmp/$x.out" | head -2)"; done
if command -v drat-trim >/dev/null; then
	ok=1
	for x in socrates s5 k; do
		drat-trim "$tmp/$x/argument.cnf" "$tmp/$x/argument.drat" | grep -q 's VERIFIED' || { echo "drat-trim refuses $x's proof"; ok=0; }
	done
	[ $ok = 1 ] && pass 'drat-trim verifies the certificates'"'"' proofs too' || bad 'drat-trim'
else
	echo 'SKIP: no drat-trim on PATH for a second check of the proofs'
fi
# tampering
cp -r "$tmp/socrates" "$tmp/t1"; sed -i.o 's/^c domain socrates$/c domain another/' "$tmp/t1/argument.cnf"; v t1
want "$tmp/t1.out" "individuals leave out socrates" 'individuals leaving out one the argument names refused'
cp -r "$tmp/socrates" "$tmp/t2"
python3 - "$tmp/t2/argument.cnf" <<'PY'
import sys, re
p = sys.argv[1]; s = open(p).read()
n = len(re.findall(r"(?m)^-?\d.* 0$", s))
s = re.sub(r"(?m)^p cnf (\d+) \d+$", lambda m: "p cnf %s %d" % (m.group(1), n + 1), s)
open(p, "w").write(s.rstrip("\n") + "\n-1 0\n")
PY
v t2
want "$tmp/t2.out" 'a case of it does not extend to its clauses' 'a clause no statement gives refused, in a quantified argument'
cp -r "$tmp/s5" "$tmp/t3"; sed -i.o 's/^c worlds 4$/c worlds 2/' "$tmp/t3/argument.cnf"; v t3
grep -q 'argument.cnf says what argument.logic says' "$tmp/t3.out" && ! grep -q '^PASS.*argument.cnf says what' "$tmp/t3.out" && pass 'fewer worlds than the clauses use refused' || { bad 'fewer worlds'; cat "$tmp/t3.out"; }
cp -r "$tmp/s5" "$tmp/t4"
python3 - "$tmp/t4/argument.cnf" <<'PY'
import sys, re
p = sys.argv[1]; lines = open(p).read().split("\n")
# the modal group's last clause of its first definition (x <-> ...) cut
i = lines.index("c from modal")
j = i + 1
while not lines[j].startswith("-"): j += 1
del lines[i + 3]
n = len([l for l in lines if re.match(r"^-?\d.* 0$", l)])
lines = [re.sub(r"^p cnf (\d+) \d+$", lambda m: "p cnf %s %d" % (m.group(1), n), l) for l in lines]
open(p, "w").write("\n".join(lines))
PY
v t4
if grep -q '^PASS.*argument.cnf says what' "$tmp/t4.out"; then bad 'S5 definitions cut still linked'; cat "$tmp/t4.out"; else pass 'S5 definitions cut so they no longer fix what they define refused'; fi
[ $fail = 0 ] || { echo '--- emulator'; tail -5 "$tmp/emu"; }
exit $fail
