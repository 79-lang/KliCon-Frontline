extends SceneTree
var ui
func _initialize():
	run.call_deferred()

func snap(name):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	assert(img!=null and not img.is_empty())
	assert(img.save_png("user://captures/"+name+".png")==OK)

func run():
	if DisplayServer.get_name()=="headless":
		printerr("Capture requires a graphical display.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://captures"))
	ui=load("res://Main.tscn").instantiate()
	ui.progress.path="user://capture-sandbox.json"
	root.add_child(ui)
	ui.progress.cleared=2
	ui.set_physics_process(false)
	ui.seed_rng.seed=175
	await snap("01_Base")
	ui.deploy(2)
	await snap("02_Deployment")
	for i in 2:
		ui.deploy(0 if i==0 else 2)
		if i:
			assert(ui.set_level("infantry",1))
			ui.team=ui.Form.line([1],0)
		ui.begin()
		while ui.screen=="battle":
			ui._physics_process(1.0/60)
			if i==0 and ui.sim.tick==32:
				await snap("03_Battle")
				ui._physics_process(0.05)
			await process_frame
		assert(ui.sim.result.winner_side==i)
		ui._physics_process(1)
		await snap("05_Defeat" if i else "04_Victory")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ui.progress.path))
	print(ProjectSettings.globalize_path("user://captures"))
	quit()
