# the argument of judge-interest.md as claude-opus-5-5 read it: check that it says what the text says
# "interest" changes sense: in S1 it means a personal stake in the outcome; in S2 it means attention to the case.
# Each sense gets its own atom. The conclusion follows only if the two are joined, and they are not joined here.
# "must" in S1 is read as a condition on who may sit: whoever may sit in judgment has no stake. The modal is folded into the predicate may_sit(x), since quantified arguments take no modal operators.
atom	may_sit(x)	x may sit in judgment
atom	stake(x)	x has an interest in the case before her (a personal stake in its outcome)
atom	worthy(x)	x is a judge worthy of the name
atom	attends(x)	x takes an interest in the case before her (attends to each detail of it)
P1	S1	∀x (may_sit(x) → ¬stake(x))	kind normative
P2	S2	∀x (worthy(x) → attends(x))
C	S3	∀x (worthy(x) → ¬may_sit(x))	from P1 P2
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
