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
	# Unimplemented buildings are scenery, not empty activatable screens or invisible buttons.
	for p in [Vector2(249,811),Vector2(540,860),Vector2(40,1600)]:
		assert(ui.Map.hit(p)=="")
		ui.click(p)
		assert(ui.modal=="" and ui.screen=="base")
	assert(ui.Map.growth_stage(ui.progress.hq)==0)
	var med=ui.Map.MEDICAL_AREA[1].get_center()
	ui.click(med)
	assert(ui.modal=="Medical" and not ui.progress.medical_available())
	ui.click(ui.Info.HQ_ACTION.get_center())
	assert(ui.modal=="Medical" and ui.progress.medical==0 and ui.progress.coins==10)
	ui.click(ui.Info.CLOSE.get_center())
	var old_team=ui.team.duplicate(true)
	ui.click(ui.Map.AREAS.Headquarters[1].get_center())
	assert(ui.modal=="Headquarters" and ui.screen=="base")
	ui.click(ui.Info.HQ_ACTION.get_center())
	assert(ui.modal=="Headquarters" and ui.progress.coins==10)
	ui.click(ui.Info.CLOSE.get_center())
	assert(ui.modal=="")
	ui.progress.cleared=5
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
	# Old transfer codes (no medical field) remain valid.
	var legacy=ui.SaveTransfer.payload(ui)
	legacy.erase("medical")
	assert(ui.SaveTransfer.decode(ui,JSON.stringify(legacy)).medical==0)
	ui.progress.coins=100
	ui.progress.cleared=6
	ui.click(med)
	ui.click(ui.Info.HQ_ACTION.get_center())
	assert(ui.modal=="purchase_medical")
	ui.click(ui.Purchase.CANCEL.get_center())
	assert(ui.progress.medical==0 and ui.progress.coins==100)
	ui.click(med)
	ui.click(ui.Info.HQ_ACTION.get_center())
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.medical==1 and ui.progress.coins==88 and ui.team==old_team)
	assert(ui.Service.medical_quote(ui.progress).is_empty())
	assert(ui.progress.accept({"winner_side":0},6,0,ui.r))
	assert(ui.progress.reward==ui.Progress.first_win_reward(ui.r,6))
	var balance=ui.progress.coins
	assert(ui.progress.accept({"winner_side":0},6,0,ui.r))
	assert(ui.progress.coins==balance+ui.Progress.repeat_win_reward(6))
	ui.progress.cleared=12
	ui.click(ui.nav_point("Development"))
	ui.click(ui.Development.MEDICAL_CARD.get_center())
	ui.click(ui.Info.HQ_ACTION.get_center())
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.medical==2 and ui.progress.logistics.medical_interval(2)==5)
	assert(ui.Service.hq_quote(ui.progress).level==3)
	var code=ui.SaveTransfer.payload(ui)
	assert(ui.SaveTransfer.decode(ui,JSON.stringify(code)).medical==2)
	code.cleared=9
	assert(ui.SaveTransfer.decode(ui,JSON.stringify(code)).is_empty())
	profile.restore(ui.r)
	assert(profile.medical==2 and profile.cleared==12)
	ui.progress.coins=500
	ui.progress.cleared=16
	ui.click(ui.nav_point("Base"))
	ui.click(ui.Map.AREAS.Headquarters[1].get_center())
	ui.click(ui.Info.HQ_ACTION.get_center())
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.hq==3 and ui.capacity()==5)
	ui.click(ui.Map.AREAS.Headquarters[1].get_center())
	ui.click(ui.Info.HQ_ACTION.get_center())
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.hq==4 and ui.capacity()==6)
	assert(ui.progress.medical==2)
	var latest=ui.SaveTransfer.payload(ui)
	ui.progress.medical=0
	assert(ui.transfer.preview_text(ui,JSON.stringify(latest)))
	var old_path=ui.progress.path
	ui.progress.path=PATH+"/invalid-child"
	assert(not ui.transfer.commit_pending(ui) and ui.progress.medical==0)
	ui.progress.path=old_path
	assert(ui.transfer.commit_pending(ui) and ui.progress.medical==2)
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS HQ and medical purchases, locked condition gates, first-win rewards independent of medical level, legacy/current transfer, failed write rollback, visual growth")
	quit()
