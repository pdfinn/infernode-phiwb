#!/bin/sh
# tests/agent_test.sh - the workbench as a Veltro agent: philns binds
# the phil tool, its authority manifest and documentation, and the
# philosopher persona beside InferNode's own, and tools9p offers the
# tool (tools9p(8): a module in /dis/veltro/tools with a manifest).
# Checks, with tests/agent.inferno:
#  - the tool through /tool/phil: a problem's agenda, prove -k and map,
#    each in the call's restricted name space; the workbench's readers,
#    shell scripts that start processes sh waits for through /prog,
#    refused with the reason (a call's /prog is its own process's); a
#    command not the workbench's, a path, and an unclosed quote
#    refused;
#  - the persona: veltrosrv runs it, the model is given its instructions
#    and the phil tool, and a scripted agent's loop (agenda, a case
#    written, prove -k, cases, ledger) gets the rules' answers back:
#    the new case refuting the theodicy as the fawn did.  (What the
#    agent writes is staged, as Veltro stages every write to a grant,
#    so the tools' answers are what is checked, not the host's files.)
# Needs python3; ROOT as for tests/run.sh.
here=$(cd "$(dirname "$0")/.." && pwd)
if [ -z "$ROOT" ] || [ ! -f "$ROOT/mkconfig" ]; then
	echo 'tests/agent_test.sh: set ROOT to your InferNode tree' >&2
	exit 1
fi
command -v python3 >/dev/null || { echo 'tests/agent_test.sh: SKIP: no python3'; exit 0; }
case $(uname -s) in
Darwin)	host=MacOSX;;
*)	host=$(uname -s);;
esac
emu=$ROOT/emu/$host/o.emu
wwb=${WWB:-$(cd "$here/.." && pwd)/infernode-wwb}
for f in "$wwb/dis/wwb/lib/prose.dis" "$here/dis/veltro/tools/phil.dis" "$ROOT/dis/veltro/veltrosrv.dis"; do
	[ -f "$f" ] || { echo "tests/agent_test.sh: $f is not built" >&2; exit 1; }
done
if ! grep -q foundtool "$ROOT/appl/veltro/tools9p.b"; then
	echo 'tests/agent_test.sh: SKIP: this InferNode'\''s tools9p takes no tools from the name space'
	exit 0
fi
tmp=$(mktemp -d)
[ -n "$KEEP" ] && echo "keeping $tmp and $ROOT/usr/philwork"
work=$ROOT/usr/philwork
fake=
trap '[ -n "$fake" ] && kill $fake 2>/dev/null; [ -n "$KEEP" ] || rm -rf "$tmp" "$work"' EXIT
rm -rf "$work"
python3 -I "$here/tests/fakeagent.py" "$tmp/requests" "$here/tests/data/agent/script.json" \
	> "$tmp/port" &
fake=$!
i=0
while [ ! -s "$tmp/port" ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i+1)); done
port=$(cat "$tmp/port")
timeout 240 "$emu" -c1 -r"$ROOT" sh "#U*$here/tests/agent.inferno" "#U*$here" "#U*$wwb" "$port" \
	> "$tmp/emu" 2>&1
o=$work/out
fail=0
want() {	# file text what
	if ! grep -qF -- "$2" "$o/$1" 2>/dev/null; then
		echo "FAIL: $3"
		echo "--- $1:"; sed 's/^/	/' "$o/$1" 2>/dev/null | head -20
		fail=1
	else
		echo "PASS: $3"
	fi
}
grep -q '^R done' "$tmp/emu" || { echo 'FAIL: the emulator script did not finish'; tail -20 "$tmp/emu"; exit 1; }
want tools phil 'tools9p offers the phil tool philns bound in'
want doc 'phil - the Philosopher' "the tool's documentation is read from /lib/veltro/tools"
want agenda 'agenda/unjudged: value 0: case soulmaking' "the agenda through the tool"
want agenda 'exit: ok' 'its exit status'
want provek 'cases/fails: A1 (S5): fails in case fawn' 'prove -k through the tool'
want map 'exit: ok' 'map, another of the rules, through the tool'
want verdict 'verdict/common: material-realist refuted' 'phil verdict through the tool certifies a refutation (sat and drat in the call'"'"'s name space)'
if grep -q 'verdict/unproved' "$o/verdict" 2>/dev/null; then echo 'FAIL: a certificate made in a tool call is unproved'; sed 's/^/	/' "$o/verdict"; fail=1; else echo 'PASS: no certificate made in a tool call is left unproved'; fi
want argue 'phil/argue is a shell script, and a tool call cannot run one' 'a reader (a shell script) refused, saying why'
want argue 'you are the reader' 'the refusal says who reads instead'
want nosuch 'error: no command nosuch' 'a command the workbench lacks refused, naming those it has'
want nosuch 'agenda' 'the refusal lists the commands'
want notours 'error: no command rm' 'a command not the workbench'"'"'s refused'
want path 'is not a command of the workbench' 'a path as the command refused'
want quote 'a quote is not closed' 'an unclosed quote refused'
want ctl 'persona=philosopher' 'veltrosrv takes the persona philns bound in'
if grep -q 'You are a philosopher working a problem' "$tmp/requests" &&
   grep -q '"name": "phil"' "$tmp/requests"; then
	echo 'PASS: the model is given the persona and the phil tool'
else
	echo 'FAIL: the model was not given the persona and the tool'; fail=1
fi
python3 -I - "$tmp/requests" <<'PY' || fail=1
import json, sys
reqs = [json.loads(l) for l in open(sys.argv[1])]
last = reqs[-1]["body"]["messages"]
results = "\n".join(str(m.get("content")) for m in last if m.get("role") == "tool")
checks = [
    ("agenda/untested: value 4: P4", "the agent reads the agenda"),
    ("cases/fails: A1 (S5): fails in case quake", "prove -k decides the agent's new case"),
    # both cases set no evil needed, which is atheism's thesis A2 put as
    # a situation: they beg the question against the theodicy, as
    # phil/verdict would say, and phil/cases does not count them
    ("cases/begs: case fawn settles (evil) & (!needed), which atheism holds as a thesis and theodicy (the theist with a greater-good theodicy) denies with the story", "phil cases: a case that is atheism's thesis as a situation not counted against the theodicy"),
    ("cases/begs: case quake settles (evil) & (!needed), which atheism holds as a thesis and theodicy", "phil cases: the agent's case, the same, not counted either"),
    ("cases/model-only: case quake", "the agent's own verdict marked as a model's"),
    ("A1: in no set that cannot all be true; fails, only by begging the question (not counted), case fawn, quake", "phil ledger: what A1 costs, its begging cases apart"),
    ("error: no command rm", "the agent cannot run what is not the workbench"),
]
bad = 0
for t, what in checks:
    if t in results:
        print("PASS:", what)
    else:
        print("FAIL:", what); bad = 1
if bad:
    print(results[:4000])
sys.exit(bad)
PY
want answer 'REFUTED - theodicy fails cases fawn and quake' "the agent's answer"
[ $fail = 0 ] || { echo '--- emulator'; tail -20 "$tmp/emu"; echo '--- tools9p'; cat "$o/tools9p.err" 2>/dev/null | head; }
exit $fail
