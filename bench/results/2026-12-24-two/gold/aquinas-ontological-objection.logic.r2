# the argument of aquinas-ontological-objection.md as claude-opus-5-5 read it: check that it says what the text says
atom	understood	the signification of the word "God" is understood
atom	means_greatest	by the word "God" is signified that thing than which nothing greater can be conceived
atom	exists_mentally	God exists mentally
atom	exists_actually	God exists actually
atom	actual_greater	that which exists actually and mentally is greater than that which exists only mentally
atom	seen_at_once	as soon as the signification of the word "God" is understood, it is at once seen that God exists
atom	known_from_terms	"God exists" is known as soon as its terms are known
atom	self_evident	the proposition "God exists" is self-evident
P1	S2	known_from_terms → self_evident	kind conceptual
P2	S2	known_from_terms → self_evident	says aristotle
P3	S5	means_greatest	kind conceptual
P4	S6	actual_greater
P5	S7	understood → exists_mentally
A1	-	understood
A2	-	means_greatest ∧ actual_greater ∧ exists_mentally → exists_actually
C1	S7	exists_actually	from P3 P4 P5 A1 A2
A3	-	understood ∧ exists_actually → seen_at_once
C2	S4	seen_at_once	from C1 A1 A3
A4	-	seen_at_once → known_from_terms
C	S8	self_evident	from C2 A4 P1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
