# the argument of judge-interest.md as claude-opus-5-5 read it: check that it says what the text says
# "interest" equivocates: in S1 it means a stake (personal gain) in the outcome; in S2 it means attention/concern.
# "must" in S1 read as a normative requirement on judges sitting; "may" in S3 as permission. Rendered with quantifiers as a condition for being permitted to sit, without modal operators.
atom	worthy(x)	x is a judge worthy of the name
atom	stake(x)	x has an interest (a stake) in the case before her
atom	attends(x)	x takes an interest in (attends to each detail of) the case before her
atom	may_sit(x)	x may sit in judgment
P1	S1	∀x (may_sit(x) → ¬stake(x))	kind normative
P2	S2	∀x (worthy(x) → attends(x))
C	S3	∀x (worthy(x) → ¬may_sit(x))	from P1 P2
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
