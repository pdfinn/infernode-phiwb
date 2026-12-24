from z3 import *
U=DeclareSort('U'); B=BoolSort(); f=lambda n:Function(n,U,U,B)
does,alt,wants,thr,opn,co,ow,fr=map(f,['does','alt','wants','threat','open','coerced','owned','free']); x,y,z,w=Consts('x y z w',U)
A={'D1':ForAll([x,y],opn(x,y)==And(does(x,y),Exists(z,alt(y,z)))),'D2':ForAll([x,y],co(x,y)==And(does(x,y),Exists(w,thr(w,y)))),'D3':ForAll([x,y],ow(x,y)==And(does(x,y),wants(x,y))),'D4':ForAll([x,y],fr(x,y)==And(opn(x,y),ow(x,y),Not(co(x,y)))),
'P1':ForAll([w,y],Implies(thr(w,y),Exists(z,alt(y,z)))),'P2':ForAll([x,y],Implies(co(x,y),wants(x,y))),'P3':Exists([x,y],co(x,y))}
G=Exists([x,y],And(opn(x,y),ow(x,y),Not(fr(x,y))))
def q(n,g):
    s=Solver(); s.set('timeout',10000); s.add([A[k] for k in n]+([Not(g)] if g is not None else [])); return s.check()
print('system can be true:',q(A,None)); print('result (unsat = proved):',q(A,G))
for k in A: print('without',k,q([j for j in A if j!=k],G))
