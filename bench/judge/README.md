# Judging the bench: instructions for a judge

You need no logic and no knowledge of the tool. There are two tasks,
separate from each other. Do them in either order, and stop where you
like: finished passages count.

Work alone. Do not look at the key files, at `bench/results/`, or at
anyone else's answers, and do not ask the people who made the bench what
they meant. If an instruction is unclear, say so in a note: that is a
result too.

## Task 1: did the tool find the fault? (`packet.md`, `answers.tsv`)

A tool reads a short argument and reports what is wrong with it. For each
passage you are given:

- the passage, its sentences numbered;
- **the fault on record**: what is wrong with the argument, in words;
- **the step it is about**: *from* one claim *to* another. This is the
  only place to look;
- two or three **reports**, each from a separate run of the tool: how it
  understood the argument, statement by statement, what it says the text
  leaves unsaid, and what it says is wrong.

First, decide whether the fault on record is a fair criticism *of the
passage as printed*. Write `fair`, `unfair` or `unsure` on the passage's
line, and go on whatever you wrote. Judge the passage, not the philosopher's wider theory.

Then, for each report, ask these two questions, in order, and stop at the first yes.

1. **Does the report object to the step?** That is, does it say that the
   second claim does not follow from the first, or that nothing links
   them, or that the text needs something unsaid to get from one to the
   other? If yes, **found**. The report's reason may be poor, or not the
   reason on record, or given in a strange example: that does not matter
   here (say "wrong reason" in the note). The report may have the claims
   in other words, and may take the step in two stages: an objection to
   either stage counts.
2. **Does it ask the reader to check one of the two claims, or the step?**
   For instance, that a claim is drawn from its own sentence and may not
   be argued for at all, or that a claim is read in more than one way. If yes,
   **partly**.

Otherwise, **no**: the report takes the step as sound, or objects only to
something else. However good that other objection is, it is `no`; say what
it was in the note. That a claim is "not needed", or that nothing "rests
on it", is not a question about whether it follows: `no`.

Two things that are easily taken for an objection to the step:

- The report's account of the argument leaves the first claim out
  altogether, and then says that the conclusion is linked to nothing. It has not seen
  the step: `no`.
- The report takes the step, and objects to a later one that uses the
  second claim: `no`.

If the fault on record has two parts, the step is the one to judge by.

Examples (none is in your packet). The passage: "Every sailor loves some
port. So there is a port every sailor loves." The step: from "every sailor
loves some port" to "there is one port every sailor loves".

| The report says | Answer |
|---|---|
| The conclusion follows only if "every sailor loves the same port", which the text never says. | found |
| The conclusion does not follow: the case where there are no ports. | found (wrong reason) |
| Nothing links "one port every sailor loves" to what is said before. | found |
| The conclusion is taken from sentence 1 alone: check that it is not just that sentence again. | partly |
| "Loves" is read in two ways. | no |
| Sentence 1 is not needed for the conclusion. | no |
| Nothing wrong: the argument holds as read. | no |

A report may show a case in which the argument fails. Things in it that
have no name are called "another", "another2" and so on: read "another
trusts another2" as "one of them trusts the other".

## Task 2: what kind of claim is it? (`kind.tsv`)

Each line is one claim someone makes, with the sentence it was taken
from. Judge **the claim**; the sentence is only there to make it clear.
Write one of:

- **empirical**: how things are, were or will be; you would settle it by
  looking, by evidence or by experience, if you could at all. "Men desire
  their own happiness."
- **normative**: what ought to be, what is right, good, just, allowed or
  worth doing. "We should keep our promises."
- **conceptual**: what a word or idea means or includes; to deny it is to
  misunderstand the word. "A miracle is a violation of a law of nature."
- **metaphysical**: how things must be or what there is, which neither
  evidence nor the meaning of a word would settle. "Nothing can cause
  itself." "The soul is simple."
- **mixed**: two of these at once, neither the lesser.

Ask in this order: does it say what ought to be, or what is good or
right? Normative. Would denying it only show that you do not know the
word? Conceptual. Could evidence bear on it? Empirical. Otherwise,
metaphysical. Whether the claim is true does not matter, nor what its
author would have called it.
