extends SceneTree
const App=preload("../Main.tscn")
const PATH="user://v03-vehicle-test.json"
func _initialize():
	run.call_deferred()

func open_game():
	var ui=App.instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	return ui

func add_at(ui,i,cell):
	ui.touch(0,true,ui.slot(i).get_center())
	ui.touch(0,false,ui.point(cell.x+0.5,cell.y+0.5))

func remove_at(ui,cell):
	ui.touch(0,true,ui.point(cell.x+0.5,cell.y+0.5))
	ui.pressed-=200
	ui.touch(0,false,ui.REMOVE_ZONE.get_center())

func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+".tmp"))
	var ui=open_game()
	ui.deploy(0)
	assert(not ui.Rail.visible_class(ui,1) and not ui.Rail.visible_class(ui,2))
	for i in 8:
		assert(ui.progress.accept({"winner_side":0},i,0,ui.r))
		assert(ui.progress.levels.tanks==0 and ui.progress.levels.apc==0)
		assert(ui.progress.experience()==(i+1)*150)
		assert(ui.Service.quote(ui.progress,ui.r,"tanks").is_empty()==(i<4))
		assert(ui.Service.quote(ui.progress,ui.r,"apc").is_empty()==(i<7))
		assert(not ui.Rail.visible_class(ui,1) and not ui.Rail.visible_class(ui,2))
	ui.screen="upgrades"
	assert(ui.Service.purchase(ui,"tanks") and ui.Service.purchase(ui,"apc"))
	ui.deploy(0)
	assert(ui.Rail.visible_class(ui,1) and ui.Rail.visible_class(ui,2))
	var wallet=ui.progress.coins
	remove_at(ui,Vector2i(0,1))
	remove_at(ui,Vector2i(1,1))
	add_at(ui,1,Vector2i(0,1))
	add_at(ui,2,Vector2i(1,1))
	assert(ui.team.size()==3 and ui.team[ui.at(Vector2i(0,1))].class_id=="tanks")
	assert(ui.team[ui.at(Vector2i(1,1))].class_id=="apc")
	ui.touch(0,true,ui.point(0.5,1.5))
	ui.pressed-=200
	ui.touch(0,false,ui.point(0.5,2.5))
	assert(ui.team[ui.at(Vector2i(0,2))].class_id=="tanks")
	var saved=ui.team.duplicate(true)
	ui.free()
	ui=open_game()
	ui.deploy(0)
	assert(ui.team==saved and ui.progress.coins==wallet)
	var squad_stats={}
	for squad in ui.team+ui.foes:
		var info=ui.Inspection.data(ui.r,squad)
		squad_stats["%d:%d"%[squad.side,squad.squad_id]]={"info":info,"actual_count":0,"actual_hp":0.0}
		if squad.side==0 and squad.class_id!="infantry":
			var p=ui.point(squad.col+0.5,squad.row+0.5)
			ui.touch(0,true,p)
			ui.touch(0,false,p)
			assert(ui.modal=="unit_inspection" and ui.inspected==info)
			assert(info.count==1 and info.hp==info.total_hp)
			ui.click(ui.Inspection.CLOSE.get_center())
	ui.seed_rng.seed=123
	ui.begin()
	assert(ui.screen=="battle")
	var classes=[]
	for f in ui.sim.fighters:
		var entry=squad_stats["%d:%d"%[f.side,f.squad_id]]
		assert(is_equal_approx(float(entry.info.hp),f.hp))
		entry.actual_count+=1
		entry.actual_hp+=f.hp
		if f.side==0:
			classes.append(f.class_id)
			if f.class_id!="infantry":
				assert(ui.view.actors[f.id] is Node2D and ui.view.actors[f.id].class_id==f.class_id)
	assert("tanks" in classes and "apc" in classes and "infantry" in classes)
	for entry in squad_stats.values():
		assert(entry.actual_count==entry.info.count and is_equal_approx(entry.actual_hp,float(entry.info.total_hp)))
	ui.sim.update(61)
	assert(ui.screen=="result" and not ui.sim.result.is_empty())
	ui.free()
	# Old schema-3 saves that never owned vehicles must not obtain them for free.
	var f=FileAccess.open(PATH,FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema":3,"hq":1,"cleared":8,"coins":42,"levels":{"infantry":3,"tanks":0,"apc":0},"deployment":[{"class_id":"infantry","col":1,"row":1}]}))
	f.close()
	ui=open_game()
	assert(ui.progress.levels.tanks==0 and ui.progress.levels.apc==0 and ui.progress.levels.infantry==3)
	assert(ui.progress.experience()==1200 and ui.progress.rank()=="sergeant")
	assert(not ui.Service.quote(ui.progress,ui.r,"tanks").is_empty() and not ui.Service.quote(ui.progress,ui.r,"apc").is_empty())
	assert(ui.progress.coins==42 and ui.team.size()==1 and ui.team[0].col==1)
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	await process_frame
	print("PASS vehicle ranks, explicit level-I purchases, drag, move, saved formation and real mixed-class battle; old unowned levels preserved")
	quit()
