#!/bin/sh
# tests/judge_test.sh - phil/judge, the reader of a case's text alone,
# with atoms that have places (inst(x, f), in(x, p)) over a scripted
# model (tests/fakellm.py, tests/data/judge/places.reply): the reader
# is given each atom as written, with its places, and the individuals
# of the claims' domain line; its lines for instances (spaced as it
# likes, with : or = before the value) are its reading, and lines naming
# no atom or an individual not in the domain are not; the case's logic,
# a claim and its value and a holds line of atoms and denials joined by
# and, is set beside the reading: one it settles otherwise differs, one
# it leaves open is unsettled, and the agenda's misread item reads them
# the same way (it split lines at blanks and lost both).  The universals run flattened its claims
# to plain atoms because judge could not read these.  Needs python3.
here=$(cd "$(dirname "$0")/.." && pwd)
[ -n "$ROOT" ] && [ -f "$ROOT/mkconfig" ] || { echo 'tests/judge_test.sh: set ROOT' >&2; exit 1; }
command -v python3 >/dev/null || { echo 'tests/judge_test.sh: SKIP: no python3'; exit 0; }
case $(uname -s) in Darwin) host=MacOSX;; *) host=$(uname -s);; esac
emu=$ROOT/emu/$host/o.emu
wwb=${WWB:-$(cd "$here/.." && pwd)/infernode-wwb}
tmp=$(mktemp -d)
fake=
trap '[ -n "$fake" ] && kill $fake 2>/dev/null; [ -n "$KEEP" ] || rm -rf "$tmp"' EXIT
port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')
python3 -I "$here/tests/fakellm.py" "$port" "$tmp/requests" "$here/tests/data/judge/places.reply" &
fake=$!
cp -r "$here/tests/data/inquiry/abelard" "$tmp/p"
mkdir -p "$tmp/p/cases/towns"
printf 'Socrates, a man, is in Rome; Plato is in Athens and nowhere else; Socrates is not in Athens.\n' > "$tmp/p/cases/towns/text"
printf 'inst(socrates, man)\t1\nin(socrates, rome)\t1\nholds\tin(plato, athens) & !in(socrates, athens)\nwholly(man, plato)\t1\n' > "$tmp/p/cases/towns/logic"
cat > "$tmp/run" <<'X'
load std
bind -a '#I' /net
ndb/cs
run $1/philns $1 $2
llmsrv -b openai -u http://127.0.0.1:^$4^/v1 -M fake-model &
sleep 1
phil/judge $3/p towns > $3/out >[2=1]
phil/agenda $3/p > $3/agenda >[2=1]
echo halt > /dev/sysctl
X
i=0
while ! python3 -c "import socket; socket.create_connection(('127.0.0.1',$port))" 2>/dev/null && [ $i -lt 50 ]; do sleep 0.1; i=$((i+1)); done
timeout 120 "$emu" -c1 -r"$ROOT" sh "#U*$tmp/run" "#U*$here" "#U*$wwb" "#U*$tmp" "$port" > "$tmp/emu" 2>&1
fail=0
want() {	# file text what
	if grep -qF -- "$2" "$1"; then echo "PASS: $3"; else echo "FAIL: $3"; sed 's/^/	/' "$1" | head -20; fail=1; fi
}
wont() {
	if grep -qF -- "$2" "$1"; then echo "FAIL: $3"; sed 's/^/	/' "$1" | head -20; fail=1; else echo "PASS: $3"; fi
}
want "$tmp/requests" 'inst(x, f): x instantiates f' 'the reader is given an atom with its places, as written'
want "$tmp/requests" 'The individuals' 'the reader is given the individuals'
want "$tmp/requests" 'socrates, plato, man, rome, athens' 'the individuals are the claims'"'"' domain'
r=$tmp/p/cases/towns/reading
want "$r" 'inst(socrates,man)	1' 'an instance read'
want "$r" 'in(socrates,rome)	1' 'an instance written without blanks read'
want "$r" 'in(plato,athens)	1' 'an instance with = before its value read'
wont "$r" 'bogus' 'a name that is no atom is no reading'
wont "$r" 'zeus' 'an individual not in the domain is no reading'
want "$tmp/out" 'judge/differs: case towns sets in(socrates,athens) to 0; a reader of its text alone says 1' 'a holds line'"'"'s denial set beside the reading, and the difference said'
want "$tmp/out" 'judge/unsettled: case towns sets wholly(man,plato) to 1' 'an instance the reader leaves open said to be unsettled'
wont "$tmp/out" 'sets inst(socrates,man)' 'an instance both read alike is not said'
wont "$tmp/out" 'sets in(plato,athens)' 'a holds line'"'"'s atom both read alike is not said'
want "$tmp/out" 'judge/differs 2' 'two differences counted'
want "$tmp/p/cases/towns/verdicts" 'possible	1	reader' 'the reader'"'"'s verdict kept'
want "$tmp/agenda" 'case towns: its logic says what its text, to a reader, does not: in(socrates,athens) (the reader says 1), wholly(man,plato) (the reader leaves it open)' 'the agenda reads the case and the reading alike: instances, and a holds line'"'"'s parts'
[ $fail = 0 ] || { echo '--- emulator'; tail -5 "$tmp/emu"; }
exit $fail
