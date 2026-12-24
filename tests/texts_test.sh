#!/bin/sh
# tests/texts_test.sh - phil/texts: editions fetched through webfs(4)
# from a server on this machine and from a directory, made text by
# phil/tei; one that is there left alone, one that cannot be had told
# and nothing left of it.  No network.  ROOT and WWB as for tests/run.sh.
here=$(cd "$(dirname "$0")/.." && pwd)
if [ -z "$ROOT" ] || [ ! -f "$ROOT/mkconfig" ]; then
	echo 'tests/texts_test.sh: set ROOT to your InferNode tree' >&2
	exit 1
fi
cd "$here/tests"
fail=0
no() { echo "texts: FAIL: $*"; fail=1; }
tmp=$(mktemp -d)
pid=
trap 'kill $pid 2>/dev/null; rm -rf "$tmp"' EXIT
unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY
p=$(python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')
python3 -I -m http.server -b 127.0.0.1 -d data/texts "$p" >/dev/null 2>&1 &
pid=$!
sleep 1
for from in "http://127.0.0.1:$p/" data/texts/; do
	rm -rf "$tmp/ed"
	../phil texts -b "$from" -d "$tmp/ed" Apology > "$tmp/out" 2>&1 || no "$from: $(cat "$tmp/out")"
	for l in eng grc; do
		cmp "$tmp/ed/tlg0059.tlg002/perseus-${l}2" "data/quote/editions/tlg0059.tlg002/$l" || no "$from: $l is not phil/tei's"
	done
done
echo mine > "$tmp/ed/tlg0059.tlg002/perseus-eng2"
../phil texts -b data/texts/ -d "$tmp/ed" Ap. > "$tmp/out" 2>&1 || no "again: $(cat "$tmp/out")"
[ "$(cat "$tmp/ed/tlg0059.tlg002/perseus-eng2")" = mine ] || no 'an edition that was there was written over'
[ ! -s "$tmp/out" ] || no "again: $(cat "$tmp/out")"
../phil texts -b "http://127.0.0.1:$p/" -d "$tmp/ed" Crito > "$tmp/out" 2>&1 && no 'a file that is not there: no failure'
grep -q 'tlg003.*404' "$tmp/out" || no "a file that is not there: $(cat "$tmp/out")"
[ -z "$(ls "$tmp/ed/tlg0059.tlg003")" ] || no "left behind: $(ls "$tmp/ed/tlg0059.tlg003")"
../phil texts -d "$tmp/ed" Physics > "$tmp/out" 2>&1 && no 'a work with no edition: no failure'
grep -q 'no edition of Physics' "$tmp/out" || no "a work with no edition: $(cat "$tmp/out")"
[ $fail = 0 ] && echo 'texts: ok'
exit $fail
