# reading 2 of hume-induction.md by claude-opus-5-5
atom	arg	we are engaged by arguments to put trust in past experience and make it the standard of our future judgement
atom	demo_arg	there is a demonstrative argument (concerning relations of ideas) for trusting past experience
atom	prob_arg	there is a probable argument (concerning matter of fact and existence) for trusting past experience
atom	change_noncontradictory	it implies no contradiction that the course of nature may change
atom	founded_cause	all arguments concerning existence are founded on the relation of cause and effect
atom	derived_exp	our knowledge of the relation of cause and effect is derived entirely from experience
atom	suppose_uniform	all our experimental conclusions proceed upon the supposition that the future will be conformable to the past
atom	circular	to prove that supposition by probable arguments is going in a circle, taking for granted the very point in question
# S1: every argument is either demonstrative or probable, applied to arguments for trusting past experience
P1	S1	arg → demo_arg ∨ prob_arg	kind conceptual
P2	S2	change_noncontradictory
# S5: what is conceivable implies no contradiction and cannot be proved false demonstratively; applied to a change in the course of nature
P3	S5	change_noncontradictory → ¬demo_arg	kind conceptual
C1	S2	¬demo_arg	from P2 P3
C2	S6	arg → prob_arg	from P1 C1
P4	S8	founded_cause
P5	S8	derived_exp
P6	S8	suppose_uniform
P7	S9	founded_cause ∧ derived_exp ∧ suppose_uniform → circular
C3	S9	circular	from P4 P5 P6 P7
# Unstated: a circular proof is no genuine probable argument
A1	-	circular → ¬prob_arg
C	S7	¬prob_arg	from C3 A1
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/argue prompthash=48e3990c5a0a date=2026-12-24 confined=namespace net=none
