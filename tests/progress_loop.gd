extends SceneTree
const App=preload("../Main.tscn")
func _initialize():
	run.call_deferred()

func run():
	var ui=App.instantiate()
	var path="user://nightly-progress-loop-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".tmp"))
	ui.progress.path=path
	root.add_child(ui)
	ui.set_physics_process(false)
	assert(ui.progress.levels.infantry==1 and ui.progress.coins==10 and ui.progress.cleared==0)
	assert(ui.team.size()==3 and ui.Form.cost(ui.team,ui.r)==3)
	ui.click(Vector2(100,1820))
	assert(ui.screen=="upgrades")
	var initial=ui.team.duplicate(true)
	ui.click(ui.Upgrades.ACTION.get_center())
	assert(ui.progress.levels.infantry==1 and ui.progress.coins==10 and ui.team==initial)
	assert(ui.progress.accept({"winner_side":1},0,0,ui.r))
	assert(ui.progress.reward==0 and ui.progress.coins==10)
	assert(ui.progress.accept({"winner_side":0},0,0,ui.r))
	assert(ui.progress.reward==11 and ui.progress.coins==21 and ui.progress.cleared==1)
	assert(ui.progress.accept({"winner_side":0},0,0,ui.r))
	assert(ui.progress.reward==0 and ui.progress.coins==21)
	ui.click(ui.Upgrades.ACTION.get_center())
	assert(ui.progress.levels.infantry==2 and ui.progress.coins==0)
	for i in initial.size():
		assert(ui.team[i].row==initial[i].row and ui.team[i].col==initial[i].col and ui.team[i].level==2)
	assert(ui.Form.cost(ui.team,ui.r)==6)
	ui.click(ui.Upgrades.ACTION.get_center())
	assert(ui.progress.coins==0 and ui.progress.levels.infantry==2)
	var restored=ui.Progress.new()
	restored.path=path
	restored.restore(ui.r)
	assert(restored.levels.infantry==2 and restored.coins==0 and restored.cleared==1)
	assert(ui.progress.accept({"winner_side":0},1,0,ui.r))
	assert(ui.progress.reward==12 and ui.progress.coins==12 and ui.progress.cleared==2)
	ui.click(Vector2(324,1820))
	assert(ui.screen=="development")
	ui.click(ui.Development.ACTION.get_center())
	assert(ui.progress.hq==1 and ui.progress.coins==12)
	ui.progress.coins=49
	var before_hq=ui.team.duplicate(true)
	ui.click(ui.Development.ACTION.get_center())
	assert(ui.progress.hq==2 and ui.progress.coins==0 and ui.capacity()==4 and ui.team==before_hq)
	ui.click(ui.Development.ACTION.get_center())
	assert(ui.progress.hq==2 and ui.progress.coins==0)
	restored.restore(ui.r)
	assert(restored.hq==2 and restored.coins==0 and restored.cleared==2)
	ui.progress.writable=false
	assert(not ui.progress.accept({"winner_side":0},2,0,ui.r))
	assert(ui.progress.reward==0 and ui.progress.coins==0 and ui.progress.cleared==2)
	await process_frame
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS fresh start, loss, first/repeat rewards, affordable purchase, preserved formation, HQ purchase, persistence and failed-save rollback")
	quit()
