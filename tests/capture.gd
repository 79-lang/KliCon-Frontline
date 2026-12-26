extends SceneTree
var ui
func _initialize():
	run.call_deferred()

func tap(p):
	for down in [true,false]:
		var e=InputEventScreenTouch.new()
		e.index=0
		e.pressed=down
		e.position=ui.to_global(p)
		root.push_input(e,true)

func snap(name):
	ui.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	assert(img!=null and not img.is_empty())
	assert(img.save_png("user://captures/"+name+".png")==OK)
	print("CAPTURE %s %dx%d"%[name,img.get_width(),img.get_height()])

func run():
	if DisplayServer.get_name()=="headless":
		printerr("Capture requires a graphical display.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://captures"))
	ui=load("res://Main.tscn").instantiate()
	ui.progress.sandbox=true
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.seed_rng.seed=175
	await snap("01_Base")
	tap(ui.FRONT.get_center())
	assert(ui.screen=="deploy")
	await snap("02_Deployment")
	ui.touch(0,true,ui.point(0.5,1.5))
	ui.pressed-=200
	ui.finger=Vector2(125,1160)
	ui._physics_process(0.2)
	assert(ui.remove_alpha==1)
	await snap("11_Remove_Zone")
	ui.cancel_drag()
	ui._physics_process(0.2)
	assert(ui.remove_alpha==0)
	for retry in 10:
		ui.deploy(0)
		ui.begin()
		assert(ui.screen=="battle")
		for step in 42:
			ui._physics_process(0.05)
		if ui.screen=="battle":
			await snap("03_Battle")
		if ui.screen=="battle":
			ui.sim.update(61)
		ui._physics_process(1)
		if ui.sim.result.winner_side==0:
			break
	assert(ui.sim.result.winner_side==0)
	await snap("04_Victory")
	assert(ui.recommended_investment().screen=="upgrades")
	tap(ui.INVEST.get_center())
	assert(ui.screen=="upgrades")
	await snap("05_Upgrades")
	tap(ui.Upgrades.card(0).get_center())
	await snap("06_Art_Preview")
	tap(ui.BACK.get_center())
	tap(ui.Upgrades.row_action(0).get_center())
	await snap("10_Purchase")
	tap(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.infantry==2)
	tap(ui.FRONT.get_center())
	tap(ui.Waves.OPEN.get_center())
	assert(ui.modal=="wave_picker")
	await snap("12_Wave_Selector")
	tap(ui.Waves.CLOSE.get_center())
	tap(Vector2(324,1820))
	await snap("07_Development")
	ui.progress.coins=49
	await snap("08_HQ_Affordable")
	tap(ui.Development.ACTION.get_center())
	tap(ui.Purchase.CONFIRM.get_center())
	ui.deploy(2)
	ui.team=ui.Form.line([1],0)
	assert(ui.set_level("infantry",1))
	ui.begin()
	ui.sim.update(61)
	assert(ui.sim.result.winner_side==1)
	ui._physics_process(1)
	await snap("09_Defeat")
	print("PASS graphical captures")
	quit()
