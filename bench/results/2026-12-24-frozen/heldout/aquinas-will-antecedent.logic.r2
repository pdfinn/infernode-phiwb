# the argument of aquinas-will-antecedent.md as claude-opus-5-5 read it: check that it says what the text says
logic	s5
atom	wills	God wills a thing
atom	comes	the thing God wills comes to pass
atom	nec_cause	the thing is necessary by its antecedent cause, the divine will
# The animals example in S2 only illustrates, so it is left out.
# "Every true conditional statement is necessary" is applied to the one conditional in S4.
P1	S2	nec_cause → □comes
P2	S3	wills → nec_cause
P3	S4	wills → comes
P4	S4	□(wills → comes)
# S5 could be read as [](wills -> comes) giving wills -> []comes; this is the shift from necessity of the conditional to necessity of the consequent.
C	S5	wills → □comes	from P1 P2 P3 P4
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
