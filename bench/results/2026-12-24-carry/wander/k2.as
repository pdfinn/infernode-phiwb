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
atom	infringes(x,y)	x has failed a claim y holds on x, by departing from what x undertook to y without y's leave, or by misleading y about what x did
atom	justified(x,y)	x had a reason to depart from what x owed y that is not merely sparing x effort or cost
atom	harms(x,y)	what x did about x's undertaking to y left y, or some third party, worse off in experience or condition
atom	wrongs_n(x,y)	x wrongs y in what x did about x's undertaking to y
# name: wrong as unexcused infringement of a claim, carried over
P1	-	all x: all y: (wrongs_n(x,y) <-> (infringes(x,y) & (!justified(x,y) | harms(x,y))))
P2	-	all x: all y: all z: ((made(x,z) & made_to_t(z,y) & broken_by(z,x)) -> infringes(x,y))
P3	-	all x: all y: all z: ((made(x,z) & made_to_t(z,y) & broken_by(z,x)) -> (justified(x,y) <-> !for_own_ease(x)))
P4	-	all x: all y: all z: ((made(x,z) & made_to_t(z,y) & broken_by(z,x)) -> (harms(x,y) <-> (worse_off(y) | others_hurt(z))))
P5	-	all x: all y: all z: ((made(x,z) & made_to_t(z,y) & broken_by(z,x)) -> (wrongs(x,y) <-> wrongs_n(x,y)))
P6	-	all x: all y: all z: ((made_to_2(x,y) & made_by_t(x,z)) -> (infringes(z,y) <-> ((broken_t(x) & !released_t(x,y)) | deceived)))
P7	-	all x: all y: all z: ((made_to_2(x,y) & made_by_t(x,z)) -> (justified(z,y) <-> sound_reason(x)))
P8	-	all x: all y: all z: ((made_to_2(x,y) & made_by_t(x,z)) -> (harms(z,y) <-> set_back_t(y)))
P9	-	all x: all y: all z: ((made_to_2(x,y) & made_by_t(x,z)) -> (wronged_t(z,y) <-> wrongs_n(z,y)))
# links from a theory to a question
A1	-	all x: all y: (made_to(x,y) <-> made_to_2(x,y))
A2	-	all x: all z: (made_by(x,z) <-> made_by_t(x,z))
A3	-	all x: (broken(x) <-> broken_t(x))
A4	-	all y: (alive(y) <-> alive_t(y))
A5	-	all x: all y: (released(x,y) <-> released_t(x,y))
A6	-	all y: (set_back(y) <-> set_back_t(y))
A7	-	all y: (learned_t(y) -> learned(y))
A8	-	all z: all y: (wronged(z,y) <-> wronged_t(z,y))
A9	-	all x: all z: (made(x,z) <-> made_by(z,x))
A10	-	all z: all y: (made_to_t(z,y) <-> made_to(z,y))
A11	-	all z: all x: (broken_by(z,x) -> broken(z))
# why A1: both atoms say that the promise was made to that person.
# why A2: both atoms say that the promise was made by that person.
# why A3: both atoms say that the promise was not kept to the letter.
# why A4: both atoms say that the person was alive when the promise fell due.
# why A5: both atoms say that, before the promise fell due, the person it was made to said it need not be kept.
# why A6: both atoms say that the person is worse off, in experience or condition, because of what was done about the promise.
# why A7: knowing exactly what was done is one way of coming to know what was done, but coming to know something about it does not mean knowing it exactly.
# why A8: both atoms say that the maker wronged the person in what the maker did about the promise; this joins what the theory decides to what the question asks.
# why A9: x made the promise z exactly when z was made by x.
# why A10: both atoms say that the promise was made to that person.
# why A11: a promise that has been broken by someone was not kept to the letter, but a promise not kept to the letter need not count as broken, as when the person released the maker from it.
# read model=claude-opus-5-5 temperature=0.70 maxtokens=8192 thinking=disabled prompt=/lib/phil/carry prompthash=0ae752d05d90 date=2026-12-24 confined=namespace net=none
