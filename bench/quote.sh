#!/bin/sh
# bench/quote.sh texts out [seed] - phil/quote on sentences of the texts
# (bench/tools/fetch.sh texts), left alone or changed in one known way:
# the table bench/tools/misquote.py prints, what it got wrong in
# out/missed.  No model, no network.
here=$(cd "$(dirname "$0")/.." && pwd)
[ $# -ge 2 ] || { echo 'usage: bench/quote.sh texts out [seed]' >&2; exit 2; }
texts=$(cd "$1" && pwd) && mkdir -p "$2" && out=$(cd "$2" && pwd) || exit 2
python3 -I "$here/bench/tools/misquote.py" make "$texts" "$out" "${3:-1}" || exit 1
cd "$out"
ls ./*.md | sed 's/^..//; s/\.md$//' | xargs -P "${JOBS:-4}" -I{} sh -c '"$0/phil" quote -e "$1/{}.txt" {}.md > {}.found' "$here" "$texts"
python3 -I "$here/bench/tools/misquote.py" score "$out"
