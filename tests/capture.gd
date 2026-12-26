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
	tap(ui.Map.MEDICAL_AREA[1].get_center())
	assert(ui.modal=="Medical")
	await snap("32_Medical_Upgrade_Locked")
	tap(ui.Info.CLOSE.get_center())
	ui.onboarding.auto_enabled=true
	ui.replay_tutorial()
	assert(ui.onboarding.active)
	await snap("13_Tutorial")
	tap(ui.onboarding.skip_rect().get_center())
	assert(not ui.onboarding.active)
	tap(Vector2(1002,59))
	assert(ui.modal=="Settings")
	tap(ui.SettingsDialog.ENGLISH.get_center())
	assert(ui.locale.language=="en")
	await snap("14_Settings_EN")
	tap(ui.SettingsDialog.CLOSE.get_center())
	tap(ui.nav_point("Frontline"))
	assert(ui.onboarding.active and ui.onboarding.lesson=="deploy")
	await snap("27_Frontline_Tutorial")
	tap(ui.onboarding.skip_rect().get_center())
	await snap("15_Deployment_EN")
	var enemy=ui.foes[0]
	tap(ui.point(enemy.col+0.5,enemy.row+0.5))
	assert(ui.modal=="unit_inspection")
	await snap("25_Inspection_EN")
	tap(ui.Inspection.CLOSE.get_center())
	tap(ui.nav_point("Base"))
	tap(Vector2(1002,59))
	tap(ui.SettingsDialog.RUSSIAN.get_center())
	tap(ui.SettingsDialog.CLOSE.get_center())
	tap(ui.nav_point("Frontline"))
	assert(ui.screen=="deploy")
	await snap("02_Deployment")
	tap(ui.point(0.5,1.5))
	assert(ui.modal=="unit_inspection")
	await snap("26_Inspection_RU")
	tap(ui.Inspection.CLOSE.get_center())
	ui.touch(0,true,ui.point(0.5,1.5))
	ui.pressed-=200
	ui.finger=ui.REMOVE_ZONE.get_center()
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
	assert(ui.screen=="upgrades" and ui.onboarding.active)
	await snap("28_Upgrades_Tutorial")
	tap(ui.onboarding.skip_rect().get_center())
	await snap("05_Upgrades")
	tap(ui.Upgrades.card(0).get_center())
	assert(ui.Upgrades.info_active(ui))
	await snap("06_Infantry_Info")
	tap(ui.Upgrades.INFO_CLOSE.get_center())
	tap(ui.Upgrades.row_action(0).get_center())
	await snap("10_Purchase")
	tap(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.infantry==2)
	tap(ui.nav_point("Frontline"))
	tap(ui.Waves.OPEN.get_center())
	assert(ui.modal=="wave_picker")
	await snap("12_Wave_Selector")
	tap(ui.Waves.NEXT.get_center())
	assert(ui.wave_page==1)
	await snap("18_Wave_Page_2")
	tap(ui.Waves.PREV.get_center())
	tap(ui.Waves.CLOSE.get_center())
	tap(ui.nav_point("Development"))
	assert(ui.onboarding.active)
	tap(ui.onboarding.skip_rect().get_center())
	await snap("07_Development")
	tap(ui.nav_point("Base"))
	ui.progress.coins=49
	tap(ui.Map.AREAS.Headquarters[0].get_center())
	assert(ui.onboarding.active and ui.onboarding.lesson=="facility")
	await snap("29_HQ_Tutorial")
	tap(ui.onboarding.skip_rect().get_center())
	await snap("36_HQ_Rank_Locked")
	# Sandbox visual preview of the earned HQ II unlock; actual progression is tested separately.
	ui.progress.cleared=5
	await snap("08_HQ_Affordable")
	tap(ui.Info.HQ_ACTION.get_center())
	tap(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.hq==2)
	await snap("30_HQ_Improved")
	ui.deploy(2)
	ui.team=ui.Form.line([1],0)
	assert(ui.set_level("infantry",1))
	ui.begin()
	ui.sim.update(61)
	assert(ui.sim.result.winner_side==1)
	ui._physics_process(1)
	await snap("09_Defeat")
	# Sandbox preview of earned unlocks; actual campaigns are tested separately.
	for i in range(ui.progress.cleared,8):
		assert(ui.progress.accept({"winner_side":0},i,0,ui.r))
	assert(ui.progress.levels.tanks==0 and ui.progress.levels.apc==0)
	ui.screen="upgrades"
	await snap("31_Vehicles_Not_Purchased")
	assert(ui.Service.purchase(ui,"tanks") and ui.Service.purchase(ui,"apc"))
	ui.deploy(8)
	for i in [1,2]:
		ui.touch(0,true,ui.slot(i).get_center())
		ui.touch(0,false,ui.point(4.5 if i==2 else i+0.5,1.5))
	assert(ui.team.size()==3)
	await snap("16_Mixed_Army")
	ui.begin()
	assert(ui.screen=="battle")
	for step in 40:
		ui._physics_process(0.05)
	if ui.screen=="battle":
		await snap("17_Vehicle_Battle")
	else:
		assert(false,"mixed vehicle battle ended before screenshot")
	# Chapter II mixed opposing roster; visual only sandbox projection.
	ui.deploy(15)
	await snap("19_Mixed_Opponents")
	ui.progress.coins=100
	tap(ui.nav_point("Upgrades"))
	assert(ui.screen=="upgrades")
	await snap("20_Vehicle_Upgrade_Rows")
	tap(ui.Upgrades.row_action(1).get_center())
	assert(ui.Purchase.active(ui))
	await snap("21_Vehicle_Confirm")
	tap(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.tanks==2 and ui.progress.coins==45)
	tap(ui.Upgrades.row_action(2).get_center())
	tap(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.apc==2 and ui.progress.coins==5)
	tap(ui.nav_point("Frontline"))
	await snap("22_Vehicle_Level_II")
	tap(ui.nav_point("Base"))
	tap(Vector2(1002,59))
	assert(ui.modal=="Settings")
	tap(ui.SettingsDialog.TRANSFER.get_center())
	assert(ui.modal=="save_transfer")
	await snap("23_Save_Transfer")
	assert(ui.transfer.preview_text(ui,JSON.stringify(ui.transfer.payload(ui))))
	await snap("24_Save_Transfer_Preview")
	tap(ui.transfer.CANCEL.get_center())
	ui.modal=""
	ui.screen="base"
	ui.progress.coins=100
	tap(ui.Map.MEDICAL_AREA[1].get_center())
	assert(ui.modal=="Medical")
	await snap("33_Medical_Available")
	tap(ui.Info.HQ_ACTION.get_center())
	assert(ui.Purchase.active(ui))
	await snap("34_Medical_Confirm")
	tap(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.medical==1)
	await snap("35_Medical_Improved")
	# The next screens use a sandbox projection of legitimate later unlocks.
	ui.progress.cleared=12
	ui.progress.coins=120
	ui.progress.logistics.supplies=45
	ui.progress.logistics.vehicle_readiness=40
	tap(ui.Map.WAREHOUSE_AREA[1].get_center())
	assert(ui.modal=="Warehouse")
	await snap("37_Warehouse")
	tap(ui.Info.HQ_ACTION.get_center())
	assert(ui.Purchase.active(ui))
	tap(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.logistics.warehouse_level==2)
	tap(ui.Map.WAREHOUSE_AREA[1].get_center())
	tap(ui.Info.SERVICE_ACTION.get_center())
	assert(ui.progress.logistics.supplies==125)
	await snap("38_Warehouse_II")
	tap(ui.Info.CLOSE.get_center())
	tap(ui.Map.GARAGE_AREA[1].get_center())
	assert(ui.modal=="Garage")
	await snap("39_Garage")
	tap(ui.Info.HQ_ACTION.get_center())
	assert(ui.Purchase.active(ui))
	tap(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.logistics.garage_level==2)
	tap(ui.Map.GARAGE_AREA[1].get_center())
	tap(ui.Info.SERVICE_ACTION.get_center())
	await snap("40_Garage_II")
	tap(ui.Info.CLOSE.get_center())
	ui.progress.cleared=20
	ui.progress.coins=400
	assert(ui.debug_hq(4))
	tap(ui.Map.AREAS.Headquarters[1].get_center())
	assert(ui.modal=="Headquarters")
	await snap("41_HQ_IV_Camp")
	tap(ui.Info.SERVICE_ACTION.get_center())
	tap(ui.Info.CLOSE.get_center())
	tap(ui.nav_point("Upgrades"))
	await snap("42_New_Classes")
	for i in range(3,6):
		tap(ui.Upgrades.row_action(i).get_center())
		assert(ui.Purchase.active(ui))
		tap(ui.Purchase.CONFIRM.get_center())
		assert(ui.progress.levels[ui.Rail.ORDER.data.order[i]]==1)
	ui.deploy(20)
	for pair in [[3,ui.point(2.5,1.5)],[4,ui.point(3.5,1.5)],[5,ui.air_slot().get_center()]]:
		ui.touch(0,true,ui.slot(pair[0]).get_center())
		ui.touch(0,false,pair[1])
	assert(ui.team.size()==6)
	await snap("43_Air_Slot")
	ui.begin()
	assert(ui.screen=="battle")
	for step in 20: ui._physics_process(0.05)
	assert(ui.screen=="battle")
	await snap("44_New_Class_Battle")
	print("PASS graphical captures")
	quit()
