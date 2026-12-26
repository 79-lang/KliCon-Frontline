extends SceneTree
const APP=preload("../Main.tscn")
const PATH="user://logistics-test.json"
func _initialize(): run.call_deferred()
func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var c=APP.instantiate()
	c.progress.path=PATH
	root.add_child(c)
	c.set_physics_process(false)
	await process_frame
	var p=c.progress
	var l=p.logistics
	assert(l.personnel==30 and l.ready_personnel()==30 and l.personnel_capacity(p.hq)==30)
	assert(c.capacity()==3 and c.Service.apply_debug(c,"infantry",3))
	assert(l.squad_personnel(c.team,c.r)==9)
	# Main UI service buttons: recruit, heal, refill, repair.
	l.personnel=20
	l.wounded=7
	l.supplies=37
	l.vehicle_readiness=14
	assert(p.save())
	c.click(c.Map.AREAS.Headquarters[1].get_center())
	assert(c.modal=="Headquarters")
	c.click(c.Info.SERVICE_ACTION.get_center())
	assert(l.personnel==30 and l.wounded==7)
	c.click(c.Info.CLOSE.get_center())
	c.click(c.Map.MEDICAL_AREA[1].get_center())
	assert(c.modal=="Medical")
	c.click(c.Info.SERVICE_ACTION.get_center())
	assert(l.ready_personnel()==30)
	c.click(c.Info.CLOSE.get_center())
	c.click(c.Map.WAREHOUSE_AREA[1].get_center())
	assert(c.modal=="Warehouse")
	c.click(c.Info.SERVICE_ACTION.get_center())
	assert(l.supplies==100)
	c.click(c.Info.CLOSE.get_center())
	c.click(c.Map.GARAGE_AREA[1].get_center())
	assert(c.modal=="Garage")
	c.click(c.Info.SERVICE_ACTION.get_center())
	assert(l.vehicle_readiness==14)
	p.levels.tanks=1
	p.cleared=8
	c.click(c.Info.SERVICE_ACTION.get_center())
	assert(l.vehicle_readiness==100)
	c.click(c.Info.CLOSE.get_center())
	var snapshot=l.snapshot()
	var restored=c.Progress.new()
	restored.path=PATH
	restored.restore(c.r)
	assert(restored.logistics.snapshot()==snapshot)
	var old=c.SaveTransfer.payload(c)
	old.erase("logistics")
	assert(c.SaveTransfer.decode(c,JSON.stringify(old)).logistics.personnel==30)
	var code=c.SaveTransfer.payload(c)
	code.logistics.wounded=31
	assert(c.SaveTransfer.decode(c,JSON.stringify(code)).is_empty())
	# Real simulated battle: all resources depleted and coins zero still start.
	p.coins=0
	l.personnel=0
	l.wounded=0
	l.supplies=0
	l.vehicle_readiness=0
	c.deploy(0)
	c.begin()
	assert(c.screen=="battle" and l.personnel>=9 and l.supplies>=45 and p.coins==0)
	var before=l.snapshot()
	c.sim.update(61)
	assert(c.screen=="result" and not c.sim.result.is_empty())
	assert(l.supplies<before.supplies)
	assert(l.personnel<=before.personnel and l.wounded<=l.personnel)
	restored.restore(c.r)
	assert(restored.logistics.snapshot()==l.snapshot())
	# Failure of save rolls back resource and reward changes.
	before=l.snapshot()
	p.path=PATH+"/missing"
	assert(not p.accept_logistics(c.sim.result,0,0,c.r,c.sim,c.team))
	assert(l.snapshot()==before)
	p.path=PATH
	# Fixture uses actual fighter objects from a valid formation. Two released
	# passenger actors are already included in the APC's 3-person reservation.
	var transport={"side":0,"class_id":"apc","level":2,"col":2,"row":3,"squad_id":17}
	var foe={"side":1,"class_id":"infantry","level":1,"col":2,"row":5,"squad_id":27}
	var mock=c.Sim.new()
	assert(mock.setup({"mode":"Defense","player_side":0,"teams":[[transport],[foe]],"capacity":3,"levels":{"apc":2},"seed":3},c.r))
	assert(l.squad_personnel([transport],c.r)==3)
	var actor=mock.fighters[0]
	actor.hp=0
	assert(mock.release_passengers(actor)==2)
	mock.fighters[2].hp=0
	mock.fighters[3].hp=0
	mock.spent[0]=4
	l.reset(1)
	l.apply_battle(mock,[transport],c.r,0)
	assert(l.personnel==29 and l.wounded==2 and l.vehicle_readiness==60 and l.supplies==95)
	# Both paid facility upgrades require HQ II and campaign progress.
	c.clear_view()
	c.screen="base"
	c.modal=""
	p.coins=100
	p.cleared=12
	assert(not l.upgrade_quote(p,"warehouse").eligible)
	assert(not l.purchase_upgrade(p,"warehouse"))
	assert(c.debug_hq(2))
	p.cleared=7
	assert(not l.upgrade_quote(p,"warehouse").eligible)
	p.cleared=8
	assert(l.upgrade_quote(p,"warehouse").eligible)
	c.click(c.Map.WAREHOUSE_AREA[1].get_center())
	c.click(c.Info.HQ_ACTION.get_center())
	assert(c.modal=="purchase_warehouse")
	c.click(c.Purchase.CANCEL.get_center())
	assert(l.warehouse_level==1 and p.coins==100)
	c.click(c.Map.WAREHOUSE_AREA[1].get_center())
	c.click(c.Info.HQ_ACTION.get_center())
	c.click(c.Purchase.CONFIRM.get_center())
	assert(l.warehouse_level==2 and l.supply_capacity()==125 and p.coins==75)
	c.click(c.Map.WAREHOUSE_AREA[1].get_center())
	c.click(c.Info.SERVICE_ACTION.get_center())
	assert(l.supplies==125 and p.coins==75)
	c.click(c.Info.CLOSE.get_center())
	assert(not l.upgrade_quote(p,"garage").eligible)
	p.cleared=12
	c.click(c.Map.GARAGE_AREA[1].get_center())
	c.click(c.Info.HQ_ACTION.get_center())
	assert(c.modal=="purchase_garage")
	c.click(c.Purchase.CONFIRM.get_center())
	assert(l.garage_level==2 and p.coins==40)
	l.vehicle_readiness=100
	l.apply_battle(mock,[transport],c.r,0)
	assert(l.vehicle_readiness==70)
	assert(l.upgrade_quote(p,"garage").is_empty())
	# Both upgraded fields survive a reload and transfer. Earlier four-key
	# snapshots still decode to basic facility levels.
	assert(p.save())
	restored.restore(c.r)
	assert(restored.logistics.snapshot()==l.snapshot())
	code=c.SaveTransfer.payload(c)
	assert(c.SaveTransfer.decode(c,JSON.stringify(code)).logistics.garage_level==2)
	code.logistics.erase("garage_level")
	code.logistics.erase("warehouse_level")
	code.logistics.supplies=100
	assert(c.SaveTransfer.decode(c,JSON.stringify(code)).logistics.warehouse_level==1)
	# After the training chapter, readiness opens the relevant free facility
	# rather than silently replenishing. No money needed to escape depletion.
	p.cleared=20
	p.coins=0
	l.personnel=0
	l.wounded=0
	l.supplies=0
	c.deploy(20)
	c.begin()
	assert(c.screen=="base" and c.modal=="Headquarters")
	c.click(c.Info.SERVICE_ACTION.get_center())
	c.click(c.Info.CLOSE.get_center())
	c.click(c.nav_point("Frontline"))
	c.begin()
	assert(c.screen=="base" and c.modal=="Warehouse")
	c.click(c.Info.SERVICE_ACTION.get_center())
	c.click(c.Info.CLOSE.get_center())
	c.click(c.nav_point("Frontline"))
	c.begin()
	assert(c.screen=="battle" and p.coins==0)
	c.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS actual logistics services, 30-person camp/3 slots, battle persistence, zero-coin emergency, legacy transfer, invalid save and rollback")
	quit()
