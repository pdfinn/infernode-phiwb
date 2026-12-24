# reading 2 of aquinas-will-necessary.md by claude-opus-5-5
logic	s5
atom	god_wills	God wills that the person be saved (wills the thing)
atom	saved	the person is saved (the thing willed comes about)
P1	S2	saved → god_wills	says augustine
P2	S3	god_wills → □saved	says augustine
# "if He wills it, it must necessarily be": read as god_wills -> []saved (necessity of the consequent); could be read as [](god_wills -> saved).
P3	S2	saved → god_wills
P4	S3	god_wills → □saved
C	S1	god_wills → □saved	from P4
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
