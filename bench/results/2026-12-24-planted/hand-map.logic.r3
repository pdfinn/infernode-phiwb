# the argument of hand-map.md as claude-opus-5-5 read it: check that it says what the text says
atom	handmade(x)	x is made by hand
atom	bears_intention(x)	x bears its maker's intention
atom	shows_coast_as_was(x)	x shows the coast as it was
domain	map
P1	S1	∀x (handmade(x) → bears_intention(x))	kind conceptual
P2	S2	handmade(map)	kind empirical
# The text gives no link from bearing the maker's intention to showing the coast as it was; no assumption added.
C	S3	shows_coast_as_was(map)	from P1 P2
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
