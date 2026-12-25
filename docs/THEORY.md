# Building theories

The other tools read arguments. These build: a puzzle, rival theories
of it, and what tells them apart. No school is built in. Oakeshott's
modes, Quine's one web and Hegel's dialectic are theories to be weighed
like any other.

| Command | Model? | What it does |
|---|---|---|
| `phil/puzzled` | no | whether claims are a puzzle: they cannot all be true, and giving up any one saves the rest |
| `phil/vary` | yes | the question behind a puzzle in general terms, the facts an answer might turn on, and sixteen cases; `-a` more cases, of combinations wanting; `-x` cases of the combinations listed |
| `phil/cast` | no | a question with roles in it, in the words its judges are asked |
| `phil/poll` | yes | each case judged by several judges, alone, blind to the theory, the facts it turns on, the other cases and each other |
| `phil/rulings` | no | rulings, by rule, from what the judges said; what they dispute; and cases torn: alike in every fact and judged differently |
| `phil/refine` | yes | where cases are torn, the fact the question wants |
| `phil/ballot` | no | a blind sheet for people to judge the cases on, and the sheet read back: people go before models |
| `phil/brief` | no | the question and its rulings in words, for a builder; `-s` with the shortest rules that give them |
| `phil/entails` | no | whether statements entail a formula, all and some among them: yes, no, contradictory, or undecided |
| `phil/theorize` | yes | theories of a puzzle, each builder blind to the others; `-a` one that must differ from a theory held |
| `phil/weigh` | no | what a theory does to a puzzle and to judged cases: derives, takes for granted, denies, leaves open; parts that do no work; a theory that only drops a claim |
| `phil/rival` | no | two theories set against each other whatever their terms, and the case that parts them |
| `phil/crucial` | no | the combinations of a question's facts of which theories do not all say the same |
| `phil/carry` | yes | links between a theory and a question it was not made for, and what it then says of its cases; `-x` turned round, the control |
| `phil/merge` | no | several questions and their rulings as one, for a theory of them all |
| `phil/rules` | no | the shortest rules, of all of four facts or fewer, that give a set of rulings; `-d` the cases that would tell most between them, `-t` the shortest as a theory, to weigh beside the rest |
| `phil/trial` | by the others | cases written where theories part and where the short rules do, judged, and the theories weighed on them |
| `phil/wander` | by the others | one order of the above, on its own: puzzle, theories, a dissenter, a trial and the theories built again, then a puzzle in what is left; beside them an account of all its questions, tried on each new one unsettled |

`phil/read` does the asking in all of them: a builder is a reader, in a
name space of its own, and what checks its work is a command (`-c`).
A theory is a logic file: the puzzle's atoms, its own, and postulates
`P1`, `P2`, ... with no conclusion. `phil/wander` is a script; copy it
and change the order.

    phil/wander -r 3 -n 2 -m claude-opus-5-5 -o dir subject

or by hand, from a puzzle:

    phil/vary -o q.logic puzzle.logic
    phil/poll q.logic > verdicts
    phil/rulings -o rulings q.logic verdicts
    phil/brief q.logic rulings > q.md
    phil/theorize -n 3 -r rulings -o t q.md q.logic
    phil/weigh -r rulings q.logic t.1 t.2 t.3
    phil/rival q.logic t.1 t.2 t.3
    phil/trial -o tr q.logic rulings t.1 t.2 t.3    # and build again with tr.rulings too

From the host, `READERS` are the models that build and `JUDGES` those that
judge (`./phil`); in InferNode, what is mounted at `/mnt/reader` and
`/mnt/judge`.

## People's judgements

    phil/ballot q.logic > ana.tsv               # a person fills in answer and why
    phil/ballot -j ana q.logic ana.tsv >> verdicts
    phil/rulings -o rulings q.logic verdicts

A case any person has judged is settled among the people. A single line
`c3`, tab, `person`, tab, `!binding` overrules the models on one case. Two
sheets are ready for reviewers in [bench/review](../bench/review/README.md).

## What has been learnt

From [the first trials](../bench/RESULTS.md#building-theories-24-december-2026):

1. **Agreement is not evidence.** Two builders of two models came to
   agree on every one of six puzzles, and each time both were wrong
   about some case.
2. **Blindness gives samples, not rivals.** Two blind builders of one
   model gave theories the puzzle could not tell apart, four times in
   four. The one told to differ gave a theory the puzzle could tell from
   both, each time.
3. **Without cases a theory need explain nothing.** Of twelve theories
   the loop built on its own puzzles, eight say of the puzzle what it
   says with one claim struck out (`theory/bare`). The new notion was in
   the words. Held to judged cases, builders had to put it in the
   postulates.
4. **Sameness is relative to the puzzle.** Theories that are alike may
   give different reasons and part over a case the puzzle has no word
   for.

5. **Held to cases, theories say something.** The same builder given the same
   puzzle and its rulings wrote principles: a promise gives a reason
   "exactly when someone still holds it and that holder has not released
   it". That they are right of cases they have not seen is
   [not shown](../bench/RESULTS.md#judged-cases-24-december-2026).
6. **A torn pair is worth more than an agreement.** Two cases alike in
   every fact the question had were judged differently by all three
   judges, for a reason they gave alike and the question had no word for.
   No theory in its terms could have been right, however elegant.
   And a torn case must not be dropped quietly: a run left to itself made a
   Gettier case, set it aside as torn, and passed the theory it refutes.
   `phil/wander` now asks for the missing fact first.
7. **A judge must not see what is supposed to matter.** Shown the facts'
   list beside the case, weaker models took it for a list of truths and
   judged another case. Judgement and facts are asked apart, and a
   fact as a question whose answer quotes the words that settle it.

8. **What is hidden in an atom cannot be reasoned about.** Models put "each of them
   is bound" and "some one of them is" as two plain claims, and the
   whole difficulty is between those. A rule now sends such an atom back.
9. **A fact can hide the verdict.** "A gain too small for what it costs" went with
   "wrong" in 27 rulings of 27, and the theories shrank to it. `phil/rulings` says
   when one fact goes with the judgement every time (`rulings/alone`): then read what it
   stands for.

## Roles: holding "every" to a case

A theory says what holds of every promise; a judge judges one. A question can
join them (`phil/vary -w`, or its writer's choice): its atoms are of
individuals, and it says who is in every case, what is given of them, and what
is asked of whom.

    # who p: the promise
    # who a: the one the promise was made to
    # who b: the one who made the promise
    atom	made_to(x,y)	x was made to y
    atom	released(x,y)	y has said that x need not be kept
    atom	binds(x)	x still gives the one who made it a reason to keep it
    # given: made_to(p,a)
    # ask: released(p,a)
    # ask: released(p,b)
    # judged: binds(p)

`phil/cast` puts the words together for a judge ("the one the promise was
made to has said that the promise need not be kept"), who never sees a letter.
`phil/rulings` puts the letters back, and `phil/weigh` asks the prover
whether a theory of all x gives the ruling on p. A theory may not name
p, a or b (`theory/names`): what is right of one must be right of whoever
stands where that one does.

## Trials: a case for where theories part

Cases written before there are theories mostly do not tell the theories apart: several
fit every ruling. `phil/crucial` finds, with no model, each combination
of facts of which one theory says yes and another no, or has nothing to say, or
holds impossible.

That is not enough. Theories built from the same rulings are often wrong
together, and a mistake that the dissenter shares is never tried. On hidden rules,
where the right answer is known, such cases did no better than cases drawn at random
([results](../bench/RESULTS.md#finding-a-hidden-rule-24-december-2026)). So `phil/rules -d` tries every short
rule that gives the rulings, whoever may hold it, and finds the cases that divide
those most evenly.

`phil/trial` has cases written of four of each and judged. Neither the
writer nor the judges are told what they are for, or that there are
theories.

The builders are then given the new rulings with the old. What is left at the
end is short and is the point of it: the combinations on which theories that fit
every ruling still part, and the judges do as well (`N.left`).
`phil/wander` puts it to whoever finds the next puzzle.

**One theory or several.** A theory right of its own question's rulings does no more than the shortest
rule there is, which has no reasons (`phil/rules -t`). Two things it can do that a rule
cannot. It can speak of a question it was not made for (`phil/carry`), and it can join questions by a
law (`phil/merge`, then `phil/weigh` with a `-r` for each):

    phil/merge -o all q1.logic q1.rulings q2.logic q2.rulings
    phil/theorize -r all.1.rulings -r all.2.rulings -o t all.md all.logic
    phil/weigh -r all.1.rulings -r all.2.rulings all.logic t

A law is a postulate in the theory's own notions alone, three or more, that rulings of more than one
question hang on: the prover takes it away and sees which are lost. One name for what each question settles for itself is
not a law, and theories asked only to cover several questions had just that
([results](../bench/RESULTS.md#what-carries-over-24-december-2026)).

Having a law is needed and is not enough. Builders gave one just as readily for three invented rules that
have nothing to do with each other: where there is a ground and nothing defeats it is a form that holds
whatever is poured in, when whoever says what counts as a ground can see the rulings. What
tells is a question whose rulings neither the builder nor whoever makes the links has seen (`phil/carry`).

`phil/wander` therefore keeps an account of its questions. Each new question first tries the account held, which has
not seen it, as it is and turned round; then the account is built again with that question in it. What each account
said of the next question is its record (`account.N.tried`). With `-b` the puzzles are asked for where the account may be wrong.

What a theory gets right of cases chosen because theories part there says
nothing of how often it is right. The cases kept from the builders
(`N.held`) are for that.

## What it cannot do yet

- Theories of all and some are compared by the cases of one individual, or
  of two where an atom relates them, and by their postulates. Two that part only over
  three are called alike.
- A postulate with a some inside an all, over relations, can be beyond
  deciding; the tools then say undecided. "Everyone relies on someone, and
  reliance never comes round" is true only of endlessly many, which no
  trying of cases finds.
- A question with roles in it has the same roles in every case, four at most. What
  a theory says of a case with another party in it is not yet asked.
- The judges are language models. They agree with themselves and largely
  with each other, which may be a habit they share. Until people have judged
  the same cases, a ruling is what these models would say.
- `phil/refine` names a missing fact, and in one of its two trials the judges, asked
  blind, mostly could not say whether it held. A concept that only one
  who knows the answer can apply is not a fact yet.
- Nothing says that a theory is new to the world, only that it is not
  one of those held.
- Nothing says that a theory is true.
