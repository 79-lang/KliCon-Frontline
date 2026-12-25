extends SceneTree
const App=preload("../Main.tscn")
const Sim=preload("../combat/simulation.gd")
const Form=preload("../combat/formation.gd")
func _initialize():
	run.call_deferred()

func run():
	var ui=App.instantiate()
	ui.progress.sandbox=true
	root.add_child(ui)
	ui.set_physics_process(false)
	assert(ui.r.waves.size()==12)
	assert(ui.progress.coins==10 and ui.progress.cleared==0)
	for i in ui.r.waves.size():
		ui.deploy(i)
		var window=ui.visible_waves()
		assert(window.size()==3 and i in window)
		for w in window:
			assert(ui.tab(w).position.x>=210 and ui.tab(w).end.x<=1010)
		var start_coins=ui.progress.coins
		var wins=0
		var draws=0
		for seed in 80:
			var sim=Sim.new()
			var cfg={"mode":"Defense","player_side":0,"teams":[ui.team,ui.foes],"capacity":ui.capacity(),"levels":ui.progress.levels,"seed":20009+seed}
			assert(sim.setup(cfg,ui.r))
			sim.update(61)
			assert(not sim.result.is_empty())
			if sim.result.winner_side==0:
				wins+=1
			elif sim.result.winner_side==null:
				draws+=1
		print("CAMPAIGN wave %02d: %d wins, %d draws / 80, HQ %d, infantry %d, coins %d"%[i+1,wins,draws,ui.progress.hq,ui.progress.levels.infantry,start_coins])
		assert(wins>=40 and (i!=0 or wins>=64))
		# Exercise progression independently of the random outcome.
		assert(ui.progress.accept({"winner_side":0},i,0,ui.r))
		if i==0 or i==3:
			ui.screen="upgrades"
			var previous=ui.team.duplicate(true)
			assert(ui.Service.purchase(ui,"infantry"))
			for j in previous.size():
				assert(ui.team[j].col==previous[j].col and ui.team[j].row==previous[j].row)
			assert(ui.progress.levels.infantry==(2 if i==0 else 3))
		if i==7:
			ui.screen="development"
			assert(ui.Service.purchase_hq(ui))
			assert(ui.capacity()==4 and ui.team.size()==3)
			ui.deploy(i)
			ui.touch(0,true,ui.slot(0).get_center())
			ui.touch(0,false,ui.point(3.5,1.5))
			assert(ui.team.size()==4)
	# Navigation can reach every unlocked wave and never lets the player skip a locked one.
	ui.progress.cleared=0
	ui.deploy(0)
	ui.click(ui.tab(1).get_center())
	assert(ui.wave==0)
	ui.progress.cleared=12
	ui.deploy(11)
	while ui.wave>0:
		var previous=ui.wave-1
		ui.click(ui.tab(previous).get_center())
		assert(ui.wave==previous)
	while ui.wave<11:
		var following=ui.wave+1
		ui.click(ui.tab(following).get_center())
		assert(ui.wave==following)
	assert(not ui.can_next())
	ui.sim=Sim.new()
	ui.sim.result={"winner_side":0}
	assert(ui.campaign_complete())
	ui.sim.result={"winner_side":1}
	assert(not ui.campaign_complete())
	await process_frame
	ui.free()
	print("PASS campaign progression, 960 independently seeded battles, infantry III, HQ II, wave window and locked navigation")
	quit()
