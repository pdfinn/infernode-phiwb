# the argument of republic-overreach.md as claude-opus-5-5 read it: check that it says what the text says
atom	just_not_exceed_like	the just does not desire more than his like but only more than his unlike
atom	unjust_exceeds_both	the unjust desires more than both his like and his unlike
atom	wise_not_exceed_like	the wise and good will not desire to gain more than his like, but more than his unlike
atom	ignorant_exceeds_both	the bad and ignorant will desire to gain more than both
atom	knower_not_exceed_like	any man who has knowledge would not wish to do more than another man who has knowledge
atom	ignorant_desires_more_than_both	the ignorant desires to have more than either the knowing or the ignorant
atom	knowing_is_wise	the knowing is wise
atom	wise_is_good	the wise is good
atom	musician_not_exceed	a musician would not claim to exceed a musician but would the non-musician
atom	physician_not_exceed	a physician would not wish to go beyond a physician but would the non-physician
atom	like_principle	each is such as his like is
atom	just_like_wise	the just is like the wise and good
atom	unjust_like_ignorant	the unjust is like the evil and ignorant
P1	S1	just_not_exceed_like ∧ unjust_exceeds_both
P2	S7	like_principle	kind conceptual
P3	S18	musician_not_exceed	kind empirical
P4	S23	physician_not_exceed	kind empirical
P5	S27	knower_not_exceed_like
P6	S29	ignorant_desires_more_than_both
P7	S31	knowing_is_wise	kind conceptual
P8	S33	wise_is_good	kind conceptual
A1	-	musician_not_exceed ∧ physician_not_exceed → knower_not_exceed_like
C1	S35	wise_not_exceed_like	from P5 P7 P8 A2
A2	-	knower_not_exceed_like ∧ knowing_is_wise ∧ wise_is_good → wise_not_exceed_like
A3	-	ignorant_desires_more_than_both → ignorant_exceeds_both
C2	S37	ignorant_exceeds_both	from P6 A3
A4	-	like_principle → (just_not_exceed_like ∧ wise_not_exceed_like → just_like_wise)
A5	-	like_principle → (unjust_exceeds_both ∧ ignorant_exceeds_both → unjust_like_ignorant)
C	S44	just_like_wise ∧ unjust_like_ignorant	from P1 P2 C1 C2 A4 A5
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
# mended: C1 is drawn from A2 too, which this reading states and left out of its from
