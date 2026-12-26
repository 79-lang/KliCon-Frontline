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
var next_squad_id=0
# Fictional shared campaign tokens, never real-world ammunition specifications.
# A negative value preserves the isolated legacy simulator and lab scenarios.
const SUPPLY_COST={"infantry":1,"tanks":3,"apc":2,"artillery":3,"helicopters":3,"aircraft":4}
var shared_supply=-1
var shared_initial=-1
var shared_spent=0
var retreating=false
var retreat_ticks=0

static func action_cost(key):
	return int(SUPPLY_COST.get(key,1))

func shared_for(f):
	return shared_supply>=0 and f.side==config.player_side

func can_afford_action():
	for f in fighters:
		if f.hp>0 and shared_for(f) and shared_supply>=action_cost(f.class_id):
			return true
	return false

# Visually withdraw living game figures to their own edge; no more actions are
# processed for either side during the brief end-of-battle presentation.
func retreat_step():
	shots=[]
	var own_edge=0.1 if config.player_side==0 else Form.TOTAL_ROWS-0.1
	var all_home=true
	for f in fighters:
		f.target=-1
		if f.hp>0 and shared_for(f):
			f.y=move_toward(f.y,own_edge,8.0*rules.dt)
			all_home=all_home and is_equal_approx(f.y,own_edge)
	retreat_ticks+=1
	tick+=1
	if all_home or retreat_ticks>=20:
		finish(1-config.player_side,"supply_exhausted")
const APC_DISEMBARK_HP=20.0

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
	shared_supply=maxi(-1,int(cfg.get("shared_supply",-1)))
	shared_initial=shared_supply
	rules=r
	stream=random_stream
	rng.seed=cfg.seed
	for team in config.teams:
		var ordered=team.duplicate()
		ordered.sort_custom(func(a,b):return Form.cell_id(a.col,a.row)<Form.cell_id(b.col,b.row))
		for s in ordered:
			next_squad_id=maxi(next_squad_id,int(s.squad_id)+1)
			var level=r.classes[s.class_id][str(s.level)]
			var mods=s.get("upgrades",{})
			for i in level.offsets.size():
				var member=level.get("members",[])[i] if level.has("members") else level.body
				var body=r.bodies[member].duplicate()
				var gun=r.weapons[body.weapon].duplicate()
				body.merge(mods.get("body",{}),true)
				gun.merge(mods.get("weapon",{}),true)
				fighters.append(Fighter.new(fighters.size(),s,level.offsets[i],body,gun))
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
	if retreating:
		retreat_step()
		return
	if shared_supply>=0 and not can_afford_action():
		retreating=true
		retreat_step()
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
			if tick>=f.ready and (shared_supply>=action_cost(f.class_id) if shared_for(f) else f.ammo>0):
				firing.append(f)
	for f in firing:
		var t=fighters[f.target]
		if shared_for(f):
			var cost=action_cost(f.class_id)
			if shared_supply<cost:
				continue
			shared_supply-=cost
			shared_spent+=cost
		else:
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
	var disembark=[]
	for f in live:
		f.hp=maxf(0,f.hp-pending.get(f.id,0))
		if f.class_id=="apc" and not f.passengers_released and f.hp<=APC_DISEMBARK_HP:
			f.passengers_released=true
			disembark.append(f)
		if f.hp<=0:
			fallen.append(f.id)
			continue
		counts[f.side]+=1
		if moves.has(f.id):
			f.x=moves[f.id][0]
			f.y=moves[f.id][1]
	# Insert only after simultaneous damage/movement so passengers act next tick.
	for transport in disembark:
		counts[transport.side]+=release_passengers(transport)
	if not counts[0] or not counts[1]:
		if counts==[0,0]:
			finish(null,"mutual_elimination")
		else:
			finish(0 if counts[0] else 1,"elimination")
	else:
		tick+=1
		if shared_supply>=0 and not can_afford_action():
			retreating=true
		elif tick>=rules.ticks:
			finish(null,"timeout")

# A transport carries one (level I) or two (level II) abstract infantry figures.
# This is a battle-only squad; never changes persistent deployment or coins.
func release_passengers(transport):
	var level=clampi(transport.level,1,2)
	var spec=rules.classes.infantry[str(level)]
	var body=rules.bodies[spec.body].duplicate(true)
	var gun=rules.weapons[body.weapon].duplicate(true)
	var squad={"side":transport.side,"squad_id":next_squad_id,
		"class_id":"infantry","level":level,"col":0,"row":0}
	next_squad_id+=1
	for offset in spec.offsets:
		var passenger=Fighter.new(fighters.size(),squad,offset,body.duplicate(true),gun.duplicate(true))
		passenger.x=clampf(transport.x+passenger.x-0.5,0.1,Form.COLS-0.1)
		passenger.y=clampf(transport.y+passenger.y-0.5,0.1,Form.TOTAL_ROWS-0.1)
		passenger.ready=tick+1
		fighters.append(passenger)
	return spec.offsets.size()

func finish(winner,reason):
	result={"winner_side":winner,"reason":reason,"elapsed_ticks":tick,"spent":spent.duplicate(),
		"fallen":fallen.duplicate(),"fighters":fighters.map(func(f):return f.snapshot())}
	if shared_supply>=0:
		result["supply_remaining"]=shared_supply
		result["supply_spent"]=shared_spent
	ended.emit(result)
