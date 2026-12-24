# the argument of locke-labour.md as claude-opus-5-5 read it: check that it says what the text says
atom	common	the earth and all inferior creatures are common to all men
atom	owns_person	every man has a property in his own person
atom	owns_labour	the labour of his body and the work of his hands are properly his
atom	removes	he removes a thing out of the state that nature hath provided and left it in
atom	mixes	he hath mixed his labour with it and joined to it something that is his own
atom	property	he thereby makes it his property
atom	enough_left	there is enough, and as good, left in common for others
atom	excludes	something annexed to it excludes the common right of other men
P1	S1	common	kind empirical
P2	S1	owns_person
C1	S2	owns_labour	from P2
A1	-	owns_person → owns_labour
P3	S3	removes → mixes
P4	S4	owns_labour ∧ mixes ∧ enough_left → excludes
P5	S3	mixes ∧ owns_labour → property
P6	-	removes
C	S3	property	from C1 P3 P5 P6
# S4 restates and qualifies the conclusion with the proviso; enough_left is an extra condition there.
# A1 made explicit as the step from property in person to property in labour; P6 assumes the case where he removes something, so it should be A2 strictly.
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
