extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var ui=load("res://Main.tscn").instantiate()
	ui.progress.path="user://living-test-only.json"
	ui.progress.sandbox=true
	root.add_child(ui)
	assert(ui.set_level("infantry",2))
	ui.set_physics_process(false)
	ui.deploy(0)
	assert(ui.Form.cost(ui.team,ui.r)==6 and ui.team.size()==3)
	assert(ui.Rail.visible_class(ui,0) and not ui.Rail.visible_class(ui,1))
	for i in 2:
		ui.touch(0,true,ui.slot(i).get_center())
		assert(ui.issue(Vector2i(1,1))!="" and ui.issue(Vector2i(3,1))!="")
		ui.touch(0,false,ui.point(3.5,1.5))
		assert(ui.team.size()==3)
		if i:
			assert(ui.modal=="" and ui.drag==0)
		else:
			assert(ui.hint!="")
	ui.deploy(0)
	var before=ui.team.duplicate(true)
	var logs=[]
	for strength in [0.0,1.0]:
		ui.seed_rng.seed=99
		ui.begin()
		ui.view.fx.intensity=strength
		ui.touch(0,true,ui.BACK.get_center())
		ui.touch(0,false,ui.BACK.get_center())
		assert(ui.screen=="battle" and ui.team==before)
		while ui.screen=="battle":
			ui._physics_process(0.05)
			var stats=ui.totals()
			assert(stats.shots==ui.sim.log_entries.size())
			assert(stats.lost[0]+stats.lost[1]==ui.sim.fallen.size())
			assert(stats.alive[0]+stats.alive[1]+ui.sim.fallen.size()==ui.sim.fighters.size())
		assert(ui.view.cursor==ui.sim.log_entries.size())
		assert(ui.view.fx.bursts.is_empty()==(strength==0.0))
		logs.append(ui.sim.log_entries)
		ui._physics_process(1)
		await process_frame
		ui.click(ui.AGAIN.get_center())
	assert(logs[0]==logs[1])
	var bank=ui.View.Actor.new()
	root.add_child(bank)
	bank.sprite_frames=ui.View.Actor.BANKS[0].duplicate()
	bank.sprite_frames.remove_animation("Reload")
	bank.enter("Reload")
	assert(bank.animation=="Idle")
	bank.face(Vector2.LEFT)
	bank.enter("Walk")
	assert(bank.flip_h)
	bank.free()
	for name in ui.Nav.TABS:
		var size=29 if name=="Development" else 34
		assert(ThemeDB.fallback_font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<216)
	ui.seed_rng.seed=175
	for i in 2:
		ui.deploy(0 if i==0 else 2)
		if i:
			assert(ui.set_level("infantry",1))
			ui.team=ui.Form.line([1],0)
		ui.begin()
		while ui.screen=="battle":
			ui._physics_process(1.0/60)
		assert(ui.sim.result.winner_side==i)
		ui._physics_process(1)
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.progress.path))
	print("PASS invalid drops, input lock, per-tick counters, log with/without FX, fallback, facing, tab widths")
	quit()
