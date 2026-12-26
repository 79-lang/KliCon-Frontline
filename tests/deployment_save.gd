extends SceneTree
const App=preload("../Main.tscn")
const PATH="user://nightly-placement-test.json"
func _initialize():
	run.call_deferred()

func open_game():
	var ui=App.instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.deploy(0)
	return ui

func write_profile(value):
	var f=FileAccess.open(PATH,FileAccess.WRITE)
	assert(f!=null)
	f.store_string(JSON.stringify(value))
	f.close()

func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+".tmp"))
	var ui=open_game()
	var old_pos=ui.point(0.5,1.5)
	var new_pos=ui.point(4.5,3.5)
	ui.touch(0,true,old_pos)
	ui.pressed-=200
	ui.touch(0,false,new_pos)
	assert(ui.at(Vector2i(4,3))>=0 and ui.at(Vector2i(0,1))==-1)
	var moved=ui.team.duplicate(true)
	ui.free()
	ui=open_game()
	assert(ui.team==moved and ui.progress.coins==10)
	ui.touch(0,true,new_pos)
	ui.pressed-=200
	ui._physics_process(0.07)
	assert(ui.held and ui.remove_alpha>0 and ui.remove_alpha<1)
	ui._physics_process(0.07)
	assert(ui.remove_alpha==1)
	ui.touch(0,false,ui.REMOVE_ZONE.get_center())
	ui._physics_process(0.14)
	assert(ui.remove_alpha==0 and ui.team.size()==2)
	var removed=ui.team.duplicate(true)
	ui.free()
	ui=open_game()
	assert(ui.team==removed)
	ui.progress.writable=false
	ui.touch(0,true,ui.slot(0).get_center())
	ui.touch(0,false,old_pos)
	assert(ui.team==removed and ui.hint!="")
	ui.free()
	ui=open_game()
	assert(ui.team==removed)
	ui.touch(0,true,ui.slot(0).get_center())
	ui.touch(0,false,old_pos)
	assert(ui.team.size()==3)
	# Purchase saves levels and the same cells as one transaction.
	ui.progress.coins=21
	ui.screen="upgrades"
	assert(ui.Service.purchase(ui,"infantry"))
	var upgraded=ui.team.duplicate(true)
	ui.free()
	ui=open_game()
	assert(ui.team==upgraded and ui.progress.levels.infantry==2 and ui.progress.coins==0)
	# An intentionally empty army stays empty after a relaunch and cannot enter battle.
	while not ui.team.is_empty():
		var s=ui.team[0]
		ui.touch(0,true,ui.point(s.col+0.5,s.row+0.5))
		ui.pressed-=200
		ui.touch(0,false,ui.REMOVE_ZONE.get_center())
	ui.free()
	ui=open_game()
	assert(ui.team.is_empty())
	assert(ui.deployment_help().begins_with("Перетащи пехоту"))
	ui.begin()
	assert(ui.screen=="deploy")
	ui.touch(0,true,ui.slot(0).get_center())
	ui.touch(0,false,new_pos)
	assert(ui.team.size()==1 and ui.team[0].level==2)
	ui.free()
	# Missing placement in an old save is different from an intentional empty array.
	var profile={"schema":3,"coins":137,"cleared":2,"levels":{"infantry":2},"hq":1}
	write_profile(profile)
	ui=open_game()
	assert(ui.team.size()==3 and ui.progress.coins==137 and ui.progress.cleared==2)
	ui.free()
	# Malformed placements must not erase valid wallet, levels or campaign progress.
	for invalid in [
		[{"class_id":"infantry","col":0,"row":1},{"class_id":"infantry","col":0,"row":1}],
		[{"class_id":"infantry","col":5,"row":1}],
		[{"class_id":"infantry","col":1.5,"row":1}],
		[{"class_id":"tanks","col":0,"row":1}],
		[{"class_id":"infantry","col":0,"row":1},{"class_id":"infantry","col":1,"row":1},{"class_id":"infantry","col":2,"row":1},{"class_id":"infantry","col":3,"row":1}],
		"not an array"
	]:
		profile["deployment"]=invalid
		write_profile(profile)
		ui=open_game()
		assert(ui.team.size()==3 and ui.progress.recovered_deployment and ui.progress.coins==137 and ui.progress.cleared==2 and ui.progress.levels.infantry==2)
		ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	await process_frame
	print("PASS formation persists after restart, removal, empty army, upgrades, failed-write rollback and malformed placement recovery")
	quit()
