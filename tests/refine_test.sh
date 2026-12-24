#!/bin/sh
# tests/refine_test.sh - phil/refine against a scripted model
# (tests/fakellm.py, data/refine/replies): it is shown the cases alike in every fact and
# judged differently, with the judges' reasons; an answer not in the
# form goes back; the fact named is put after the question's atoms; and
# where nothing is torn no model is asked.  Needs python3; ROOT as for
# tests/run.sh.
here=$(cd "$(dirname "$0")/.." && pwd)
if [ -z "$ROOT" ] || [ ! -f "$ROOT/mkconfig" ]; then
	echo 'tests/refine_test.sh: set ROOT to your InferNode tree' >&2
	exit 1
fi
if ! command -v python3 >/dev/null; then
	echo 'tests/refine_test.sh: SKIP: no python3'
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
python3 -I "$here/tests/fakellm.py" "$port" "$tmp/requests" "$here/tests/data/refine/replies" &
fake=$!
sleep 1
timeout 120 "$emu" -c1 -r"$ROOT" sh "#U*$here/tests/refine.inferno" "#U*$here" "#U*$wwb" "$port" 2>&1 |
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
want 'Alike in all of those, and judged differently: c3 and c5' 'the torn cases are given' requests
want 'judged yes: his earlier self asked for this' 'with the reasons of the one sort' requests
want 'judged no: he hates it' 'and of the other' requests
want 'refine/form: no line atom' 'an answer without a TAB is sent back' ask1
want 'atom	foresaw	the person promised asked' 'the fact is put in the question' ask1
want '# refined: foresaw: c3 was asked for' 'and why it is there' ask1
want 'no cases are torn' 'with nothing torn it says so' ask2
if [ "$(sed -n '/^# refined$/,$p' "$tmp/ask1" | grep '^atom' | tail -1 | cut -f2)" != foresaw ]; then
	echo 'FAIL: the new atom is the last'
	fail=1
fi
if [ "$(grep -c '"messages"' "$tmp/requests")" != 2 ]; then
	echo 'FAIL: the model is asked twice, and not where nothing is torn'
	fail=1
fi
if [ $fail != 0 ]; then
	cat "$tmp/out"
	exit 1
fi
echo 'tests/refine_test.sh: ok'
