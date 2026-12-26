extends SceneTree
const App=preload("../Main.tscn")
func _initialize():
	run.call_deferred()

func run():
	var ui=App.instantiate()
	ui.progress.sandbox=true
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.onboarding.auto_enabled=false
	# Play an actual first wave through the app's normal entry and end signal.
	ui.deploy(0)
	ui.seed_rng.seed=9817
	ui.begin()
	ui.sim.update(61)
	assert(ui.screen=="result" and ui.sim.result.winner_side==0)
	assert(ui.milestone_message().size()==2)
	assert("Выбирай пройденные волны" in ui.milestone_message()[1])
	ui.locale.language="en"
	assert("repeat coin rewards" in ui.milestone_message()[1])
	var classes={4:"tanks",7:"apc",11:"artillery",15:"helicopters",19:"aircraft"}
	# First-victory messages are independent from replay coins; class messages
	# must not promise nonexistent classes, so the data gates are checked.
	for i in range(1,mini(ui.r.waves.size(),20)):
		ui.wave=i
		assert(ui.progress.accept({"winner_side":0},i,0,ui.r))
		ui.locale.language="ru"
		var message=ui.milestone_message()
		var key=classes.get(i,"")
		if key!="" and ui.r.classes.get(key,{}).has("1") and ui.VehicleRules.unlock_after(key)==i+1:
			assert(message.size()==2 and "Купи" in message[1] and "Улучшениях" in message[1])
			assert(ui.milestone_class()==key)
			ui.locale.language="en"
			message=ui.milestone_message()
			assert("HEADQUARTERS" in message[0] and "Buy" in message[1] and "Upgrades" in message[1])
		elif i in [1,2,3,5,9]:
			assert(message.size()==2)
		var before=ui.progress.experience()
		assert(ui.progress.accept({"winner_side":0},i,0,ui.r))
		assert(ui.progress.reward>0 and ui.progress.experience()==before)
		assert(not ui.first_victory() and ui.milestone_message().is_empty())
	ui.free()
	print("PASS first-win letters, RU/EN rank notices, purchase requirement, no replay duplicate")
	quit()
