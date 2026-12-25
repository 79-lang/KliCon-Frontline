import simulate,json,random,sys
class Stream(random.Random):
    def __init__(self,seed):
        super().__init__(seed)
        self.values=[]
        global current
        current=self
    def random(self):
        self.values.append(super().random())
        return self.values[-1]
simulate.Random=Stream
for i,w in enumerate([[1,1,1],[2,1,1],[2,0,2,2]]):
    for seed in range(int(sys.argv[1])):
        code,d=simulate.battle(simulate.P,w,seed)
        print(json.dumps([i,seed,code,round(d*20),current.values]),flush=True)
