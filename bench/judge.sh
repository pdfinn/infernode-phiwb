#!/bin/sh
# bench/judge.sh [-n reports] out gold results [gold results ...] - make a judge's
# packet (bench/tools/packet.py) from bench/run.sh's results: first each
# reading put into words by phil/prove -e (id.logic.rN.says) and each
# passage's sentences numbered (id.sents), beside them; then out.  -n: so
# many of each passage's runs, drawn by lot, in place of all.
here=$(cd "$(dirname "$0")/.." && pwd)
export WWB="${WWB:-$(cd "$here/.." && pwd)/infernode-wwb}"
n=3
[ "$1" = -n ] && { n=$2; shift 2; }
out=$1; shift
[ $# -ge 2 ] || { echo 'usage: bench/judge.sh [-n reports] out gold results [gold results ...]' >&2; exit 2; }
all=
while [ $# -ge 2 ]; do
	g=$(cd "$1" && pwd); r=$(cd "$2" && pwd); shift 2
	all="$all $g $r"
	for f in "$g"/*.gold; do
		p=$(basename "$f" .gold)
		cp "$g/$p.md" "$r/$p.md"
		[ -s "$r/$p.sents" ] || echo "sents $r $p"
		for l in "$r/$p".logic.r[1-9]; do
			[ -f "$l" ] && { [ -s "$l.says" ] || echo "says $r $p $(basename "$l")"; }
		done
	done
done > "${TMPDIR:-/tmp}/judge.$$"
xargs -P 4 -L 1 sh -c '
	cd "$2" || exit 1
	case $1 in
	sents)	"$WWB/wwb" sentences -t "$3.md" > "$3.sents";;
	says)	timeout 120 "$0/phil" prove -e "$4" "$3.md" | grep "argue/says" > "$4.says";;
	esac' "$here" < "${TMPDIR:-/tmp}/judge.$$"
rm -f "${TMPDIR:-/tmp}/judge.$$"
python3 -I "$here/bench/tools/packet.py" -n "$n" "$out" $all
