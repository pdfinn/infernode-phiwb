#!/bin/sh
# bench/again.sh results gold out - a run's readings with the tools as
# they are now: each kept reading (id.logic.rN) mended (phil/mend) and
# proved again, as phil/argue would, into out, which must not exist; no
# model is asked and results is only read.  What the run said before the
# reading was settled (how its readings agreed) is kept.  So a change to
# the prover, or to what is done with a reading once made, is measured
# on readings already paid for; one to a prompt needs a new run.
here=$(cd "$(dirname "$0")/.." && pwd)
[ $# = 3 ] && [ -d "$1" ] && [ -d "$2" ] || { echo 'usage: bench/again.sh results gold out' >&2; exit 2; }
[ -e "$3" ] && { echo "bench/again.sh: $3 is there already" >&2; exit 2; }
mkdir -p "$3/.in" || exit 1
out=$(cd "$3" && pwd)
cp "$1"/*.logic.r[1-9] "$1"/*.logic.r[1-9].out "$out/.in/" && cp "$2"/*.md "$out/" || exit 1
cd "$out"
ls .in | grep '\.r[1-9]$' | xargs -P "${JOBS:-4}" -I{} sh -c '
	f={}; d=${f%.logic.r?}.md
	"$0/phil" prove .in/$f $d > $f.found
	cp .in/$f $f.in
	"$0/phil" mend $f.in $f.found > $f
	{
		sed "/^# argument written to/,\$d" .in/$f.out
		grep "^# mended: " $f
		echo "# argument written to $f"
		"$0/phil" prove $f $d
	} > $f.out
	rm -f $f.in $f.found
' "$here"
rm -rf .in ./*.md
for f in *.logic.r[1-9].out; do
	grep -q 'argue/valid' "$f" || { echo "bench/again.sh: $f: no verdict" >&2; bad=1; }
done
exit ${bad:-0}
