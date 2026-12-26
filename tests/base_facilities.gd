extends SceneTree
const App=preload("../Main.tscn")
const PATH="user://base-facility-regression-test.json"

func _initialize():
	run.call_deferred()

func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var ui=App.instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	await process_frame
	assert(ui.Map.AREAS.size()==2 and ui.Map.AREAS.has("Headquarters") and ui.Map.AREAS.has("Settings"))
	# Hidden buildings are scenery, not empty activatable screens or invisible buttons.
	for p in [Vector2(249,811),Vector2(188,1015),Vector2(850,1005),Vector2(550,1304),Vector2(540,860),Vector2(220,1140),Vector2(850,1200)]:
		assert(ui.Map.hit(p)=="")
		ui.click(p)
		assert(ui.modal=="" and ui.screen=="base")
	assert(ui.Map.growth_stage(ui.progress.hq)==0)
	var old_team=ui.team.duplicate(true)
	ui.click(ui.Map.AREAS.Headquarters[1].get_center())
	assert(ui.modal=="Headquarters" and ui.screen=="base")
	ui.click(ui.Info.HQ_ACTION.get_center())
	assert(ui.modal=="Headquarters" and ui.progress.coins==10)
	ui.click(ui.Info.CLOSE.get_center())
	assert(ui.modal=="")
	ui.progress.coins=49
	ui.click(ui.Map.AREAS.Headquarters[0].get_center())
	assert(ui.modal=="Headquarters" and ui.screen=="base")
	ui.click(ui.Info.HQ_ACTION.get_center())
	assert(ui.modal=="purchase_hq" and ui.progress.hq==1 and ui.progress.coins==49)
	ui.click(ui.Purchase.CANCEL.get_center())
	assert(ui.modal=="" and ui.progress.hq==1 and ui.progress.coins==49)
	ui.click(ui.Map.AREAS.Headquarters[0].get_center())
	ui.click(ui.Info.HQ_ACTION.get_center())
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.modal=="" and ui.screen=="base")
	assert(ui.progress.hq==2 and ui.capacity()==4 and ui.progress.coins==0 and ui.team==old_team)
	assert(ui.Map.growth_stage(ui.progress.hq)==1)
	ui.click(ui.Map.AREAS.Headquarters[1].get_center())
	ui.click(ui.Info.HQ_ACTION.get_center())
	assert(ui.modal=="Headquarters" and ui.progress.hq==2)
	ui.click(ui.Info.CLOSE.get_center())
	var profile=ui.Progress.new()
	profile.path=PATH
	profile.restore(ui.r)
	assert(profile.hq==2 and profile.coins==0 and ui.Map.growth_stage(profile.hq)==1)
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS active HQ facility badge and direct purchase; concealed inactive facility hit targets; cancellation, save persistence, visual growth stage")
	quit()
