# reading 2 of hume-miracles.md by claude-opus-5-5
atom	miracle	the event is a miracle
atom	violates_laws	the event is a violation of the laws of nature
atom	uniform_exp	there is a uniform experience against the event
atom	common_course	the event happens in the common course of nature
atom	proof_against	there is a direct and full proof against the existence of the event
atom	superior_proof	there is an opposite proof which is superior
atom	credible	the miracle is rendered credible
atom	laws_by_exp	a firm and unalterable experience has established the laws of nature
P1	S1	miracle → violates_laws	kind conceptual
P2	S1	laws_by_exp	kind empirical
A1	-	laws_by_exp ∧ violates_laws → uniform_exp
P3	S3	common_course → ¬miracle	kind conceptual
A2	-	¬uniform_exp → common_course
C1	S6	miracle → uniform_exp	from P3 A2
P4	S7	uniform_exp → proof_against
C	S7	miracle → proof_against	from C1 P4
P5	S7	credible → superior_proof
# S1 also argues miracle -> proof via P1 P2 A1; S6 "therefore" draws on S3-S5, so C1 is taken from P3 A2.
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
