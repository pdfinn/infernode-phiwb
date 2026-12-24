# the argument of aquinas-will-necessary.md as claude-opus-5-5 read it: check that it says what the text says
logic	s5
atom	saved	someone is saved
atom	wills_saved	God wills that one be saved
atom	imposes	the will of God imposes necessity on the things willed
# S3 "if He wills it, it must necessarily be" read as wills_saved -> []saved; could be read as [](wills_saved -> saved)
P1	S2	saved → wills_saved	says augustine
P2	S3	wills_saved → □saved	says augustine
P3	S2	saved → wills_saved
P4	S3	wills_saved → □saved
A1	-	(wills_saved → □saved) → imposes
C	S1	imposes	from P4 A1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
