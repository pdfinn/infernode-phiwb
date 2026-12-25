# reading 4 of mill-proof.md by claude-opus-5-5
atom	desires_own	each person, so far as he believes it attainable, desires his own happiness
atom	desirable_cap	happiness is desirable, in the sense of capable of being desired (as visible/audible)
atom	own_good	each person's happiness is a good to that person (desirable in the sense of worthy of desire)
atom	general_good	the general happiness is a good to the aggregate of all persons
atom	end_conduct	happiness is one of the ends of conduct
atom	criterion	happiness is one of the criteria of morality
# "desirable" shifts sense: in S3 (by analogy with visible/audible) it means capable of being desired (desirable_cap); in S6 the conclusion is that happiness is a good, i.e. worthy of desire (own_good). Kept as separate atoms.
P1	S3	desires_own → desirable_cap
P2	S5	desires_own	kind empirical
C1	S6	desirable_cap	from P1 P2
P3	S6	desires_own → own_good
C2	S6	own_good	from P2 P3
P4	S6	own_good → general_good
C3	S6	general_good	from C2 P4
P5	S7	general_good → end_conduct
P6	S7	end_conduct → criterion
C	S7	end_conduct ∧ criterion	from C3 P5 P6
# S6 moves from the fact of desire (S5) to happiness being a good; the text treats the S3 evidence-of-desirability as supporting this, which rests on the shift in "desirable".
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
