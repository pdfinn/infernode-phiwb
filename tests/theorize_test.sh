#!/bin/sh
# tests/theorize_test.sh - phil/theorize against a scripted model
# (tests/fakellm.py, data/theorize/replies): the builder is given the
# puzzle and its atoms; a theory that says nothing of a judged case goes
# back with what is wrong, and the next is kept, the puzzle's atoms before
# its own; asked for another than one held (-a), the builder is shown it
# and one that judges every case alike goes back.  Needs python3; ROOT as for tests/run.sh.
here=$(cd "$(dirname "$0")/.." && pwd)
if [ -z "$ROOT" ] || [ ! -f "$ROOT/mkconfig" ]; then
	echo 'tests/theorize_test.sh: set ROOT to your InferNode tree' >&2
	exit 1
fi
if ! command -v python3 >/dev/null; then
	echo 'tests/theorize_test.sh: SKIP: no python3'
	exit 0
fi
case $(uname -s) in
Darwin)	host=MacOSX;;
*)	host=$(uname -s);;
esac
emu=$ROOT/emu/$host/o.emu
wwb=${WWB:-$(cd "$here/.." && pwd)/infernode-wwb}
tmp=$(mktemp -d)
fake=
trap '[ -n "$fake" ] && kill $fake 2>/dev/null; rm -rf "$tmp"' EXIT
port=$(python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')
python3 -I "$here/tests/fakellm.py" "$port" "$tmp/requests" "$here/tests/data/theorize/replies" &
fake=$!
sleep 1
timeout 120 "$emu" -c1 -r"$ROOT" sh "#U*$here/tests/theorize.inferno" "#U*$here" "#U*$wwb" "$port" 2>&1 |
	grep -v '^fs: fsqid' > "$tmp/out"
fail=0
want() {
	if ! grep -qF -- "$1" "$tmp/$3"; then
		echo "FAIL: $2"
		fail=1
	fi
}
part() { sed -n "/^# ask $1\$/,/^# end $1\$/p" "$tmp/out" > "$tmp/ask$1"; }
part 1
part 2
want 'You are building a theory' 'the model is given /lib/phil/theorize' requests
want 'The elders put no salt' 'the builder is given the puzzle in words' requests
want 'atom\tenva\tit is enva' 'and its atoms' requests
want 'theory/silent: r1: in the case night & made' 'a theory silent on a ruling is sent back' ask1
want 'bound <-> night' 'the theory that answers is kept' ask1
want 'These theories are held already' 'the builder is shown a theory held' requests
want 'theory/not-new: data/theorize/held.logic' 'one that judges alike is sent back' ask2
want 'carried <-> (night | !made)' 'one that differs is kept' ask2
if grep -q 'Here is a theory' "$tmp/ask1"; then
	echo 'FAIL: only the lines of a theory are kept'
	fail=1
fi
if [ "$(grep -c '^atom	enva' "$tmp/ask1")" != 1 ]; then
	echo 'FAIL: the puzzle'"'"'s atoms are put before the theory'"'"'s, once'
	fail=1
fi
if [ $fail != 0 ]; then
	cat "$tmp/out"
	exit 1
fi
echo 'tests/theorize_test.sh: ok'
