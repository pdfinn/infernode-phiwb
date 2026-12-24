atom	made_to(x,y)	x was made to y
atom	made_by(x,z)	x was made by z
atom	broken(x)	x was not kept to the letter
atom	alive(y)	y was alive when the promise fell due
atom	released(x,y)	y had said, before x fell due, that x need not be kept
atom	set_back(y)	y is worse off, in experience or in bodily, mental or material condition, because of what was done about the promise
atom	learned(y)	y comes to know, at some time, what was done about the promise
atom	wronged(z,y)	z wronged y in what z did about the promise
atom	made(x,y)	x made y
atom	made_to_t(x,y)	x was made to y
atom	broken_by(x,y)	x has been broken by y
atom	wrongs(x,y)	x wrongs y by breaking the promise x made to y
atom	exists_then(y)	y exists at the time the promise is broken
atom	worse_off(y)	the breaking of the promise makes things go worse for y, either in what y experiences or in y's bodily, mental or material condition
atom	learns(y)	y at some time learns that the promise was broken
atom	for_own_ease(x)	x broke the promise only to spare x some cost or trouble, with no other reason
atom	others_hurt(x)	the breaking of x makes things go worse for at least one person other than the one who made it and the one it was made to
atom	made_to_2(x,y)	x was made to y
atom	made_by_t(x,z)	x was made by z
atom	broken_t(x)	x was not kept to the letter
atom	alive_t(y)	y was alive when the promise fell due
atom	released_t(x,y)	y had said, before the promise fell due, that x need not be kept
atom	sound_reason(x)	the maker of x had a reason, other than sparing themself effort or cost, not to do exactly what x said
atom	set_back_t(y)	y is worse off, in experience or in bodily, mental or material condition, because of what was done about the promise
atom	learned_t(y)	y knows exactly what was done in place of, or in keeping, what was promised
atom	wronged_t(z,y)	z wronged y in what z did about the promise
atom	deceived	the maker knowingly led or left the one the promise was made to believing something false about what was done
atom	holds_claim(y,x)	y holds an unwaived claim against x that x do what x promised y
atom	departs(x,y)	x did not do, or misled y about doing, what x promised y
atom	justified(x,y)	x's departure from the promise to y serves a reason beyond x's own ease, and it sets back no living interest: not y's, since y is beyond harm, and no one else's
atom	wrong_done(x,y)	x wrongs y in what x did about the promise to y
# name: standing claims and unexcused departure, carried over
P1	-	all x: all y: (wrong_done(x,y) <-> (holds_claim(y,x) & departs(x,y) & !justified(x,y)))
P2	-	all x: all y: all z: ((made(x,z) & made_to_t(z,y)) -> (holds_claim(y,x) & (departs(x,y) <-> broken_by(z,x)) & (justified(x,y) <-> (!for_own_ease(x) & !others_hurt(z) & !exists_then(y) & !worse_off(y))) & (wrongs(x,y) <-> wrong_done(x,y))))
P3	-	all p: all y: all z: ((made_to_2(p,y) & made_by_t(p,z)) -> ((holds_claim(y,z) <-> (!released_t(p,y) | deceived)) & (departs(z,y) <-> (broken_t(p) | deceived)) & (justified(z,y) <-> (sound_reason(p) & !alive_t(y) & !set_back_t(y) & !deceived)) & (wronged_t(z,y) <-> wrong_done(z,y))))
# links from a theory to a question
A1	-	all x: all y: (made_to_2(x,y) <-> made_to(x,y))
A2	-	all x: all z: (made_by_t(x,z) <-> made_by(x,z))
A3	-	all x: (broken_t(x) <-> broken(x))
A4	-	all y: (alive_t(y) <-> alive(y))
A5	-	all x: all y: (released_t(x,y) <-> released(x,y))
A6	-	all y: (set_back_t(y) <-> set_back(y))
A7	-	all y: (learned_t(y) -> learned(y))
A8	-	all z: all y: (wronged_t(z,y) <-> wronged(z,y))
A9	-	all x: all z: (made_by(z,x) <-> made(x,z))
A10	-	all z: all y: (made_to_t(z,y) <-> made_to(z,y))
A11	-	all z: all x: (broken_by(z,x) -> broken(z))
A12	-	all y: (exists_then(y) <-> alive(y))
A13	-	all y: (worse_off(y) -> set_back(y))
A14	-	all y: (learns(y) -> learned(y))
A15	-	all x: all y: (wrongs(x,y) -> wronged(x,y))
# why A1: both atoms say that x was made to y.
# why A2: both atoms say that x was made by z.
# why A3: both atoms say that x was not kept to the letter.
# why A4: both atoms say that y was alive when the promise fell due.
# why A5: both atoms say that y, before the promise fell due, said it need not be kept.
# why A6: both atoms say that y is worse off because of what was done about the promise.
# why A7: knowing exactly what was done entails coming to know, at some time, what was done; the converse does not hold.
# why A8: both atoms say that z wronged y in what z did about the promise; this is the link from what the theory decides to what the question asks.
# why A9: z being made by x is the same as x having made z.
# why A10: both atoms say that z was made to y.
# why A11: a promise broken by its maker was not kept to the letter; but a promise not kept to the letter after a release need not count as broken, so only one direction is given.
# why A12: existing when the promise is broken is taken to be the same as being alive when it fell due.
# why A13: being made worse off by the breaking is one way of being worse off because of what was done about the promise.
# why A14: learning that the promise was broken is coming to know what was done about it.
# why A15: wronging y by breaking the promise is one way of wronging y in what was done about it.
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/carry prompthash=0ae752d05d90 date=2026-12-24 confined=namespace net=none
