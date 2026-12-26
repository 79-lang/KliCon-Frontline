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
	assert("выбор волн" in ui.milestone_message()[1])
	ui.locale.language="en"
	assert("wave selector" in ui.milestone_message()[1])
	# Exercise the same progress-accept path for each later milestone without
	# inventing any storage or re-awarding experience.
	for i in range(1,24):
		ui.wave=i
		assert(ui.progress.accept({"winner_side":0},i,0,ui.r))
		ui.locale.language="ru"
		var message=ui.milestone_message()
		if i in [4,7,11,15]:
			assert(message.size()==2)
			if i==4 or i==7:
				assert("Купи" in message[1] and "Улучшениях" in message[1])
				assert(ui.milestone_class()==("tanks" if i==4 else "apc"))
			else:
				assert("Новое звание" in message[0])
			ui.locale.language="en"
			message=ui.milestone_message()
			assert(message[0].begins_with("HEADQUARTERS"))
			if i in [4,7]:
				assert("Buy" in message[1] and "Upgrades" in message[1])
		elif i not in [5,19,23]:
			assert(message.is_empty())
		if i==5:
			assert("медпункт" in message[0].to_lower())
		if i in [19,23]:
			assert(message.size()==2 and "Донесение" in message[0])
		assert(ui.progress.accept({"winner_side":0},i,0,ui.r))
		assert(ui.milestone_message().is_empty())
	ui.free()
	print("PASS first-win letters, RU/EN rank notices, purchase requirement, no replay duplicate")
	quit()
