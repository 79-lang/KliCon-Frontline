extends SceneTree
const App=preload("../Main.tscn")
const PATH="user://v07-shared-ammo.json"
var c
func _initialize(): run.call_deferred()
func tap(p):
	c.touch(0,true,p)
	c.touch(0,false,p)
func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	c=App.instantiate()
	c.progress.path=PATH
	root.add_child(c)
	c.set_physics_process(false)
	var p=c.progress
	assert(p.logistics.supplies>0)
	# Use the actual UI's fight entry and save a normal victory.
	tap(c.nav_point("Frontline"))
	var supply=p.logistics.supplies
	c.seed_rng.seed=74611
	tap(c.FIGHT.get_center())
	assert(c.screen=="battle" and c.sim.shared_supply==supply)
	c.sim.update(61)
	assert(c.screen=="result" and c.sim.result.winner_side==0)
	var sim=c.sim
	assert(sim.shared_spent>0 and sim.shared_spent+sim.shared_supply==supply)
	assert(p.logistics.supplies==supply-sim.shared_spent)
	assert(p.cleared==1)
	c._physics_process(1.0)
	tap(c.HOME.get_center())
	# Restore a low-ammo camp and choose one squad. With exactly five tokens
	# the gate permits battle, but the actual next wave can exhaust them.
	p.logistics.supplies=5
	assert(p.save())
	tap(c.nav_point("Frontline"))
	assert(c.commit_formation([c.team[1]]))
	c.seed_rng.seed=74611
	tap(c.FIGHT.get_center())
	assert(c.screen=="battle")
	sim=c.sim
	assert(sim.shared_initial==5)
	while not sim.retreating and sim.result.is_empty():
		sim.step()
	assert(sim.retreating and sim.shared_supply==0 and sim.shared_spent==5)
	var alive=sim.fighters.filter(func(f):return f.side==0 and f.hp>0)
	assert(not alive.is_empty())
	var hp=alive.map(func(f):return f.hp)
	var pos=alive.map(func(f):return f.y)
	var fired=sim.spent.duplicate()
	var coins=p.coins
	sim.update(3.0)
	assert(c.screen=="result" and sim.result.reason=="supply_exhausted" and sim.result.winner_side==1)
	assert(sim.spent==fired and p.logistics.supplies==0 and p.coins==coins and p.cleared==1)
	for i in alive.size():
		assert(alive[i].hp==hp[i] and alive[i].y<=pos[i])
	assert(c.result_help().contains("отступил"))
	c.locale.language="en"
	assert(c.result_help().contains("retreated"))
	var restored=c.Progress.new()
	restored.path=PATH
	restored.restore(c.r)
	assert(restored.logistics.supplies==0 and restored.coins==coins and restored.cleared==1)
	# In a mixed-class battle actual actions consume different abstract token
	# costs, and simultaneous game actions cannot overdraw the same pool.
	var own=[{"side":0,"class_id":"tanks","level":1,"col":2,"row":3,"squad_id":17},
		{"side":0,"class_id":"infantry","level":1,"col":1,"row":3,"squad_id":16}]
	var foe=[{"side":1,"class_id":"infantry","level":1,"col":2,"row":4,"squad_id":22,"upgrades":{"body":{"hp":10000}}}]
	var mixed=c.Sim.new()
	assert(mixed.setup({"mode":"Defense","player_side":0,"teams":[own,foe],"capacity":3,"levels":{"infantry":1,"tanks":1},"seed":7,"shared_supply":5},c.r))
	mixed.update(61)
	var used=0
	var seen=[]
	for shot in mixed.log_entries:
		var actor=mixed.fighters[shot[1]]
		if actor.side==0:
			used+=mixed.action_cost(actor.class_id)
			if actor.class_id not in seen: seen.append(actor.class_id)
	assert(seen.has("infantry") and seen.has("tanks"))
	assert(mixed.shared_spent==used and used==5 and mixed.shared_supply==0)
	assert(mixed.result.reason=="supply_exhausted")
	# A single game action costing more than remaining tokens cannot fire.
	var under=c.Sim.new()
	assert(under.setup({"mode":"Defense","player_side":0,"teams":[[own[0]],foe],"capacity":3,"levels":{"tanks":1},"seed":7,"shared_supply":2},c.r))
	under.update(61)
	assert(under.spent[0]==0 and under.shared_spent==0 and under.shared_supply==2 and under.result.reason=="supply_exhausted")
	c.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS actual campaign UI ammo consumption, safe visual retreat, loss/remaining persistence, bilingual result, mixed costs and no overdraft")
	quit()
