#!/bin/sh
# tests/packet_test.sh - what a judge of the bench is given
# (bench/judge.sh, bench/tools/packet.py, kind.tsv) and how judges'
# agreement is measured (bench/alpha.py).  Alpha against Krippendorff's
# own worked example (nominal, four coders, twelve units: 0.743) and by
# hand; a packet has the passage, the fault, its step and each run in
# words, and not who read, what the reader remarked or which run it is;
# valid and disputed passages are left out; a packet with a run or a
# step missing is not made; the claims sheet shows no one's answers.
# No emulator needed: the readings in words are made here.
here=$(cd "$(dirname "$0")/.." && pwd)
command -v python3 >/dev/null || { echo 'tests/packet_test.sh: SKIP: no python3'; exit 0; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail=0
no() { echo "FAIL: $*"; fail=1; }
cd "$tmp"
python3 -I - <<'P'
rows = ['1 2 3 3 2 1 4 1 2 . . .', '1 2 3 3 2 2 4 1 2 5 . 3', '. 3 3 3 2 3 4 2 2 5 1 .', '1 2 3 3 2 4 4 1 2 5 1 .']
for c, r in zip('abcd', rows):
    open(c, 'w').write('# x\n' + ''.join('u%d\t%s\n' % (i, '' if v == '.' else v) for i, v in enumerate(r.split(), 1)))
open('e', 'w').write('p/a\tfound\np/b\tno\nq/a\tfound\nq/b\tno\np\tfair\nq\tfair\n')
open('f', 'w').write('p/a\tfound\np/b\tno\nq/a\tno\nq/b\tno\tnote\np\tfair\nq\tunfair\n')
P
python3 -I "$here/bench/alpha.py" a b c d | grep -q '^alpha=0.74 .* items=11 judges=4$' || no "Krippendorff's example: $(python3 -I "$here/bench/alpha.py" a b c d)"
# 8 values, 3 found 5 no: De = 30/56, Do = 2/8: alpha = 1 - (1/4)(56/30) = 0.53
python3 -I "$here/bench/alpha.py" e f > ef
grep -q '^reports: alpha=0.53 .*alike=0.75 items=4 judges=2$' ef || no "by hand, 0.53: $(cat ef)"
grep -q '^passages: .*items=2 ' ef || no 'passages and reports are measured apart'
grep -q '^q/a	found	no$' ef || no 'the items two judges differ on are said'

mkdir gold res
gold() { printf 'class\t%s\nat\tS1\nfault\tthe fault of %s\nknown\tplanted\n' "$2" "$1" > gold/$1.gold; echo 'Text.' > gold/$1.md; }
gold guild inference; gold lighthouse valid; gold oracle inference; printf 'disputed\twhy\n' >> gold/oracle.gold
for i in 1 2 3; do
	printf '# the reader SAYS the converse is the fault\natom\ta\tserved\n# read model=secret-model x=1\n' > res/guild.logic.r$i
	printf 'guild.md:1: argue/says: P1 (S1): reads "if admitted, then served"\nguild.logic:4: argue/says: A1: reads "if served, then admitted"\nguild.md:1: argue/says: C (S1): reads "admitted"\n' > res/guild.logic.r$i.says
	printf '# 3 readings by secret-model, compared\nguild.md:1: argue/readings: S1 is read 2 ways: guild.logic.r%s.2\n# argument written to x by secret-model (a language model, not a rule)\nguild.md:1: argue/assumed: C (S1): follows only by A1, which the text never states\nguild.md:1: argue/negation: P1 (S1): wording\nguild.logic: argue/valid 1\n' $i > res/guild.logic.r$i.out
done
echo 'S1 line 1: Text.' > res/guild.sents
p() { python3 -I "$here/bench/tools/packet.py" out gold res; }
p > said 2>&1 || no "a whole packet is made: $(cat said)"
grep -q '^1 passages, 3 reports; left out as disputed: oracle$' said || no "$(cat said)"
for w in '**S1** Text.' 'the fault of guild' 'from "only those who have served' 'the text says: if admitted, then served' 'A1: if served, then admitted' 'follows only by A1' 'the argument holds' '1 remark on how closely'; do
	grep -qF -- "$w" out/packet.md || no "the packet has: $w"
done
for w in secret-model 'SAYS the converse' 'logic.r' lighthouse 'argue/' planted; do
	grep -qF -- "$w" out/packet.md && no "the packet does not say: $w"
done
[ "$(grep -c '^guild' out/answers.tsv)" = 4 ] || no 'a line to fill in for the passage and each report'
[ "$(grep -c 'logic.r' out/key.tsv)" = 3 ] || no 'the key says which run each is'
python3 -I "$here/bench/tools/packet.py" -n 1 one gold res > said 2>&1
grep -q '^1 passages, 1 reports;' said && [ "$(grep -c '^### guild/' one/packet.md)" = 1 ] || no "-n 1: one report a passage: $(cat said)"
grep -q 'logic.r[123]$' one/key.tsv || no '-n 1: the key says which run was drawn'
rm res/guild.logic.r2 res/guild.logic.r3; p > said 2>&1 && no 'a packet with runs missing is made'
grep -q 'guild: 1 runs' said || no "what is missing is said: $(cat said)"
gold nostep inference; for i in 1 2; do for e in '' .says .out; do cp res/guild.logic.r1$e res/nostep.logic.r$i$e; done; done; cp res/guild.sents res/nostep.sents
rm gold/guild.gold; p > said 2>&1 && no 'a fault with no step is put to a judge'
grep -q 'does not say which step' said || no "the missing step is said: $(cat said)"

# every fault a judge may be shown has its step, and the sheet is blind
for g in gold planted heldout heldout-scope; do for f in "$here"/bench/$g/*.gold; do
	i=$(basename "$f" .gold)
	grep -q '^class	valid' "$f" || grep -q '^disputed' "$f" || grep -q "^$i	" "$here/bench/judge/steps.tsv" || no "$i has no step"
done; done
k=$here/bench/judge/kind.tsv
awk -F '\t' '!/^#/ && (NF != 5 || $2 != "" || $3 != "" || $4 == "" || $5 == "") {bad = 1} END {exit bad}' "$k" || no 'kind.tsv: an item, two blanks to fill, the claim and its sentence'
[ "$(grep -vc '^#' "$k")" = "$(grep -vc '^#' "$here/bench/judge/kind.key.tsv")" ] || no 'the claims and their key are the same items'
[ $fail = 0 ] && echo 'packet: ok'
exit $fail
