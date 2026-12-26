extends SceneTree
const Lab=preload("lab_data.gd")
const Game=preload("../Main.tscn")
const Sim=preload("../combat/simulation.gd")
const Form=preload("../combat/formation.gd")
func _initialize():
	run.call_deferred()

func run():
	var ui=Game.instantiate()
	var path="user://test-hq15-only.json"
	ui.progress.path=path
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string('{"schema":2,"levels":{"infantry":1},"coins":173,"cleared":5}')
	f.close()
	root.add_child(ui)
	ui.set_physics_process(false)
	assert(ui.progress.hq==1 and ui.progress.levels.infantry==1 and ui.progress.cleared==5)
	assert(JSON.parse_string(FileAccess.get_file_as_string(path)).schema==3)
	ui.click(ui.nav_point("Upgrades"))
	assert(ui.screen=="upgrades")
	await process_frame
	ui.click(ui.Upgrades.card(0).get_center())
	assert(ui.screen=="upgrades" and ui.modal=="upgrade_info_infantry")
	assert(ui.ArtPreview.B.get_size()==Vector2(96,96))
	for size in [55.3,41.216]:
		var boxes=ui.ArtPreview.formation_rects(Vector2.ZERO,size)
		assert(boxes.size()==6)
		for box in boxes:
			assert(Rect2(-87,-87,174,174).encloses(box))
	await process_frame
	ui.click(ui.Upgrades.INFO_CLOSE.get_center())
	assert(ui.screen=="upgrades" and ui.modal=="")
	ui.click(ui.Upgrades.card(3).get_center())
	assert(ui.modal=="upgrade_info_artillery")
	ui.click(ui.Upgrades.INFO_CLOSE.get_center())
	assert(ui.modal=="")
	ui.click(ui.Upgrades.ACTION.get_center())
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.infantry==2 and ui.progress.coins==152)
	ui.click(ui.nav_point("Development"))
	assert(ui.screen=="development")
	ui.click(ui.Development.PLUS.get_center())
	assert(ui.progress.hq==2)
	ui.click(ui.Development.MINUS.get_center())
	ui.click(ui.nav_point("Frontline"))
	var enemy=ui.foes.duplicate(true)
	for h in [1,2,3,10]:
		assert(ui.debug_hq(h))
		var limit={1:3,2:4,3:5,10:16}[h]
		assert(ui.capacity()==limit)
		for row in Form.ROWS:
			for col in Form.COLS:
				if ui.team.size()==limit or ui.at(Vector2i(col,row))>=0: continue
				ui.touch(0,true,ui.slot(0).get_center())
				ui.touch(0,false,ui.point(col+0.5,row+0.5))
		assert(ui.stats()==[limit,limit,2*limit,0])
		assert(ui.Rail.state(ui,0)=="Unavailable")
		var saved=ui.team.duplicate(true)
		assert(ui.set_level("infantry",1) and ui.stats()[2]==limit)
		assert(ui.set_level("infantry",2) and ui.team==saved)
		assert(ui.foes==enemy)
		if h>1:
			assert(not ui.debug_hq(h-1) and ui.team==saved and ui.progress.hq==h)
		var p=ui.Progress.new()
		p.path=path
		p.restore(ui.r)
		assert(p.hq==h and p.coins==152)
		await process_frame
	var sim=Sim.new()
	var cfg={"mode":"Defense","player_side":0,"seed":15,"capacity":3,"levels":{"infantry":2},"teams":[Lab.line(0,2,3),Lab.line(1,1,16)]}
	assert(sim.setup(cfg,ui.r))
	cfg.teams[0]=Lab.line(0,2,4)
	assert(not Sim.new().setup(cfg,ui.r))
	assert(not Form.valid(Lab.line(0,1,17),0,ui.r))
	var now=int(Time.get_unix_time_from_system())
	ui.progress.logistics.restart_recovery_clocks(now-86400,ui.progress.hq)
	ui.progress.refresh_logistics(now)
	ui.begin()
	assert(ui.screen=="battle" and ui.view.squads.size()==16+enemy.size() and not ui.debug_hq(1))
	var boxes=[]
	for i in 16:
		var box=ui.view.group_box(0,i,16)
		assert(box.end.y<1612 and box.end.x<ui.GRID.x)
		for other in boxes:
			assert(not box.intersects(other))
		boxes.append(box)
	await process_frame
	ui.free()
	var debug=load("res://tests/ArmyLab.tscn").instantiate()
	root.add_child(debug)
	debug.set_physics_process(false)
	for n in [3,4,6]:
		assert(debug.set_level("infantry",n))
		debug.begin()
		assert(debug.sim.fighters.size()==3*n+debug.foes.reduce(func(total,s): return total+debug.r.classes[s.class_id][str(s.level)].offsets.size(),0))
		var coords=[]
		for actor in debug.sim.fighters:
			var v=Vector2(actor.x,actor.y)
			assert(v not in coords)
			coords.append(v)
		debug.sim.update(61)
		assert(not debug.sim.fallen.is_empty())
		debug._physics_process(1)
		debug.deploy(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS HQ 1/2/3/10, schema 2, Upgrades, 16 slots, refusal of overflow, independent enemy, lab 3/4/6")
	quit()
