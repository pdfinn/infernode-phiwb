# the argument of aquinas-will-antecedent.md as claude-opus-5-5 read it: check that it says what the text says
logic	s5
atom	cause_nec	whatever God wills is necessary by its antecedent cause (the divine will)
atom	abs_nec	whatever God wills is necessary absolutely
atom	cond_true	the conditional "if God wills a thing, it comes to pass" is true
atom	cond_nec	the conditional "if God wills a thing, it comes to pass" is necessary
atom	wills	God wills a thing
atom	comes	the thing comes to pass
# S2 general principle instantiated for things God wills; "necessary by antecedent cause" vs "absolutely" are the two senses at issue
P1	S2	cause_nec → abs_nec	kind conceptual
P2	S3	cause_nec
P3	S4	cond_true
P4	S4	cond_true → cond_nec
C1	S4	cond_nec	from P3 P4
A1	-	cond_nec → cause_nec
C	S5	abs_nec	from P1 P2 C1 A1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
