#!/bin/sh
# bench/agent/run.sh out [problem ...] - run phil/drive on each problem
# (all by default) in an emulator of its own, a model at
# $LLMURL (default http://127.0.0.1:11435/v1, claude-gate) as $LLMMODEL,
# and keep under out/PROBLEM the driver's output and the files the agent
# made.  ROOT as for tests/run.sh.  ROUNDS caps the rounds (none by
# default: the driver stops when the rules are met or the agenda stops
# changing); TIMEOUT the seconds an emulator may run (14400).  READERURL
# (and READERMODEL, default "default") mounts a second model service at
# /mnt/reader, which phil/judge reads cases with: another family's model
# (codex-gate, http://127.0.0.1:11436/v1).  OBJECTORURL (and
# OBJECTORMODEL) gives the objector a model of its own: a second harness
# at /mnt/objector, started where that model is at /mnt/llm.  RESUME=1 carries on the last
# run of each problem: what its agent staged is applied to the work
# directory, which is kept, and the driver goes on from there.
here=$(cd "$(dirname "$0")/../.." && pwd)
out=$1; shift
[ -n "$out" ] || { echo 'usage: bench/agent/run.sh out [problem ...]' >&2; exit 2; }
mkdir -p "$out"; out=$(cd "$out" && pwd)
wwb=${WWB:-$(cd "$here/.." && pwd)/infernode-wwb}
case $(uname -s) in Darwin) host=MacOSX;; *) host=$(uname -s);; esac
emu=$ROOT/emu/$host/o.emu
probs=${*:-$(cd "$here/bench/agent" && ls -d */ | tr -d /)}
for p in $probs; do
	if [ -n "$RESUME" ] && [ -d "$ROOT/usr/philwork/$p" ]; then
		# the last run's staged files, applied (the overlay's own
		# records left out); a new session sets an old overlay aside
		for c in "$ROOT"/tmp/veltro/cow/*/$p; do
			[ -d "$c" ] && (cd "$c" && find . -name '.cow*' -prune -o -name '.whiteout*' -prune -o -type f -print | while read -r f; do mkdir -p "$ROOT/usr/philwork/$p/$(dirname "$f")"; cp "$f" "$ROOT/usr/philwork/$p/$f"; done)
		done
		rm -rf "$ROOT/tmp/veltro/cow"
		task="Go on with the problem stated in /usr/philwork/$p/claims.md, in /usr/philwork/$p, from where it stands (the moves file says what was done), until the rules say it is done."
	else
		rm -rf "$ROOT/usr/philwork" "$ROOT/tmp/veltro/cow"
		task="Work the problem stated in /usr/philwork/$p/claims.md, in /usr/philwork/$p, until the rules say it is done."
	fi
	reader=
	[ -n "$READERURL" ] && reader="llmsrv -m /mnt/reader -b openai -u $READERURL -M ${READERMODEL:-default} &"
	objector=
	[ -n "$OBJECTORURL" ] && objector="unmount /mnt/llm; llmsrv -b openai -u $OBJECTORURL -M ${OBJECTORMODEL:-default}; /dis/veltro/veltrosrv.dis -A -M /mnt/objector -p \$w; unmount /mnt/llm; llmsrv -b openai -u ${LLMURL:-http://127.0.0.1:11435/v1} -M ${LLMMODEL:-claude-sonnet-5-5}"
	cap=
	[ -n "$ROUNDS" ] && cap="-n $ROUNDS"
	mkdir -p "$out/$p"
	cat > "$out/$p/run" <<E
load std
bind -a '#I' /net
ndb/cs
run \$1/philns \$1 \$2
llmsrv -b openai -u ${LLMURL:-http://127.0.0.1:11435/v1} -M ${LLMMODEL:-claude-sonnet-5-5} &
$reader
sleep 2
w=/usr/philwork
mkdir -p \$w/$p
ftest -f \$w/$p/claims.md || cp \$1/bench/agent/$p/claims.md \$w/$p/
/dis/veltro/tools9p.dis read list write edit phil >[2] /dev/null &
sleep 2
/dis/veltro/veltrosrv.dis -A -p \$w
$objector
phil/drive $cap \$w/$p '$task'
echo '@@ FILES'
echo 'cases -v '^\$w^'/$p' > /tool/phil/ctl
cat /tool/phil/ctl
echo 'agenda '^\$w^'/$p' > /tool/phil/ctl
cat /tool/phil/ctl
for(f in claims.logic positions splits moves cases/story/logic) {
	echo '@@ '^\$f
	echo \$w/$p/\$f > /tool/read/ctl
	cat /tool/read/ctl
}
echo halt > /dev/sysctl
E
	timeout ${TIMEOUT:-14400} "$emu" -c1 -pheap=512m -r"$ROOT" sh "#U*$out/$p/run" "#U*$here" "#U*$wwb" \
		2>&1 | grep -v '^fs: fsqid' > "$out/$p/out"
	# the certificates, checked outside InferNode: the agent's staged
	# files are in its overlay of the work directory
	for c in "$ROOT"/tmp/veltro/cow/*/$p/verdict; do
		[ -d "$c" ] && cp -r "$c" "$out/$p/verdict"
	done
	if [ -d "$out/$p/verdict" ]; then
		python3 "$here/tools/verify-certificate" "$out/$p/verdict" > "$out/$p/verify" 2>&1
		v=$(tail -1 "$out/$p/verify")
	else
		v="no certificates"
	fi
	echo "$p: $(grep -c 'phil/drive: round' "$out/$p/out") rounds; $(grep 'phil/drive: .*\(nothing left\|stopping\)' "$out/$p/out" | head -1); $(grep -c 'verdict/\(common\|self\|case\): ' "$out/$p/out") refutations; $v"
done
# what the runs left in the InferNode tree: the files they made are kept
# under out, and with KEEP=1 left for RESUME=1 to carry on
[ -n "$KEEP" ] || rm -rf "$ROOT/usr/philwork" "$ROOT/tmp/veltro/cow"
