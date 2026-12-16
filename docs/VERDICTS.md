# From a debate to a certified verdict

The aim: point the workbench at a debate (medieval nominalism against
realism about universals, say), have an agent work it, and come back
with a verdict a machine can check, as agents working on open problems
in mathematics come back with proofs Lean checks.

## What can be certified, and what cannot

A proof in mathematics is checkable because its axioms are fixed and
granted.  The same holds here, and only here: what a machine can
certify about a debate is what follows from what.  Three results are
of that kind (`phil/verdict`):

- **common**: from claims both sides grant (and the problem's story,
  held fixed), a claim only one side holds is false.  Binding on both:
  each has granted every premise.
- **self**: a side cannot hold all it holds; from its own claims one
  of them is false.
- **case**: a situation judged possible (by a person; by the problem,
  for its own story; or by a model and a reader of its text alone who
  agree: the certificate says which) in which a general claim one side
  holds fails.  Only a person's judgement makes it binding on a side
  that denies the situation could be.  A case that settles what the
  other side's claims settle in every situation, and what this side's
  claims and the story deny, is that side's thesis put as a situation:
  it assumes the answer in dispute, and counts against no one
  (`verdict/begs`).  A situation is a test when neither side holds its
  answer whatever the situation: Frankfurt's agent responsible,
  Gettier's man not knowing.  A situation in which there is no
  universal man, though both are men, is not one: it is the
  nominalist's thesis, which the realist denies.

And one of the other kind:

- **stands**: a side's claims can all be true together (in the
  story); its certificate is a model of them, found and checked by the
  checker.  It answers a charge that the side is inconsistent, as
  Plantinga's free will defence answers Mackie.

What no machine certifies: that a premise is true, that a reading of a
text is faithful, that a situation could really happen, or that a
cheaper position (fewer entities: Ockham's razor) is the right one.
Where a verdict is undecided the workbench says where the dispute
lies, the claims the sides differ on that nothing both grant decides,
and that is a finding, not a failure.  The nominalist and the realist
both take logic for the arbiter, which is what makes the first two
results binding on them.

## The pipeline as built

| Step | Tool | Checked by |
|---|---|---|
| a problem stated in prose | `claims.md` | |
| its claims written as logic, each pinned to its sentence | the agent (`philosopher` persona) | `prove`'s read-back of each statement beside its sentence |
| the story held fixed, the coherent positions | `prove -p -k` | `prove` (and Z3: `tests/prove_z3_test.sh`) |
| what is open, most valuable first | `phil/agenda` | rules only |
| cases written, attacked by an objector | the agent, the `objector` persona | `prove -k`; `phil/judge`, a reader given only the case's text |
| when the work is done | `phil/drive` against `lib/phil/done` | `wwb/gate` |
| the verdict, each refutation a certificate | `phil/verdict -a` | `tools/verify-certificate`: a parser of its own, Z3, the quotes against the source |
| does it reach known results | `bench/agent` | a person, against `expected` |

## What a debate like nominalism needs that is not built

In the order they would be needed:

1. **Several primary texts, each side's own.**  A side's commitments
   should come from its own works (Ockham's *Summa Logicae*, Scotus's
   *Ordinatio*), each premise pinned to a passage, not from one
   statement of the problem.  `phil/corpus` and `phil/align` read a
   field's works as one; the driver and the verdict work on one
   problem directory.  Wanted: a verdict over a corpus's shared atoms,
   positions as works' commitments (`claims`), citations into each
   work (`phil/canon` resolves Bekker and Stephanus numbers).
2. **Readers in the agent's tool calls.**  The workbench's blinded
   readers (`argue`, `read`, `settle`) are shell scripts, and a tool
   call's `/prog` is its own process's alone, so sh, which waits for
   each process it starts through `/prog`, cannot run there.  The
   agent reads instead, and `phil/judge` (Limbo) reads cases.  For
   texts at the scale of a corpus, independent readers of the texts
   themselves are wanted: a `/prog` in a tool call holding the call's
   own processes (InferNode), or the readers rewritten in Limbo.
3. **Logic enough for the dispute.**  Universals are a dispute about
   predication and what things share: relations, quantifiers over
   individuals and over properties.  `prove` decides propositional,
   modal and monadic first-order logic, and the rest it proves where it
   can or calls undecided; it has no second-order logic.  Its
   quantifiers range over the individuals an argument names, so a
   certificate shows validity over those.  The way to properties
   without a second-order logic is the one metaphysics already uses:
   properties as things, with a relation of instantiating, which keeps
   the dispute in `prove`'s logic.  No outside prover (Lean or another)
   is needed for that; it would be for arguments about every
   individual whatever, or mathematics.
4. **Proofs checked, not decisions repeated.**  Done for the
   propositional core: `prove`'s search is the workbench's own solver
   (phil-sat(1)); a
   certificate carries the clauses (`prove -D`), sat's DRAT proof, and
   the check of it by `drat`, which shares no code with the solver;
   `tools/verify-certificate` checks the proof again itself and checks
   that each statement's clauses say what the statement says, grounding
   each statement itself: `all` and `some` over the individuals the
   clauses name (`c domain`, which must hold every individual the
   argument names), `[]` and `<>` over S5's worlds (`c worlds`, said to
   be enough for S5 or not), the definitions of S5's necessities checked
   to fix what they define.  It decides an S5 argument itself, over
   worlds it counts.  In K, KT and KD, whose worlds `prove` makes as the
   formulas ask for them (Km2SAT), `prove -D` lists the worlds and the
   atoms that stand for each possibility and necessity at each; the
   checker takes from those lines only the shape, holds it to a tree,
   each witness a world of its own below the world it is met at, builds
   every binding itself from its own reading of the formulas, and
   checks that each group of clauses follows from what it built.  Over
   any such shape the bindings are sound, so a proof refuting the
   clauses refutes the argument; a KD proof passed off as a K argument's
   is refused.  It decides these arguments itself too, by the standard
   translation, and reads a consistent set's model from sat's
   assignment, evaluating every premise in it.  What is left: s5kd,
   decided and proved but not linked; and a certificate shows validity over the individuals it
   names, which is validity outright only where `prove` says the case
   is decided (`argue/proved`), Z3's decision of the argument being the
   independent word on the rest.
5. **Readers of more than one kind.**  Every reader is a model of one
   family today.  Agreement across model families, and the rule-based
   reader (`phil/skeleton`), counted apart, would make a reading's
   faithfulness evidence rather than assertion.
6. **Compute.**  A debate of a few dozen claims across a handful of
   works means many rounds of an agent, an objector and readers, and
   many runs to see that a verdict is stable across them.  The tooling
   runs unattended (`phil/drive`); the cost is the model's.

## How to tell it works

`bench/agent` gives the agent problems whose results are settled
(Frankfurt, Gettier, Mackie's problem of evil) as prose alone, and
`expected` says what the literature settles.  A run is good when the
agent reaches the known positions, its cases are the known moves, the
verdicts it certifies are ones the literature accepts, and every
certificate verifies.  A debate is ready for the workbench when the
benchmark of its kind (problems whose answer is known) passes first.
`bench/agent/universals` is the first of the other kind: the problem
of universals, which the literature does not settle.  Its first live
runs found the gap `verdict/begs` closes: the objector "refuted" the
realist with cases that simply had no universal in them, judged
possible by a reader to whom a world of singulars reads as easily as
any other.  A later run showed two more ways a side was lost: `phil
cases` still counted such a case while the work went on, and the agent
narrowed both sides to escape it before the verdict set it aside; and
`phil judge` could not read atoms with places, so the agent rewrote the
claims as plain atoms, in which Abelard's argument cannot be put.
`cases` now sets the case aside as `verdict` does (`cases/begs`), and
`judge` reads atoms with places instance by instance.  Two more runs
found two more: a case whose parts the realist's claims each give, and
which the nominalist denies only together (the universal wholly in
Socrates and wholly in Plato), was tested a part at a time and passed
(the parts are now taken together); and the agent narrowed the realist
in its own name (`agenda/changed` now says so, from `dir/sides`).  The
fourth run kept both sides as stated, wrote with properties as things,
and set three cases aside as begging.  It still "refuted" the realist,
with cases that put the nominalist's or the conceptualist's answer as
a situation (man truly said of both with no common nature).  The
begging test does not catch them, because the agent's nominalist
states no bare thesis that there are no universals.  All three are
judged possible only by models, and the agenda says a person should
judge each.  In metaphysics, whether such a situation could be is the
question in dispute, and a person's judgement is what decides it.  With
those set aside the first run's verdict was that realism and
nominalism are undecided, the dispute named (the realist's claim that
what is predicated of many is one thing common to them, against the
nominalist's that whatever exists is singular), and the one refutation
it certifies is within nominalism.

With properties written as things (`inst(x, f)`, a domain naming the
individuals and the properties, the sides' principles as claims with
`all` and `some`), the same tools decide the part of the dispute that
the literature does settle: `tests/data/inquiry/abelard` has William
of Champeaux's material-essence realism (the universal man one thing,
wholly present in each man) refuted from what both sides keep, as
Abelard refuted it (one thing wholly in Socrates in Rome and in Plato
in Athens is in two places), and the certificate checked outside
InferNode with its clauses linked over the five individuals.  The
philosopher persona is told to write disputes about what things share
this way.  Moderate realism against nominalism stays undecided: the
dispute there is over parsimony and what grounds resemblance, which no
argument from shared premises reaches.
