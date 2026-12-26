extends SceneTree

func _initialize():
	run.call_deferred()

func clean(path):
	for suffix in ["",".tmp",".tutorial-v1",".tutorial-v1.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func make(path):
	var ui=load("res://Main.tscn").instantiate()
	ui.progress.path=path
	root.add_child(ui)
	ui.set_physics_process(false)
	return ui

func run():
	var path="user://onboarding-test.json"
	clean(path)
	var ui=make(path)
	ui.onboarding.restore(ui,true)
	assert(ui.onboarding.active and ui.onboarding.stage==0)
	var before=ui.team.duplicate(true)
	var wallet=ui.progress.coins
	var cleared=ui.progress.cleared
	ui.click(ui.FRONT.get_center())
	assert(ui.screen=="base" and ui.onboarding.stage==0)
	for i in range(1,7):
		ui.click(ui.onboarding.next_rect().get_center())
		assert(ui.onboarding.stage==i)
		assert(ui.team==before and ui.progress.coins==wallet and ui.progress.cleared==cleared)
	assert(ui.screen=="upgrades")
	ui.click(ui.onboarding.next_rect().get_center())
	assert(not ui.onboarding.active and ui.screen=="deploy")
	assert(FileAccess.file_exists(path+".tutorial-v1"))
	ui.free()
	ui=make(path)
	ui.onboarding.restore(ui,true)
	assert(not ui.onboarding.active)
	ui.replay_tutorial()
	assert(ui.onboarding.active and ui.screen=="base")
	ui.click(ui.onboarding.skip_rect().get_center())
	assert(not ui.onboarding.active and ui.screen=="base")
	assert(ui.progress.coins==wallet and ui.progress.cleared==cleared)
	# Older progressed profiles bypass tutorial even without a marker.
	clean(path)
	ui.progress.cleared=3
	assert(ui.progress.save())
	ui.free()
	ui=make(path)
	ui.onboarding.restore(ui,true)
	assert(ui.progress.cleared==3 and not ui.onboarding.active)
	ui.free()
	clean(path)
	print("PASS first-run walkthrough, modal input isolation, skip/replay and profile-scoped persistence; old progress preserved")
	quit()
