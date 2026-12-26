extends SceneTree
const PATH="user://save-transfer-test.json"
func _initialize():
	run.call_deferred()

func clean():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+".tmp"))

func open_game():
	var ui=load("res://Main.tscn").instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	return ui

func run():
	clean()
	var ui=open_game()
	assert(ui.progress.save_team(ui.team,ui.r))
	var original=ui.SaveTransfer.payload(ui)
	var old_file=FileAccess.get_file_as_string(PATH)
	ui.click(ui.Map.AREAS.Settings[0].get_center())
	ui.click(ui.SettingsDialog.TRANSFER.get_center())
	assert(ui.modal=="save_transfer")
	var data=original.duplicate(true)
	data.coins=73
	data.cleared=2
	data.levels.infantry=2
	data.deployment=[{"class_id":"infantry","row":2,"col":4}]
	var raw=JSON.stringify(data)
	# Cancel uses the actual modal action and never writes.
	assert(ui.transfer.preview_text(ui,raw))
	assert(ui.SaveTransfer.payload(ui)==original)
	ui.click(ui.SaveTransfer.CANCEL.get_center())
	assert(ui.transfer.pending.is_empty() and FileAccess.get_file_as_string(PATH)==old_file)
	# Rank eligibility is not ownership. Valid old codes can own a vehicle at
	# the previous unlock threshold; current codes can remain unowned forever.
	var eligible=data.duplicate(true)
	eligible.cleared=8
	assert(not ui.SaveTransfer.decode(ui,JSON.stringify(eligible)).is_empty())
	var legacy=data.duplicate(true)
	legacy.cleared=4
	legacy.levels.tanks=1
	legacy.deployment=[{"class_id":"tanks","row":2,"col":4}]
	assert(not ui.SaveTransfer.decode(ui,JSON.stringify(legacy)).is_empty())
	var legacy_apc=data.duplicate(true)
	legacy_apc.cleared=6
	legacy_apc.levels.apc=1
	legacy_apc.deployment=[{"class_id":"apc","row":2,"col":4}]
	assert(not ui.SaveTransfer.decode(ui,JSON.stringify(legacy_apc)).is_empty())
	var invalid=[]
	for pair in [["version",99],["schema",2],["coins",-1],["coins",1.5],["hq",0],["cleared",99]]:
		var bad=data.duplicate(true)
		bad[pair[0]]=pair[1]
		invalid.append(JSON.stringify(bad))
	var unavailable=data.duplicate(true)
	unavailable.levels.tanks=1
	invalid.append(JSON.stringify(unavailable))
	var illegal=data.duplicate(true)
	illegal.levels.infantry=0
	invalid.append(JSON.stringify(illegal))
	var duplicate=data.duplicate(true)
	duplicate.deployment.append(duplicate.deployment[0].duplicate(true))
	invalid.append(JSON.stringify(duplicate))
	var out_of_bounds=data.duplicate(true)
	out_of_bounds.deployment[0].row=4
	invalid.append(JSON.stringify(out_of_bounds))
	invalid.append("not JSON")
	for value in invalid:
		assert(not ui.transfer.preview_text(ui,value))
		assert(ui.SaveTransfer.payload(ui)==original and FileAccess.get_file_as_string(PATH)==old_file)
	assert(ui.transfer.preview_text(ui,raw))
	# Actual writer failure path: invalid child path under a real file.
	ui.progress.path=PATH+"/child"
	ui.click(ui.SaveTransfer.CONFIRM.get_center())
	assert(ui.transfer.status=="failed" and ui.SaveTransfer.payload(ui)==original)
	assert(FileAccess.get_file_as_string(PATH)==old_file)
	ui.progress.path=PATH
	ui.click(ui.SaveTransfer.CONFIRM.get_center())
	assert(ui.transfer.status=="imported" and ui.SaveTransfer.payload(ui)==data)
	ui.free()
	ui=open_game()
	assert(ui.SaveTransfer.payload(ui)==data)
	ui.free()
	clean()
	print("PASS transfer previews and cancellation, invalid save rejection, actual failed-write rollback, confirmed import and restart")
	quit()
