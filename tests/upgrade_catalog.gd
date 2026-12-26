extends SceneTree
const PATH="user://v05-catalog-test.json"

func _initialize():
	run.call_deferred()

func run():
	var ui=load("res://Main.tscn").instantiate()
	ui.progress.sandbox=true
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.onboarding.auto_enabled=false
	ui.onboarding.active=false
	ui.screen="upgrades"
	ui.progress.coins=200
	for i in range(1,6):
		var key=ui.Rail.ORDER.data.order[i]
		assert(ui.Upgrades.visible(ui,key) and ui.Upgrades.is_locked(ui,key))
		assert(ui.Rail.state(ui,i)=="Locked" and not ui.Rail.visible_class(ui,i))
		ui.click(ui.Upgrades.row_action(i).get_center())
		assert(ui.modal=="upgrade_info_"+key)
		ui.queue_redraw()
		await process_frame
		ui.click(ui.Upgrades.INFO_CLOSE.get_center())
	assert(ui.progress.coins==200)
	for lang in ["ru","en"]:
		ui.locale.language=lang
		assert(ui.Rail.unlock_message(ui,1)==("Win wave 5" if lang=="en" else "Пройди волну 5"))
		assert(ui.Rail.unlock_message(ui,2)==("Win wave 8" if lang=="en" else "Пройди волну 8"))
		assert(ui.Rail.unlock_message(ui,5)==("Coming later" if lang=="en" else "Появится позже"))
		ui.queue_redraw()
		await process_frame
	ui.deploy(0)
	var before=ui.team.duplicate(true)
	for i in range(1,6):
		ui.touch(0,true,ui.slot(i).get_center())
		assert(not ui.drag)
		ui.touch(0,false,ui.point(4.5,1.5))
		assert(ui.team==before)
	ui.progress.cleared=5
	ui.screen="upgrades"
	assert(not ui.Upgrades.is_locked(ui,"tanks") and ui.Upgrades.is_locked(ui,"apc"))
	assert(ui.Rail.unlock_message(ui,1)=="Buy in Upgrades")
	assert(not ui.Rail.visible_class(ui,1))
	ui.click(ui.Upgrades.row_action(1).get_center())
	assert(ui.modal=="purchase_tanks")
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.tanks==1 and ui.Rail.visible_class(ui,1))
	ui.free()
	print("PASS visible locked catalog, localized requirements, no locked deployment/purchase, explicit unlock purchase")
	quit()
