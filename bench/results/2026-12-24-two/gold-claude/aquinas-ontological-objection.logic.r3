# reading 3 of aquinas-ontological-objection.md by claude-opus-5-5
atom	known_on_terms	God exists is known as soon as its terms are known
atom	self_evident	the proposition "God exists" is self-evident
atom	signifies_greatest	the word "God" signifies that than which nothing greater can be conceived
atom	understood	the word "God" is understood
atom	exists_mentally	God exists mentally
atom	exists_actually	God exists actually
atom	actual_greater	that which exists actually and mentally is greater than that which exists only mentally
# S2: definition of self-evidence (attributed in part to the Philosopher for first principles)
P1	S2	known_on_terms → self_evident	kind conceptual
P2	S5	signifies_greatest	kind conceptual
P3	S6	actual_greater	kind conceptual
P4	S7	understood → exists_mentally
P5	S7	understood
# S7: the step from mental to actual existence rests on S5 and S6
P6	S7	signifies_greatest ∧ actual_greater ∧ exists_mentally → exists_actually
C1	S7	exists_actually	from P2 P3 P4 P5 P6
# S4: as soon as the word is understood, God's existence is seen
P7	S4	(understood → exists_actually) → known_on_terms
C	S8	self_evident	from C1 P7 P1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
