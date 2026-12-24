#!/bin/sh
# tests/drive_test.sh - phil/drive, the outer loop, over a scripted
# model (tests/fakeagent.py with tests/data/agent/drive.json): the
# philosopher and objector are sessions of veltrosrv with their
# personas; after each turn the problem's agenda, as the agent sees it
# through the phil tool, is held to lib/phil/done by wwb/gate and what
# is open is said, round by round; the objector is given a turn and
# writes a case; the philosopher's case is judged by a reader
# (phil/judge, a session of its own given only the case's text and the
# atoms) whose verdict and reading are kept; the driver stops at its
# rounds, says what is left for a person, and gives the philosopher's
# report.  Needs python3; ROOT as for tests/run.sh.
here=$(cd "$(dirname "$0")/.." && pwd)
if [ -z "$ROOT" ] || [ ! -f "$ROOT/mkconfig" ]; then
	echo 'tests/drive_test.sh: set ROOT to your InferNode tree' >&2
	exit 1
fi
command -v python3 >/dev/null || { echo 'tests/drive_test.sh: SKIP: no python3'; exit 0; }
case $(uname -s) in
Darwin)	host=MacOSX;;
*)	host=$(uname -s);;
esac
emu=$ROOT/emu/$host/o.emu
wwb=${WWB:-$(cd "$here/.." && pwd)/infernode-wwb}
if ! grep -q foundtool "$ROOT/appl/veltro/tools9p.b"; then
	echo 'tests/drive_test.sh: SKIP: this InferNode'\''s tools9p takes no tools from the name space'
	exit 0
fi
tmp=$(mktemp -d)
work=$ROOT/usr/philwork
fake=
trap '[ -n "$fake" ] && kill $fake 2>/dev/null; [ -n "$KEEP" ] || rm -rf "$tmp" "$work"' EXIT
rm -rf "$work"
python3 -I "$here/tests/fakeagent.py" "$tmp/requests" "$here/tests/data/agent/drive.json" \
	"$here/tests/data/agent/judge.reply" > "$tmp/port" &
fake=$!
i=0
while [ ! -s "$tmp/port" ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i+1)); done
timeout 300 "$emu" -c1 -r"$ROOT" sh "#U*$here/tests/drive.inferno" "#U*$here" "#U*$wwb" "$(cat "$tmp/port")" \
	> "$tmp/emu" 2>&1
o=$work/out
fail=0
want() {	# file text what
	if grep -qF -- "$2" "$o/$1" 2>/dev/null; then
		echo "PASS: $3"
	else
		echo "FAIL: $3"; echo "--- $1:"; sed 's/^/	/' "$o/$1" 2>/dev/null | head -30; fail=1
	fi
}
grep -q '^R done' "$tmp/emu" || { echo 'FAIL: the emulator script did not finish'; tail -20 "$tmp/emu"; exit 1; }
want drive 'phil/drive: round 1: open:' 'what is open is said after the first turn'
want drive 'agenda/unread is' 'the open items are the done policy'"'"'s (a case only its author judged)'
want drive 'round 2: the objector' 'the objector is given a turn'
want drive 'phil/drive: 3 rounds: stopping with these open' 'the driver stops at its rounds, not when the model says'
want drive 'left for a person:' 'what only a person can close is said'
want drive 'POSITIONS - final report.' 'the philosopher'"'"'s report ends the run'
want met 'the objector attacks what stands' 'with the rules content, the objector attacks before the driver stops'
want met "the objector's attack changed nothing" 'the driver stops when the objector'"'"'s attack changes nothing'
want evil_cases_plague_logic 'needed	0' 'the objector'"'"'s case is kept'
want evil_cases_quake_verdicts 'possible	1	reader	' 'the reader'"'"'s verdict is kept beside the author'"'"'s'
want evil_cases_quake_reading 'needed	0' 'the reader'"'"'s own reading is kept'
want two 'objector /mnt/objector/0' 'with a harness at /mnt/objector the objector is a session of it'
want two 'philosopher /mnt/veltro/' 'and the philosopher of the first'
want two 'phil/drive: 3 rounds: stopping with these open' 'and the driver goes on as with one'
want noagent 'no problem at /nonesuch' 'a problem that is not there stops it, saying so, before any session'
python3 -I - "$tmp/requests" <<'PY' || fail=1
import json, sys
reqs = [json.loads(l) for l in open(sys.argv[1])]
asked = len(reqs)
judge = [r for r in reqs if r["who"] == "judge"]
bad = 0
def check(ok, what):
    global bad
    print(("PASS: " if ok else "FAIL: ") + what)
    bad |= not ok
# the third run's objector is on the other model, and nothing else is
who = [(r["who"], r["body"].get("model")) for r in reqs]
check(("objector", "other-model") in who, "the objector's harness asks its own model")
check(("objector", "fake-model") in who, "where there is one harness the objector asks the philosopher's")
check(not any(m == "other-model" and w != "objector" for w, m in who), "the philosopher and the reader keep the model they started with")
first = who.index(("objector", "other-model")) if ("objector", "other-model") in who else 0
check(not any(w == "objector" and m == "fake-model" for w, m in who[first:]), "and the objector is then never the philosopher's model")
check(len(judge) == 3, "the reader is asked once a run, by the case's one judge call")
q = " ".join(str(m.get("content")) for m in judge[0]["body"]["messages"]) if judge else ""
check("An earthquake kills thousands" in q and "needed: some evil is needed" in q,
      "the reader is given the case's text and the atoms' meanings")
check("P4" not in q and "good & power" not in q and "possible\t1\tmodel" not in q and "theodicy" not in q,
      "the reader is not given the claims, the author's verdict or the positions")
phil = [r for r in reqs if r["who"] == "philosopher"]
told = " ".join(str(m.get("content")) for r in phil for m in r["body"]["messages"] if m.get("role") == "user")
check("Not done: the rules say these are open" in told, "the philosopher is told what is open")
check(not any("/nonesuch" in json.dumps(r["body"]) for r in reqs), "a problem that is not there asks the model nothing")
sys.exit(bad)
PY
[ $fail = 0 ] || { echo '--- emulator'; tail -20 "$tmp/emu"; }
exit $fail
