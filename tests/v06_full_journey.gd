extends SceneTree
# Continuous fresh-player journey: real game entry, saved progress, service and
# purchase buttons, no manufactured victory or credited wallet.
const App=preload("../Main.tscn")
const PATH="user://v06-fresh-journey.json"
var ui
var battles=0
func _initialize(): run.call_deferred()
func tap(p):
	ui.touch(0,true,p)
	ui.touch(0,false,p)
func open_game():
	ui=App.instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
func service(key,point):
	tap(point)
	assert(ui.modal==key)
	var before=ui.progress.coins
	tap(ui.Info.SERVICE_ACTION.get_center())
	assert(ui.progress.coins==before)
	tap(ui.Info.CLOSE.get_center())
func hq_upgrade():
	var offer=ui.Service.hq_quote(ui.progress)
	if offer.is_empty() or not offer.affordable: return false
	tap(ui.Map.AREAS.Headquarters[1].get_center())
	tap(ui.Info.HQ_ACTION.get_center())
	assert(ui.Purchase.active(ui))
	var coins=ui.progress.coins
	tap(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.hq==offer.level and ui.progress.coins==coins-offer.cost)
	return true
func class_purchase(key):
	var offer=ui.Service.quote(ui.progress,ui.r,key)
	if offer.is_empty() or not offer.eligible or not offer.affordable: return false
	var idx=ui.Rail.ORDER.data.order.find(key)
	var before=ui.progress.coins
	tap(ui.Upgrades.row_action(idx).get_center())
	assert(ui.Purchase.active(ui))
	tap(ui.Purchase.CONFIRM.get_center())
	assert(ui.progress.levels[key]==offer.level and ui.progress.coins==before-offer.cost)
	return true
func wait_for_camp(p):
	# Advance the injected recovery clock, without fabricating currency, wins or stock.
	var now=int(Time.get_unix_time_from_system())
	p.logistics.restart_recovery_clocks(now-86400,p.hq)
	p.refresh_logistics(now)

func manage():
	if ui.screen=="result": tap(ui.HOME.get_center())
	assert(ui.screen=="base")
	var p=ui.progress
	var before=p.logistics.snapshot()
	hq_upgrade()
	service("Headquarters",ui.Map.AREAS.Headquarters[1].get_center())
	service("Medical",ui.Map.MEDICAL_AREA[1].get_center())
	service("Warehouse",ui.Map.WAREHOUSE_AREA[1].get_center())
	if p.logistics.has_vehicles(p): service("Garage",ui.Map.GARAGE_AREA[1].get_center())
	wait_for_camp(p)
	assert(p.logistics.ready_personnel()==p.logistics.personnel_capacity(p.hq) and p.logistics.supplies==p.logistics.supply_capacity())
	tap(ui.nav_point("Upgrades"))
	assert(ui.screen=="upgrades")
	# Early field progression, HQ is considered first once its rank gate is met.
	for key in ["infantry","tanks","apc"]:
		if key=="infantry" or p.levels[key]==0 or p.cleared>=12: class_purchase(key)
	# New classes are affordable with accumulated later first-win rewards.
	for key in ["artillery","helicopters","aircraft"]:
		if p.levels[key]==0: class_purchase(key)
	tap(ui.nav_point("Base"))
	assert(ui.screen=="base")
	tap(ui.nav_point("Frontline"))
	assert(ui.screen=="deploy" and ui.wave==mini(p.cleared,ui.r.waves.size()-1))
func configure_team(prefer_new=false):
	# This only manipulates the game's own grid slots and fictional classes.
	var p=ui.progress
	var desired=[]
	if prefer_new and p.levels.aircraft>0 and p.levels.helicopters>0 and p.levels.artillery>0 and ui.capacity()>=6:
		desired=["tanks","infantry","apc","artillery","helicopters","aircraft"]
	else:
		if p.levels.tanks>0: desired.append("tanks")
		if p.levels.apc>0: desired.append("apc")
		while desired.size()<ui.capacity(): desired.append("infantry")
		if ui.capacity()>=6 and p.levels.tanks>0: desired[-1]="tanks"
	var actual=ui.team.map(func(s):return s.class_id)
	if actual==desired: return
	var proposed=[]
	for i in desired.size():
		var key=desired[i]
		var cell=ui.Form.air_cell(0) if key=="aircraft" else Vector2i(i%5,1+floori(i/5.0))
		proposed.append({"side":0,"class_id":key,"level":p.levels[key],"col":cell.x,"row":cell.y,"squad_id":ui.Form.cell_id(cell.x,cell.y)})
	assert(ui.commit_formation(proposed))
func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	open_game()
	assert(ui.progress.coins==10 and ui.capacity()==3 and ui.progress.logistics.ready_personnel()==30)
	manage()
	var used_new=false
	for i in 32:
		assert(ui.progress.cleared==i and ui.wave==i)
		configure_team(i>=20 and not used_new)
		if ui.team.any(func(s):return s.class_id=="aircraft"): used_new=true
		var won=false
		for attempt in 12:
			var money=ui.progress.coins
			ui.seed_rng.seed=74611+i*71+attempt
			tap(ui.FIGHT.get_center())
			assert(ui.screen=="battle")
			ui.sim.update(61)
			assert(ui.screen=="result")
			ui._physics_process(1)
			battles+=1
			if ui.sim.result.winner_side==0:
				assert(ui.progress.cleared==i+1 and ui.progress.coins>money and ui.first_victory())
				won=true
				break
			assert(ui.progress.coins==money and ui.progress.cleared==i)
			manage()
			configure_team(false)
		assert(won)
		print("FULL v07 wave %02d, HQ %d, coins %d, %d fights"%[i+1,ui.progress.hq,ui.progress.coins,battles])
		if i<31: manage()
	assert(ui.campaign_complete() and ui.progress.hq==4 and ui.progress.cleared==32)
	assert(ui.progress.levels.artillery==1 and ui.progress.levels.helicopters==1 and ui.progress.levels.aircraft==1 and used_new)
	var wallet=ui.progress.coins
	var resources=ui.progress.logistics.snapshot()
	ui.free()
	open_game()
	assert(ui.progress.cleared==32 and ui.progress.coins==wallet and ui.progress.logistics.snapshot()==resources)
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS fresh v0.7 journey: 32 actual victories, all six owned, HQ IV, camp services, wallet and logistics persisted")
	quit()
