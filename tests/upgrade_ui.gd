extends SceneTree
const PATH="user://upgrade-ui-test.json"

func _initialize():
	run.call_deferred()

func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var ui=load("res://Main.tscn").instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.screen="upgrades"
	assert(ui.Upgrades.visible(ui,"infantry"))
	for key in ["tanks","apc","artillery","helicopters","aircraft"]:
		assert(ui.Upgrades.visible(ui,key) and ui.Upgrades.is_locked(ui,key))
	ui.click(ui.Upgrades.card(0).get_center())
	assert(ui.screen=="upgrades" and ui.modal=="upgrade_info_infantry")
	var first=ui.Upgrades.stats(ui,"infantry",1)
	var second=ui.Upgrades.stats(ui,"infantry",2)
	assert(first.count==1 and first.hp==100 and first.damage==16 and first.total_hp==100)
	assert(second.count==2 and second.hp==100 and second.damage==16 and second.total_hp==200)
	await process_frame
	ui.click(ui.Upgrades.INFO_CLOSE.get_center())
	assert(ui.modal=="")
	ui.progress.coins=200
	ui.click(ui.Upgrades.row_action(0).get_center())
	assert(ui.modal=="purchase_infantry")
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.infantry==2)
	ui.click(ui.Upgrades.row_action(0).get_center())
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.infantry==3)
	# Gated next-level row remains information only until HQ and campaign requirements.
	ui.click(ui.Upgrades.row_action(0).get_center())
	assert(ui.screen=="upgrades" and ui.modal=="upgrade_info_infantry")
	assert(ui.Service.quote(ui.progress,ui.r,"infantry").level==4 and not ui.Service.quote(ui.progress,ui.r,"infantry").eligible)
	await process_frame
	ui.click(ui.Upgrades.INFO_CLOSE.get_center())
	# The new rank makes the shop offer visible, not a usable unit yet.
	ui.progress.cleared=5
	assert(ui.Upgrades.visible(ui,"tanks") and not ui.Upgrades.is_locked(ui,"tanks") and ui.Upgrades.is_locked(ui,"apc"))
	assert(ui.progress.levels.tanks==0 and not ui.Rail.visible_class(ui,1))
	ui.click(ui.Upgrades.card(1).get_center())
	assert(ui.modal=="upgrade_info_tanks")
	assert(ui.Upgrades.stats(ui,"tanks",0).is_empty())
	var tank=ui.Upgrades.stats(ui,"tanks",1)
	var tank2=ui.Upgrades.stats(ui,"tanks",2)
	assert(tank.count==1 and tank.hp==340 and tank.damage==48)
	assert(tank2.hp==390 and tank2.damage==57)
	await process_frame
	ui.click(ui.Upgrades.INFO_CLOSE.get_center())
	var coins=ui.progress.coins
	var quote=ui.Service.quote(ui.progress,ui.r,"tanks")
	assert(quote.level==1 and quote.affordable)
	ui.click(ui.Upgrades.row_action(1).get_center())
	assert(ui.modal=="purchase_tanks")
	await process_frame
	ui.click(ui.Purchase.CANCEL.get_center())
	assert(ui.progress.levels.tanks==0 and ui.progress.coins==coins)
	ui.click(ui.Upgrades.row_action(1).get_center())
	await process_frame
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels.tanks==1 and ui.progress.coins==coins-int(quote.cost))
	assert(ui.Rail.visible_class(ui,1))
	ui.progress.cleared=8
	assert(ui.Upgrades.visible(ui,"apc") and ui.progress.levels.apc==0)
	ui.click(ui.Upgrades.card(2).get_center())
	assert(ui.modal=="upgrade_info_apc")
	await process_frame
	ui.click(ui.Upgrades.INFO_CLOSE.get_center())
	# HQ dialog is shared with the interactive base and must allow base purchases.
	ui.screen="base"
	var old_hq=ui.progress.hq
	var old_coins=ui.progress.coins
	var hq_offer=ui.Service.hq_quote(ui.progress)
	ui.Purchase.request(ui,"hq")
	assert(ui.modal=="purchase_hq")
	await process_frame
	ui.click(ui.Purchase.CANCEL.get_center())
	assert(ui.screen=="base" and ui.progress.hq==old_hq and ui.progress.coins==old_coins)
	ui.Purchase.request(ui,"hq")
	ui.click(ui.Purchase.CONFIRM.get_center())
	assert(ui.screen=="base" and ui.progress.hq==hq_offer.level and ui.progress.coins==old_coins-int(hq_offer.cost))
	ui.locale.language="en"
	assert(ui.locale.text("Информация ↗")=="Info ↗")
	assert(ui.locale.text("Общее HP: 100 → 200 (+100)")=="Total HP: 100 → 200 (+100)")
	assert(ui.locale.text("HP: 340 → 390 • Урон: 48 → 57")=="HP: 340 → 390 • Damage: 48 → 57")
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS upgrade information current/next stats, max-level info, rank-gated visibility, cancel and first-level purchase, base HQ purchase, RU/EN")
	quit()
