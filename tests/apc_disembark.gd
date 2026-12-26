extends SceneTree
const Sim=preload("../combat/simulation.gd")
const Vehicles=preload("../combat/vehicle_rules.gd")
const Form=preload("../combat/formation.gd")
var rules=Vehicles.merge(preload("../data/rules.json").data)
func _initialize():
	run.call_deferred()

func build(level,other_class="infantry"):
	var sim=Sim.new()
	var teams=[[{"side":0,"class_id":"apc","level":level,"col":2,"row":3,"squad_id":Form.cell_id(2,3)}],
		[{"side":1,"class_id":other_class,"level":level if other_class=="apc" else 1,"col":2,"row":4,"squad_id":Form.cell_id(2,4)}]]
	assert(sim.setup({"mode":"Defense","teams":teams,"seed":123,"player_side":0,"capacity":1,"levels":{"apc":level}},rules,func():return 0.0))
	return sim

func run():
	# A crossing that leaves the original unit alive, even exactly at 20 HP.
	var s=build(1)
	var transport=s.fighters[0]
	var opponent=s.fighters[1]
	transport.hp=21.0
	transport.ammo=0
	opponent.ammo=0
	s.step()
	assert(s.fighters.size()==2)
	transport.hp=20.0
	s.step()
	assert(s.fighters.size()==3 and transport.hp==20.0 and transport.passengers_released)
	var passenger=s.fighters[2]
	assert(passenger.id==2 and passenger.side==0 and passenger.class_id=="infantry")
	assert(passenger.squad_id!=transport.squad_id and passenger.squad_id!=opponent.squad_id)
	assert(passenger.hp>0 and passenger.ready==s.tick)
	assert(passenger.x>=0 and passenger.x<Form.COLS and passenger.y>=0 and passenger.y<Form.TOTAL_ROWS)
	var config=s.config.duplicate(true)
	for i in 3:
		s.step()
	assert(s.fighters.size()==3 and s.config==config)
	# Lethal crossing: passengers survive and prevent false elimination.
	s=build(2)
	transport=s.fighters[0]
	opponent=s.fighters[1]
	transport.hp=1
	transport.ammo=0
	opponent.gun.damage=1000
	opponent.gun.accuracy=1.0
	opponent.gun.range=100
	s.step()
	assert(transport.hp==0 and s.fallen==[0])
	assert(s.result.is_empty() and s.fighters.size()==4)
	assert(s.fighters[2].squad_id==s.fighters[3].squad_id and s.fighters[2].id==2 and s.fighters[3].id==3)
	assert(s.fighters[2].hp>0 and s.fighters[3].hp>0)
	assert(s.config.teams[0].size()==1)
	# Both sides follow identical rules, deterministic simultaneous releases.
	var outcomes=[]
	for attempt in 2:
		s=build(2,"apc")
		for f in s.fighters:
			f.hp=1.0
			f.gun.damage=1000
			f.gun.accuracy=1.0
			f.gun.range=100
		s.step()
		assert(s.fallen==[0,1] and s.result.is_empty() and s.fighters.size()==6)
		assert(s.fighters[2].side==0 and s.fighters[4].side==1)
		assert(s.fighters[2].squad_id!=s.fighters[4].squad_id)
		s.update(60)
		assert(not s.result.is_empty())
		outcomes.append([s.result,s.log_entries])
	assert(outcomes[0]==outcomes[1])
	print("PASS APC threshold, lethal crossing, bilateral simultaneous release, unique battle-only squads, no duplicate passengers, deterministic finish")
	quit()
