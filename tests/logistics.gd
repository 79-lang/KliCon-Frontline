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
	c.set_process(false)
	await process_frame
	var p=c.progress
	var l=p.logistics
	assert(l.personnel==30 and l.ready_personnel()==30 and l.personnel_capacity(p.hq)==30)
	assert(l.supplies==240 and l.supply_capacity()==240)
	assert(c.capacity()==3 and c.Service.apply_debug(c,"infantry",3))
	assert(l.squad_personnel(c.team,c.r)==9)
	# Timed services are automatic, never an instant refill button.
	var now=l.clock()
	l.personnel=20
	l.wounded=7
	l.supplies=37
	l.vehicle_readiness=14
	l.restart_recovery_clocks(now,p.hq)
	assert(p.save())
	for item in [["Headquarters",c.Map.AREAS.Headquarters[1]],["Medical",c.Map.MEDICAL_AREA[1]],["Warehouse",c.Map.WAREHOUSE_AREA[1]]]:
		c.click(item[1].get_center())
		assert(c.modal==item[0])
		c.click(c.Info.SERVICE_ACTION.get_center())
		assert(l.personnel==20 and l.wounded==7 and l.supplies==37)
		c.click(c.Info.CLOSE.get_center())
	assert(not p.refresh_logistics(now+4))
	assert(p.refresh_logistics(now+5) and l.supplies==67 and l.wounded==7 and l.personnel==20)
	assert(p.refresh_logistics(now+10) and l.supplies==97 and l.personnel==21 and l.wounded==7)
	assert(p.refresh_logistics(now+15) and l.supplies==127 and l.wounded==6 and l.personnel==21)
	assert(l.next_medical_tick(p.medical,now+16)==14 and l.next_supply_tick(now+16)==4)
	assert(p.refresh_logistics(now+300) and l.supplies==240 and l.personnel==30 and l.wounded==0)
	assert(l.medical_at==0 and l.supply_at==0 and l.recruit_at==0)
	c.click(c.Map.GARAGE_AREA[1].get_center())
	assert(c.modal=="Garage")
	c.click(c.Info.SERVICE_ACTION.get_center())
	assert(l.vehicle_readiness==14)
	p.levels.tanks=1
	p.cleared=8
	c.click(c.Info.SERVICE_ACTION.get_center())
	assert(l.vehicle_readiness==100)
	c.click(c.Info.CLOSE.get_center())
	# Persisted anchors and offline recovery use bounded elapsed time.
	l.personnel=27
	l.wounded=4
	l.supplies=20
	l.restart_recovery_clocks(now-20,p.hq)
	assert(p.save())
	var restored=c.Progress.new()
	restored.path=PATH
	restored.restore(c.r)
	assert(restored.logistics.personnel==29 and restored.logistics.wounded==3 and restored.logistics.supplies==140)
	# UI live tick checks the real profile automatically; no scene-specific button.
	l.restart_recovery_clocks(l.clock()-30,p.hq)
	c._process(1.1)
	assert(l.personnel==30 and l.wounded==2 and l.supplies==200)
	# Legacy profiles are accepted, with old keys initializing a new clock.
	var old=c.SaveTransfer.payload(c)
	old.erase("logistics")
	assert(c.SaveTransfer.decode(c,JSON.stringify(old)).logistics.personnel==30)
	var code=c.SaveTransfer.payload(c)
	code.logistics.wounded=31
	assert(c.SaveTransfer.decode(c,JSON.stringify(code)).is_empty())
	code=c.SaveTransfer.payload(c)
	for key in ["medic_at","medical_at","supply_at","recruit_at","warehouse_level","garage_level"]: code.logistics.erase(key)
	code.logistics.supplies=100
	assert(c.SaveTransfer.decode(c,JSON.stringify(code)).logistics.warehouse_level==1)
	# No instant emergency levelling; zero supplies cannot deploy until a real wait.
	l.personnel=30
	l.wounded=0
	l.supplies=0
	l.vehicle_readiness=100
	l.restart_recovery_clocks(now,p.hq)
	assert(not l.can_deploy(c.team,c.r,p.hq))
	assert(p.refresh_logistics(now+10))
	assert(l.can_deploy(c.team,c.r,p.hq) and l.supplies==60)
	# Replenish, then fight a real game wave; verify loss and anchor persistence.
	assert(p.refresh_logistics(now+1000))
	c.deploy(0)
	c.begin()
	assert(c.screen=="battle")
	var before=l.snapshot()
	c.sim.update(61)
	assert(c.screen=="result" and not c.sim.result.is_empty())
	assert(l.supplies<before.supplies and l.supply_at>0)
	assert(l.personnel<=before.personnel and l.wounded<=l.personnel)
	# Failed save rolls recovery and battle state back.
	before=l.snapshot()
	p.path=PATH+"/missing"
	assert(not p.refresh_logistics(l.clock()+100))
	assert(l.snapshot()==before)
	assert(not p.accept_logistics(c.sim.result,0,0,c.r,c.sim,c.team))
	assert(l.snapshot()==before)
	p.path=PATH
	c.clear_view()
	c.screen="base"
	c.modal=""
	# Upgrade recovery rates and capacity via actual purchase dialogs.
	p.coins=100
	p.cleared=12
	assert(not l.upgrade_quote(p,"warehouse").eligible)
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
	assert(l.warehouse_level==2 and l.supply_capacity()==320 and p.coins==75 and l.supply_batch()==50)
	l.supplies=0
	l.restart_recovery_clocks(now,p.hq)
	assert(p.refresh_logistics(now+5) and l.supplies==50)
	assert(l.recruitment_interval(p.hq)==8)
	assert(not l.upgrade_quote(p,"garage").eligible)
	p.cleared=12
	c.click(c.Map.GARAGE_AREA[1].get_center())
	c.click(c.Info.HQ_ACTION.get_center())
	c.click(c.Purchase.CONFIRM.get_center())
	assert(l.garage_level==2 and p.coins==40)
	assert(p.save())
	code=c.SaveTransfer.payload(c)
	assert(c.SaveTransfer.decode(c,JSON.stringify(code)).logistics.garage_level==2)
	# Future/rolled-back system clock grants no artificial recovery.
	l.supplies=0
	l.restart_recovery_clocks(now+100,p.hq)
	assert(p.refresh_logistics(now) and l.supplies==0)
	assert(p.refresh_logistics(now+90000) and l.supplies==320)
	c.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS timed HQ, medical and ammo recovery, real game UI, legacy/offline clocks, zero instant refill, upgrades, and rollback")
	quit()
