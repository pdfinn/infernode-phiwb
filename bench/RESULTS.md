# Results

**No person has judged any run here.** Where these results say a run was
judged, it was Claude's judgement: the assistant that built the tools and
wrote the gold, reading each run against it, and a model of the same
family as the reader. Until 24 December 2026 this file said "by hand",
which was wrong. The counts by rule (`score.py`) are not affected. What a
person needs to judge the runs is in [judge/](judge/).

## The run of 19 October 2026

Claude Opus 5.5 (`claude-opus-5-5`) through the Anthropic API, reading
with `lib/phil/argue` at `a036b21b8816`, judged by `phil/prove` as of
commit `0491dbe`. The gold set read with `argue -n 3 -k 3` (three runs,
three readings each), the breadth sample with `-n 2 -k 3`, the pairs
with `-k 3`. 1,397 calls, 2.53 million tokens in and 0.99 million out
(about $30 at list price); none failed. The readings and the tools'
output are in [results/2026-10-19/](results/2026-10-19/); Claude's
judgements are in [results/](results/).

In short: the tools find a fault that is a missing step, a bridge the
text needs and never states, nearly every time, and say a valid
argument is valid 23 times in 24. As first run they did not find a
word used in two senses, a shift in the scope of "necessarily", or an
"every ... some" turned round: the readers settled each ambiguity
silently, one way. Attributions are marked accurately. What the prover
says about a sentence beyond its verdict is too noisy to count as a
finding on its own.

A change to the prompt made from those misses, and run again the same
day ([below](#the-prompt-changed-48e3990c5a0a)), turned the "every ...
some" case into a finding, had every reader name the scope of
"necessarily", and drew no new false alarm; the equivocations were
still not found. A step of its own for them, `phil/senses`
([below](#two-senses-philsenses-f4c9d13865f3)), names the shift in
about two runs of three, on the gold set and on five held-out
passages alike, and in the breadth sample's 1,112 claims finds none.

## The gold set

The counts `score.py` gives are not the result. Read side by side, every
class draws findings at much the same rate:

| Class | Runs | Verdict 0 | A finding other than an assumption | Any finding of a fault | Located, gold sentence not the conclusion's |
|---|---|---|---|---|---|
| inference | 39 | 9 | 31 | 37 | 9 of 18 |
| equivocation | 15 | 2 | 13 | 14 | 5 of 12 |
| valid | 24 | 1 | 17 | 24 | - |

A valid passage draws a finding of some fault as often as a faulty
one, so "something was found" says nothing; and a finding about the
conclusion is reported at the conclusion's sentence, which is the gold
sentence of eight passages of thirteen, so "located" there is free.
The verdict is the only automatic measure that tells the classes apart
(9 in 39 against 1 in 24).

So Claude judged every run: did it put in front of its reader the
step the gold names, as an assumption that is that step, a failure
whose case is that step, or a question about it?
[results/gold-judged.tsv](results/gold-judged.tsv) has each call and
why.

| Class | Runs | Found | Partly | Missed |
|---|---|---|---|---|
| inference, 13 passages | 39 | 18 | 6 | 15 |
| inference, less the three whose gold the run disputed (below) | 30 | 18 | 6 | 6 |
| equivocation, 5 passages | 15 | 0 | 2 | 13 |

| Class | Runs | Valid | False alarm |
|---|---|---|---|
| valid, 8 passages | 24 | 23 | 1 |

**Found, in every run or nearly.** The step Aquinas's reply to the
ontological objection denies (from existing in the understanding to
existing in fact); Aristotle's function argument (crafts and organs
have a work, so man has one) with nothing to carry the analogy;
Descartes's real distinction, from what can be supposed to what is,
shown invalid with its case; Hume on miracles, the unstated premise
that what is not observed has uniform experience against it; Locke's
unstated general premise for property; Mill's composition (two runs
of three); the third way's quantifier shift (two of three), written as
the step the text needs.

**Partly.** The first and second ways: every run flags that the
conclusion's own sentence names God (`own-sentence`), not that the
regress premise is only asserted, which the readers rightly read as a
premise stated.

**Missed.** Boethius's modal scope: every reader wrote the sentence's
"if God foresees it, it must necessarily happen" as foresees → □happens,
which is what it says, and nothing asks whether it should be
□(foresees → happens). Every equivocation: the prompt says the same
claim in other words is the same atom, and the readers gave each word
one sense.

**The false alarm** was a reading that had the assumptions it needed
but left them out of the `from` of the steps that use them; the tool
said so.

**Gold disputed by the run.** Three passages are scored as missed in
every run, and the readings make a case that the gold is wrong for the
passage as given, not the tools:

- `aristotle-chief-good`: in Chase's translation the sentence says that
  "that which all things aim at" is a fair description of the Chief
  Good; it does not plainly assert one good that all things aim at,
  which is what the quantifier-shift charge needs. (Withdrawn: under
  the changed prompt every reader took it to assert that, and the
  prover found the shift. The gold stands.)
- `descartes-cogito`: the passage concludes that the cogito may be
  accepted as a first principle, and states the cogito; its inference
  is not the passage's argument.
- `aquinas-fourth-way`: the gold calls the Platonic premise (the
  maximum in a genus causes all in it) illustrated only; S4 states it,
  and the readers read it as stated.

They are left as they are, and the last two are the first to revise.

## The breadth sample

100 passages, two runs each. Every passage was read; none failed.

| Measure | Value |
|---|---|
| Runs, by verdict | valid 182, not valid 18 |
| Passages whose runs agree on the verdict | 90 of 100 |
| Statements the three readings of a run agree on, on average | 63% |
| Statements per reading, median | 8 |
| Readings with a `says` line | 26 of 200 |
| `kind` fields | empirical 279, conceptual 138, normative 51 |

**Attributions.** 43 `says` lines, every one checked against its
passage: all are reports of the one named (Paul in Aquinas, Socrates
in the *Politics*, Bellarmine in Hobbes, Epicurus in Epictetus, Mill
quoted by James, Dr. Johnson in *On Liberty*, Bentham's "secondary
evil" in Sidgwick, and so on). Every passage with a reporting cue
("says", "according to", "maintains that" and the like) was read too:
no claim given as a named person's was left unmarked. One anonymous
report ("It has been said, that a legislator ...", *Politics*) was not
marked; the prompt asks for a name. The two runs of a passage do not
always both mark a report (Sidgwick on Bentham, Hume on Hesiod).

**Noise.** `argue/negation` was the commonest finding (206 in the kept
readings), most of it one fault: a sentence with "no" or "nothing" in
it, read as several statements, had every statement without a denial
reported. Fixed in `30ccaf7`; on the same readings it now gives 96, no
verdict changes, and every removed finding sampled was a denial of
something the statement does not speak of. `argue/unfaithful` fires in
dialogues where a claim is put in a question and granted in the reply
("HYL. No one can deny it."): the reader cites the reply, whose words
are not the claim's. Not yet fixed.

The 18 verdicts of not valid are not yet read against their passages.

## The pairs

Three commentaries read against the passages of their source they
report, the source's atoms given to the commentary's reader, then
`phil/corpus`. 13 claims reported as the source's:

| | Count |
|---|---|
| held: the source's reading entails it | 7 |
| flagged `claims/misattributed`: neither it nor its denial follows from the source as read | 6 |
| `claims/contradicts-source` | 0 |

Every claim held is one the source makes. Of the six flagged:

- one is the tool's: Locke says in the excerpt that "words become
  general by being made the signs of general ideas", but `argue` reads
  a passage as one argument with one conclusion, and the source's
  reading kept the first paragraph's argument and left the claim out;
- two are claims the source makes elsewhere than in the excerpt (that
  brutes reason only in particular ideas, *Essay* II.xi.11; Kant's
  formula as the ground of obligation);
- three are the commentator's reconstruction of the source: Berkeley's
  "this supposition, that the making use of words implies the having
  general ideas", and Sidgwick's "he must be understood to mean".

So `phil/corpus` held the commentaries to the text it had, correctly.
What it lacks: a source read as everything it asserts, not one
argument; and a name for "the source as read does not say it" that is
not "misattributed", which says more than the tool knows.

## The prompt changed (48e3990c5a0a)

From what the gold set missed, `lib/phil/argue` went from
`a036b21b8816` to `48e3990c5a0a`: a word in two senses is two atoms,
and the reader says which word shifts; "if p, then necessarily q" read
one way is said to be readable the other; the order of all and some is
kept, with relations of two places; a step names the assumptions it
needs. The examples in the prompt are not from the bench. Run the same
day with the prover as of `30ccaf7`: the gold set again (`-n 3`), the
eight passages of the last prompt check, and one breadth passage from
each work (`-n 2`). 711 calls, 1.44 million tokens in and 0.50 million
out (about $16); none failed. Output in
[results/2026-10-19-48e3990c5a0a/](results/2026-10-19-48e3990c5a0a/);
judged in
[results/gold-judged-48e3990c5a0a.tsv](results/gold-judged-48e3990c5a0a.tsv)
by the same rule as before.

| Class | Runs | Found | Partly | Said by the reader only | Missed |
|---|---|---|---|---|---|
| inference, before | 39 | 18 | 6 | 0 | 15 |
| inference, after | 39 | 21 | 4 | 3 | 11 |
| equivocation, before | 15 | 0 | 2 | 0 | 13 |
| equivocation, after | 15 | 0 | 5 | 0 | 10 |
| valid, before | 24 | 23 valid | | | 1 false alarm |
| valid, after | 24 | 24 valid | | | 0 |

- **Every ... some.** Every reader of `aristotle-chief-good` wrote the
  premise as each pursuit aiming at some good and the conclusion as
  some good aimed at by all, in a relation of two places, and the
  prover found it invalid with its case: three runs of three, against
  none.
- **Scope.** Every reader of Boethius wrote the sentence's narrow
  scope and said in a comment that it could be read as the necessity
  of the whole conditional, "the argument turns on this". No finding
  of the tool's says so: a comment is for the person, and the readings
  agree on the formula, so nothing is asked. Counted as said by the
  reader only.
- **Senses.** No reader split a word in the five equivocations. Two
  readings of Mill's proof said that "desirable" changes its sense,
  the second half of that passage's gold. The equivocation runs found
  in part rose from two to five, all through an assumption that
  bridges the shift without naming it.
- **What did not change.** The eight passages of the last prompt check
  kept every verdict and every finding made in all three runs. The
  critic's report of Locke (S4) was read as an objection to Hobbes in
  two runs of three, not as Locke's claim, which loses
  `claims/attributed-unread` on it in a corpus. In the 25 breadth
  passages the verdicts are as often not valid as before (4 runs of
  50 both times); five passages changed a verdict, in both directions,
  as two runs of one passage do (10 of the first run's 100 passages
  disagreed with themselves). Readings agree a little less (63% of
  statements against 68%), fewer premises carry a `kind` (89 against
  120), and three passages lost a `says` line in one run.

The prompt was changed to answer this gold set's misses, so the gains
on it are a development result, not a test: a held-out set of
equivocations and scope shifts is what would show them general. The
change is kept: it found what it was meant to and cost nothing
measured elsewhere beyond the run-to-run noise, except the critic's
report and the fewer `kind` fields, both small.

## Two senses: phil/senses (f4c9d13865f3)

Equivocation was missed in every run of both prompts: a reader writes
each word in one sense, and with `-k` the later readers must use the
first reader's atoms, so a merged sense is never split. `phil/senses`
asks the question on its own. Each atom more than one statement uses
is put to a model afresh, with the statements in words: one sense
throughout, or two, and which statements take the second? The model
does not judge the argument. The prover does: the atom is split for
those statements and the argument proved again; valid as read and
invalid split is `argue/equivocates`, with the case. It was first run
on the kept reading by `argue -e`, a flag since taken out: a reading
is checked by `phil/senses` after `phil/argue`, as by `phil/prove`, and
the bench composes them. Run the same day: alone, on the gold set's
readings made with `48e3990c5a0a` and on the breadth sample's 200; and
`argue -e -n 3` on [heldout/](heldout/), five equivocations the
literature names in texts the bench had not used, none of them seen
while the step was written. 389 calls, 0.77 million tokens in and 0.15
million out (about $6); none failed. Output in
[results/2026-10-19-senses/](results/2026-10-19-senses/); every run
judged by Claude in [results/senses-judged.tsv](results/senses-judged.tsv).

| Set | Runs | Found | Named | Related | Missed |
|---|---|---|---|---|---|
| gold equivocations, before (both prompts) | 15 | 0 | 0 | 0 | 15 |
| gold equivocations, `phil/senses` | 15 | 8 | 2 | 0 | 5 |
| held-out equivocations, `argue -e` | 15 | 7 | 2 | 2 | 4 |

Found is `argue/equivocates` on the word the literature names, or one
carrying the same shift; named is `argue/two-senses` on it where the
reading was not valid as read, so splitting it decides nothing.

- **Found.** Berkeley's master argument, "unconceived" as the act of
  conceiving and as what is conceived, in every run; *Principles* 4,
  "perceive" as what is immediately present to sense and as the houses
  and rivers the senses are aimed at (two of three); *Republic* I, "live
  well" as faring well and as functioning well, at S16, the gold
  sentence, in every run. Held out: *Republic* I on pleonexia, "desiring
  more" as grasping at gain and as outdoing in a craft, in every run;
  the *Gorgias*, "evil" and "pain" as worse for the doer and as harmful
  to someone, Vlastos's objection, in every run; the *Euthydemus*, "be"
  as ceasing to exist and as ceasing to be ignorant (one of three).
- **Named, not decided.** The Meno's "know" (two runs), and the
  *Euthydemus*' "learn", Socrates' own diagnosis, and "knowing": the
  readings were not valid as read, so the split changes nothing.
- **Missed.** The *Phaedo*'s opposites (every run), and two runs each of
  two *Euthydemus* sophisms, whose readers answered one sense for
  every claim.

**False alarms.** On the eight valid passages, two runs of 24 flagged
"infinite" in Aquinas's objection from evil (unbounded in extent, as a
contrary that leaves no room for its opposite; unlimited in perfection,
as God's goodness is): not the gold's dispute, but a charge commonly
made against the objection. On the thirteen inference passages, five
findings, each a defensible statement of the gold's own fault (the
second way's "first", the third way's "could have been", Mill's
"desirable"). On the breadth sample, 194 readings had a claim used
twice, 1,112 claims in all: every one was answered one sense, and no
finding was made. Every finding, read against its passage, is one Claude
judged defensible; none names a shift the text does not make.

So the gap is mostly closed: from none to about two runs in three
naming the shift, held out as well as on the gold, with no false alarm
in the breadth sample. The step costs one call a run.

**A second asker.** Every reading was asked again, by a model afresh
(287 calls, about $3.50; in `ask2-*`). The two askers agree on whether
the argument equivocates on 289 readings of 293 (all 200 of the
breadth sample's), and where they differ it is the first that found
the shift and the second that did not, four times. Splitting where
either says two would have found nothing more: what the step misses is
not chance in the asking. It is in the reading, or in the text. The
*Phaedo*'s asker, in every run, wrote that living and dead "could be
read as contradictories rather than contraries", and answered one
sense because the text says, at S23, that they are opposites with a
process between: it took the extension for a false premise the text
asserts, not a word that shifts, which is a reading the gold could
have allowed. A second asker is not worth its call.

## Bridges between senses (b350a3107fa4)

Of the 13 runs `phil/senses` did not find, six had the shift between
two claims, not within one: the reader had given the two senses two
atoms and written the move between them as a premise, and the asker,
asked only whether each claim kept its sense, said in a comment that
the shift was there ("it lies between two claims, joined by P4") and
answered one sense. The model saw it; the question had no place for
it. So `lib/phil/senses` asks a second question: does a premise or
assumption take a word from one sense to another? The prover decides
such a bridge as it decides a split: taken out (its formula made
always true), does the argument still hold? Needed is
`argue/equivocates`, at the bridge. The asker is now given the whole
argument in words. Run on the same readings as before: 293 calls,
0.78 million tokens in and 0.11 million out (about $5). Output in
[results/2026-10-19-senses-b350a3107fa4/](results/2026-10-19-senses-b350a3107fa4/);
judged in
[results/senses-judged-b350a3107fa4.tsv](results/senses-judged-b350a3107fa4.tsv).

| Set | Runs | Found | Named | Related | Missed |
|---|---|---|---|---|---|
| gold equivocations, without bridges | 15 | 8 | 2 | 0 | 5 |
| gold equivocations, with bridges | 15 | 8 | 1 | 0 | 6 |
| held out, without bridges | 15 | 7 | 2 | 2 | 4 |
| held out, with bridges | 15 | 9 | 3 | 1 | 2 |

- **Gained.** The *Euthydemus*' "be" sophism, found in one run of
  three before, is found in all three, each time at the premise that
  takes "be" from no longer being ignorant to no longer existing; the
  "knowing" sophism is named at its bridge in two runs (missed before;
  the readings were not valid as read, so nothing is decided); the
  *Phaedo*'s "opposites", contradictories against contraries, found
  for the first time (one run); Socrates' own diagnosis of "learn" in a
  third run. Most findings on the *Republic* and the *Gorgias* now come
  twice, as a split claim and as its bridge.
- **Lost.** Three runs found before are not now (Berkeley's master
  argument once, the *Gorgias* once, the Meno's "know" named once):
  asked again, a model does not always answer alike, and with the
  longer question it did not here. Over the 30 runs, found rises from
  15 to 17 and missed falls from 9 to 8; the gain is where bridges
  were the reason, and the losses are of the size the run-to-run
  variation already shows.
- **False alarms.** On the valid passages, two runs of 24 again: the
  objection from evil's "infinite", and Philonous's "pain" in
  Berkeley's heat-pain argument, a quality that causes pain against
  feeling it, the charge commonly made against that argument. On the
  breadth sample, one finding in 200 readings, and a defensible one:
  in the *Consolation*, an assumption moves "counted among thy
  possessions" from "a good to thee" to "belonging to thee", and the
  vicious-servant horn shows only the first.

Kept. A bridge named in a reply (R1) is not yet tested: one reading
of the "knowing" sophism put the move there.

`argue -e` was taken out with this change: a tool that runs another
under a flag is the thing "cat -v considered harmful" warns against.
`phil/senses` reads a reading, any reading, as `phil/prove` does;
`bench/senses.sh` composes it after `phil/argue`.

## Scope: phil/scope

Every reader of Boethius wrote that "if God foresees it, it must
necessarily happen" could be read either way, and no finding said so.
The two readings, the necessity of the consequent (p → □q) and of the
consequence (□(p → q)), are formulas the prover can write itself, so no
model is needed: `prove -s n` writes a reading with its nth such scope
turned over (and `-S` every one at once, where two premises each give
what the other does); `phil/scope` proves each again and says
`argue/scope` where the verdict turns. A reading with the necessity on
the whole that holds is not marked; a premise read as conceptual is
taken as necessary, so that a conceptual antecedent does not make a
difference without a distinction. The same for ought, narrow scope and
wide. It was run, at no cost, over every reading already made, and on a
held-out set: four objections in the *Summa* that argue from God's
knowledge, will or providence to necessity, each answered by Aquinas
with the composite and divided sense or conditional necessity, read
live with `argue -n 3` (48 calls, about $1). Judged in
[results/scope-judged.tsv](results/scope-judged.tsv); output in
[results/2026-10-19-scope/](results/2026-10-19-scope/).

| Set | Runs | Found | Missed |
|---|---|---|---|
| Boethius, the gold set's scope shift, both prompts | 6 | 6 | 0 |
| held out, the *Summa*'s four | 12 | 10 | 2 |

- **Missed**, both by the reading: one wrote "must necessarily be" as
  a predicate, `necbe(x)`, and one wrote the necessity into its atoms'
  names; with no □ there is no scope to turn. The readers of the other
  ten wrote the scope as the sentence has it and said, in a comment,
  that the objection needs that reading; the tool now says so too.
- **On the other passages** (156 gold readings, 200 breadth): every
  finding is a real dependency of the argument on a necessity or ought
  read on a consequent. Five of necessity are in an assumption the
  reader added (Aquinas's first way, Berkeley's *Principles* 4), two in
  Aristotle's "there must necessarily be as many forms of government",
  a necessity of the consequence read on the consequent. Nine are of
  ought: "if the young need sustaining, the union ought to last", the
  narrow reading every argument from facts to duties takes. Real, but
  everywhere in such arguments; a person may want to filter them.

Two of the misses Boethius's readers made at first were fixed on the
way: a necessity nested in a consequent (p → (q → □r)), and the claim
written as ◇¬q → ¬p, which says the same as p → □q.

## The pairs again, sources read for their claims

The first pairs run lost one report to the tool: Locke says in the
excerpt that "words become general by being made the signs of general
ideas", but `argue` read the source as one argument and left the claim
out. `phil/claims` reads a document for everything it asserts and
reports, with no conclusion; `bench/pairs.sh` now reads each source so.
Run the same day: 16 calls, about $0.70. Output in
[results/2026-10-19-pairs-claims/](results/2026-10-19-pairs-claims/).

The sources' readings now hold everything in them: Locke's 18 claims
across its three paragraphs (two or three before), Mill's 14. The
counts did not improve (attributed 5 against 7, flagged 7 against 6),
and why is the next problem, not coverage:

- **Two readers, two forms.** Locke's reader wrote "words become
  general by being made the signs of general ideas" as a conditional
  (signs of general ideas → general); Berkeley's reader wrote his
  report of it as asserting both. The claim is now in Locke's reading,
  and the report is still not entailed by it.
- **One right.** Berkeley's reader gave Locke the claim that beasts do
  not compound their ideas; Locke leaves it open ("if it may be doubted
  whether beasts compound ..."). `claims/misattributed` is right there.
- **Out of the excerpt**, as before: Locke on brutes reasoning in
  particulars (*Essay* II.xi.11), Kant's formula as the ground of
  obligation; and commentators' reconstructions.

So holding a report to its source now turns on the two readers writing
one claim in one form. The vocabulary the commentary's reader is given
fixes the atoms, not how they are combined. What would: the source's
own statements given to the commentary's reader as well, to report
with where they fit; or the question a person asks, put to a model
when a report is not entailed: does the source's sentence say this?

## Attribution by rule: phil/says

The first model call put on the roadmap to be replaced. `phil/says`
finds, with no model, each sentence that gives a claim as someone
else's: a reporting verb with a named subject (Hobbes argues that),
the same after a quotation (says Mill), according to a name, a name's
doctrine or words, as a name calls it, alleged by a name, learnt from
a name; a pronoun given to the last name reported; "it has been said"
to no one named; the writer's own (I hold, it must be said) left out.
The words are tagged by wwb's tagger, an averaged perceptron; a
capitalized word is a name if the tagger says so, if `/lib/words` lists
it with a capital, or if it lists it not at all, and not if it ends
as an abstract noun does (the principle of Utility). It reads a passage
in about a seventh of a second.

Against the readers' `says` fields on the breadth sample (100
passages, two runs each; [results/2026-10-19-says/](results/2026-10-19-says/),
`bench/sayscmp.py`):

| | Sentences |
|---|---|
| a report marked by both | 8 |
| by the rule only | 8 |
| by the readers only | 10 |

Of the passages where the readers marked a report, the rule names the
same person in 10 of 14. Of the eight sentences only the rule marks,
three are reports the readers missed (Jason in the *Politics*, "It has
been said" in the *Politics*, "the argument of Socrates" in the
*Phaedo*), three are the same report a sentence earlier or later than
the readers put it, and two are objections put by no one named ("It
may be replied"). None is wrong. What only the readers mark is a group
with no reporting verb (the sceptics, the devotees, the authorities)
and a report carried into the sentences after it, which no rule over
one sentence reaches. In the gold and pairs passages it also marks
narrated dialogue (said Socrates, replied Cleinias), which is speech
reported, and which a reading of a dialogue may or may not want.

So, for attribution, a rule does most of what the model did, finds
some of what it missed, and costs nothing. The two can be held to each
other: a sentence the rule says reports someone, which a reading takes
as the text's own premise, is the critic's S4 regression found again.

## The order of all and some

The same mechanism as scope: `prove -s` now turns a premise's "every one
has some" (∀x∃y, or ∀x (A → ∃y (C ∧ B))) into "some one for every one"
(∃y∀x, keeping what is said of y alone with the some), and the other
way; `phil/scope` says where the argument turns. Over the readings
already made, at no cost: Aristotle's chief good (every pursuit aims at
some good, so there is a good every pursuit aims at) in 2 of the 3
readings that wrote the quantifiers, the third adding to its conclusion
a predicate nothing supplies; no finding of order in the other 155
gold readings, the 200 breadth readings, or the held-out sets.

## Canon and planted

Every passage scored so far has a fault the literature names: the gold
set (each with a reference), and the held-out sets, which were held out
from the tools' development but not from the models' training. A reader
that finds Aquinas's quantifier shift may be recalling Kenny. So the
gold files now say `known canon`, `score.py` counts canon and planted
apart, and `planted/` is a first set of 12 passages written here, with
faults built in (three unstated premises or converses, two quantifier
shifts, two modal scopes, two equivocations, three valid), each with
its encoding, checked by the prover. Not yet run (an estimated $10 at
the gold run's rate). Rescored, the 19 October gold run is all canon:

| Known | Class | Passages | Runs | Located | Detected | Missed | Valid | False alarm |
|---|---|---|---|---|---|---|---|---|
| canon | inference | 13 | 39 | 28 | 6 | 5 | 0 | 0 |
| canon | equivocation | 5 | 15 | 10 | 4 | 1 | 0 | 0 |
| canon | valid | 8 | 24 | 0 | 0 | 0 | 24 | 0 |

These are `score.py`'s counts, which take any finding of a fault at
the gold sentence as located, whatever it says. Claude's judgement of
the same run ([above](#the-prompt-changed-48e3990c5a0a)) is the
measure: 21 of the 39 inference runs found the fault and none of the
15 equivocation runs did. A planted run is below.

## A reader by rule: phil/skeleton

A reading with no model: `wwb/parse | phil/skeleton`, the conclusion by
its marker, conditionals (if, only if, unless, because), disjunction,
conjunction, denial, necessity and ought from the dependency tree, and
quantified or named subjects; an atom to each clause. Run on the 12
planted passages and the 26 of the gold set in 21 seconds, with no
model. Its statements are set beside another reading's by sentence,
each statement's form with its atoms as letters (`phil/shape`,
`bench/skelcmp.py`), since the two readings' atoms are not the same.
Output in [results/2026-10-20-skeleton/](results/2026-10-20-skeleton/).

| Beside | Passages | Its connectives the rule also finds | The rule's connectives the other has | Same sentence concluded |
|---|---|---|---|---|
| the planted keys | 12 | 14 of 24 (58%) | 14 of 23 (60%) | 12 of 12 |
| the model's kept readings (gold, 48e3990c5a0a) | 26 | 26 of 86 (30%) | 26 of 64 (40%) | 18 of 26 |

On the keys it began at 7 of 24 with connectives alone; quantified
subjects, because-clauses and premises split at their conjunctions
brought it to 14. What it misses there is an object's quantifier (the
guild "admits only those who"), a generic subject over a whole
conditional ("a promise binds only if"), and the parser's errors ("that
night or the ship was warned" read as a relative clause). Beside the
model on the gold set, in 26 of 85 disagreements the rule left a whole
sentence an atom where the model wrote a connective it inferred (a
reason with no because, a premise and its link written apart), and the
rest are each reading's choices of form (a quantifier where the other
denies an atom) or a misparse. It is a reader of another kind, not a
replacement: where it and a model's reading agree on a sentence's
form, two readers wrong in different ways agree; where they differ, the
difference is a question for settle or a person, not an error in
either.

## Alignment by rule: phil/align

Two readers of one text name its claims differently, so their readings
cannot be compared until the names are matched. `phil/align` matches
them by rule: where both readings have a statement at the same sentence
of the same form, their atoms stand in the same places; where the form
says nothing, the meanings' content words propose. Run on the three
independent runs of each gold passage (each run's first reading made its
own atoms), pairwise, in four seconds, with no model
([results/2026-10-20-align/](results/2026-10-20-align/)):

| Measure | |
|---|---|
| the first run's atoms aligned to another run's by form | 223 of 326 (68%) |
| proposed by the words alone | 59 of 326 (18%) |
| aligned by form, the meanings' words agreeing (Dice 0.5 or more) | 214 of 223 (95%) |
| holding together across three runs (r1 to r2 to r3 the same as r1 to r3) | 117 of 124 (94%) |

No person has judged them yet; the two agreements are checks the rule
cannot arrange for itself (the words are not what the form uses, and
three runs' pairings need not close). Of the nine aligned by form whose
words disagree, the misses are where one sentence holds many statements
of one form (Descartes' S1, Hume's S5): the line says `doubt=words`. The
words alone first took `need_god` and `no_need_god` for one claim; a
meaning denied beside one that is not is now `negates`. For the pairs,
two works with no sentence in common, only the words propose, and they
are the weaker half: Berkeley's "a word becomes general by being made
the sign of several particulars" scores 0.62 against Locke's "words are
made the signs of general ideas", which is the contrast Berkeley draws.

## Settling without a language model: small NLI models, and a rule

`settle`'s questions answered by a small natural-language-inference
model on the host (`tools/nli/answer.py`, a command for `ask`'s `$llm`),
set beside Opus 5.5's answers to the same 354 questions of the breadth
run (`bench/nlicmp.py`; [results/2026-10-20-nli/](results/2026-10-20-nli/breadth.md)).
A situation question ("Suppose A and B are true and C false: is S2 true
then?") is an NLI pair; a question whether the argument takes a claim
for granted is the passage and the claim.

| Kind | Questions | Always the commoner answer | DeBERTa-v3 xsmall | DeBERTa-v3 small | Kappa (small) |
|---|---|---|---|---|---|
| situation | 240 | 203 (84%, no) | 170 (70%) | 169 (70%) | -0.01 |
| taken for granted | 95 | 89 (93%, yes) | 75 (78%) | 80 (84%) | 0.04 |

Neither beats giving the commoner answer every time, and kappa near 0
says they agree with Opus no more than chance would. On situations
they say yes to 7 or 8 of the 37 Opus said yes to: a sentence the
supposed truths make likely is not one they entail, and the off-the-shelf
models were trained on everyday premises, not on a scenario built from a
reading's atoms. So `settle` stays with a language model. The next
attempt is a cross-encoder fine-tuned on settle's own questions, which
needs answers a person has checked, not Opus's, and more of them than
354, few of them yes.

The 19 questions of which sentence is the main conclusion were put to a
rule (the conclusion is the sentence that begins so, therefore, hence,
thus or consequently; if neither does, the later): it agreed with Opus
in 7. They are asked where the words do not decide, which is where a
marker rule has nothing to go on.

## Before a judge (24 December 2026)

A person's judgement of the runs was to come next. First, whether the
instructions could be followed: two model sessions that had seen none of
this (`claude-opus-5-5` and `sonnet`, through claude-gate) were given what
a judge would be (`bench/judge/`), and their answers compared
(`bench/alpha.py`; the interval by drawing passages again). They stand in
for people here only to try the instructions. Both are Claude, as the
reader was, so nothing below says the tool is right.

| Instructions | Packet | Reports | Alike | Alpha |
|---|---|---|---|---|
| as gold-judged.tsv had them | gold, 19 October | 48 | 69% | 0.54 (0.25 to 0.75) |
| the step stated, two questions | the same | 48 | 79% | 0.59 (0.22 to 0.86) |
| and two rules for what is not an objection | the same | 48 | 88% | 0.77 (0.51 to 0.96) |
| the same, on passages they were not worded on | held out | 27 | 78% | 0.66 (0.32 to 0.93) |
| the same | planted | 27 | 100% | undefined: every answer was "found" |
| what kind of claim | judge/kind.tsv | 100 | 78% | 0.69 (0.58 to 0.80) |

What it showed:

- **"Partly" had meant two things**, and the fault on record was prose in
  which a judge had to find the step. Claude's counts in
  October (above) used that rule. They are not to be compared with a
  judge's by the new one.
- **The planted set is too easy.** Run for the first time (`argue -n 3 -k
  3`, `claude-opus-5-5`; results/2026-12-24-planted/), the fault was
  located in 21 runs of 21 where it is an inference, and both trial judges
  answered "found" for all 27 reports. Two of the nine runs on valid
  passages were false alarms, both `common-library`. Nothing is left for a
  second family to add, and a person would learn nothing by judging it.
  Harder ones are wanted: faults inside a page of argument.
- **The counterexample to "every ... some" was empty.** With no name in
  the argument the prover tries one individual, and with one the
  conclusion can fail only where there is nothing at all. Both trial
  judges marked it, six runs of six, as a poor reason. `phil/prove` now
  looks for a case with something in it: two travellers and two guides,
  each traveller trusting another guide. Over the 278 readings of October
  no verdict and no other finding changed; three cases that were empty
  are not.
- The first sample of claims showed the judge what the reader and the rule
  had answered. It is replaced by `judge/kind.tsv`, 100 claims in words,
  drawn afresh, with those in a key.

## Two model families (24 December 2026)

Claude (`claude-opus-5-5`, through claude-gate) and Codex
(`gpt-6.3-astra`, through codex-gate), each an llmsrv at `/mnt/reader`,
reading in turn: `argue -n 3 -k 4`, two readings by each to a run, prompt
`48e3990c5a0a`, the prover as of `1b318ff`. The control is the same day's,
the same but for `/mnt/reader`: four readings by Claude. 78 runs each on
the gold set and 27 on the held-out passages, none failed. Output in
[results/2026-12-24-two/](results/2026-12-24-two/).

Pairs of readings of a passage, over the sentences both read, and the
interval by drawing passages again:

| Gold set | Alike |
|---|---|
| two readings by one family (152 pairs) | 65% (58 to 72) |
| two by different families (304 pairs) | 49% (40 to 58) |
| all four, both families reading | 36% (27 to 47) |
| all four, Claude alone | 53% (44 to 62) |

On the held-out passages 74% (222 of 298) within a family, 54% (349 of
651) across. Agreement by one model with itself overstates what is agreed.

By `score.py`, the disputed passages out:

| Gold set | Runs | Claude alone | Both |
|---|---|---|---|
| inference: located / detected / missed | 33 | 24 / 5 / 4 | 29 / 2 / 2 |
| equivocation: located / detected / missed | 15 | 7 / 7 / 1 | 9 / 6 / 0 |
| faulty, and called invalid | 48 | 15 | 25 |
| valid, and called invalid | 24 | 0 | 4 |

The last two rows are the plain ones, and both differences stand clear of
none when passages are drawn again: 21 points more of the faulty called
invalid (4 to 37), and 17 points more of the valid (4 to 33). So the
second family makes the tool readier to say an argument fails, rightly
more often than not. "Located" is any finding at the gold sentence,
whatever it says: whether it is the fault is the judge's to say.

Of the four false alarms, two are Codex's readings of Hume on induction,
which leave the step to "circular" without what it needs. Two are a slip
of the pen: the reading states the assumption a step needs and leaves it
out of the step's `from`, and the prover says so ("add it to its from").
Readings by both arms slip so, 10 runs in 78 by Claude alone and 6 by
both; on the valid passages it cost a verdict only here.

What this does not show. Claude read first in every run, so the others
wrote with its atoms, and Claude settled what they differed on: how the
two would divide a text each on its own is not measured. Codex alone was
not run. The gate gives Codex its default effort (low) and no
temperature. Held-out passages have no gold sentence, and the Claude runs
of them (results/2026-12-24-heldout/) are three readings, not four.

## Frozen for a judge (24 December 2026)

**A slip mended.** A reading that states what a step needs and leaves it
out of the step's `from` is now mended by rule (`phil/mend`, which
`phil/argue` runs on the reading it keeps): an assumption the reading
itself wrote is put in and said, a premise or step of the text's is not.
It was found in the runs it is scored on, so the gain below is no
evidence of what it does elsewhere. The same readings, no model asked
(`bench/again.sh`):

| Gold set, before and after | Claude alone | Both |
|---|---|---|
| runs mended, of 78 | 7 | 5 |
| faulty, and called invalid, of 48 | 15, 12 | 25, 24 |
| valid, and called invalid, of 24 | 0, 0 | 4, 2 |
| inference, located, of 33 | 24, 24 | 29, 29 |
| equivocation, located, of 15 | 7, 6 | 9, 8 |

It costs a little: a fault at a step the slip had failed is now told as
an assumption (`argue/assumed`), no longer as a failure. Held out, 3 runs
of 27 were mended and detected went from 13 of 15 to 12. October's
readings had none to mend. No reading not mended changed.

**The runs a judge is given** are both families', mended:
[results/2026-12-24-frozen/](results/2026-12-24-frozen/). The prompt
(`48e3990c5a0a`), `phil/prove` and `phil/mend` as committed with this
section are what is judged. A change to any of them after the judge has
begun is a new tool, to be scored apart.

**The packet** ([judge/packet/](judge/packet/)) has one run of each of 25
passages, drawn by lot: 17,600 words. Tried first by two sessions that
had seen none of it, one of each family, they gave the same answer on 23
reports of 25, alpha 0.86 (0.65 to 1.00), so the instructions can be
followed; it says nothing of whether the answers are right. Codex called
one fault on record unfair (locke-labour: it finds the premise said, with
a qualification, in S4) and was unsure of another (gorgias-polus). Those
are for the judge.

## Quotations and references (24 December 2026)

`phil/quote` and `phil/cite` call no model, and nothing here touches the
tools frozen above.

**Quotations** (`bench/quote.sh`): sentences of the 15 Project Gutenberg
texts the gold set is cut from, 1,200 to a sample, some as they are and
some changed in one known way. Three samples drawn after the rules were
settled: 1,200, 1,196 and 1,195 right. The third:

| Quotation | of | right | |
|---|---|---|---|
| as it is; with [words] put in; cut with an ellipsis | 360 | 360 | found |
| a *not* dropped | 120 | 120 | and named |
| another word dropped, put in or changed | 360 | 360 | and named |
| two or three words cut and not marked | 120 | 117 | the rest not-found |
| its halves turned about | 120 | 118 | the rest found |
| another book's | 120 | 120 | not-found |

The changes are a machine's. A misquotation from memory changes more,
and past three words in ten it is `quote/not-found`. The gold set's own
26 passages, held to their books: all as printed, but for one letter
(hume-induction has *à priori* where the ebook has *a priori*).

**Quotations with citations** (`bench/cited.sh`): sentences of the 86
Perseus editions `phil/texts` fetches, English and Greek, cited in six
of the ways scholars cite. Two samples drawn after the rules were
settled, 2,333 quotations, are all right:

| Quotation | of | right | |
|---|---|---|---|
| cited to its passage, or the next one | 733 | 733 | found |
| five to seven words of it; Greek | 400 | 400 | found |
| cited to another page of the work | 400 | 400 | misplaced, and its page told |
| a *not* dropped; a word changed | 400 | 400 | differs |
| cited to another work | 200 | 200 | not-found |
| with no citation | 200 | 200 | uncited |

The measure and the rules have one author, so this says that the rules
do what they were meant to, not that writers write so. For that, articles
of the Stanford Encyclopedia on Plato and Aristotle, which are not kept
here:

- The first seven showed what the samples could not. `phil/canon` read
  627 citations in them and missed 190 pages, most of them with no title
  beside them; and `phil/quote` told of pages elsewhere for words that
  were another translation's.
- Eight more showed that the *Euthyphro* and the *Cratylus* had never
  been in the table of works (they are now, and the builder says what it
  leaves out), and that two quotations may share one citation.
- Five more, with the rules as those had left them: 469 citations read
  and 7 pages missed, all under titles since added.
- Of 36 citations with no title beside them, drawn at random and looked
  up by eye, 35 were given to the right work; *Lysis* 210e was taken for
  the *Symposium*, which has a 210e and was named last.
- Most quotations in them are from translations other than Perseus's, and
  so not-found, or differs where the two are close. To check those, the
  translation quoted has to be put in `lib/phil/editions`.

**References** (`bench/tools/refs.py`): books and articles from the
bibliographies of the Stanford Encyclopedia of Philosophy, 48 to a
sample as they stand, and 48 changed in one known way or made up of
parts that do not belong together. The fourth sample, from entries not
looked at before, with the rules as the first three had left them:

| Reference | of | found | |
|---|---|---|---|
| as it stands | 48 | 42 | the rest told with what the record has, or its nearest |
| changed or made up | 48 | 3 | 45 stopped; none of the 8 made up was found |

- Of the six not found as they stood, two at least are the
  bibliography's own slips (Nozick's *State, Anarchy, and Utopia*).
- Of the three found though changed, two were matched to a record that
  names no author, which is now `cite/author-unnamed`, and one was
  given a year that some record of the title has. The second and third
  samples, unseen when first scored, gave 36 and 37 of 48 found, and 1
  and 3 of 48 found though changed.
- A changed year that is a reprint's is found, and should be.
- Crossref refused many requests from the machine this was run on. A
  reference it was needed for is `cite/unanswered`, not `not-indexed`.
- The samples are of works in English that an encyclopedia cites. Older
  books, other languages and small presses will be found less often.

**The answer key's own references**: 21 works found on record, each
once however often cited. For a person to look up: Gallop's *Phaedo*
(1975) and Paley's *Evidences* (1794), where the catalogues have only
later editions; Nagel (1972), where they have a reprint; Geach's
"History of a Fallacy" (1958), in none of them; and Arnauld's and
Gassendi's *Objections*, which are parts of the *Meditations*. Whether a
cited chapter says what the key says it does is still for someone with
the book.

## Building theories (24 December 2026)

[docs/THEORY.md](../docs/THEORY.md) has the tools. Results:
`results/2026-12-24-theories/`. One day's trials, small ones.

**Invented puzzles** (`tools/worlds.py`): a people whose one word covers
two notions, each with a rule of its own over four features; sayings
that all use the one word; five of the sixteen cases ruled on. No model has
read about them, and the right theory is known. A theory is scored on
all 32 judgements. `tools/rounds.py` adds a ruling after each round.
`claude-opus-5-5`, with `sonnet` as the second builder in the first two
rows; six puzzles, one run of each. (The columns are the first
builder's or the held theory's.)

| After each round | 5 cases told | 8 told | Right on all 32, of 6 |
|---|---|---|---|
| a case at random | 158 of 192 | 166 | 1, after 9 |
| the case that parts the two, until they agree | 160 | none got so far | 0 |
| the case that parts a held theory from a dissenter | 162 | 173 | 2, after 10 and 11 |

- **Two builders agreeing means little.** In the second row the two
  agreed in all six puzzles, after 0 to 2 rounds, on theories with 25 to
  30 of 32 right.
- **A dissenter's case was not shown to be better than one at random**:
  173 to 166 is within what the starts differ by, and at nine cases the
  five puzzles that have both are 146 and 145. It keeps going where
  agreement stops. With no list of cases to draw from, as in
  philosophy, it is also a way to find one.
- **Sending a theory back** mended sonnet's drafts: on four other puzzles
  three of its four gave no theory that could be read when none was sent
  back, and all four did when they were.
- One theory passed the checker by saying nothing of any case; silence
  on a judged case is a fault since.
- GPT was left out: its service refused many requests ("Request
  blocked").

**Left to itself** (`phil/wander -r 2 -n 2`, `claude-opus-5-5`), once
with no subject and once with the dispute whether ways of understanding
are sealed from each other. It chose a promise made to someone before
her dementia. Its second puzzles went for what the first theories had
leaned on: how a promise ends if nobody is left who can release it; and
what is left of history's own standard if by that standard it always
yields to science. The questions are good ones and near to known work
(Dworkin on earlier wishes, for one); nobody has judged them. Of twelve
theories eight are bare: `phil/weigh` finds they say what the puzzle
does with one claim struck out. The other four leave the facts of the
case open and state a rule.

**A fault found on the way**: every emulator of one `ROOT` shares its
`/tmp`, and process numbers repeat, so two runs at once could take each
other's working files; `./phil` gives each a `/tmp` of its own since.
Earlier results are not touched: `phil/argue` keeps nothing there, and
`phil/read` only an empty directory, so that a clash could have cost a
reading and not changed one.

## Judged cases (24 December 2026)

A puzzle has cases put to it (`phil/vary`), three judges (`claude-opus-5-5`,
`sonnet`, `haiku`) judge each alone (`phil/poll`), and what they agree on
is a ruling (`phil/rulings`). Two questions, 32 cases each:
whether a promise still binds (`promise`), and whether one field's answer
should give way to another's (`fields`). Results:
`results/2026-12-24-cases/`. The judges are all Claude, and one of them is the
model that builds the theories, so nothing below says that a judgement is right.

| | promise | fields |
|---|---|---|
| Rulings (all judges who said, alike) | 23 | 13 |
| Disputed | 7 | 9 |
| A fact unclear | 2 | 3 |
| Torn: alike in every fact, judged differently | 0 | 7 |
| Pairs of judges, same judgement | 78% to 88% | 59% to 78% |
| Pairs of judges, same facts | 97% to 99% | 96% to 98% |

Asked a second time (the first 16 cases of `promise` and 16 of an earlier form of `fields`, by
an earlier form of the poll), a judge gave the same judgement in 72 of 76.

- **`promise` turns on its four facts.** All sixteen combinations of them have a
  ruling, seven have two, by different stories, and all seven pairs agree.
- **`fields` wants a concept.** A chemist dates a logbook by its paper
  against the archivists; a village elder dates a flood by testimony
  against the geologists. In both the judgement is made by one side's
  standard and the other does not concede. All three judges say that the
  chemist is right and the elder not, for one reason: writing is no older than
  its paper. The question had no fact for how the evidence bears on the
  matter. `phil/refine` named it ("the field whose answer prevails is
  the one whose evidence bears more directly on the object in
  dispute"), and the judges, asked blind of each case whether it held,
  gave no majority either way in any of 32 cases. The instructions for facts
  were then loosened, to allow what anyone knows who knows of such things;
  still none in 28 of 32. So the concept is seen and not yet a usable one.

- **`knows`, a third question, found by `phil/wander` left to itself** (16
  cases, `knows/`): does one know by taking the word of a source
  better than oneself? A homeowner asks an engineer, who is better than she is and
  whose references she has; he is right, but from a survey of another
  house. It has every fact the question named, truth and good evidence
  among them, and all three judges say she does not know. That is Gettier's
  case, and seven cases were torn. But torn cases make no ruling, so the
  builders were not shown it, and the theory it refutes (one knows what a better
  source truly says, given good evidence that it is better) was right of
  8 of 8 rulings. `phil/refine` named what was wanting, that nothing
  undercuts the belief's grounds; the judges, asked blind, bore it out: torn
  7 to 0, rulings 8 to 10, five cases left unclear. `phil/wander` now does this,
  and keeps the new fact only if fewer cases are torn and no ruling is
  lost: it would take this one and leave the one for `fields`. The
  no-defeater condition is a known answer to Gettier, and the model has surely read
  it, so this shows that the loop can find a missing concept, not a new one.
  (Seen later: `undefeated` goes with the judgement in all ten rulings by itself, so it may be near to
  the judgement in other words. See [below](#trials-24-december-2026).)

**Do theories foretell judgements they were not shown?**
(`tools/folds.py`, two theories a fold.)

| | Theories from cases | From the claims alone | The commoner judgement, counted twice |
|---|---|---|---|
| promise, 11 rulings, 3 folds | 19 of 22 | 16 of 22 | 14 of 22 |
| fields, 10 rulings, 3 folds, the question's first form | 12 of 20 | 4 of 20 | 12 of 20 |
| promise, 23 rulings, 4 folds, no combination both told and held back | 35 of 46 | 24 of 32 | 36 of 46 |

**Not shown.** The first line is encouraging and the last, the
stricter and larger, says no better than guessing. Ten of its eleven errors are on the
combinations where the promised person can release and wishes to, where the judgement turns: with one of those hidden, builders
take the simplest rule that fits the rest, and it is the wrong one. (The
last row's claims column lacks a fold: both its builders wrote a theory with no postulates.)
The first two rows are from an earlier form of the poll.
Few rulings go against the commoner judgement (5 of 23), so a better test wants cases
gathered where theories differ (`phil/rival`), and people's judgements.

`phil/wander`, left to itself for four rounds (`run-1` to `run-3`), kept every third ruling
back. Its twelve theories were right of 31 of 42 judgements they had not been
shown, wrong of 7, silent on 1 and excluded 3. The rounds are few and the commoner judgement was
not reckoned, so that is a description and no evidence of skill. It is of use
in the loop: two theories of what one owes oneself by a resolution were
right of all they had been told, and refuted by the case of
someone who had told others of it.

**Faults found on the way.** Asked judgement and facts together, the
weaker judges misread the case; asked for facts as statements, they
affirmed them ("never meant for incapacity" read as meant for it). The poll
was revised three times on the first 16 cases of `promise`, which gave 6, 8, 11 and then 10 rulings, so those
cases are not a fresh test of it; the second 16 and all of `fields` were
judged once, by its last form. A model service now and then took a question and
never answered: `llmask` (`lib/phil/llm`) cancels after 300 s and asks once
more, for `phil/read` and `phil/poll`.

## Every and some (24 December 2026)

Theories may now speak of all and some, and so may puzzles and rulings
(`all x: (promise(x) -> (binds(x) <-> !released(x)))`), and `phil/weigh`,
`phil/rival` and `phil/puzzled` say of them what they said of
propositional ones.

**A fault in `phil/prove -Q`, found on the way.** `-Q`, which the theory
tools, the ledger and the agenda put their questions to, tried too few individuals for a
question that names nobody: it said that some x being good entails that every x is.
An ordinary argument (`phil/prove`) was always right about the same thing.
Against Z3, on 600 random questions of a kind that names hardly anybody it was wrong of 8; on
960 that name two people, of none. It also did not say when trying cases cannot
decide. `phil/prove` is frozen for the judge, so it is as it was, and
a new command, `phil/entails`, asks what `-Q` cannot be trusted with in a way
that can be. On those 1,560 and every random question since it has contradicted
Z3 on none (`tests/entails_z3_test.sh`, in CI). All theories
reported above this section are propositional, which `-Q` decides, so
nothing there changes. The ledger and the agenda now put to `-Q` only
what it decides and ask the rest as arguments, one at a time; on the three example
projects with an all or a some they say what they said. An argument that `phil/prove` calls circular
can still be one that only finitely many individuals make so; such an
argument has yet to be met outside a test.

**Models hide the quantifier.** Asked for puzzles about duties nobody in
particular bears, about everyone believing on another's word, and about
wholes and parts, the model wrote all three with none, and two had it inside
an atom: "each bystander is under a duty" and "some particular
bystander is" as two plain claims, between which the prover sees no
connection. That step is where such puzzles go wrong, so `phil/puzzled` and
`phil/weigh` now find by rule an atom with no places that says each,
every or at least one, and send it back. Asked again, with
instructions that say so too, one of the three
was put with an all (a sack of grains each of which is light), and
two were put about named people instead.

**Theories.** Six builders, three for the sack and three for a puzzle of
promises with four rulings, all wrote postulates about every x that the
prover could decide, and the three were right of the rulings, which they had been
shown. Two of them are one theory in other words, and `phil/rival` says so.
All six are close to what their puzzle suggests: a distinction (what is summed
is not inherited; a claim may be waived) and no surprise. Results:
`results/2026-12-24-every/`.

## Roles (24 December 2026)

A judge judges one promise; a theory speaks of every one. A question can now
have roles (`phil/cast`, [docs/THEORY.md](../docs/THEORY.md)), so that the
second is held to rulings on the first. Three subjects, one round each, three
builders and a dissenter, sixteen cases judged by three models
(`results/2026-12-24-roles/`):

| | question | rulings of 16 cases | held out | theories right of them | always the commoner answer |
|---|---|---|---|---|---|
| off | does a broken promise wrong the one it was for, if the one promised let it go? | 14 | 4 | 4 4 4 4 | 4 |
| decide | is a treatment to be withheld that was refused once and is wanted now? | 10 | 3 | 3 3 3 3 | 2 |
| owe | when does having been helped put one in debt? | 9 | 3 | 3 3 3 2 | 2 |

**All twelve theories are of every one, and are decided.** They are right of 39
answers in 40 on rulings they were not shown, every one a combination of
facts they were not shown either; the commoner answer would be right of 32. That
is ten rulings, answered by theories much like each other, so it is
encouraging and not shown. For `off` the held-out rulings are all no and
test nothing.

**The theories say something.** In `off`, the first three hold that the one a
promise was for is wronged only through the claim of the one promised, so that a
release by the one promised frees the promiser of both, however great the need.
In `owe`, two say that what puts one in debt is that a gift was costly and for one's own
sake, whether or not one agreed to it. Neither is new to the world.

**Rivals that fit every ruling still differ** on cases nobody judged. In `off`
they part over someone who cannot waive a claim and says the words all
the same. Sixteen cases written before there were theories do not decide
between them; cases written where two theories part would.

**A fault found by this.** Asked `appointed(s,p): is it so that ...?`,
judges answered `appointed: ... yes`, and the poll, which wanted the letters
back, took that for no answer: of one question's 48 judgements 34 were lost
(`lost/`), and its theories passed on the two rulings left to try them on. Asked by plain
names, 48 of 48 came back, and each of those theories was wrong of two
rulings in twelve. One was a case the puzzle's own claim rules out: all three judges
say that a proxy who follows a clear directive has the standing to, though it is against what the
patient now wants and ends in death. Questions without roles are asked as they were.

**Judges dispute more here**: 13 cases of 48, six of them in `owe`.

## Trials (24 December 2026)

The rival theories above fit nearly every ruling, held out or not, and differ. `phil/crucial`
lists where, with no model and in a second; `phil/vary -x` writes cases of those
combinations, its writer not told why; the judges judge them as any others.
On the three questions above (`results/2026-12-24-trials/`):

| | combinations the theories part on | cases | ruled | disputed or unclear | right of the ruled: theories 1, 2, 3, dissenter |
|---|---|---|---|---|---|
| off | 5 | 10 | 9 | 1 | 2 2 4 4 |
| decide | 5 | 10 | 4 | 6 | 2 2 2 4 |
| owe | 4 | 8 | 3 | 5 | 3 3 1 2 |

**The held-out rulings had flattered the theories.** They were right of 39 in 40
there, and of 31 in 64 here. The second figure is low by design, as these cases are
chosen where theories part, so one of two must fail or be silent. But in `off` all four
fell, two by ruling out cases that then turned up (someone dependent who cannot waive a
claim and says the words all the same) and two by finding a wrong where nobody needed what was
promised. Sixteen cases with a third held back did not show it.

**Every ruling was of a combination it was written for** (16 of 16), so the
writer can be asked for one.

**Built again with those rulings, theories agree.** Nine theories, three builders a question,
blind to each other: all nine right of every ruling they were given, and of the ten
still held out. In `off` all three answer every combination of facts alike:
the one a promise was for is wronged if it is broken, the one promised has not let it go, that
person depended on it, and has not waived it with the understanding to. In the others
each question comes down to one combination:

- `decide`: a refusal made in advance, by one who now does not ask for the treatment, is content, and
  is not distressed by it. Two theories say the refusal holds and one that a
  contented life outweighs it. The judges were two to one that it does, in both cases.
- `owe`: a kindness agreed to that helped and cost the giver little. Two say it is
  owed for and one that it is not. The judges were two to one that it is not, in both cases.

**`phil/wander` now does this by itself** (`-t`, one trial unless told otherwise). Run on whether
forgiveness is ever owed (`forgive/`), all fourteen rulings it had, ten before the trial and four in it,
were that it is not, however repentant and close the wrongdoer; the theories built after
hold forgiveness a gift, and the dissenter, right of every ruling too, keeps a debt for
one combination: a first wrong between people who are close, repented and wholly put
right. The judges had not settled that one. With every ruling a no, these rulings show little of
the theories; they show the disagreement.

That is what the tools were to find: not a winner, but the place where the disagreement
is, when everything that can be settled has been. It is a disagreement of
three models, with nine theories by one, and says what these models would say;
whether people part there is for people ([bench/review](review/README.md)).

**A fact can hide the verdict, and a trial found it.** Of whether a choice can wrong people who owe
their existence to it (`later/`), the question's writer made one fact "a gain that is small next to what it
costs those who come later". In 27 rulings that went with "wrong" every time, and the
theories built after the first trial came down to it: a choice is wrong just when its gain is
trivial. That has the look of a discovery, that such a wrong is no harm to anyone, and
is mostly the judge's weighing put in as a fact. The dissenter held out for a second ground, and
the cases made for that broke the first: seven of eight came back alike in
every fact and judged differently, so the question lacks a fact, and no theory in
its terms will do.

`phil/rulings` now says when one fact goes with the judgement every time
(`rulings/alone`), with three rulings or more each way. Of the five questions here and
under "Judged cases" with that many, it says so of three: `trivial_gain`, `loser_concedes` (`fields`) and
`undefeated` (`knows`). It cannot say whether such a fact is what the matter turns on or the
verdict renamed; its meaning has to be read. The instructions for writing questions now ask for the
gain and the cost each as a fact.

## Finding a hidden rule (24 December 2026)

Of a real question nobody can say whether a theory is right, so nothing above says whether
the loop finds the truth or only agreement. `tools/recover.py` sets it questions
that have an answer: an invented word, "honoured", used of things by the marks they
have (five of them, 32 combinations), after a rule of three or four marks that the
builders are not told. They are told eight rulings, then four more, then four more, building
again each time: two builders and a dissenter. A theory is scored on the combinations its
builder was not told of (`results/2026-12-24-hidden/`). Only how the eight new cases are chosen differs. Eighteen rules, 54 theories
to a row, one model:

| new cases chosen | right of the cases not told | theories exactly right | rules that some theory had exactly |
|---|---|---|---|
| none yet (8 rulings) | 924 of 1296 (71%) | 3 | 3 of 18 |
| where the theories part (`phil/crucial`) | 685 of 864 (79%) | 13 | 8 of 18 |
| at random | 752 of 864 (87%) | 17 | 12 of 18 |
| what divides the short rules most (`phil/rules -d`) | 796 of 864 (92%) | 26 | 14 of 18 |
| two of each: where they part, and what divides the short rules | 812 of 864 (94%) | 29 | 16 of 18 |

**Trying theories only where they disagree does no better than chance.** Rule by rule, random
cases did better on ten and worse on eight, which is no difference. That is what
`phil/trial` did, and what the trials above were. In 90 of the 112 cases so chosen the two builders
stood together and only the dissenter parted from them, and they were wrong together in 43. So builders
do share mistakes, and a disagreement shows only those that the dissenter happens not to share.

**Dividing the short rules as well does better.** `phil/rules` tries every rule of up to four facts,
some thousands, and asks the cases that divide those that still fit most evenly. With two of
each kind the theories did better than with random cases on 15 rules, worse on one and alike on two (sign test,
p = 0.001), and better than with disagreements alone on 13, worse on two. `phil/trial` now
takes half its cases from each. Whether the disagreements add anything to the short
rules is not shown (7 better, 5 worse).

The first six rules were run before `phil/rules` was written and suggested it. On
the twelve run after, the rows from the second are 80%, 88%, 91% and 93%, and two of each did better than random
on nine, worse on one (p = 0.02). These rules are of the kind `phil/rules` looks
through, and the rulings have no mistakes in them, both kinder than philosophy is.

**With no model at all, the shortest rule beats the builders here.** `phil/rules -t` writes the shortest rule that gives
the rulings as a theory. Scored on the same cases:

| sixteen rulings, chosen | theories | the shortest rule | rules that some theory had exactly | that the shortest rule was |
|---|---|---|---|---|
| where the theories part | 79% | 85% | 8 of 18 | 10 of 18 |
| at random | 87% | 95% | 12 of 18 | 15 of 18 |
| two of each | 94% | 100% | 16 of 18 | 18 of 18 |

When what is wanted is a short rule over given facts, a search finds it. Shown the three
shortest rules (`phil/brief -s`), builders had 95% on the twelve later rules and some theory was exact in
all twelve, but that is not shown to be better than the 93% without (5 better, 2 worse), and it may only be copying. It is
not used unless asked for.

**Where the rule has no short form, none of this helps.** Eight rules such as "most of these three
marks" or "just one of these two", with a fourth mark that overrides (`ODD=1`): with sixteen rulings the theories were right of 77% whether half
the cases were chosen by `phil/rules` or all at random, and the shortest rule of 76% and 77%. But some theory had three
of the eight exactly (two with random cases), and the shortest rule can have none.

**On real questions the theories have not yet beaten the shortest rule.** On the seven questions so
far with rulings held out, 24 rulings: the shortest rule gives 20, and the theories 20.1 on average
(`real` in the results: held out, the rule's, each theory's). On the three put with roles it is 8 of 10 against 9.75, and on the
earlier four 12 of 14 against 10.3. That a theory is right of rulings it was not
shown is therefore no evidence for its reasons. `phil/wander` now says what the shortest rule
does beside what the theories do.

**Choosing cases by rules that may miss a ruling is not worth having.** In a simulation with no model, 200 rules and 20 rulings, it
gained under half a case in 32 at any rate of wrong rulings. The wrong rulings themselves
cost far more: with none the shortest rule was the hidden one 99 times in 100, with one ruling in ten wrong 35.

**With wrong rulings the choice of cases still helps.** Ten more rules with about one ruling in ten wrong
(`WRONG=10`): with sixteen rulings the theories were right of 79% where half the cases
were chosen by `phil/rules`, and of 72% with random ones, better on eight rules and worse on two; the shortest
rule of 82% and 77%.

## What carries over (24 December 2026)

A rule that sorts one question's cases can be found by search, and does as well on rulings held
out. It has nothing to say of another question. So the test of a theory's
reasons is a question it was not made for. `phil/carry` shows a model the theory and the new question's
terms, with no case, and has it write only links between the two. Links that
answer the question by themselves are sent back, by the prover, and what the theory then says of
cases already judged is the prover's to find. As a control the theory is also carried turned round, saying the contrary of what it
did of its own question: a model that bends the links until the answers please it would do so for that one too.

Ten questions, 34 pairs of related ones (`tools/carry.py`, `results/2026-12-24-carry/`), 425 rulings:

| carried | right | wrong | nothing to say | pairs it spoke in |
|---|---|---|---|---|
| the theory | 35 | 8 | 382 | 8 of 34 |
| the theory turned round | 10 | 23 | 392 | 5 of 34 |
| the shortest rule in its place | 50 | 8 | 367 | 6 of 34 |

**The test measures something.** Turned round, a theory is mostly wrong where it speaks. The translator does not make
it say what pleases: asked to apply a theory of gratitude to broken promises it linked what there was to link, and the prover
found it silent.

**A theory of one question says nothing of its neighbours,** in 26 pairs of 34, and where it speaks it does no better than the shortest rule.
Most of what carried is between two near versions of a question, whether one can know by trusting a better
source (19 of the 35).

**Theories of many questions were patchworks.** `phil/merge` makes several questions one. Asked for a theory of seven of eight
questions at a time, builders gave sixteen, right of every ruling (78 to 92), in 8 to 16
postulates, and with a notion of their own, a claim or a bond, used in several questions. That looks like unity and was not: in
none of the sixteen is there a postulate in the theory's own terms that rulings of two questions hang on. The notion was a name for what each settled separately. Carried to the
eighth question they were right of 6 rulings, wrong of 1 and silent of 195, and turned round 11, 4 and 187.

So `phil/weigh` now looks for a law: a postulate that speaks only of the theory's own notions, three or
more, and that rulings of two questions or more hang on. A theory with none is a patchwork and goes back to its builder.
Asked for that, a builder gave this of three questions, whether the one a promise was for is wronged when it
is let go, when a kindness is owed for, and whether a promise binds one who can no longer
release it (`theory.off-owe-promise`):

> P1: one has a live claim on another if and only if the claim has a ground and has not been discharged.

It is right of all 46 rulings, and rulings of all three questions hang on P1. What grounds a claim, and
what discharges it, is said for each: a gift grounds one if it was a great help at great cost for the receiver's own
sake, and one never agreed to is discharged from the start; a promise always does, until one who understands
what release means, and has standing, gives it.

**A law is easily had, and shows nothing by itself.** Three of the hidden rules above, invented and with nothing to do with
each other, were merged in the same way (`nonsense/`). Both builders gave a theory right of all 48
rulings, with a law that all three hang on: a thing stands if there is a ground for it and no bar, or a bar that is
lifted. Ground and defeater is a form that any rules can be poured into, as what is a ground and
what a bar is said for each question with its rulings in view. Asking for a law keeps out theories
that are lists. What it cannot do is tell a law from a form of words. For that the links have to be made by one who has not
seen the rulings, which is what `phil/carry` does.

`phil/prove -e` puts a claim in words by putting in one individual after another, so that must_return(y,x) read as x
giving a thing back to x. Two of the questions above (`forgive`, `later`) had claims put to builders so, beside the
right atoms and cases. `phil/worded` now does it for builders without that fault.

**Theories with a law carry over, a little.** The same eight questions, one kept each time, with a law now asked for. All sixteen theories have one and are right of every ruling
of their seven questions (78 to 92), in 8 to 23 postulates. They were built apart, and the law is nearly always the same: something is owed
to someone just when there is a claim, and nobody with the standing to do so has let it go. Of the question kept from them (`together`, `law/`),
101 rulings, two theories each:

| | right | wrong | nothing to say | spoke in |
|---|---|---|---|---|
| theories without a law | 6 | 1 | 195 | 2 of 16 |
| the same turned round | 11 | 4 | 187 | 3 of 16 |
| theories with a law | 13 | 2 | 187 | 5 of 16 |
| the same turned round | 4 | 35 | 163 | 7 of 16 |

Without a law, turning a theory round made no difference to how it did, so what it had right was not its doing. With one it is
right where it speaks, and turned round it is wrong. Neither the builders nor whoever made the links had seen a ruling of that question. This is the first
thing here to show that a theory holds more than the cases it was fitted to.

It is little. They speak of three questions of eight, `off`, `decide` and `promise`, all of who may let a claim go,
and say nothing of owing for a kindness, of forgiveness, of those who come later, of resolutions or of promises to the dead. Fifteen
answers from five theories are not fifteen independent trials. And the rulings are of models, as the
builder and the translator are.

**The same again, and an instruction that did not help.** The run with a law was made a second time (`together-2`). Beside it, twice
(`general-1`, `general-2`), builders were told that a ground which nothing defeats is a form that fits anything, and to say what in general makes a ground and
what defeats it (`general.patch`), in the hope of fewer silent theories:

| | right | wrong | nothing to say | turned round |
|---|---|---|---|---|
| a law asked for, first run | 13 | 2 | 187 | 4 right, 35 wrong |
| second run | 46 | 6 | 150 | 5 right, 38 wrong |
| and grounds in general, first run | 24 | 9 | 169 | 11 right, 19 wrong |
| second run | 19 | 12 | 171 | 4 right, 18 wrong |

What was found the first time is found again: over both runs 59 right and 8 wrong, and turned round 9 and 73. The numbers move a great deal from run to
run, because a theory speaks of nearly all of a question or of none of it: 36 of the 46 are of one question, `promise`, and in
neither run did a theory speak of any question but `off`, `decide` and `promise`. The instruction brought theories to speak of `self`, `absent` and `forgive`, and to
be wrong more often, 43 right and 21 wrong. It is not used. (`general-2` prints 172, counting among the silent a claim of the question that was not
settled; and one of its theories was undecided of all 23 rulings of `promise`.)

**An agent's own theory, refuted by its own next question.** `phil/wander -w -r 3`, on what we owe those who cannot answer us
(`wander/`). It put three puzzles; at the second its judges split on cases alike in every fact, and it found the one they wanted,
whether the one promised was deceived. The first two questions were then given one theory, twice. Both have a law, and are right of all
35 rulings. The first says one wrongs another just when one departs from a claim the other holds and nothing justifies it.
Of the third question's 15 rulings that theory has 8 right, and is wrong of 4 and rules out 2 (turned round, 4, 8 and 2). All six are of promises
let off: it says that a promise always gives a claim, and the first question had never mentioned release.
The second theory had 2 right and was silent of 13 (turned round, 2 wrong). So a theory with nothing wrong at home was found wrong by a
question of the agent's own.

The three puzzles were nearly one, all of broken promises and two of them to the dead, though the subject was
wider. The next puzzle was asked for in what the theories left unsettled. With `-b` it is
asked for from another part of the subject, where the theories would have to say something if they are right.

**An account that was right of a question it had not seen.** The same subject with `-b`, four rounds with nobody asking
(`wander-b/`). The four questions are now of different things: a deathbed promise, poison buried that sickens a child born a century
later, care refused in advance and later welcomed, and a secret passed on that its owner never hears of. Before each question was taken
into the account, the account held was tried on it:

| account of | tried on | right | wrong | silent | turned round |
|---|---|---|---|---|---|
| question 1 | the poison | 0 | 0 | 23 | 0 right, 0 wrong |
| questions 1-2, builder 1 | the refused care | 0 | 0 | 18 | 2 right, 4 wrong |
| questions 1-2, builder 2 | the refused care | 0 | 0 | 18 | 0 right, 2 wrong |
| questions 1-3, builder 1 | the secret | 16 | 0 | 13 | 0 right, 16 wrong |
| questions 1-3, builder 2 | the secret | 16 | 0 | 13 | 0 right, 16 wrong |

A secret told in confidence was linked to a promise made, by a reader not shown the rulings, and passing it on to breaking one. The
accounts then say that it wrongs the one who told it, though they never learn of it, are not touched by it, or have died, and so the
judges had ruled. The 16 are ten combinations of facts, all of secrets passed on and all with one answer; of the 13 not
passed on the accounts say nothing. It is one question, and the judges are language models.
The last accounts are right of all 94 rulings, which they were built from. The law of the first: one wrongs another just when one overrides a title they hold, without
their leave; harm, experience and existing at the time count only where they fix what the title covers.

The turned figures were made again by hand. In that run `wander` turned only the notion its law decides and not the
answers, which renames it and changes nothing, and in one theory it turned nothing; so the control agreed with the account, 16 right.
`wander` is mended. `bench/tools/carry.py` finds the atoms by other code, and its figures stand.

Until this date a dissenter to a question with roles could be told that its theory judged every case as
the one held already when it did not: `phil/weigh -n` had `phil/rival` try every atom of every pair of individuals, and past ten
facts it compared nothing and found them alike. A dissenter so refused was asked again, twice at most,
and the last kept. The dissenters above of questions with roles were built so; the other theories were not
touched, and no count of what a theory has right is.

## What next

1. Equivocation: `phil/senses` (above) finds it in about two runs of
   three, and a second asker adds nothing; most of what it missed was a
   shift between two claims, which its second question, a bridge
   between senses, is for ([above](#bridges-between-senses-b350a3107fa4)). Next: the
   same question put across works, to
   check `phil/corpus`'s alignments of one work's claim with
   another's, where a shift of sense between authors would hide.
2. Scope: `phil/scope` (above) finds it in 16 runs of 18, with no
   model; and the order of all and some the same way (above). Next: a
   held-out set from more than one author, and whether ought findings
   should be marked apart.
3. `argue/unfaithful` in dialogues: a claim put as a question and
   granted in the reply should be read from both.
4. For `phil/corpus`: a source is read for everything it claims
   (`phil/claims`, above); a report and its source are now held apart
   by the form two readers give one claim. Next: give the commentary's
   reader the source's statements, not only its atoms.
5. The gold set: revise `descartes-cogito` and `aquinas-fourth-way`;
   add held-out scope shifts before the next prompt change, as the
   equivocations now are.
