# the argument of republic-function.md as claude-opus-5-5 read it: check that it says what the text says
atom	soul_has_ends	the soul has ends, such as superintending, commanding, deliberating, and living, which nothing else can fulfil
atom	soul_has_excellence	the soul has an excellence
atom	needs_excellence	the soul cannot fulfil her own ends when deprived of her excellence
atom	justice_excellence	justice is the excellence of the soul and injustice its defect
atom	just_lives_well	the just soul and the just man live well
atom	unjust_lives_ill	the unjust man lives ill
atom	just_happy	the just is happy
atom	unjust_miserable	the unjust is miserable
atom	happiness_profitable	happiness and not misery is profitable
atom	injustice_not_more_profitable	injustice can never be more profitable than justice
# "live well" shifts between performing the soul's functions well and living a good life; treated as one atom as the text does.
P1	S1	soul_has_ends	kind conceptual
P2	S6	soul_has_excellence	kind conceptual
P3	S8	needs_excellence
P4	S12	justice_excellence
A1	-	soul_has_ends ∧ soul_has_excellence ∧ needs_excellence ∧ justice_excellence → just_lives_well ∧ unjust_lives_ill
C1	S14	just_lives_well ∧ unjust_lives_ill	from P1 P2 P3 P4 A1
P5	S16	(just_lives_well → just_happy) ∧ (unjust_lives_ill → unjust_miserable)
C2	S18	just_happy ∧ unjust_miserable	from C1 P5
P6	S20	happiness_profitable	kind normative
A2	-	happiness_profitable ∧ just_happy ∧ unjust_miserable → injustice_not_more_profitable
C	S22	injustice_not_more_profitable	from C2 P6 A2
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
