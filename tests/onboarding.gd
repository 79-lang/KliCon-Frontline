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
	tap(ui,ui.nav_point(key))

func finish(ui):
	var i=0
	while ui.onboarding.active and i<8:
		tap(ui,ui.onboarding.next_rect().get_center())
		i+=1
	assert(not ui.onboarding.active)

func marker(path):
	return JSON.parse_string(FileAccess.get_file_as_string(path+".tutorial-v2"))

func drag(ui,from,to):
	ui.touch(0,true,from)
	ui.finger=to
	ui.pointer_moved=true
	ui.held=true
	ui.touch(0,false,to)

func start_frontline(ui):
	# Base tour: menu and resources followed by a real Frontline tab action.
	tap(ui,ui.onboarding.next_rect().get_center())
	tap(ui,ui.onboarding.next_rect().get_center())
	assert(ui.onboarding.lesson=="base" and ui.onboarding.stage==2)
	tab(ui,"Upgrades")
	assert(ui.screen=="base" and ui.onboarding.active)
	tap(ui,ui.onboarding.next_rect().get_center())
	assert(ui.screen=="base")
	tab(ui,"Frontline")
	assert(ui.screen=="deploy" and ui.onboarding.active and ui.onboarding.lesson=="deploy" and ui.onboarding.stage==0)

func run():
	var path="user://onboarding-test.json"
	clean(path)
	var ui=make(path)
	assert(ui.onboarding.active and ui.onboarding.lesson=="base" and ui.onboarding.stage==0)
	var wallet=ui.progress.coins
	var initial=ui.team.duplicate(true)
	var cleared=ui.progress.cleared
	tab(ui,"Frontline")
	assert(ui.screen=="base" and ui.onboarding.stage==0)
	start_frontline(ui)
	assert(marker(path)=={"base":true} and ui.team==initial and ui.progress.coins==wallet and ui.progress.cleared==cleared)
	# Enemy briefing blocks combat, then actually teaches placement.
	tap(ui,ui.FIGHT.get_center())
	assert(ui.screen=="deploy" and ui.onboarding.stage==0)
	tap(ui,ui.onboarding.next_rect().get_center())
	assert(ui.onboarding.stage==1 and ui.team.size()==ui.capacity()-1)
	tap(ui,ui.onboarding.next_rect().get_center())
	assert(ui.onboarding.stage==1)
	tap(ui,ui.FIGHT.get_center())
	assert(ui.screen=="deploy" and ui.onboarding.stage==1)
	# Dragging to the red side is rejected by the normal game placement rules.
	var rail=ui.slot(0).get_center()
	drag(ui,rail,ui.point(4.5,7.5))
	assert(ui.team.size()==ui.capacity()-1 and ui.onboarding.stage==1)
	var target=ui.point(4.5,0.5)
	drag(ui,rail,target)
	assert(ui.team.size()==ui.capacity() and ui.at(ui.cell(target))>=0)
	assert(ui.onboarding.stage==2 and ui.progress.deployment!=null)
	assert(ui.progress.coins==wallet and ui.progress.cleared==cleared)
	tap(ui,ui.FIGHT.get_center())
	assert(ui.screen=="battle" and not ui.onboarding.active and marker(path)=={"base":true,"deploy":true})
	ui.sim.update(61)
	assert(ui.screen=="result")
	ui._physics_process(1)
	# Result has no upgrade shortcut, but the base-wide menu remains.
	tap(ui,Vector2(540,1452))
	assert(ui.screen=="result")
	tap(ui,ui.HOME.get_center())
	assert(ui.screen=="base")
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
	tab(ui,"Base")
	tap(ui,ui.Map.AREAS.Headquarters[0].get_center())
	assert(ui.screen=="base" and ui.modal=="Headquarters" and ui.onboarding.lesson=="facility" and ui.onboarding.active)
	finish(ui)
	assert(not ui.onboarding.active and ui.modal=="Headquarters" and marker(path).facility and ui.onboarding.completed)
	ui.free()
	ui=make(path)
	assert(not ui.onboarding.active)
	tab(ui,"Upgrades")
	assert(not ui.onboarding.active and ui.screen=="upgrades")
	# Replay on existing full formation: can reposition a soldier, preserving saved squads.
	ui.replay_tutorial()
	assert(ui.onboarding.active and ui.onboarding.lesson=="base")
	start_frontline(ui)
	tap(ui,ui.onboarding.next_rect().get_center())
	assert(ui.onboarding.stage==1 and ui.team.size()==ui.capacity())
	var from=ui.point(ui.team[0].col+0.5,ui.team[0].row+0.5)
	var to=ui.point(3.5,0.5)
	assert(ui.at(ui.cell(to))<0)
	drag(ui,from,to)
	assert(ui.onboarding.stage==2 and ui.at(ui.cell(to))>=0)
	tap(ui,ui.onboarding.skip_rect().get_center())
	assert(not ui.onboarding.active and ui.screen=="deploy")
	ui.free()
	clean(path)
	# Skipping mid-practice restores the full fresh formation and saves only the lesson marker.
	ui=make(path)
	start_frontline(ui)
	tap(ui,ui.onboarding.next_rect().get_center())
	assert(ui.team.size()==ui.capacity()-1)
	tap(ui,ui.onboarding.skip_rect().get_center())
	assert(ui.team==initial and ui.progress.deployment==null and not ui.onboarding.active)
	ui.free()
	clean(path)
	# First contextual visit still gets the relevant lesson after several wins.
	ui=make(path)
	start_frontline(ui)
	tap(ui,ui.onboarding.skip_rect().get_center())
	ui.progress.cleared=5
	assert(ui.progress.save())
	ui.free()
	ui=make(path)
	assert(not ui.onboarding.active)
	tab(ui,"Upgrades")
	assert(ui.onboarding.active and ui.onboarding.lesson=="upgrades")
	tap(ui,ui.onboarding.skip_rect().get_center())
	ui.free()
	clean(path)
	# Old progressed profiles without v2 markers bypass all beginner lessons.
	ui=make(path)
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
	print("PASS officer story, real navigation, drag/validation and battle entry, remove result shortcut, context, replay and persistence")
	quit()
