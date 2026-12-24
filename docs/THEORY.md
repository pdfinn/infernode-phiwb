# Building theories

The other tools read arguments. These build: a puzzle, rival theories
of it, and what tells them apart. No school is built in. Oakeshott's
modes, Quine's one web and Hegel's dialectic are theories to be weighed
like any other.

| Command | Model? | What it does |
|---|---|---|
| `phil/puzzled` | no | whether claims are a puzzle: they cannot all be true, and giving up any one saves the rest |
| `phil/theorize` | yes | theories of a puzzle, each builder blind to the others; `-a` one that must differ from a theory held |
| `phil/weigh` | no | what a theory does to a puzzle and to judged cases: derives, takes for granted, denies, leaves open; parts that do no work; a theory that only drops a claim |
| `phil/rival` | no | two theories set against each other whatever their terms, and the case that parts them |
| `phil/wander` | by the others | one order of the above, on its own: puzzle, theories, a dissenter, then a puzzle in what is left unsettled |

`phil/read` does the asking in all of them: a builder is a reader, in a
name space of its own, and what checks its work is a command (`-c`).
A theory is a logic file: the puzzle's atoms, its own, and postulates
`P1`, `P2`, ... with no conclusion. `phil/wander` is a script; copy it
and change the order.

    phil/wander -r 3 -n 2 -m claude-opus-5-5 -o dir subject
    phil/theorize -n 3 -r rulings -o t puzzle.md puzzle.logic
    phil/weigh -r rulings puzzle.logic t.1 t.2 t.3
    phil/rival puzzle.logic t.1 t.2 t.3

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

## What it cannot do yet

- It compares theories in propositional logic only, by trying every
  case. A theory about *every* promise wants quantifiers, and there a new
  term need not be one that can be spelled out in the old.
- The puzzles it finds have no judged cases. Next: a finder of cases
  that differ in the features a theory turns on, judged by a person, or
  by readers apart from the builders and marked as such.
- Nothing says that a theory is new to the world, only that it is not
  one of those held.
- Nothing says that a theory is true.
