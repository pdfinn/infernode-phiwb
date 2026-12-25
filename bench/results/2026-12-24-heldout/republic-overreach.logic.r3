# reading 3 of republic-overreach.md by claude-opus-5-5
atom	just_like_unlike	the just does not desire more than his like but more than his unlike
atom	unjust_both	the unjust desires more than both his like and his unlike
atom	wise_like_unlike	the wise and good will not desire to gain more than his like, but more than his unlike
atom	ignorant_both	the bad and ignorant will desire to gain more than both
atom	musician_pattern	the musician would not claim to exceed a musician but would exceed the non-musician
atom	physician_pattern	the physician would not go beyond another physician but beyond the non-physician
atom	knowing_like_unlike	the man who has knowledge would not wish to do more than another who has knowledge, but more than the ignorant
atom	ignorant_more	the ignorant desires more than either the knowing or the ignorant
atom	knowing_wise	the knowing is wise
atom	wise_good	the wise is good
atom	like_principle	each is such as his like is
atom	just_like_wise	the just is like the wise and good
atom	unjust_like_evil	the unjust is like the evil and ignorant
P1	S1	just_like_unlike
P2	S1	unjust_both
P3	S7	like_principle	kind conceptual
P4	S17	musician_pattern
P5	S22	physician_pattern
P6	S26	knowing_like_unlike
P7	S29	ignorant_more
P8	S31	knowing_wise
P9	S33	wise_good
C1	S35	wise_like_unlike	from P4 P5 P6 P8 P9
C2	S37	ignorant_both	from P7
A1	-	musician_pattern ∧ physician_pattern ∧ knowing_like_unlike ∧ knowing_wise ∧ wise_good → wise_like_unlike
A2	-	ignorant_more → ignorant_both
A3	-	like_principle ∧ just_like_unlike ∧ wise_like_unlike → just_like_wise
A4	-	like_principle ∧ unjust_both ∧ ignorant_both → unjust_like_evil
C	S44	just_like_wise ∧ unjust_like_evil	from P1 P2 P3 C1 C2 A3 A4
# C1 and C2 also rely on A1 and A2 respectively; the generalisation from the arts to the wise is inductive in the text.
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
