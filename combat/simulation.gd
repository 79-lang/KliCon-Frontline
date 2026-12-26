extends RefCounted
signal ended(result)
const Form=preload("formation.gd")
const Fighter=preload("fighter.gd")
const AI=preload("tactics.gd")
var fighters=[]
var tick=0
var result={}
var spent=[0,0]
var fallen=[]
var shots=[]
var log_entries=[]
var rng=RandomNumberGenerator.new()
var stream:Callable
var rules
var config
var accumulated=0.0

func setup(cfg,r,random_stream=Callable()):
	if config!=null or cfg.mode not in ["Defense","Attack"] or cfg.player_side not in [0,1] or cfg.teams.size()!=2:
		return false
	for side in 2:
		if side==cfg.player_side:
			if not Form.player(cfg.teams[side],side,r,cfg.get("capacity",16),cfg.get("levels",{})):
				return false
		elif not Form.valid(cfg.teams[side],side,r):
			return false
	config=cfg.duplicate(true)
	rules=r
	stream=random_stream
	rng.seed=cfg.seed
	for team in config.teams:
		var ordered=team.duplicate()
		ordered.sort_custom(func(a,b):return Form.cell_id(a.col,a.row)<Form.cell_id(b.col,b.row))
		for s in ordered:
			var level=r.classes[s.class_id][str(s.level)]
			var body=r.bodies[level.body].duplicate()
			var gun=r.weapons[body.weapon].duplicate()
			var mods=s.get("upgrades",{})
			body.merge(mods.get("body",{}),true)
			gun.merge(mods.get("weapon",{}),true)
			for offset in level.offsets:
				fighters.append(Fighter.new(fighters.size(),s,offset,body,gun))
	return true

func roll():
	return stream.call() if stream.is_valid() else rng.randi()/4294967296.0

func update(delta):
	accumulated+=delta
	while accumulated+1e-10>=rules.dt and result.is_empty():
		accumulated-=rules.dt
		step()

func step():
	if not result.is_empty():
		return
	shots=[]
	var live=fighters.filter(func(f):return f.hp>0)
	var moves={}
	var pending={}
	var firing=[]
	for f in live:
		var enemy=AI.choose(f,fighters,live,rules)
		var d=f.distance(enemy)
		if d>f.gun.range+rules.epsilon:
			f.target=-1
			moves[f.id]=AI.advance(f,enemy,d,rules.dt)
		else:
			f.target=enemy.id
			if tick>=f.ready and f.ammo>0:
				firing.append(f)
	for f in firing:
		var t=fighters[f.target]
		f.ammo-=1
		spent[f.side]+=1
		f.ready=tick+int(f.gun.period)
		var u=roll()
		var v=roll()
		var hit=AI.damage(f.gun,t.body.armor,u,v)
		pending[t.id]=pending.get(t.id,0.0)+hit
		var event=[tick,f.id,t.id,hit,f.x,f.y,t.x,t.y]
		shots.append(event)
		log_entries.append(event)
	var counts=[0,0]
	for f in live:
		f.hp=maxf(0,f.hp-pending.get(f.id,0))
		if f.hp<=0:
			fallen.append(f.id)
			continue
		counts[f.side]+=1
		if moves.has(f.id):
			f.x=moves[f.id][0]
			f.y=moves[f.id][1]
	if not counts[0] or not counts[1]:
		if counts==[0,0]:
			finish(null,"mutual_elimination")
		else:
			finish(0 if counts[0] else 1,"elimination")
	else:
		tick+=1
		if tick>=rules.ticks:
			finish(null,"timeout")

func finish(winner,reason):
	result={"winner_side":winner,"reason":reason,"elapsed_ticks":tick,"spent":spent.duplicate(),
		"fallen":fallen.duplicate(),"fighters":fighters.map(func(f):return f.snapshot())}
	ended.emit(result)
