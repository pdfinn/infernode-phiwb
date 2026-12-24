# the argument of aristotle-function.md as claude-opus-5-5 read it: check that it says what the text says
atom	crafts_have_work	carpenter and cobbler have certain works and courses of action
atom	members_have_work	each of Man's members (eye, hand, foot) has manifestly some special work
atom	man_has_work	Man as Man, the whole Man, has some work of his own
P1	S1	crafts_have_work	kind empirical
P2	S1	members_have_work	kind empirical
# The rhetorical questions are read as asserting the analogies and the conclusion.
A1	-	crafts_have_work ∧ members_have_work → man_has_work
C	S1	man_has_work	from P1 P2 A1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
