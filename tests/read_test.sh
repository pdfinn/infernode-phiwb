#!/bin/sh
# tests/read_test.sh - phil/read through a real llmsrv whose model
# (tests/fakellm.py) answers with tests/data/read/replies: a reading
# keeps its header and the model's lines; -k gives several readings,
# each saying who read it, with which settings and instructions, and
# when; a reading the prover still cannot read after asking again is
# kept and read fails; each reader is sent the instructions and the
# question; with nothing at /mnt/llm, read says so.  And: with a
# directory of model services at /mnt/reader the readers take them in
# turn, each reading naming its own, -m not sent to them and /mnt/llm
# not asked; a reading sent back goes to the model that wrote it; with
# one service there it reads them all; the caller's name space is as it
# was.  Needs python3;
# ROOT as for tests/run.sh; WWB, the Writer's Workbench, by default
# beside this tree.
here=$(cd "$(dirname "$0")/.." && pwd)
if [ -z "$ROOT" ] || [ ! -f "$ROOT/mkconfig" ]; then
	echo 'tests/read_test.sh: set ROOT to your InferNode tree' >&2
	exit 1
fi
if ! command -v python3 >/dev/null; then
	echo 'tests/read_test.sh: SKIP: no python3'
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
fake=
trap '[ -n "$fake" ] && kill $fake 2>/dev/null; rm -rf "$tmp"' EXIT
port=$(python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')
python3 -I "$here/tests/fakellm.py" "$port" "$tmp/requests" "$here/tests/data/read/replies" &
fake=$!
sleep 1
timeout 120 "$emu" -c1 -r"$ROOT" sh "#U*$here/tests/read.inferno" "#U*$here" "#U*$wwb" "$port" 2>&1 |
	grep -v '^fs: fsqid' > "$tmp/out"
fail=0
section() {
	sed -n "/^# $1/,/^status/p" "$tmp/out" > "$tmp/$2"
}
want() {
	if ! grep -qF -- "$1" "$tmp/$3"; then
		echo "FAIL: $2"
		fail=1
	fi
}
section 'one reader' one
want 'status ' 'read runs' one
grep -q '^status $' "$tmp/one" || { echo 'FAIL: a reading succeeds'; fail=1; }
sed -n '/^status $/,/^# three readers$/p' "$tmp/out" > "$tmp/onefile"
want '# a test' 'the header is the first line' onefile
want 'C	S1	p' 'the reading is kept' onefile
want 'confined=namespace net=none' 'the reading says how its reader was confined' onefile
for i in 1 2 3; do
	want "out/read/three.$i has its provenance" "reading $i of 3 says who read it, with what and when" out
done
grep -q 'a fourth reading' "$tmp/out" && { echo 'FAIL: -k 3 gives more than three readings'; fail=1; }
want 'You are helping check the reasoning' 'the reader is sent the instructions' requests
want 'Is it?' 'and the question' requests
sed -n '/^# readers of two models$/,/^# readers of two models, neither/p' "$tmp/out" > "$tmp/two"
grep -q '^status $' "$tmp/two" || { echo 'FAIL: readings by two models succeed'; fail=1; }
want 'two.1 # read model=family-a' 'the first reading is by the first model at /mnt/reader' two
want 'two.2 # read model=family-b' 'the second by the second' two
want 'two.3 # read model=family-a' 'the third by the first again' two
want 'here still: a b notaservice at fake-model' 'the binds were each reader'"'"'s own' two
sed -n '/^# readers of two models, neither/,/^# one model for/p' "$tmp/out" > "$tmp/badtwo"
want 'read out/read/badtwo.1: family-a is asked again' 'a reading sent back names its own model' badtwo
want 'read out/read/badtwo.2: family-b is asked again' 'and the other its own' badtwo
want 'status fail:unreadable' 'and fails if it stays unreadable' badtwo
sed -n '/^# one model for/,/^# a reader that never/p' "$tmp/out" > "$tmp/other"
want 'other.1 # read model=family-c' 'one service at /mnt/reader reads the first' other
want 'other.2 # read model=family-c' 'and the second' other
asked() {
	n=$(grep -c "\"model\": \"$1\"" "$tmp/requests")
	[ "$n" = "$2" ] || { echo "FAIL: $1 is asked $2 times ($n)"; fail=1; }
}
asked family-a 5	# two readings, and one asked for three times
asked family-b 4	# one, and one asked for three times
asked family-c 2
asked fake-model 7	# one, three, and one asked for three times
asked not-the-readers 0
section 'a reader that never writes' bad
want 'is asked again' 'an unreadable reading goes back to the reader' bad
want 'status fail:unreadable' 'read fails when a reading still cannot be read' bad
want 'the reading is kept' 'the unreadable reading is kept' out
section 'no model' none
want 'no model at /mnt/llm' 'with nothing at /mnt/llm, read says so' none
grep -q '^status $' "$tmp/none" && { echo 'FAIL: with no model, read succeeds'; fail=1; }
[ $fail = 0 ] && echo 'read: ok'
[ $fail = 0 ] || cat "$tmp/out"
exit $fail
