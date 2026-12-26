extends SceneTree
const App=preload("../Main.tscn")
const PATH="user://v06-classes-test.json"
func _initialize():
	run.call_deferred()

func open_game():
	var ui=App.instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	return ui

func drag_to(ui,i,p):
	ui.touch(0,true,ui.slot(i).get_center())
	ui.touch(0,false,p)

func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var ui=open_game()
	assert(ui.progress.levels.artillery==0 and ui.progress.levels.helicopters==0 and ui.progress.levels.aircraft==0)
	ui.deploy(0)
	for i in range(3,6):
		assert(not ui.Rail.visible_class(ui,i))
	# Test progression eligibility without manufacturing a purchase.
	for pair in [["artillery",12],["helicopters",16],["aircraft",20]]:
		ui.progress.cleared=pair[1]-1
		assert(ui.Service.quote(ui.progress,ui.r,pair[0]).is_empty())
		ui.progress.cleared=pair[1]
		assert(not ui.Service.quote(ui.progress,ui.r,pair[0]).is_empty())
	ui.progress.hq=4
	ui.progress.coins=1000
	ui.screen="upgrades"
	for key in ["artillery","helicopters","aircraft"]:
		assert(ui.progress.levels[key]==0)
		assert(ui.Service.purchase(ui,key))
		assert(ui.progress.levels[key]==1)
	ui.deploy(0)
	assert(ui.team.size()==3)
	drag_to(ui,3,ui.point(3.5,1.5))
	drag_to(ui,4,ui.point(4.5,1.5))
	assert(ui.team.size()==5)
	# Aircraft cannot occupy a grid cell, and ground units cannot take the air slot.
	drag_to(ui,5,ui.point(0.5,2.5))
	assert(ui.team.size()==5 and ui.at(Vector2i(0,2))==-1)
	drag_to(ui,0,ui.air_slot().get_center())
	assert(ui.team.size()==5)
	drag_to(ui,5,ui.air_slot().get_center())
	assert(ui.team.size()==6 and ui.at(ui.Form.air_cell(0))>=0)
	assert(ui.at(Vector2i(0,2))==-1)
	assert(ui.Form.player(ui.team,0,ui.r,ui.capacity(),ui.progress.levels))
	assert(not ui.Form.player(ui.team,0,ui.r,5,ui.progress.levels))
	var plane=ui.team[ui.at(ui.Form.air_cell(0))]
	assert(plane.class_id=="aircraft" and plane.squad_id>=40)
	ui.touch(0,true,ui.air_slot().get_center())
	ui.touch(0,false,ui.air_slot().get_center())
	assert(ui.modal=="unit_inspection" and ui.inspected.class_id=="aircraft")
	ui.click(ui.Inspection.CLOSE.get_center())
	var saved=ui.team.duplicate(true)
	var wallet=ui.progress.coins
	# Save export/import decoder retains the aircraft slot and rejects forged slot/ownership.
	var payload=ui.transfer.payload(ui)
	assert(not ui.transfer.decode(ui,JSON.stringify(payload)).is_empty())
	var bad=payload.duplicate(true)
	bad.cleared=19
	assert(ui.transfer.decode(ui,JSON.stringify(bad)).is_empty())
	bad=payload.duplicate(true)
	bad.deployment[-1].col=0
	assert(ui.transfer.decode(ui,JSON.stringify(bad)).is_empty())
	ui.free()
	ui=open_game()
	assert(ui.team==saved and ui.progress.coins==wallet)
	ui.deploy(20)
	ui.seed_rng.seed=111
	ui.begin()
	assert(ui.screen=="battle")
	var present={}
	for f in ui.sim.fighters:
		if f.side==0:
			present[f.class_id]=f.id
			if f.class_id=="aircraft":
				assert(is_equal_approx(f.x,2.5) and is_equal_approx(f.y,0.5))
	for key in ["artillery","helicopters","aircraft"]:
		assert(present.has(key) and ui.view.actors[present[key]].class_id==key)
	ui.sim.update(61)
	assert(ui.screen=="result" and not ui.sim.result.is_empty())
	for key in ["artillery","helicopters","aircraft"]:
		var id=present[key]
		assert(ui.sim.log_entries.any(func(event):return event[1]==id))
	# Remove plane using ordinary remove area; it can be placed again without buying a copy.
	ui.deploy(0)
	ui.touch(0,true,ui.air_slot().get_center())
	ui.pressed-=200
	ui.touch(0,false,ui.REMOVE_ZONE.get_center())
	assert(ui.team.size()==5 and ui.at(ui.Form.air_cell(0))==-1)
	drag_to(ui,5,ui.air_slot().get_center())
	assert(ui.team.size()==6)
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	await process_frame
	print("PASS three playable classes, purchase gates, dedicated aircraft slot, capacity, save transfer, inspection and automatic mixed battle")
	quit()
