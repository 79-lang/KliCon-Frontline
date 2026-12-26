extends SceneTree
const App=preload("../Main.tscn")
const PATH="user://nightly-full-campaign-test.json"
var attempts=0
func _initialize():
	run.call_deferred()

func tap(ui,p):
	ui.touch(0,true,p)
	ui.touch(0,false,p)

func open_game():
	var ui=App.instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	tap(ui,ui.nav_point("Frontline"))
	assert(ui.screen=="deploy")
	return ui

func fight(ui):
	assert(ui.screen=="deploy")
	# Camp services can now require waiting. Use the deterministic clock entry
	# rather than silently minting supplies between UI-driven battles.
	var p=ui.progress
	var now=int(Time.get_unix_time_from_system())
	p.logistics.restart_recovery_clocks(now-86400,p.hq)
	p.refresh_logistics(now)
	p.logistics.perform(p,"Garage")
	tap(ui,ui.FIGHT.get_center())
	assert(ui.screen=="battle")
	ui.sim.update(61)
	assert(ui.screen=="result")
	ui._physics_process(1)
	assert(ui.celebration<=0)
	attempts+=1
	return ui.sim.result.winner_side

func add_at(ui,cell,slot=0):
	ui.touch(0,true,ui.slot(slot).get_center())
	ui.touch(0,false,ui.point(cell.x+0.5,cell.y+0.5))

func remove_at(ui,cell):
	ui.touch(0,true,ui.point(cell.x+0.5,cell.y+0.5))
	ui.pressed-=200
	ui.touch(0,false,ui.REMOVE_ZONE.get_center())

func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+".tmp"))
	var ui=open_game()
	assert(ui.progress.coins==10 and ui.team.size()==3)
	# Exercise loss without manufacturing an outcome or granting coins.
	remove_at(ui,Vector2i(1,1))
	remove_at(ui,Vector2i(2,1))
	assert(ui.team.size()==1)
	ui.seed_rng.seed=179
	assert(fight(ui)!=0)
	assert(ui.progress.coins==10 and ui.progress.cleared==0 and ui.progress.reward==0)
	assert(ui.result_help().begins_with("Добавь отряды"))
	tap(ui,ui.AGAIN.get_center())
	add_at(ui,Vector2i(1,1))
	add_at(ui,Vector2i(2,1))
	assert(ui.team.size()==3)
	var balance=10
	for i in 16:
		assert(ui.wave==i and ui.progress.cleared==i)
		ui.seed_rng.seed=9817+i
		var won=false
		var previous=ui.team.duplicate(true)
		for repeat in 14:
			won=fight(ui)==0
			assert(ui.team==previous)
			if won:
				break
			assert(ui.progress.coins==balance and ui.progress.cleared==i and ui.progress.reward==0)
			tap(ui,ui.AGAIN.get_center())
		assert(won and ui.progress.cleared==i+1)
		balance+=ui.Progress.first_win_reward(ui.r,i)
		assert(ui.progress.coins==balance and ui.progress.reward==ui.Progress.first_win_reward(ui.r,i) and ui.progress.experience()==150*(i+1) and ui.progress.first_victory)
		print("E2E wave %02d cleared, balance %d, attempts %d"%[i+1,balance,attempts])
		if i in [0,3,4,7,9]:
			var target="Development" if i==7 else "Upgrades"
			tap(ui,ui.HOME.get_center())
			tap(ui,ui.nav_point(target))
			assert(ui.screen==target.to_lower())
			tap(ui,ui.Development.ACTION.get_center() if i==7 else ui.Upgrades.row_action({4:1,9:2}.get(i,0)).get_center())
			assert(ui.Purchase.active(ui))
			tap(ui,ui.Purchase.CONFIRM.get_center())
			balance-={0:21,3:39,4:15,7:49,9:24}[i]
			assert(ui.progress.coins==balance and ui.modal=="")
			if i==7:
				assert(ui.progress.hq==2 and ui.capacity()==4)
				tap(ui,ui.nav_point("Frontline"))
				add_at(ui,Vector2i(3,1))
				assert(ui.team.size()==4)
			elif i==4:
				assert(ui.progress.levels.tanks==1 and ui.progress.rank()=="corporal")
			elif i==9:
				assert(ui.progress.levels.apc==1 and ui.progress.rank()=="sergeant")
			else:
				assert(ui.progress.levels.infantry==(2 if i==0 else 3))
			var saved=ui.team.duplicate(true)
			ui.free()
			ui=open_game()
			assert(ui.team==saved and ui.progress.coins==balance and ui.progress.cleared==i+1)
		elif i==11:
			assert(balance==132 and not ui.campaign_complete())
			assert(ui.result_help().begins_with("ГЛАВА II"))
			tap(ui,ui.NEXT.get_center())
			assert(ui.wave==12 and ui.screen=="deploy")
			remove_at(ui,Vector2i(0,1))
			remove_at(ui,Vector2i(3,1))
			add_at(ui,Vector2i(0,1),1)
			add_at(ui,Vector2i(3,1),2)
			assert(ui.team.size()==4 and ui.team[ui.at(Vector2i(0,1))].class_id=="tanks" and ui.team[ui.at(Vector2i(3,1))].class_id=="apc")
		elif i<15:
			tap(ui,ui.NEXT.get_center())
			assert(ui.screen=="deploy" and ui.wave==i+1)
	assert(not ui.campaign_complete() and ui.can_next() and balance==254)
	assert(ui.result_help().begins_with("КОНВОЙ СПАСЁН"))
	assert(ui.progress.levels.infantry==3 and ui.progress.hq==2 and ui.progress.cleared==16)
	tap(ui,ui.AGAIN.get_center())
	assert(ui.screen=="deploy" and ui.wave==15)
	ui.seed_rng.seed=9881
	var won_again=false
	for repeat in 20:
		won_again=fight(ui)==0
		assert(not ui.progress.first_victory and ui.progress.coins==balance+(ui.Progress.repeat_win_reward(15) if won_again else 0))
		if won_again:
			break
		tap(ui,ui.AGAIN.get_center())
	assert(won_again)
	ui.free()
	ui=open_game()
	assert(ui.progress.cleared==16 and ui.progress.coins==balance+ui.Progress.repeat_win_reward(15) and ui.team.size()==4)
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	await process_frame
	print("PASS full persisted campaign: 16 actual victories, purchases, loss, repeat, 254 coins before replay, %d total battles"%attempts)
	quit()
