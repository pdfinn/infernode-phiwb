# reading 3 of aquinas-will-necessary.md by claude-opus-5-5
logic	s5
atom	wills	God wills that a person be saved
atom	saved	the person is saved
atom	imposes	the will of God imposes necessity on the things willed
P1	S2	saved → wills	says augustine
P2	S3	wills → □saved	says augustine
# S3 "if He wills it, it must necessarily be" read as wills -> []saved; could be read as [](wills -> saved)
P3	S2	saved → wills
P4	S3	wills → □saved
A1	-	(wills → □saved) → imposes
C	S1	imposes	from P4 A1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
