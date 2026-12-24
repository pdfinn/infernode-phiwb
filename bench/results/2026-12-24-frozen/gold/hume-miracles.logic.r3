# the argument of hume-miracles.md as claude-opus-5-5 read it: check that it says what the text says
atom	miracle	the event is a miracle, a violation of the laws of nature
atom	common_course	the event ever happens in the common course of nature
atom	uniform_against	there is a uniform experience against the event
atom	full_proof	there is a direct and full proof against the existence of the miracle
atom	superior_proof	there is an opposite proof which is superior
atom	credible	the miracle is rendered credible
P1	S3	common_course → ¬miracle	kind conceptual
P2	S6	miracle → ¬common_course	kind conceptual
A1	-	¬common_course → uniform_against
C1	S6	miracle → uniform_against	from P2 A1
P3	S7	uniform_against → full_proof
C	S7	miracle → full_proof	from C1 P3
P4	S7	credible → superior_proof
# S6 "otherwise the event would not merit that appellation" read as: a miracle never happens in the common course (converse direction of S3); A1 links never-observed to uniform experience against, as S5 illustrates.
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
