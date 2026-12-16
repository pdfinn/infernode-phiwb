#!/bin/sh
# bench/agent/run.sh out [problem ...] - run phil/drive on each problem
# (all by default) in an emulator of its own, a model at
# $LLMURL (default http://127.0.0.1:11435/v1, claude-gate) as $LLMMODEL,
# and keep under out/PROBLEM the driver's output and the files the agent
# made.  ROOT as for tests/run.sh; ROUNDS (10).
here=$(cd "$(dirname "$0")/../.." && pwd)
out=$1; shift
[ -n "$out" ] || { echo 'usage: bench/agent/run.sh out [problem ...]' >&2; exit 2; }
mkdir -p "$out"; out=$(cd "$out" && pwd)
wwb=${WWB:-$(cd "$here/.." && pwd)/infernode-wwb}
case $(uname -s) in Darwin) host=MacOSX;; *) host=$(uname -s);; esac
emu=$ROOT/emu/$host/o.emu
probs=${*:-$(cd "$here/bench/agent" && ls -d */ | tr -d /)}
for p in $probs; do
	rm -rf "$ROOT/usr/philwork" "$ROOT/tmp/veltro/cow"
	mkdir -p "$out/$p"
	cat > "$out/$p/run" <<E
load std
bind -a '#I' /net
ndb/cs
run \$1/philns \$1 \$2
llmsrv -b openai -u ${LLMURL:-http://127.0.0.1:11435/v1} -M ${LLMMODEL:-claude-sonnet-5-5} &
sleep 2
w=/usr/philwork
mkdir -p \$w/$p
cp \$1/bench/agent/$p/claims.md \$w/$p/
/dis/veltro/tools9p.dis read list write edit phil >[2] /dev/null &
sleep 2
/dis/veltro/veltrosrv.dis -A -p \$w
phil/drive -n ${ROUNDS:-10} \$w/$p 'Work the problem stated in '^\$w^'/$p/claims.md, in '^\$w^'/$p, until the rules say it is done.'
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
	timeout 3600 "$emu" -c1 -pheap=512m -r"$ROOT" sh "#U*$out/$p/run" "#U*$here" "#U*$wwb" \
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
# what the runs left in the InferNode tree: the files they made are kept under out
rm -rf "$ROOT/usr/philwork" "$ROOT/tmp/veltro/cow"
