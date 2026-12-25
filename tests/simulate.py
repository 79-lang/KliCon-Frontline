from random import Random
from statistics import mean
from math import hypot
from collections import Counter
P=[2,2,2]
def battle(a,b,seed,reverse=False):
    rng=Random(seed)
    # id -> side, x, y, hp, next shot, ammo, target
    s={}
    for side,line in enumerate((a,b)):
        for col,n in enumerate(line):
            for j in range(n):
                s[len(s)]=[side,col+.5+(j-(n-1)/2)*.30,1.5+5*side,100.,0,60,None]
    for tick in range(1200):
        alive=[i for i in s if s[i][3]>0]
        damage=Counter()
        moves={}
        shots=[]
        for i in (alive[::-1] if reverse else alive):
            side,x,y,hp,ready,ammo,t=s[i]
            def dist(k):return hypot(s[k][1]-x,s[k][2]-y)
            if t not in alive or dist(t)>2.000001:
                t=min((k for k in alive if s[k][0]!=side),key=lambda k:(round(dist(k)*1000000),k))
            d=dist(t)
            if d>2.000001:
                s[i][6]=None
                f=min(.05,d-2)/d
                moves[i]=(x+(s[t][1]-x)*f,y+(s[t][2]-y)*f)
            else:
                s[i][6]=t
                if ready<=tick and ammo:shots.append(i)
        for i in sorted(shots):
            s[i][4]=tick+20
            s[i][5]-=1
            u,v=rng.random(),rng.random()
            if u<.75:damage[s[i][6]]+=16*(.9+.2*v)
        for i,d in damage.items():s[i][3]=max(0,s[i][3]-d)
        for i,(x,y) in moves.items():
            if s[i][3]>0:s[i][1:3]=x,y
        live=Counter(z[0] for z in s.values() if z[3]>0)
        if len(live)<2:return ('W' if live[0] else 'L' if live[1] else 'D',tick/20)
    return 'T',60
if __name__=='__main__':
    for b in ([1,1,1],[2,1,1],[2,2,1],[2,0,2,2],P):
        r=[battle(P,b,i) for i in range(1000)]
        if b==P:assert r==[battle(P,b,i,True) for i in range(1000)]
        t=sorted(x[1] for x in r)
        print(b,Counter(x[0] for x in r),mean(t),t[99],t[499],t[899])
    check=[battle(P,[2,0,2,2],i) for i in range(1000,2000)]
    print("validation",Counter(x[0] for x in check),mean(x[1] for x in check))
