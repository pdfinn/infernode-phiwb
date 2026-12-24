# the argument of aristotle-function.md as claude-opus-5-5 read it: check that it says what the text says
atom	craftsmen_work	carpenter and cobbler have certain works and courses of action
atom	members_work	each of man's members (eye, hand, foot) has manifestly some special work
atom	man_work	Man as Man has some work of his own
# Rhetorical questions read as asserting: craftsmen and members have works, so man has a work.
P1	S1	craftsmen_work	kind empirical
P2	S1	members_work	kind empirical
A1	-	craftsmen_work ∧ members_work → man_work
C	S1	man_work	from P1 P2 A1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
