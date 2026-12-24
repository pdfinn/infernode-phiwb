# the argument of republic-overreach.md as claude-opus-5-5 read it: check that it says what the text says
atom	just_pattern	the just does not desire more than his like but more than his unlike
atom	unjust_pattern	the unjust desires more than both his like and his unlike
atom	musician_pattern	a musician would not claim to exceed a musician but would claim to exceed the non-musician
atom	physician_pattern	a physician would not wish to go beyond another physician but would wish to go beyond the non-physician
atom	knower_pattern	any man who has knowledge would not wish to do more than another man who has knowledge, but the same as his like
atom	ignorant_pattern	the ignorant desires to have more than either the knowing or the ignorant
atom	knowing_wise	the knowing is wise
atom	wise_good	the wise is good
atom	wise_good_pattern	the wise and good will not desire to gain more than his like, but more than his unlike and opposite
atom	bad_ignorant_pattern	the bad and ignorant will desire to gain more than both
atom	unjust_wise_good	the unjust is good and wise
atom	just_like_wise	the just is like the wise and good
atom	unjust_like_evil	the unjust is like the evil and ignorant
P1	S1	just_pattern ∧ unjust_pattern
P2	S3	unjust_wise_good	says thrasymachus
P3	S18	musician_pattern	kind empirical
P4	S23	physician_pattern	kind empirical
P5	S27	knower_pattern
P6	S29	ignorant_pattern
P7	S31	knowing_wise	kind conceptual
P8	S33	wise_good	kind conceptual
# The step from the arts examples to knowledge in general is an induction; assumed.
A1	-	musician_pattern ∧ physician_pattern → knower_pattern
A2	-	knower_pattern ∧ knowing_wise ∧ wise_good → wise_good_pattern
A3	-	ignorant_pattern → bad_ignorant_pattern
C1	S35	wise_good_pattern	from P5 P7 P8 A2
C2	S37	bad_ignorant_pattern	from P6 A3
# S6/S7: each is such as his like. The argument uses it as: sharing the pattern of desire makes one like the other; this direction is assumed.
A4	-	just_pattern ∧ wise_good_pattern → just_like_wise
A5	-	unjust_pattern ∧ bad_ignorant_pattern → unjust_like_evil
C	S44	just_like_wise ∧ unjust_like_evil	from P1 C1 C2 A4 A5
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
