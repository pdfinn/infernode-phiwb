# Working a debate with the Philosopher's Workbench

This is a guide for someone who has a philosophical dispute and wants to
know what the workbench can settle about it. It covers running a
problem, reading the verdict, checking the certificates yourself, and
what a verdict does and does not mean. Building and the parts of the
workbench in detail are in the [README](../README.md); the design of the
verdicts is in [VERDICTS.md](VERDICTS.md).

## What it does, in one paragraph

You state a problem in plain English. An agent writes the claims as
logic, names the positions people hold, and looks for counterexamples
(cases); a second agent, the objector, attacks whatever stands; a third
reads each case's text alone and says whether it could happen. The
agents propose; rules decide. At the end `phil/verdict` says, for each
pair of positions, whether one is refuted and how, or whether they are
undecided and on which claims they part. Each refutation comes with a
certificate: the argument, each premise traced to its sentence, the
clauses it was decided on, and a proof that a checker sharing no code
with the solver verifies. You can check any certificate on your own
machine.

## Running a problem

After installing (README, "Installing"), inside InferNode, with a model
at `/mnt/llm` (InferNode's own setup, an API key, a local model, or the
Claude CLI through `tools/claude-gate` in the InferNode tree):

```
run /n/local/path/to/infernode-phiwb/philns
mkdir -p /n/work/universals
cp /n/local/path/to/claims.md /n/work/universals/
/dis/veltro/tools9p.dis read list write edit phil &
/dis/veltro/veltrosrv.dis -A -p /n/work
phil/drive -n 10 /n/work/universals
```

`claims.md` is the problem as you would put it to a colleague: the
claims each side makes, the facts both accept, and the question. Keep
it short and say who holds what. `bench/agent/*/claims.md` are
examples.

The driver runs until the rules have nothing left the agent can close
and the objector's last attack has changed nothing, or until its rounds
run out. It then prints what only a person can settle, the verdict, and
the philosopher's report. A run of ten rounds takes from ten minutes to
an hour, and costs what that many model calls cost.

## Reading the verdict

Each line of the verdict is one of these:

- `verdict/common: X refuted`: from claims both sides keep (and the
  facts of the problem, held fixed), a claim only X keeps is false.
  Binding on both, since each granted every premise.
- `verdict/self: X refuted`: X's own claims cannot all be true.
- `verdict/case: X refuted`: a situation judged possible (by a person,
  or by the agent and an independent reader who agree) makes a general
  claim of X false.
- `verdict/stands: X`: X's claims can all be true together; the
  certificate is a model of them. This answers a charge of
  inconsistency; it does not show X true.
- `verdict/undecided: X Y`: nothing both grant decides between them;
  the line names the claims they differ on. That is where the dispute
  is, and where an argument would have to be made.
- `verdict/begs: case C ...`: a case was set aside because it is one
  side's thesis put as a situation (a world with no universal in it,
  offered against the realist). It assumes the answer in dispute.
  `phil cases` sets such a case aside while the work goes on too
  (`cases/begs`), so a side is never narrowed to escape one.

`phil agenda DIR` lists what is still open. The items `agenda/model-only`
and `agenda/disputed` are cases only models have judged, or whose
judges disagree: a person should read them. To judge one, read
`cases/ID/text` and add a line to `cases/ID/verdicts`, its fields
separated by tabs:

```
possible	1	hand	your-name	why it could happen
possible	0	hand	your-name	why it could not
```

A person's line outweighs the models'.

## Checking a certificate yourself

Certificates are under `DIR/verdict/A-B/N`. On the host, with Python 3
and `pip install z3-solver`:

```sh
tools/verify-certificate DIR/verdict
```

For each certificate it:

- reads `argument.logic` with a parser of its own and decides it with Z3;
- decides the TPTP translation (`argument.p`) too;
- checks the DRAT proof (`argument.drat`) step by step against the
  clauses (`argument.cnf`);
- checks that each statement's clauses say what that statement says,
  grounding quantifiers over the individuals the certificate names and
  S5's operators over its worlds;
- finds each quoted premise in the source at the characters cited.

A premise, a clause, a step of the proof or the source changed afterwards
fails. With `drat-trim` on your PATH you can check the proof a third
way: `drat-trim argument.cnf argument.drat`.

## What a verdict means, and what it does not

- **A refutation is relative to its premises.** `verdict/common` shows
  that X cannot keep what both sides grant and its own claim together.
  If a premise both grant is false, the refutation goes with it. The
  certificate shows you every premise and where it came from.
- **A case is only as good as the judgement that it could happen.**
  When a person has judged it (`hand`), that is their judgement. When
  only models have, it is counted, but listed for a person to read;
  the reader is a model of the same family as the agent, so their
  agreement is weaker evidence than it looks.
- **The logic is the reading's.** The agent writes the claims as logic,
  and the reader checks that a case's logic says what its text says.
  Whether the claims as written are faithful to the authors is for you
  to judge; the premises file quotes each one beside its formula.
- **Quantifiers range over the individuals named.** A claim with `all`
  is decided over the individuals the problem names, and a few `prove`
  adds (each certificate lists them). That is validity outright only
  where `prove` reports the case decided (`argue/proved`); Z3's
  unbounded check in `verify-certificate` is the independent word on
  the rest.
- **Undecided is an answer.** For most live debates it is the honest
  one: the tools locate the disagreement exactly; they do not settle
  what argument has not.
- **No verdict says a side is true.** The strongest claim is: this side
  cannot hold all it holds, given what both accept.

## Known gaps

- In s5kd (S5 and KD at once) the proofs are checked but the clauses
  are not linked back to the argument by the checker; in every other
  logic they are.
- The independent reader is the agent's model unless another is mounted
  at `/mnt/reader` (`llmsrv -m /mnt/reader -b openai -u
  http://127.0.0.1:11436/v1` on codex-gate; `bench/agent/run.sh` does
  it with `READERURL`). Mount one: a model that judges its own cases
  shares its own blind spots.
- The test for a case that begs the question sees only what the sides'
  claims say.  A side formalized without its bare thesis (a nominalist
  with no claim that there are no universals) lets a case that puts
  that thesis as a situation through.  In metaphysics, judge
  model-only cases yourself before taking a verdict that rests on them.
- A run is a few rounds of a few model sessions; it finds the moves the
  literature knows on the benchmark problems, but it is not a substitute
  for reading the literature.

## When something goes wrong

- `phil/drive: no agent at /mnt/veltro`: start veltrosrv as above.
- `no phil tool at /tool`: run `philns` before `tools9p`.
- The objector's cases do not appear to the philosopher: veltrosrv was
  started without `-A`.
- `cannot load /dis/phil/lib/sat.dis`: the workbench is not built, or
  `philns` was not run: `mk install` in this tree, then `run philns`.
