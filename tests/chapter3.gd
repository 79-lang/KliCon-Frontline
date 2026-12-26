extends SceneTree
const App=preload("../Main.tscn")
const Sim=preload("../combat/simulation.gd")
const PATH="user://chapter3-upgrade-test.json"
func _initialize():
	run.call_deferred()
func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var f=FileAccess.open(PATH,FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema":3,"hq":2,"cleared":16,"coins":158,"levels":{"infantry":3,"tanks":2,"apc":2},"deployment":[{"class_id":"tanks","col":0,"row":1},{"class_id":"infantry","col":1,"row":1},{"class_id":"infantry","col":2,"row":1},{"class_id":"apc","col":3,"row":1}]}))
	f.close()
	var ui=App.instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.click(ui.nav_point("Frontline"))
	assert(ui.wave==16 and ui.progress.cleared==16 and ui.progress.coins==158 and ui.r.waves.size()==32)
	assert(ui.Waves.available(ui,16) and not ui.Waves.available(ui,17))
	assert(ui.locale.text("ДОЛИНА СВЕТА • Связь восстановлена")=="ДОЛИНА СВЕТА • Связь восстановлена")
	ui.locale.language="en"
	assert(ui.locale.text("ДОЛИНА СВЕТА • Связь восстановлена")=="VALLEY OF LIGHT • Communications restored")
	ui.locale.language="ru"
	var coins=158
	for i in range(16,24):
		ui.deploy(i)
		var wins=0
		for seed in 80:
			var sim=Sim.new()
			assert(sim.setup({"mode":"Defense","player_side":0,"teams":[ui.team,ui.foes],"capacity":ui.capacity(),"levels":ui.progress.levels,"seed":20719+seed},ui.r))
			sim.update(61)
			wins+=int(sim.result.winner_side==0)
		print("CHAPTER III wave %d: %d wins /80 (HQ II, mixed II)"%[i+1,wins])
		assert(wins>=36)
		var won=false
		for seed in range(100,116):
			ui.seed_rng.seed=seed
			for service in ["Headquarters","Medical","Warehouse","Garage"]:
				ui.progress.logistics.perform(ui.progress,service)
			var now=int(Time.get_unix_time_from_system())
			ui.progress.logistics.restart_recovery_clocks(now-86400,ui.progress.hq)
			ui.progress.refresh_logistics(now)
			ui.begin()
			ui.sim.update(61)
			assert(ui.screen=="result")
			ui._physics_process(1)
			if ui.sim.result.winner_side==0:
				won=true
				break
			assert(ui.progress.coins==coins and ui.progress.cleared==i)
			ui.deploy(i)
		assert(won)
		coins+=ui.Progress.first_win_reward(ui.r,i)
		assert(ui.progress.cleared==i+1 and ui.progress.coins==coins)
	assert(not ui.campaign_complete() and ui.can_next() and coins==450)
	assert(ui.result_help().begins_with("ДОЛИНА СВЕТА"))
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS chapter III imported 16/16 save, 640 seeded battles, 8 actual victories, first-win rewards and chapter ending")
	quit()
