extends SceneTree

func _initialize():
	run.call_deferred()

func clean(path):
	for suffix in ["",".tmp",".tutorial-v1",".tutorial-v1.tmp",".tutorial-v2",".tutorial-v2.tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func make(path):
	var ui=load("res://Main.tscn").instantiate()
	ui.progress.path=path
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.onboarding.restore(ui,true)
	return ui

func tap(ui,p):
	ui.touch(0,true,p)
	ui.touch(0,false,p)

func tab(ui,key):
	var i=ui.Nav.TABS.find(key)
	assert(i>=0)
	var box=ui.nav_rect()
	tap(ui,Vector2(box.position.x+(i+0.5)*box.size.x/ui.Nav.TABS.size(),box.get_center().y))

func finish(ui):
	while ui.onboarding.active:
		tap(ui,ui.onboarding.next_rect().get_center())

func marker(path):
	return JSON.parse_string(FileAccess.get_file_as_string(path+".tutorial-v2"))

func run():
	var path="user://onboarding-test.json"
	clean(path)
	var ui=make(path)
	assert(ui.onboarding.active and ui.onboarding.lesson=="base" and ui.onboarding.stage==0)
	var before=ui.team.duplicate(true)
	var wallet=ui.progress.coins
	var cleared=ui.progress.cleared
	# Main-menu lesson never takes the player to another screen.
	tab(ui,"Frontline")
	assert(ui.screen=="base" and ui.onboarding.stage==0)
	for i in range(ui.onboarding.page_count()):
		assert(ui.screen=="base" and ui.onboarding.stage==i)
		tap(ui,ui.onboarding.next_rect().get_center())
		assert(ui.team==before and ui.progress.coins==wallet and ui.progress.cleared==cleared)
	assert(not ui.onboarding.active and ui.screen=="base" and marker(path)=={"base":true})
	# Future lessons appear only when their screen is actually entered.
	tab(ui,"Frontline")
	assert(ui.screen=="deploy" and ui.onboarding.active and ui.onboarding.lesson=="deploy")
	assert(ui.onboarding.page_count()==2)
	tap(ui,ui.FIGHT.get_center())
	assert(ui.screen=="deploy" and ui.onboarding.stage==0)
	finish(ui)
	assert(ui.screen=="deploy" and marker(path)=={"base":true,"deploy":true})
	tab(ui,"Base")
	tab(ui,"Frontline")
	assert(ui.screen=="deploy" and not ui.onboarding.active)
	tab(ui,"Upgrades")
	assert(ui.screen=="upgrades" and ui.onboarding.active and ui.onboarding.lesson=="upgrades")
	ui.locale.language="en"
	assert(ui.onboarding.language(ui)=="en")
	tap(ui,ui.onboarding.skip_rect().get_center())
	assert(not ui.onboarding.active and ui.screen=="upgrades" and marker(path).upgrades)
	tab(ui,"Development")
	assert(ui.screen=="development" and ui.onboarding.active and ui.onboarding.lesson=="development")
	finish(ui)
	assert(not ui.onboarding.active and ui.screen=="development")
	tab(ui,"Base")
	tap(ui,ui.Map.AREAS.Headquarters[0].get_center())
	assert(ui.screen=="base" and ui.modal=="Headquarters" and ui.onboarding.lesson=="facility" and ui.onboarding.active)
	finish(ui)
	assert(not ui.onboarding.active and ui.modal=="Headquarters" and marker(path).facility)
	assert(ui.team==before and ui.progress.coins==wallet and ui.progress.cleared==cleared and ui.onboarding.completed)
	# Completed per-screen markers survive a restart.
	ui.free()
	ui=make(path)
	assert(not ui.onboarding.active)
	tab(ui,"Upgrades")
	assert(not ui.onboarding.active and ui.screen=="upgrades")
	tab(ui,"Base")
	ui.replay_tutorial()
	assert(ui.onboarding.active and ui.onboarding.lesson=="base" and ui.screen=="base")
	tap(ui,ui.onboarding.skip_rect().get_center())
	assert(not ui.onboarding.active and ui.screen=="base" and marker(path)=={"base":true})
	# Even if a new player won a wave, unseen v2 contexts remain available.
	ui.progress.cleared=1
	assert(ui.progress.save())
	ui.free()
	ui=make(path)
	assert(not ui.onboarding.active and ui.progress.cleared==1)
	tab(ui,"Frontline")
	assert(ui.onboarding.active and ui.onboarding.lesson=="deploy")
	tap(ui,ui.onboarding.skip_rect().get_center())
	assert(not ui.onboarding.active and ui.screen=="deploy")
	# Even a partial marker must not interrupt experienced players with late lessons.
	ui.progress.cleared=3
	assert(ui.progress.save())
	ui.free()
	ui=make(path)
	tab(ui,"Upgrades")
	assert(not ui.onboarding.active)
	tab(ui,"Development")
	assert(not ui.onboarding.active)
	tab(ui,"Base")
	tap(ui,ui.Map.AREAS.Headquarters[0].get_center())
	assert(not ui.onboarding.active)
	# Explicit replay remains available even after the introductory stage.
	ui.replay_tutorial()
	assert(ui.onboarding.active and ui.onboarding.lesson=="base")
	finish(ui)
	tab(ui,"Frontline")
	assert(ui.onboarding.active and ui.onboarding.lesson=="deploy")
	finish(ui)
	# Old progressed profiles without v2 markers bypass all beginner lessons.
	clean(path)
	ui.progress.cleared=3
	assert(ui.progress.save())
	ui.free()
	ui=make(path)
	assert(ui.progress.cleared==3 and not ui.onboarding.active)
	tab(ui,"Frontline")
	tab(ui,"Upgrades")
	assert(not ui.onboarding.active and ui.screen=="upgrades")
	ui.free()
	clean(path)
	# Existing v1 completion is respected even with an untouched campaign.
	var f=FileAccess.open(path+".tutorial-v1",FileAccess.WRITE)
	assert(f!=null)
	f.store_string("1")
	f.close()
	ui=make(path)
	tab(ui,"Frontline")
	assert(ui.onboarding.completed and not ui.onboarding.active and ui.screen=="deploy")
	ui.free()
	clean(path)
	print("PASS contextual tutorial order, per-screen input isolation, skip/replay, independent persistence, RU/EN, old profile migration")
	quit()
