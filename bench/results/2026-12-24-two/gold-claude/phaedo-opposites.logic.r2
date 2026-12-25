# reading 3 of phaedo-opposites.md by claude-opus-5-5
atom	opposite(x)	x has an opposite
atom	genopp(x)	x is generated out of its opposite
atom	souls_below	our souls exist in the world below
domain	life death
P1	S12	∀x (opposite(x) → genopp(x))	kind conceptual
P2	S17	∀x (opposite(x) → genopp(x))
P3	S19	opposite(life)
P4	S22	opposite(death)
C1	S23	genopp(life) ∧ genopp(death)	from P1 P3 P4
C2	S39	genopp(life)	from C1
# The step from "the living are generated from the dead" to the souls' existing below is never stated; the text plainly relies on it.
A1	-	genopp(life) → souls_below
C	S41	souls_below	from C2 A1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
