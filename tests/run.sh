#!/bin/sh
# tests/run.sh [-u] - run the Philosopher's Workbench's tests in an InferNode emulator.
#
# ROOT must name an InferNode tree with a built emulator, and the
# workbench must be built (mk install).  -u rewrites the expected
# output from what the tools do now.
here=$(cd "$(dirname "$0")/.." && pwd)
if [ -z "$ROOT" ] || [ ! -f "$ROOT/mkconfig" ]; then
	echo 'tests/run.sh: set ROOT to your InferNode tree' >&2
	exit 1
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
if [ ! -x "$emu" ]; then
	echo "tests/run.sh: no emulator at $emu: build InferNode first" >&2
	exit 1
fi
if [ ! -d "$here/dis/phil" ]; then
	echo 'tests/run.sh: build the workbench first (mk install)' >&2
	exit 1
fi
# a /tmp of its own, as phil gives (every emulator of one ROOT has the same
# one), and an emulator that ends with this script
tmp=$(mktemp -d "${TMPDIR:-/tmp}/phil.XXXXXX")
mkdir "$tmp/tmp"
trap 'kill $pid 2>/dev/null; rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
"$emu" -c1 -r"$ROOT" sh "#U*$here/tests/run.inferno" "#U*$here" "#U*$wwb" "#U*$tmp/tmp" "$@" > "$tmp/out" 2>&1 &
pid=$!
wait $pid
out=$(cat "$tmp/out")
printf '%s\n' "$out" | grep -v '^fs: fsqid'
# emu's own exit status does not carry the script's; read the summary
case $out in
*" passed, 0 failed"*)	exit 0;;
esac
exit 1
