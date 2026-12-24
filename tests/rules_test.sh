#!/bin/sh
# tests/rules_test.sh [seed] - phil/rules against tests/rules.py, which finds the
# short rules that fit another way: forty random sets of rulings, some by no
# short rule.  Needs python3; ROOT as for tests/run.sh.
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
seed=${1:-1}
for i in 0 1 2 3; do
	mkdir "$tmp/$i"
	python3 -I "$here/tests/rules.py" "$here/phil" "$tmp/$i" $((seed + i)) 10 > "$tmp/$i.out" 2>&1 || echo "$i" >> "$tmp/bad" &
done
wait
cat "$tmp"/*.out
[ ! -f "$tmp/bad" ] && echo 'rules: ok'
