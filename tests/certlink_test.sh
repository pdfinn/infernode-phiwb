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
# arguments in K, KT and KD linked over the worlds prove makes, the
# bindings built by the checker from the worlds' shape and its own
# reading, and a consistent KD set's model read from sat's assignment;
# refuses a KD proof given as K's (valid in KD, not in K), witnesses
# sharing a world, an atom missing, a world under one made after it, an
# entry naming no operator and a binding's clause changed; with
# drat-trim on PATH, the proofs checked by it too.  Needs python3 and
# z3-solver.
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
mk kw 'logic\tk\natom\tp\tp\natom\tq\tq\natom\tr\tr\nP1\t-\t[](p -> q) & (r <-> <>p)\nP2\t-\t<>p | !r\nP3\t-\tr\nC\t-\t<>(q & p)\n'
mk kt 'logic\tkt\natom\tp\tp\natom\tq\tq\nP1\t-\t[](p -> q)\nP2\t-\t[][]p\nC\t-\tq & <>p\n'
mk kd 'logic\tkd\natom\tp\tp\natom\tq\tq\nP1\t-\tought (p -> q)\nP2\t-\tought p\nC\t-\tpermitted q\n'
mk kdset 'logic\tkd\natom\tp\tp\natom\tq\tq\nP1\t-\tought (p | q)\nP2\t-\tpermitted !p\nP3\t-\tpermitted !q\n'
touch "$tmp/kdset/consistent"
mk kd2 'logic\tkd\natom\tp\tp\nP1\t-\tought p\nC\t-\tpermitted p\n'
cat > "$tmp/run" <<'E'
load std
run $1/philns $1 $2
cd $3
for d in socrates s5 s5set k kw kt kd kdset kd2 {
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
v socrates; v s5; v s5set; v k; v kw; v kt; v kd; v kdset
want "$tmp/socrates.out" 'decided by Z3: valid' 'the quantified argument read with its body running to the end, and valid'
want "$tmp/socrates.out" 'argument.cnf says what argument.logic says (all and some over socrates)' 'the quantified argument'"'"'s clauses linked, grounded over its individual'
want "$tmp/s5.out" 'argument.cnf says what argument.logic says (over 4 worlds, enough for S5 (3 modal operators))' 'the S5 argument'"'"'s clauses linked over its worlds, enough for S5'
want "$tmp/s5set.out" 'makes every premise of argument.logic, grounded here, true' 'sat'"'"'s model of a consistent S5 set a model of its claims'
want "$tmp/k.out" 'argument.cnf says what argument.logic says (in K, over 4 worlds' 'a K argument'"'"'s clauses linked over the worlds prove made, the bindings built here'
want "$tmp/kw.out" 'argument.cnf says what argument.logic says (in K,' 'a K argument with witnesses, a possibility inside iff, linked'
want "$tmp/kt.out" 'argument.cnf says what argument.logic says (in KT,' 'a KT argument linked, each world seeing itself'
want "$tmp/kd.out" 'argument.cnf says what argument.logic says (in KD,' 'a KD argument linked, ought and permitted read here'
want "$tmp/kd.out" 'decided by Z3: valid' 'the KD argument decided valid by the standard translation'
want "$tmp/kdset.out" 'read as a KD model of' 'sat'"'"'s assignment of a consistent KD set read as a model and its premises evaluated true'
for x in socrates s5 s5set k kw kt kd kdset; do grep -q '^FAIL' "$tmp/$x.out" && bad "$x: $(grep '^FAIL' "$tmp/$x.out" | head -2)"; done
if command -v drat-trim >/dev/null; then
	ok=1
	for x in socrates s5 k kw kt kd; do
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
# K, KT, KD tampered
nolink() {	# name what text
	if grep -q '^PASS.*argument.cnf says what' "$tmp/$1.out"; then bad "$2 still linked"; cat "$tmp/$1.out"; else want "$tmp/$1.out" "$3" "$2 refused"; fi
}
# a KD proof given as K's: ought p, so permitted p, holds in KD, not K
cp -r "$tmp/kd2" "$tmp/t5"
sed -i.o 's/^logic	kd$/logic	k/; s/ought /[]/; s/permitted /<>/' "$tmp/t5/argument.logic"
sed -i.o 's/ought /[]/; s/permitted /<>/' "$tmp/t5/premises"
sed -i.o 's/^c logic kd:/c logic k:/' "$tmp/t5/argument.cnf"; v t5
want "$tmp/t5.out" 'decided by Z3: invalid' 'a KD argument given as K decided invalid in K'
nolink t5 'a KD proof given as a K argument'"'"'s' 'modal: a case of it does not extend to its clauses'
# two witnesses given one world
cp -r "$tmp/kw" "$tmp/t6"
python3 - "$tmp/t6/argument.cnf" <<'PY'
import sys, re
p = sys.argv[1]; L = open(p).read().split("\n")
w = [i for i, l in enumerate(L) if re.match(r"^c entry \S+ \d+ \S+ \S+ \S+ \d+$", l)]
k = L[w[0]].split()[-1]
L[w[1]] = " ".join(L[w[1]].split()[:-1] + [k])
open(p, "w").write("\n".join(L))
PY
v t6; nolink t6 'two witnesses given one world' 'have one world'
# an atom's entry left out
cp -r "$tmp/kw" "$tmp/t7"; sed -i.o '0,/^c entry /{/^c entry /d}' "$tmp/t7/argument.cnf"; v t7
nolink t7 'an entry left out' 'has no atom'
# a world put under one made after it
cp -r "$tmp/kw" "$tmp/t8"; sed -i.o '0,/^c world [0-9]* 0$/s/^c world \([0-9]*\) 0$/c world \1 99/' "$tmp/t8/argument.cnf"; v t8
nolink t8 'a world under one made after it' 'not one made before it'
# an entry naming an atom, not an operator
cp -r "$tmp/kw" "$tmp/t9"; sed -i.o '0,/^c entry /s/^\(c entry [^ ]* [0-9]* [-+] [^ ]*\) [^ ]* /\1 ll /' "$tmp/t9/argument.cnf"; v t9
nolink t9 'an entry naming no operator' 'names no possibility or necessity'
# a binding's clause changed: a literal of the modal group flipped
cp -r "$tmp/kw" "$tmp/t10"
python3 - "$tmp/t10/argument.cnf" <<'PY'
import sys
p = sys.argv[1]; L = open(p).read().split("\n")
i = L.index("c from modal")
j = i + 1
while len(L[j].split()) < 3: j += 1
t = L[j].split(); t[0] = str(-int(t[0])); L[j] = " ".join(t)
open(p, "w").write("\n".join(L))
PY
v t10; nolink t10 'a binding'"'"'s clause changed' 'does not extend to its clauses'
[ $fail = 0 ] || { echo '--- emulator'; tail -5 "$tmp/emu"; }
exit $fail
