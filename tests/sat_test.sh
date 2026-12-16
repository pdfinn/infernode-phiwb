#!/bin/sh
# tests/sat_test.sh - phil/sat, its module and phil/drat (phil-sat(1)):
# 68 problems whose answers tests/sat/gen.py works out by trying every
# assignment (random 3-SAT near the threshold, pigeons into holes, an
# empty clause, a tautology, a clause over three lines), each answered
# by phil/sat under -c0 and -c1; every assignment satisfies its clauses
# (evaluated by check.py), every unsatisfiable answer's DRAT proof is
# verified by phil/drat, which shares no code with the solver;
# hand-made proofs: a RUP step, a RAT step on a fresh variable, a
# deletion that leaves a later step unproved, a step neither RUP nor RAT
# (refused, its line named), a proof whose last step leaves a conflict
# by unit propagation and no empty clause written (verified, as
# drat-trim takes it), proofs that stop short of one (refused), an empty
# clause for clauses that can be true; malformed input refused with its
# line.  With drat-trim on PATH, phil/sat's proofs are checked by it
# too, and its verdict on each hand-made proof must be phil/drat's.
here=$(cd "$(dirname "$0")/.." && pwd)
[ -n "$ROOT" ] && [ -f "$ROOT/mkconfig" ] || { echo 'tests/sat_test.sh: set ROOT' >&2; exit 1; }
command -v python3 >/dev/null || { echo 'SKIP: no python3'; exit 0; }
case $(uname -s) in Darwin) host=MacOSX;; *) host=$(uname -s);; esac
emu=$ROOT/emu/$host/o.emu
wwb=${WWB:-$(cd "$here/.." && pwd)/infernode-wwb}
[ -f "$here/dis/phil/sat.dis" ] && [ -f "$here/dis/phil/drat.dis" ] || { echo 'FAIL: phil/sat not built (mk install)'; exit 1; }
dir=$(mktemp -d)
trap '[ -n "$KEEP" ] || rm -rf "$dir"' EXIT
python3 -I "$here/tests/sat/gen.py" "$dir" || exit 1
printf 'p cnf 2 1\n1 3 0\n' > "$dir/bad1.cnf"
printf '1 2 0\n' > "$dir/bad2.cnf"
fail=0
for mode in -c0 -c1; do
	cat > "$dir/run" <<E
load std
run \$1/philns \$1 \$2
cd \$3
for f in \`{cat expected} {
	if {ftest -f \$f.cnf} {
		phil/sat -p \$f.drat \$f.cnf > \$f.out$mode
		if {grep -s UNSAT \$f.out$mode} {phil/drat \$f.cnf \$f.drat > \$f.chk$mode >[2=1]}
	}
}
for f in \`{sed 's/ .*//' proofs} {
	phil/drat \$f.cnf \$f.drat > \$f.hchk$mode >[2] \$f.herr$mode
}
phil/sat bad1.cnf > /dev/null >[2] bad1.err$mode
phil/sat bad2.cnf > /dev/null >[2] bad2.err$mode
echo halt > /dev/sysctl
E
	"$emu" $mode -r"$ROOT" sh "#U*$dir/run" "#U*$here" "#U*$wwb" "#U*$dir" > "$dir/emu$mode" 2>&1
	python3 -I "$here/tests/sat/check.py" "$dir" "$mode" || fail=1
	if grep -q 'line 2: variable 3 past the header' "$dir/bad1.err$mode" && grep -q 'line 1: a clause before the header' "$dir/bad2.err$mode"; then
		echo "PASS: sat $mode: malformed input refused with its line"
	else
		echo "FAIL: sat $mode: malformed input"; cat "$dir/bad1.err$mode" "$dir/bad2.err$mode"; fail=1
	fi
done
if command -v drat-trim >/dev/null; then
	ok=1
	while read n want; do
		r=$(drat-trim "$dir/$n.cnf" "$dir/$n.drat" 2>&1 | grep -o 's VERIFIED\|s NOT VERIFIED' | head -1)
		case "$want:$r" in verified:"s VERIFIED"|refused:"s NOT VERIFIED") ;; *) echo "drat-trim: $n $r, drat $want"; ok=0;; esac
	done < "$dir/proofs"
	for f in "$dir"/*.drat; do
		b=${f%.drat}; case $b in */h_*) continue;; esac
		grep -q UNSAT "$b.out-c1" 2>/dev/null || continue
		drat-trim "$b.cnf" "$f" | grep -q 's VERIFIED' || { echo "drat-trim refuses $f"; ok=0; }
	done
	[ $ok = 1 ] && echo "PASS: sat: drat-trim verifies phil/sat's proofs too, and agrees with phil/drat on every hand-made proof" || { echo "FAIL: sat: drat-trim"; fail=1; }
else
	echo "SKIP: sat: no drat-trim on PATH for a second checker"
fi
exit $fail
