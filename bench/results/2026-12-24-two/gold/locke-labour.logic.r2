# reading 4 of locke-labour.md by gpt-6.3-astra
atom	common	the earth and all inferior creatures are common to all men
atom	own_person	every man has a property in his own person
atom	labour_his	the labour of his body and the work of his hands are properly his
atom	removes	he removes a thing out of the state that nature hath provided and left it in
atom	mixed	he hath mixed his labour with it and joined to it something that is his own
atom	property	he thereby makes it his property
atom	excludes	the thing has something annexed to it that excludes the common right of other men
atom	enough_left	there is enough, and as good, left in common for others
P1	S1	common
P2	S1	own_person
C1	S2	labour_his	from P2
P3	S3	removes → mixed
P4	S4	labour_his ∧ mixed ∧ enough_left → excludes
C2	S4	removes ∧ enough_left → excludes	from C1 P3 P4
A1	-	mixed ∧ excludes → property
C	S3	removes → property	from P3 C2 A1
# read model=gpt-6.3-astra temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
