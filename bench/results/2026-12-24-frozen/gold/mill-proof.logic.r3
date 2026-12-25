# the argument of mill-proof.md as claude-opus-5-5 read it: check that it says what the text says
# Mill, Utilitarianism ch. 4.
# "desirable" changes sense: in S1-S3 it is modelled on "visible"/"audible", meaning
# capable of being desired (desirable_cap). In S6 the conclusion is that happiness is
# a *good*, which needs "desirable" in the sense of worth desiring.
# The two senses get separate atoms and are not joined.
atom	each_desires_own	each person, so far as he believes it attainable, desires his own happiness
atom	desirable_cap	happiness is desirable in the sense of capable of being desired, as "visible" is capable of being seen
atom	own_good	each person's happiness is a good to that person
atom	general_good	the general happiness is a good to the aggregate of all persons
atom	end_of_conduct	happiness has made out its title as one of the ends of conduct
atom	criterion_morality	happiness is one of the criteria of morality
A1	-	desirable_cap → own_good
P1	S3	each_desires_own → desirable_cap	kind conceptual
P2	S5	each_desires_own	kind empirical
# S6 draws "happiness is a good" from the fact in P2 together with P1.
# Nothing links desirable_cap to own_good; that gap is the text's own.
C1	S6	own_good	from P1 P2 A1
P3	S6	own_good → general_good
C2	S6	general_good	from C1 P3
P4	S7	general_good → end_of_conduct
P5	S7	end_of_conduct → criterion_morality
C	S7	end_of_conduct ∧ criterion_morality	from C2 P4 P5 A1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
# mended: C1 is drawn from A1 too, which this reading states and left out of its from
