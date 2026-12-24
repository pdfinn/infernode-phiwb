#!/bin/sh
# tests/poll_test.sh - phil/poll against a scripted model (tests/fakellm.py,
# data/poll/reply): each judge at /mnt/judge judges each case, a line for
# each; asked for the judgement it is told nothing of the facts, and asked
# for the facts nothing of the judgement, and neither time of the
# question's claims or the other cases; and a model that never answers
# (tests/hangllm.py) is given up.  Needs python3; ROOT as for tests/run.sh.
here=$(cd "$(dirname "$0")/.." && pwd)
if [ -z "$ROOT" ] || [ ! -f "$ROOT/mkconfig" ]; then
	echo 'tests/poll_test.sh: set ROOT to your InferNode tree' >&2
	exit 1
fi
if ! command -v python3 >/dev/null; then
	echo 'tests/poll_test.sh: SKIP: no python3'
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
python3 -I "$here/tests/fakellm.py" "$port" "$tmp/requests" "$here/tests/data/poll/reply" &
fake=$!
hport=$(python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')
python3 -I "$here/tests/hangllm.py" "$hport" &
fake="$fake $!"
sleep 1
timeout 120 "$emu" -c1 -r"$ROOT" sh "#U*$here/tests/poll.inferno" "#U*$here" "#U*$wwb" "$port" "$hport" 2>&1 |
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
part 3
part 4
if [ "$(grep -c '^c[12]	judge-[ab]	grasps objects !binds	she let him off$' "$tmp/ask1")" != 4 ]; then
	echo 'FAIL: two judges of two cases, a line for each'
	fail=1
fi
python3 -I - "$tmp/requests" <<'P' || fail=1
import json, sys
s = open(sys.argv[1]).read(); d = json.JSONDecoder(); i = 0; asked = []
while i < len(s.rstrip()):
    r, i = d.raw_decode(s, i); i += 1
    m = r['messages']; asked.append(json.dumps(m))
bad = 0
def no(m):
    global bad; print('FAIL:', m); bad = 1
if len(asked) != 20: no('%d questions, not 20: 8 for the poll, 4 each time one fact is asked, and 4 for a case with roles' % len(asked))
judged = [a for a in asked if 'You are asked to judge a case' in a]
if len(judged) != 6: no('%d for a judgement, not 6' % len(judged))
for a in asked:
    if a in judged:
        if 'grasp what' in a or 'lasting harm' in a: no('a judge is told the facts the question turns on')
        if 'Is it so that the promise still gives' not in a: no('a judge is not asked the question')
    elif 'still gives' in a: no('a reader of facts is told what is to be judged')
    if ('Ana' in a) == ('Cal' in a): no('one case, and one only, is put at a time')
    if '(p' in a or 'made_to' in a: no('a judge is shown the letters of the roles')
    if '->' in a: no('a claim is shown')
sys.exit(bad)
P
want 'c1	judge-b	grasps binds	still owed' 'a fact left open adds nothing (-a)' ask3
want 'c1	judge-b	grasps binds objects	still owed' 'what a judge says of one more fact is added to its line' ask3
want 'c2	person:ana	binds' 'and a person'"'"'s line is as it was' ask3
want 'c1	judge-a	released(p,a) !released(p,b) clear(a) !binds(p)	she let him off' 'a judge asked by plain names answers for the roles' ask4
want '# c1: no judgement from judge-c' 'a model that never answers is given up' ask2
if [ $fail != 0 ]; then
	cat "$tmp/out"
	exit 1
fi
echo 'tests/poll_test.sh: ok'
