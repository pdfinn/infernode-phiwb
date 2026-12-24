# ϕwb, the Philosopher's Workbench for InferNode

Tools that read an argument and decide what follows from it. A language
model writes a text's argument down in logic, one statement to a line,
each pinned to the sentence it came from; a prover decides, by rule,
whether the conclusion follows, and where it does not, says why in the
text's own words: the case that refutes it, the fallacy's name, the
premise missing, the premise never stated, the objection left
unanswered. The model reads; the rules decide.

```
; phil/prove agents-misread.logic agents.md
agents.md:1: argue/converse: P1 (S1): "only" makes what follows it necessary, not sufficient, but P1 has it the other way round: it reads "for every x, if x is rational, then x is a moral agent"
agents.md:3: argue/invalid: C (S3): does not follow: when only "dolphin is a moral agent" is true, every premise holds and the conclusion fails; this is denying the antecedent (P1 and P2)
agents.md:3: argue/countermodel: C (S3): D = {dolphin}; moral = {dolphin}, rational = ∅
agents.md:3: argue/missing: C (S3): it would follow given "¬rational(dolphin) → ¬moral(dolphin)"
agents-misread.logic: argue/valid 0
```

The tools began in the [Writer's Workbench](https://github.com/pdfinn/infernode-wwb)
(wwb), which reads prose and reports what an editor would query. They
outgrew it: they ask a model, take minutes, and produce readings of an
argument rather than queries about its prose, and what is to be built on
them (a field's works read as one, cases as a test suite, a ledger of
what each premise costs) is not a writer's tool at all. So they are a
collection of their own, and wwb is what they read prose through: its
sentence numbering, its markup removal, its way to a model.

Every finding is one line, `file:line: rule: message`, as wwb's are, so
Xenith and acme open it with button 3 and wwb's `gate`, `delta` and
`tally` work on it.

## The tools

| Command | What it does |
|---|---|
| `phil/argue` | a model writes the document's argument down in logic; `phil/prove` decides whether it holds; with `-k`, several readings compared and a question asked where they differ; with `-w`, a whole work read part by part |
| `phil/prove` | whether a conclusion follows: a counterexample, the fallacy's name, the missing premise, a contradiction, circularity, unstated assumptions; objections and replies, and what survives; every coherent position over a family of claims (`-p`) |
| `phil/join` | the logic files of a work's parts as one argument in steps, for `argue -w` |
| `phil/map` | an argument's shape: what each step rests on, as a tree, or in Argdown for argument-mapping tools |
| `phil/tableau` | `prove -P`'s proofs, analytic tableaux, typeset for troff: the tree in pic, the formulas in eqn; countermodels as tables |
| `phil/read` | a reading: a model writes a logic file, its own lines kept, each reader blinded by name space, a file the prover cannot read sent back; each reading says who read it, with which instructions and when |
| `phil/settle` | which of several readings to keep: where they differ, a question yes or no, answered afresh or by a person |
| `phil/readable` | what makes a logic file one the prover cannot read; `read`'s checker for `argue` |
| `phil/corpus` | a field's works read as one, by rule: each work over the shared atoms, the claims and who asserts, denies, assumes or reports each, statement ids that survive a reread, and the secondary literature checked against the primary (a claim given as a work's that its reading denies, or never makes) |
| `phil/tree` | a corpus as files to walk and grep: each work's statements, each claim a directory (its formula, its atoms, who asserts, denies, assumes or reports it), named by a hash of its formula; `notes/` made beside it and left to the researcher |
| `phil/audit` | whether each reading is one a model wrote, as it now stands: its statements against the records `read` and `argue` sealed in the audit log (auditfs); a reading written or changed by another hand is `audit/unbacked` |
| `phil/skeleton` | a reading by rule, with no model: from wwb's parse, the conclusion by its marker, conditionals, disjunctions, denials, necessity and ought, and quantified subjects, an atom to each clause; a reader of another kind to set beside a model's |
| `phil/shape` | the form of each statement, atoms as letters, and its main connective: two readings whose atoms differ compared by sentence |
| `phil/mend` | a reading whose step leaves out of its `from` an assumption the reading itself states, with it put there, and said; by the prover's findings, no model asked |
| `phil/agree` | how far several readings of one text agree, pairs of one model's and pairs of two models' counted apart: samples of one model are not independent readers |
| `phil/align` | which atoms of two readings of one text are one claim, by rule: paired by the form of their statements at each sentence, and by their meanings' words where the form says nothing; `negates` where one meaning denies; proposals in a corpus's `align` lines |
| `phil/cases` | a problem's cases (situations, each judged possible or not) run against its claims and positions, by `prove -k`: which positions fail which cases |
| `phil/ledger` | what each claim of a problem costs: the sets it is in that cannot all be true, the cases it fails, the positions that keep it, who holds it |
| `phil/agenda` | what a problem leaves open, most valuable first: positions that cannot all be true or that a case refutes, cases nobody has judged, claims in dispute no case tests, coherent positions nobody holds |
| `phil/judge` | a reader of a problem's case apart from its author: a model session given only the case's text and the atoms' meanings says whether it could happen and what is true in it, and where the case's logic says more than its text |
| `phil/drive` | an agent working a problem until the rules, not the model, say it is done: rounds of the philosopher, an objector attacking what stands, the agenda held to a policy (`lib/phil/done`) after each |
| `phil/verdict` | which of two positions (or, with `-a`, any pair) the rules refute, and a certificate for each refutation: the argument, each premise traced to its sentence, `prove`'s tableau proof, TPTP, and the clauses with `phil/sat`'s DRAT proof checked by `phil/drat`; `tools/verify-certificate` checks a certificate outside InferNode, by Z3 and a proof check of its own, trusting nothing of `prove`'s |
| `phil/puzzled` | whether claims are a puzzle: they cannot all be true, and giving up any one saves the rest ([docs/THEORY.md](docs/THEORY.md) for this and those down to `phil/wander`) |
| `phil/vary` | the question behind a puzzle in general terms, the facts an answer might turn on, and cases to hold it to |
| `phil/cast` | a question whose cases have roles in them (the one promised, the promise), in the words its judges are asked, so that a theory of every promise can be held to rulings on one |
| `phil/poll` | those cases judged by several judges, each alone and blind to the theory, the facts it turns on and each other |
| `phil/rulings` | rulings, by rule, from what the judges said; what they dispute; and cases alike in every fact and judged differently, which show a concept is wanting |
| `phil/refine` | the fact such cases show the question wants |
| `phil/ballot` | a blind sheet for people to judge the cases on, and the sheet read back: people go before models ([bench/review](bench/review/README.md) has two ready) |
| `phil/brief` | a question and its rulings in words, for a builder; `-s` with the shortest rules that give them |
| `phil/entails` | many questions of entailment put to a file's statements at once, all and some among them; it says when one was not settled |
| `phil/theorize` | theories of a puzzle, each by a builder blind to the others, sent back until the prover finds no fault; `-a` one that must differ from a theory held |
| `phil/weigh` | what a theory does to a puzzle and to judged cases: what it derives, takes for granted, denies and leaves open, the parts that do no work, and whether it only drops a claim |
| `phil/rival` | theories in different terms set against each other: which the puzzle cannot tell apart, and the case that parts the rest |
| `phil/crucial` | the combinations of a question's facts on which theories part, by rule |
| `phil/carry` | what a theory says of a question it was not made for: a model writes only links between the terms of the two, the prover finds what follows; `-x` with the theory turned round, the control |
| `phil/carried` | what is wrong with such links: that they answer the question by themselves, or rule a case out |
| `phil/merge` | several questions and their rulings as one, for a theory of them all; `phil/weigh` with a `-r` for each says whether it has a law that several of them hang on |
| `phil/worded` | a logic file's claims in words |
| `phil/rules` | the shortest rules that give a set of rulings, by trying them all: what a theory has to do better than; `-d` the cases that would tell most between them, `-t` the shortest as a theory |
| `phil/trial` | cases written where theories part, and where the short rules do, by a model not told why, and judged blind: what decides between theories that fit all that was ruled before, and shows them wrong together |
| `phil/wander` | philosophy with nobody asking the questions: a puzzle, cases judged, theories held to them, a dissenter, a trial of them on cases where they part, and the next puzzle in what they leave unsettled; at the end one theory of its questions, whether that has a law, and what it says of a question kept from it |
| `phil/canon` | canonical citations (Stephanus, Bekker, KrV A/B, Akademie, the Summa, Diels-Kranz) resolved against a table of works built from PerseusDL, or refused: no such passage, or an abbreviation it does not know |
| `phil/quote` | a document's quotations held word by word to the edition quoted (`-e`, plain text) or, with none given, to the passage it is cited to (*Republic* 514a) in every edition of that work in `lib/phil/editions`: words left out with no ellipsis, put in or changed, parts out of order, words that are the work's but at another page, nothing like it there; no model, no network |
| `phil/texts` | fills `lib/phil/editions` with Perseus's Greek and English of Plato and Aristotle (CC BY-SA 4.0; fetched, not kept here); your own editions go beside them |
| `phil/tei` | a TEI edition as text, a line to a passage: `514a`, a tab, the words |
| `phil/cite` | references, free text or BibTeX, looked up in library catalogues (`lib/phil/sources`: Crossref, Open Library, OpenAlex) and compared by rule: found, a field wrong and the record's value, retracted, a DOI that is another work's; *not indexed* kept apart from *made up* |

The manual is `man 1 phil`. The logic file is described in
[docs/ARGUMENT-FORMAT.md](docs/ARGUMENT-FORMAT.md), and what the tools
showed on real philosophy in [docs/ARGUE-IN-PRACTICE.md](docs/ARGUE-IN-PRACTICE.md).

A guide for working a debate and reading what comes out, with the
limits stated plainly, is [docs/GUIDE.md](docs/GUIDE.md).

## What it is for, and what it is not

Validity is the cheap part, and a valid argument is only one whose
conclusion follows from its premises as read. What the tools are for is
the bookkeeping a debate needs and nobody keeps: which premise does the
work, which is never stated, which objection was never answered, which
case a theory fails, which disagreement is in the words.
[docs/REACH.md](docs/REACH.md) goes through philosophical problems one by
one: those within reach now, those at the edge (and the part missed),
and those out of reach by kind. Read it before pointing the tools at a
problem.

## What is to come

Where the tools stand, and what published work says about the hard
parts, is [docs/STATUS.md](docs/STATUS.md). The design for the rest is
in four documents:

- [docs/PHIL.md](docs/PHIL.md): the collection, the two ways it uses a
  model (blinded readings under one protocol; a driver composing the
  investigation), and what done means for the prototype.
- [docs/CORPUS.md](docs/CORPUS.md): a field's works read as one: shared
  claims, who says what, kinds of premise, cases as a test suite, a
  ledger of what each premise costs, an agenda of what is open, and a
  benchmark of settled debates to pass first.
- [docs/REACH.md](docs/REACH.md): the problems the tools can and cannot
  reach.
- [docs/MECHANICAL.md](docs/MECHANICAL.md): each place a model is called,
  and the rule or small trained model that could do it instead, judged
  by the bench.
- [docs/SOURCES.md](docs/SOURCES.md): references resolved against the
  record, canonical citations (Bekker, Stephanus, Akademie-Ausgabe)
  resolved to passages, quotations checked against their edition; what
  `claims/attributed-unread` points at.
- [docs/THREATS.md](docs/THREATS.md): what readers, a driver and a
  corpus must be defended against, what the name space answers, what
  it does not, and the tests that asks for.

What the tools do on primary texts, and what was changed because of it,
is [bench/RESULTS.md](bench/RESULTS.md).

Every change to a prompt in `lib/phil` is checked live before and after,
and recorded in [docs/PROMPT-CHANGES.md](docs/PROMPT-CHANGES.md).

## Installing

You need a built InferNode and a built Writer's Workbench beside this
tree, since `prove` and `map` load wwb's prose library:

```sh
git clone https://github.com/infernode-os/infernode
git clone https://github.com/pdfinn/infernode-wwb
git clone https://github.com/pdfinn/infernode-phiwb
export ROOT=$PWD/infernode
export PATH=$ROOT/MacOSX/arm64/bin:$PATH   # or Linux/amd64, and so on
# build InferNode as its README says, then:
(cd infernode-wwb; mk install)
(cd infernode-phiwb; mk install)
```

This builds into `dis/` inside this tree; nothing is copied into
InferNode or into wwb, and nothing of InferNode's is changed: the
workbench is bound in.  `WWB` names wwb's tree if it is not
`../infernode-wwb`. After wwb changes its prose module, build again from
clean: `mk nuke` and `mk install`.

Inside InferNode, bind it in:

```
run /n/local/path/to/infernode-phiwb/philns
```

`philns` binds the commands to `/dis/phil`, run as `phil/prove` and so on,
and the same directory to `/dis/ϕwb`; the prompts to `/lib/phil`; the
manual to `/man/1/phil`. If wwb is not in the name space already, it runs
wwb's `wwbns` first, from `infernode-wwb` beside this tree or the
directory given as its second argument. Nothing of InferNode's is hidden.
In a running Xenith, `Local run /n/local/path/to/infernode-phiwb/philns`
makes the binds in Xenith's own name space.

From the host shell, or for an agent, `./phil` runs a command without
entering InferNode, as wwb's `./wwb` does:

```sh
./phil prove argument.logic argument.md
ANTHROPIC_API_KEY=... ./phil argue -k 3 -m claude-opus-5-5 chapter.md
LLM='openai http://localhost:11434/v1' ./phil argue -k 3 -m llama3.1 chapter.md
```

`argue`, `senses`, `claims`, `read` and `settle` reach a model only
through the files at `/mnt/llm` (`llmsrv(4)`, or a model mounted from
another machine): each opens a session there, writes the instructions to
its `system` and the text to its `ask`, reads the answer back from
`ask`, and closes it (`lib/phil/llm` holds the few lines that open one).
From the host, `LLM` (`WWBMODEL` is its old name) names the backend
`./phil` has `llmsrv` serve: `anthropic`, the default, `anthropic url`,
or `openai url`. A reader never has the network or the key: the server
does. With a Claude subscription and no API key, InferNode's claude-gate
(`tools/claude-gate/`) puts the Claude CLI behind an OpenAI-compatible
API for llmsrv to use. The whole
document goes to the model; for one that must not leave the machine, use
a local model.

**Which model reads is a matter of what is mounted.** Three readings by
one model share its habits: where it misreads, all three may. What is at
`/mnt/reader` reads instead of `/mnt/llm`: one model service, or a
directory of them, which `-k`'s readers take in turn, each finding its
own at `/mnt/llm` in a name space of its own:

```
mkdir -p /tmp/two/a /tmp/two/b; bind /tmp/two /mnt/reader
llmsrv -m /mnt/reader/a -M claude-opus-5-5
llmsrv -m /mnt/reader/b -b openai -u http://127.0.0.1:11436/v1 -M gpt-5.5    # codex-gate
phil/argue -k 3 chapter.md
```

or a service mounted from another machine (`mount -A tcp!gpu!5640
/mnt/reader/b`). Each reading's provenance names its model; what they
differ on is put to the model at `/mnt/llm`; and `phil/agree` counts how
far they agree within a model and across models. From the host, `READERS`
gives them, one a line:

```sh
READERS='anthropic claude-opus-5-5
openai http://localhost:11434/v1 llama3.1' ./phil argue -k 3 chapter.md
```

## Trying it

From the host shell, in `demo/`, after installing. These need no model:

```sh
cd demo
../phil prove agents-misread.logic agents.md   # a misreading caught by rule
../phil scope necessity.logic necessity.md     # an argument that turns on where "necessarily" goes
../phil says reports.md                        # who the text gives its claims to
```

These read a text with a model (`ANTHROPIC_API_KEY` set, or `LLM`
naming another backend), each writing a file the next reads:

```sh
../phil argue -k 3 -o cosmos.logic cosmos.md   # read the argument three times, settle, prove
../phil senses -d cosmos.md cosmos.logic       # one word in two senses?
../phil scope cosmos.logic cosmos.md           # turns on the scope of a necessity?
../phil claims reports.md                      # everything a source claims, for a corpus
```

The tools compose: each reads files and writes one, and none runs
another under a flag. `demo/guide` is the same tour, clicked through in
Xenith; `bench/` is the tools run on primary texts, with what they found
in `bench/RESULTS.md`.

## Working a problem, and an agent that does

An argument is checked; a problem is worked.  A problem is a directory:
its claims (`claims.logic`), the cases that test them (`cases/ID/text`,
`logic` and `verdicts`: who says the case could happen), and who holds
what (`positions`).  `phil/prove -k case claims.logic` decides each claim
in a case; `phil/cases` runs every case against every claim and position;
`phil/ledger` says what each claim costs; `phil/agenda` says what is open,
most valuable first.  The rules decide; nothing in the three does but
`prove`.

```
; cd tests/data/inquiry; phil/agenda evil
evil/cases/soulmaking/verdicts: agenda/unjudged: value 6: case soulmaking: nobody has said whether it could happen; it would refute 6 position(s)
evil/claims.logic:5: agenda/untested: value 4: P1: in dispute and no counted case tests it: ...
evil/positions:1: agenda/refuted: value 1: theodicy fails case fawn: give up a claim it keeps, or show the case cannot happen
...
```

That loop, agenda, a move, the rules on it, is what an agent can run,
as a coding agent writes code and runs the tests.  `philns` binds the
workbench into Veltro's name space: the `phil` tool (`appl/veltro/phil.b`)
with its authority manifest and documentation, where InferNode's tools9p
finds a tool its table does not name, and the `philosopher` persona
(`lib/veltro/agents/philosopher.txt`).  With them bound before Veltro
starts:

```
veltro -a philosopher 'Work the problem of evil in /n/work/evil'
```

An agent working alone stops when it thinks it is done.  `phil/drive`
takes that from it, as tests take it from a coding agent:

```
run philns                                  # the tool and personas, bound in
/dis/veltro/tools9p.dis read list write edit phil &
/dis/veltro/veltrosrv.dis -A -p /n/work      # -A: one view of the files for every session
phil/drive -n 12 /n/work/pap
```

(`-A` matters: without it each session stages its writes in a view of
its own, and the objector would neither see the philosopher's files
nor leave its cases where the philosopher can.)

After each of the philosopher's turns the problem's agenda, as the
agent sees it, is held to `lib/phil/done` by the Writer's Workbench's
`gate`; while anything the agent can close is open (a word every
inconsistency turns on and nobody has weighed, a case no reader but its
author has judged, a case whose logic says more than its text, a claim
in dispute no case tests, a position nothing has tried to refute) it is
told what and goes on.  Every few rounds, and whenever a position
stands unattacked, an objector (`lib/veltro/agents/objector.txt`, a
second session) tries to refute what stands, by cases.  A position
counts as tested once a case read and judged possible makes one of its
general claims true and leaves it standing; `prove -k` says when a
claim is true in a case only because the case makes its condition false
(`cases/vacuous`), and that is no test.  Each case is read by
`phil/judge`, a model session given the case's text and nothing of the
argument.  When the policy passes, the objector attacks once more, and
the driver stops only if that changes nothing; otherwise it stops at
its rounds, or when the agenda stops changing, and says what is left that only a
person can close.

The persona is a file, and so are the ways to give it.  An agent opened
on a folder takes the folder's `AGENTS.md` into its instructions, so

```
touch /n/work/pap/AGENTS.md
bind /lib/veltro/agents/philosopher.txt /n/work/pap/AGENTS.md
```

makes any agent opened there, Xenith's `Agent` window among them, the
philosopher; `phil/drive` writes `persona philosopher` to its session's
`ctl` itself.

The agent writes claims, cases, bridges and distinctions as files; the
tool runs the rules on them and gives back their findings; every verdict
that is the agent's own (a case it judges possible) is marked a model's,
and the agenda asks a person to judge it.  A call of the tool runs the
workbench's Limbo commands, not its readers (`argue`, `read`, `settle`,
`senses`, `claims`), which are shell scripts: a tool call's `/prog` is
its own process's, and sh waits through `/prog` for every process it
starts.  In an agent, the agent reads.  `tests/agent_test.sh` runs the
whole loop against a scripted model.

## Verdicts, and proofs another prover checks

What a machine can certify about a debate is what follows from what:
not that a premise is true, but that one side cannot keep all it
holds, or that what both sides grant decides between them.
`phil/verdict dir a b` says which of two named positions the rules
refute, and how:

- `verdict/common`: from claims both keep (and the problem's story,
  held fixed), a claim only one keeps is false: binding on both;
- `verdict/self`: from a side's own claims, one of them is false;
- `verdict/case`: in a case judged possible (by a person, by the
  problem for its own story, or by a model and a reader of its text
  alone who agree; the certificate says which), a general claim the
  side keeps fails; not a case that is the other side's thesis put as
  a situation (what the other side's claims settle in every situation,
  and this side's claims and the story deny), which assumes the answer
  in dispute (`verdict/begs`).

Each refutation is a certificate under `dir/verdict/A-B/N`: the
argument (`argument.logic`), each premise with where it came from (a
sentence of the problem, quoted with its file and characters, or a
case), the problem's text (`source`), `prove -P`'s tableau, the
argument in TPTP, and the clauses it is decided on (`prove -D`, DIMACS)
with `phil/sat`'s answer, its DRAT proof and `phil/drat`'s check of it
(phil-sat(1): the checker shares no code with the solver).
`tools/verify-certificate` checks it on the host: it reads
`argument.logic` with a parser of its own and decides it with Z3,
decides the TPTP too, checks the DRAT proof again step by step with a
unit propagation of its own, checks with Z3 that each statement's
clauses are true in every case of that statement, grounding quantifiers
over the individuals the clauses name, S5's operators over their
worlds, and in K, KT and KD building the bindings of the worlds `prove`
made itself, from their shape and its own reading of the formulas (so
that the clauses say what the argument says; s5kd is said not to be
linked), and finds each quoted sentence in
`source` at its characters; a premise, a clause, a step of the proof or
the source changed afterwards fails.  A side
no refutation reaches stands (`verdict/stands`), and its certificate is
a model of its claims (in the story): the checker finds one with Z3 and
checks every premise true in it.  That is the answer to a charge of
inconsistency, as Plantinga's free will defence is to Mackie's.  When
neither side is refuted the verdict is undecided and names the claims
they differ on: there, and nowhere a rule can reach, the dispute lies.
`phil/drive` ends with `phil verdict -a`, every pair of named
positions, and `bench/agent/run.sh` checks the certificates of each
run.

A case is a situation that could be: it refutes a claim meant to hold
in every situation (a condition, all, some, a necessity), not a plain
claim about how things are ("universals exist"), which a case where it
is false only denies; `phil/cases` reports that as `cases/beside` and
counts nothing.  Such claims are decided by what they cannot be held
with, which is what the certificates are.

## Arguments


`phil/argue` has a model write a document's argument down as a logic file, one
statement to a line, each with the sentence it came from. `phil/prove` then
decides it by trying every case. The model only reads; it can't vouch for the
reasoning. The file stays behind, so a person or an agent can correct how the
model read the text and prove it again:

```
atom	patched(x)	x is patched
atom	secure(x)	x is secure
P1	S1	∀x (patched(x) → secure(x))
P2	S2	secure(web1)
C	S3	patched(web1)
```

```
; phil/prove server.logic server.md
server.md:2: argue/invalid: C (S3): does not follow: when "web1 is secure" is true, "web1 is patched" is false, every premise holds and the conclusion fails; this is affirming the consequent (P1 and P2)
server.md:2: argue/countermodel: C (S3): D = {web1}; patched = ∅, secure = {web1}
server.md:2: argue/missing: C (S3): it would follow given "secure(web1) → patched(web1)"
server.logic: argue/valid 0
```

Formulas are shown in logic's own symbols: ¬ ∧ ∨ → ↔ ∀ ∃, □ ◇ for
necessity and possibility, O and P for obligation and permission. A file
may be written in them or in ASCII (`!`, `&`, `|`, `->`, `all x:`,
`[]`, `ought`, ...); `phil/prove -f` writes one in the symbols, and `-A`
shows everything in ASCII for a tool that can't take UTF-8. TPTP (`-t`) is
ASCII, as the provers that read it want.

It also finds premises that contradict each other, a conclusion that restates
a premise, premises the conclusion doesn't need, a generalization from named
cases to every case, and a valid argument that rests on something the text
never states. It can say whether an argument is valid, never whether its
premises are true.

With `-P`, a valid conclusion comes with its proof, an analytic tableau
(a truth tree, as in Smullyan and, for the modal logics, Priest), every
line numbered with what it came from:

```
# C (S4), proved by a tableau: every branch closes (×)
#	1. rain → wet   P1
#	2. rain         P2
#	3. ¬wet         C denied
#	├─ 4. ¬rain     1 →
#	│  × 2, 4
#	└─ 5. wet       1 →
#	   × 3, 5
```

An invalid conclusion gets its countermodel (`argue/countermodel`), and with
`-P` its tree too: a branch that stays open, marked ↑, the case it describes
read off it.

```
# C (S3), not proved by a tableau: a branch stays open (↑)
#	1. patched → secure   P1
#	2. secure             P2
#	3. ¬patched           C denied
#	├─ 4. ¬patched        1 →
#	│  ↑ patched = F, secure = T
#	└─ 5. secure          1 →
#	   ↑ patched = F, secure = T
```

`phil/tableau` typesets them for troff, as the textbooks set them: each tree
in pic, each formula in eqn, an open one titled not valid, laid out from the widths troff gives them; each
countermodel a table (tbl), what is true where, a row to each claim and a
column to each world, the worlds each sees its last row. In InferNode, with
the [troff package](https://github.com/pdfinn/infernode-troff):
`phil/prove -P f.logic | phil/tableau | pic | tbl | eqn /lib/troff/eqnrc - |
troff | tr2pdf`; in a book, `book(1)` sets them, tagged for a PDF/UA-1 PDF.

With `-v`, a valid argument is explained as an invalid one is: what the
conclusion follows from, and for each premise it needs, the case in which it
fails without it. With `-p`, the premises are taken as a family of claims and
every subset is checked: each smallest set that cannot all be true (an
impossibility result, at its sentence) and each coherent position, told as
what it gives up, with the plainest case in which the rest hold. On the
eleven axioms of a deterrence model over four periods it finds the same
three impossibilities and fourteen positions as an exhaustive z3 search,
in the same order (`tests/data/argue/positions/deterrence.logic`).

Where trying cases can't decide (*some* inside *all*, over relations), it
looks for a proof by Herbrand's theorem, and says `argue/undecided` only
when it finds neither a case nor a proof. With `-k 3`, `phil/argue` has the
model read the text three times. Where the readings disagree, the prover
builds a situation that tells them apart and asks a yes-or-no question
about it:

```
# question S1: Suppose "the server is secure" is true and "the server is patched" is false. Is S1, "If the server is patched, it is secure.", true then?
# if yes: server.logic server.logic.3
# if no: server.logic.2
```

The model answers it afresh, or a person does (`-q`, then `phil/prove -c -a`),
and the answer rules out the readings that disagree with it.

A model's readings vary from one run to the next, so one run is not the
last word. `-n 2` does the whole twice, afresh, and gives the first run's
findings, each that a later run did not make marked `[in 1 of 2 runs]`;
`argue/runs-agree 0` says the runs' verdicts differ, and that the verdict
rests on how the text is read.

## Trying it

`demo/guide` is a guide to read in Xenith, every command in it run by a
click: a model's misreading caught by rule, necessity and obligation, an
argument's shape, objections and replies, correcting the logic, and a
model reading a text.

## Tests

```sh
ROOT=/path/to/infernode tests/run.sh             # the golden cases, in an emulator
ROOT=/path/to/infernode tests/argue_test.sh      # phil/argue calling a fake model's API directly
ROOT=/path/to/infernode tests/read_test.sh       # phil/read's readers blinded: what they cannot see, by name or device
ROOT=/path/to/infernode tests/theorize_test.sh   # phil/theorize over a scripted model: theories sent back, and one that must differ
ROOT=/path/to/infernode tests/entails_z3_test.sh # phil/entails against Z3, on random theories of all and some
ROOT=/path/to/infernode tests/rules_test.sh      # phil/rules against the same rules found another way
ROOT=/path/to/infernode tests/poll_test.sh       # phil/poll: what a judge is told and is not, and a model that never answers
ROOT=/path/to/infernode tests/refine_test.sh     # phil/refine over a scripted model
ROOT=/path/to/infernode tests/format_test.sh     # every logic file rewritten and proved the same; countermodels checked; tableaux close
ROOT=/path/to/infernode tests/prove_z3_test.sh   # prove's verdicts against Z3 (pip install z3-solver)
ROOT=/path/to/infernode tests/typeset_test.sh    # tableau set by the troff package (infernode-troff beside this tree)
ROOT=/path/to/infernode tests/runner_test.sh     # ./phil from the host
ROOT=/path/to/infernode tests/agent_test.sh      # the phil tool and the philosopher persona under Veltro
ROOT=/path/to/infernode tests/drive_test.sh      # phil/drive's rounds, the objector and phil/judge, scripted
ROOT=/path/to/infernode tests/verdict_test.sh    # phil/verdict, its certificates, and tools/verify-certificate
ROOT=/path/to/infernode tests/certlink_test.sh   # certificates' clauses linked to their arguments, quantified, in S5, K, KT and KD
ROOT=/path/to/infernode tests/judge_test.sh      # the reader with atoms that have places, over a scripted model
ROOT=/path/to/infernode tests/sat_test.sh        # phil/sat and phil/drat against answers made by trying every assignment
EMU=/path/to/sdl/o.emu ROOT=... tests/demo_test.sh  # the guide clicked through in Xenith (SDL emulator)
```

`mk test` runs them all. `tools/prove-bench` holds the prover's benchmark
against Z3, E and Vampire, and [docs/PROVE-PERFORMANCE.md](docs/PROVE-PERFORMANCE.md)
the rule a change to `prove` is held to.

## Layout

```
appl/cmd/          prove, join, map, tableau, corpus, says, kind, cases, ledger, agenda (Limbo)
appl/lib/          inquiry: a problem's files and what prove decides of them
appl/veltro/       the phil tool, for Veltro
lib/veltro/        the tool's manifest and documentation, and the philosopher persona
sh/                argue, read, settle, readable, claims, senses, scope, tree (Inferno shell)
lib/phil/          the instructions argue gives a model
man/1/phil         the manual
demo/              the guide and its files
docs/              the logic file, the design, what the tools can reach
tests/             golden cases, data, host tests
tools/prove-bench/ the prover's benchmark
philns             binds the workbench into a name space
phil               runs a command from the host
```
