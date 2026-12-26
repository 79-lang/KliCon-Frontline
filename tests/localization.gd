extends SceneTree
const PATH="user://locale-regression-test.cfg"
func _initialize():
	run.call_deferred()
func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var ui=load("res://Main.tscn").instantiate()
	ui.locale.path=PATH
	ui.progress.sandbox=true
	root.add_child(ui)
	await process_frame
	assert(ui.locale.language=="ru")
	assert(ui.locale.text("Upgrades")=="Улучшения")
	var progress_before=ui.progress.coins
	ui.click(ui.Map.AREAS.Settings[0].get_center())
	assert(ui.modal=="Settings")
	ui.click(ui.SettingsDialog.ENGLISH.get_center())
	assert(ui.locale.language=="en")
	assert(ui.locale.text("Волна 09")=="Wave 09")
	assert(ui.locale.text("ВОЛНА  09     /     01:07,45")=="WAVE  09     /     01:07,45")
	assert(ui.locale.text("Стоимость: 49 монет")=="Cost: 49 coins")
	assert(ui.locale.text("Уровень 2  •  Отряды 3 → 4")=="Level 2  •  Squads 3 → 4")
	assert(ui.locale.text("Бойцов в отряде: 1 → 2")=="Fighters per squad: 1 → 2")
	assert(ui.locale.text("ПЕХОТА    /    УР. 3")=="INFANTRY    /    LV. 3")
	assert(ui.locale.text("УР. 3 / 10")=="LV. 3 / 10")
	assert(ui.locale.text("ПЕХ. 120 HP/боец • ТАНК 220 HP/ед. • БТР 145 HP/ед.")=="INF. 120 HP/fig. • TANK 220 HP/unit • APC 145 HP/unit")
	assert(ui.locale.text("ГЛАВА II • Конвой Союза у границы")=="CHAPTER II • The Union convoy nears the border")
	assert(ui.progress.coins==progress_before)
	ui.click(ui.Info.CLOSE.get_center())
	assert(ui.modal=="")
	ui.queue_free()
	await process_frame
	var again=load("res://Main.tscn").instantiate()
	again.locale.path=PATH
	again.progress.sandbox=true
	root.add_child(again)
	await process_frame
	assert(again.locale.language=="en")
	again.click(again.Map.AREAS.Settings[0].get_center())
	again.click(again.SettingsDialog.RUSSIAN.get_center())
	assert(again.locale.language=="ru")
	assert(again.locale.text("Стоимость: 49 монет")=="Стоимость: 49 монет")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS language settings, Russian/English dynamic labels, persistence, campaign isolation")
	quit()
