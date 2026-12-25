# the argument of aristotle-function.md as claude-opus-5-5 read it: check that it says what the text says
atom	crafts_have_work	carpenter and cobbler have certain works and courses of action
atom	members_have_work	eye, hand, and foot, and generally each of his members, has manifestly some special work
atom	man_has_work	the whole Man, as distinct from all these, has some work of his own
# Rhetorical questions read as assertions; the analogical inference is written as a conditional the text relies on.
P1	S1	crafts_have_work	kind empirical
P2	S1	members_have_work	kind empirical
A1	-	crafts_have_work ∧ members_have_work → man_has_work
C	S1	man_has_work	from P1 P2 A1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
