#!/bin/sh
# tests/cite_test.sh - phil/cite through webfs(4) against fake
# catalogues (fakecatalogue.py): a reference for each verdict, answers
# that would forge a finding, a catalogue that refuses.  No network.
# ROOT and WWB as for tests/run.sh.
here=$(cd "$(dirname "$0")/.." && pwd)
if [ -z "$ROOT" ] || [ ! -f "$ROOT/mkconfig" ]; then
	echo 'tests/cite_test.sh: set ROOT to your InferNode tree' >&2
	exit 1
fi
cd "$here/tests"
fail=0
no() { echo "cite: FAIL: $*"; fail=1; }
tmp=$(mktemp -d)
pids=
trap 'kill $pids 2>/dev/null; rm -rf "$tmp"' EXIT
port() { python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])'; }
serve() {
	p=$(port)
	python3 -I fakecatalogue.py "$p" data/cite/works.tsv $2 &
	pids="$pids $!"
	sed "s,https://,http://127.0.0.1:$p/," ../lib/phil/sources > "$tmp/$1"
}
serve all
serve two openalex
sleep 1
unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY
../phil cite -s "$tmp/all" data/cite/lookup.txt > "$tmp/out" 2>&1 || no "cite failed: $(cat "$tmp/out")"
while read -r n rule words; do
	l=$(grep "^data/cite/lookup.txt:$n: " "$tmp/out")
	case $l in
	*": cite/$rule: "*"$words"*)	;;
	*)	no "reference $n is not $rule $words: $l";;
	esac
done <<'X'
1 found openlibrary /works/OL
2 year-differs has it in 1981
3 not-indexed nearest there is David Gallop
4 found crossref 10.1/polus
5 journal-differs The American Journal of Philology
6 volume-differs volume LXXXVIII
7 page-differs page 454
8 retracted says it was retracted
9 title-differs Making a Necessity of Virtue
10 author-differs has John Dunn
11 author-differs has Uday Singh Mehta
12 found crossref 10.1/gettier
13 not-indexed not in crossref, openlibrary, openalex
14 found crossref 10.1/gettier
15 doi-mismatch the DOI is Gregory Vlastos
16 no-such-doi 10.1000/nowhere is registered nowhere
17 unparsed phil/canon
18 author-unnamed names no author
X
[ "$(wc -l < "$tmp/out")" = 18 ] || no "not a line to a reference: $(cat "$tmp/out")"
grep -q '^refs.txt:1:' "$tmp/out" && no 'a title with a line in it forged a finding'
# a catalogue that refuses is not "not indexed"
printf 'Nobody, N., 1999, *A Work That Never Was*, Oxford: Clarendon Press.\nA. Kenny, The Five Ways (1969)\n' > "$tmp/r"
out=$(cd "$tmp" && "$here/phil" cite -x -s two r 2>&1) && no '-x with something wanting exited 0'
echo "$out" | grep -q 'r:1: cite/unanswered: .*not in crossref, openlibrary; no answer from openalex (429)' || no "a catalogue that refuses: $out"
echo "$out" | grep -q 'r:2: cite/found' || no "found all the same: $out"
[ $fail = 0 ] && echo 'cite: ok'
exit $fail
