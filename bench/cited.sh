#!/bin/sh
# bench/cited.sh out [seed] - phil/quote on quotations with citations:
# sentences of the editions in lib/phil/editions (phil/texts), cited
# rightly or wrongly, left alone or changed: the table
# bench/tools/miscite.py prints, what it got wrong in out/missed.  No
# model, no network.
here=$(cd "$(dirname "$0")/.." && pwd)
[ $# -ge 1 ] || { echo 'usage: bench/cited.sh out [seed]' >&2; exit 2; }
mkdir -p "$1" && out=$(cd "$1" && pwd) || exit 2
python3 -I "$here/bench/tools/miscite.py" make "$here/lib/phil" "$out" "${2:-1}" || exit 1
cd "$out"
ls ./*.md | sed 's/^..//; s/\.md$//' | xargs -P "${JOBS:-4}" -I{} sh -c '"$0/phil" quote {}.md > {}.found' "$here"
python3 -I "$here/bench/tools/miscite.py" score "$out"
