#!/bin/sh
# tests/entails_z3_test.sh [seed] - phil/entails against Z3, on random
# theories of all and some: what it says is entailed, not entailed or
# contradictory must be what Z3 says; undecided is no mistake, but
# is counted, and more than one in twenty is a failure.  Needs python3 with z3
# (pip install z3-solver); ROOT as for tests/run.sh.
here=$(cd "$(dirname "$0")/.." && pwd)
if [ -z "$ROOT" ] || [ ! -f "$ROOT/mkconfig" ]; then
	echo 'tests/entails_z3_test.sh: set ROOT to your InferNode tree' >&2
	exit 1
fi
if ! python3 -c 'import z3' 2>/dev/null; then
	echo 'tests/entails_z3_test.sh: SKIP: no z3 for python3 (pip install z3-solver)'
	exit 0
fi
case $(uname -s) in
Darwin)	host=MacOSX;;
*)	host=$(uname -s);;
esac
emu=$ROOT/emu/$host/o.emu
wwb=${WWB:-$(cd "$here/.." && pwd)/infernode-wwb}
if [ ! -f "$wwb/dis/wwb/lib/prose.dis" ]; then
	echo "$0: no built Writer's Workbench at $wwb: set WWB" >&2
	exit 1
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
seed=${1:-1}
# two kinds, each in an emulator with a /tmp of its own
for s in $seed $((seed+20)); do
	(
	d=$tmp/$s
	mkdir -p "$d/tmp"
	python3 "$here/tests/entails_z3.py" $s 60 "$d"
	timeout 300 "$emu" -c1 -r"$ROOT" sh "#U*$here/tests/entails.inferno" "#U*$here" "#U*$wwb" "#U*$d" 60 > "$d/log" 2>&1
	) &
done
wait
for s in $seed $((seed+20)); do
	awk -v s=$s '
		FNR == NR { z[$1] = $2; n++; next }
		/^entails\/[a-z]+ [0-9.]+$/ { sub(/^entails\//, "", $1); if($2 in z) got[$2] = $1; next }
		{ print "entails: FAIL: seed " s ": " $0; bad++ }
		END {
			for(q in z) {
				if(!(q in got)) { print "entails: FAIL: seed " s ": no answer to " q; bad++ }
				else if(got[q] == "undecided") un++
				else if(z[q] != "z3-unsure" && got[q] != z[q]) { print "entails: FAIL: seed " s ": " q " is " z[q] " to z3 and " got[q] " to entails"; bad++ }
			}
			if(n == 0 || 20*un > n) { print "entails: FAIL: seed " s ": " un+0 " of " n+0 " undecided"; bad++ }
			else print "entails: seed " s ": " n " questions, " un+0 " undecided"
			exit bad > 0
		}' "$tmp/$s/expected" "$tmp/$s/tmp/ours" || fail=1
done
[ $fail = 0 ] && echo 'entails: ok'
exit $fail
