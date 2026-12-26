extends SceneTree
const App=preload("../Main.tscn")
const PATH="user://v03-vehicle-growth-test.json"

func _initialize():
	run.call_deferred()

func open_game():
	var ui=App.instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	return ui

func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+".tmp"))
	var f=FileAccess.open(PATH,FileAccess.WRITE)
	assert(f!=null)
	f.store_string(JSON.stringify({"schema":3,"hq":2,"cleared":8,"coins":100,"levels":{"infantry":3,"tanks":1,"apc":1},"deployment":[{"class_id":"tanks","col":0,"row":1},{"class_id":"tanks","col":1,"row":1},{"class_id":"apc","col":2,"row":1},{"class_id":"infantry","col":3,"row":1}]}))
	f.close()
	var ui=open_game()
	assert(ui.team.size()==4 and ui.progress.coins==100)
	assert(ui.progress.levels.tanks==1 and ui.progress.levels.apc==1)
	ui.screen="upgrades"
	var before=ui.team.duplicate(true)
	assert(ui.Nav.badge(ui,"Upgrades")=="↑")
	# Body of a vehicle row opens info; its button opens confirmation.
	ui.click(Vector2(300,ui.Upgrades.card(1).get_center().y))
	assert(ui.modal=="upgrade_info_tanks")
	ui.click(ui.Upgrades.INFO_CLOSE.get_center())
	ui.click(ui.Upgrades.row_action(1).get_center())
	assert(ui.modal=="purchase_tanks" and ui.Purchase.active(ui))
	ui.click(ui.Purchase.CANCEL.get_center())
	assert(ui.modal=="" and ui.progress.coins==100 and ui.team==before)
	# HQ II is required, even when the player can afford the offer.
	ui.progress.hq=1
	ui.click(ui.Upgrades.row_action(1).get_center())
	assert(ui.modal=="upgrade_info_tanks" and ui.progress.coins==100 and not ui.Service.quote(ui.progress,ui.r,"tanks").eligible)
	ui.click(ui.Upgrades.INFO_CLOSE.get_center())
	assert(ui.Nav.badge(ui,"Upgrades")=="")
	ui.progress.hq=2
	ui.progress.coins=39
	ui.click(ui.Upgrades.row_action(2).get_center())
	assert(ui.modal=="" and ui.progress.coins==39)
	ui.progress.coins=100
	# A real failed write must roll back wallet, global level and positions.
	ui.click(ui.Upgrades.row_action(1).get_center())
	ui.progress.path="user://v03-growth-missing-parent/save.json"
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.coins==100 and ui.progress.levels.tanks==1 and ui.team==before)
	ui.progress.path=PATH
	ui.click(ui.Upgrades.row_action(1).get_center())
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.modal=="" and ui.progress.coins==45 and ui.progress.levels.tanks==2)
	assert(ui.team[0].level==2 and ui.team[1].level==2)
	ui.click(ui.Upgrades.row_action(2).get_center())
	assert(ui.modal=="purchase_apc")
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.modal=="" and ui.progress.coins==5 and ui.progress.levels.apc==2)
	for i in before.size():
		assert(ui.team[i].col==before[i].col and ui.team[i].row==before[i].row and ui.team[i].class_id==before[i].class_id)
	assert(ui.team[2].level==2 and ui.team[3].level==3)
	assert(ui.Nav.badge(ui,"Upgrades")=="")
	ui.locale.language="en"
	assert(ui.locale.text("ТАНКИ")=="TANKS" and ui.locale.text("ПОЗЖЕ")=="LATER")
	assert(ui.locale.text("HP: 340 → 390 • Урон: 48 → 57")=="HP: 340 → 390 • Damage: 48 → 57")
	var after=ui.team.duplicate(true)
	ui.free()
	ui=open_game()
	assert(ui.team==after and ui.progress.coins==5 and ui.progress.levels.tanks==2 and ui.progress.levels.apc==2)
	ui.deploy(0)
	ui.begin()
	assert(ui.screen=="battle")
	for unit in ui.sim.fighters:
		if unit.side==0 and unit.class_id in ["tanks","apc"]:
			assert(unit.level==2 and ui.view.actors[unit.id].level==2)
			assert(unit.body.hp==(390 if unit.class_id=="tanks" else 240))
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	await process_frame
	print("PASS vehicle growth: HQ/coins gates, cancel, failed save rollback, global upgrade, localization, persisted battle visuals")
	quit()
