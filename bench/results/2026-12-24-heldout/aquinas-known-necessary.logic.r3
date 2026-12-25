# the argument of aquinas-known-necessary.md as claude-opus-5-5 read it: check that it says what the text says
logic	s5
# The argument is about an arbitrary contingent future thing; modal arguments take no quantifiers, so it is written propositionally.
atom	known_god	the contingent future thing is known by God
atom	known_us	the thing is known by us
atom	be	the contingent future thing is (comes to be)
atom	god_more_certain	the knowledge of God is much more certain than ours
# S2 "everything known by God must necessarily be" could be read as the necessity of the consequence, [](known_god -> be), or as the necessity of the consequent, known_god -> []be.
# I take the second reading, which the conclusion needs; the first would not yield C.
P1	S2	known_god → □be
P2	S2	known_us → □be
P3	S2	god_more_certain	kind conceptual
P4	S3	¬□be
C	S4	¬known_god	from P1 P4
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
