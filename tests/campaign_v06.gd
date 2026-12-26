extends SceneTree
const App=preload("../Main.tscn")
const Sim=preload("../combat/simulation.gd")
const Form=preload("../combat/formation.gd")
func _initialize():
	run.call_deferred()
func set_team(ui,classes):
	ui.team.clear()
	for i in classes.size():
		var col=i%5
		var row=1+floori(float(i)/5)
		var key=classes[i]
		ui.team.append({"side":0,"class_id":key,"level":ui.progress.levels[key],"col":col,"row":row,"squad_id":Form.cell_id(col,row)})
func evaluate(ui,i,seeds):
	ui.deploy(i)
	var wins=0
	for seed in seeds:
		var sim=Sim.new()
		assert(sim.setup({"mode":"Defense","player_side":0,"teams":[ui.team,ui.foes],"capacity":ui.capacity(),"levels":ui.progress.levels,"seed":32017+seed},ui.r))
		sim.update(61)
		assert(not sim.result.is_empty())
		wins+=int(sim.result.winner_side==0)
	return wins
func run():
	var ui=App.instantiate()
	ui.progress.sandbox=true
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.progress.cleared=8
	ui.progress.hq=1
	ui.progress.levels.infantry=3
	ui.progress.levels.apc=1
	set_team(ui,["infantry","apc","infantry"])
	var wins=evaluate(ui,8,80)
	print("WAVE 9 recovery: %d/80 wins at HQ I with upgraded infantry and owned APC"%wins)
	assert(wins>=72)
	# All early waves remain accessible on conventional progression.
	ui.progress.hq=2
	ui.progress.levels.tanks=1
	set_team(ui,["tanks","infantry","infantry","apc"])
	for i in range(16,20):
		wins=evaluate(ui,i,40)
		print("WAVE %d: %d/40 wins with four squads"%[i+1,wins])
		assert(wins>=24)
	# Previously complete v0.5 campaign now opens level 25 on existing progression.
	ui.progress.cleared=24
	ui.progress.hq=4
	ui.progress.levels.tanks=2
	ui.progress.levels.apc=2
	set_team(ui,["tanks","infantry","infantry","apc","infantry","tanks"])
	ui.deploy(23)
	assert(ui.can_next())
	for i in range(24,32):
		wins=evaluate(ui,i,40)
		print("WAVE %d: %d/40 wins with six squads"%[i+1,wins])
		assert(wins>=20)
		var cleared=false
		for attempt in 10:
			ui.seed_rng.seed=7451+i*100+attempt
			for service in ["Headquarters","Medical","Warehouse","Garage"]:
				ui.progress.logistics.perform(ui.progress,service)
			var now=int(Time.get_unix_time_from_system())
			ui.progress.logistics.restart_recovery_clocks(now-86400,ui.progress.hq)
			ui.progress.refresh_logistics(now)
			ui.begin()
			assert(ui.screen=="battle")
			ui.sim.update(61)
			assert(ui.screen=="result")
			if ui.sim.result.winner_side==0:
				cleared=true
				break
			ui.deploy(i)
		assert(cleared and ui.progress.cleared==i+1)
		assert(ui.can_next()==(i<31))
	assert(ui.campaign_complete())
	ui.free()
	await process_frame
	print("PASS wave 9 recovery, easy first 20, 24→25 unlock and all eight new actual campaign victories")
	quit()
