# the argument of hume-miracles.md as claude-opus-5-5 read it: check that it says what the text says
atom	miracle_violation	a miracle is a violation of the laws of nature
atom	laws_uniform_experience	a firm and unalterable (uniform) experience has established the laws of nature
atom	uniform_against	there is a uniform experience against every miraculous event
atom	uniform_is_proof	a uniform experience amounts to a proof
atom	full_proof_against	there is a direct and full proof, from the nature of the fact, against the existence of any miracle
atom	superior_opposite	there is an opposite proof which is superior
atom	credible	the miracle is rendered credible
atom	common_course_not_miracle	nothing is esteemed a miracle if it ever happen in the common course of nature
P1	S1	miracle_violation	kind conceptual
P2	S1	laws_uniform_experience	kind empirical
P3	S3	common_course_not_miracle	kind conceptual
A1	-	miracle_violation ∧ laws_uniform_experience ∧ common_course_not_miracle → uniform_against
C1	S6	uniform_against	from P1 P2 P3 A1
P4	S7	uniform_is_proof
A2	-	uniform_against ∧ uniform_is_proof → full_proof_against
C	S7	full_proof_against	from C1 P4 A2
P5	S7	credible → superior_opposite
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
