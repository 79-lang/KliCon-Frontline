extends SceneTree
const App=preload("../Main.tscn")
const PATH="user://v06-economy-recovery-test.json"
func _initialize():
	run.call_deferred()
func open_game():
	var ui=App.instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.onboarding.auto_enabled=false
	return ui
func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var f=FileAccess.open(PATH,FileAccess.WRITE)
	# A legacy spending trap: reached wave 9 without upgrading HQ, with almost no coins.
	f.store_string(JSON.stringify({"schema":3,"hq":1,"cleared":8,"coins":3,"medical":1,"levels":{"infantry":3,"tanks":1,"apc":2},"deployment":[{"class_id":"infantry","col":0,"row":1},{"class_id":"infantry","col":1,"row":1},{"class_id":"apc","col":2,"row":1}]}))
	f.close()
	var ui=open_game()
	var p=ui.progress
	assert(p.cleared==8 and p.coins==3 and p.experience()==1200 and p.rank()=="sergeant" and p.hq==1 and p.medical==1 and p.levels.apc==2)
	assert(ui.Service.hq_quote(p).level==2 and not ui.Service.hq_quote(p).affordable)
	assert(not ui.Service.purchase_hq(ui))
	var xp=p.experience()
	var replay_wins=0
	while p.coins<49:
		var previous=p.coins
		ui.deploy(0)
		ui.seed_rng.seed=900+replay_wins
		ui.begin()
		ui.sim.update(61)
		assert(ui.sim.result.winner_side==0 and ui.screen=="result")
		assert(p.coins==previous+6 and not p.first_victory and p.reward==6 and p.experience()==xp and p.cleared==8)
		replay_wins+=1
	assert(replay_wins==8 and p.coins==51 and ui.Service.hq_quote(p).affordable)
	ui.screen="base"
	ui.modal=""
	assert(ui.Service.purchase_hq(ui) and ui.capacity()==4 and p.coins==2)
	ui.free()
	ui=open_game()
	p=ui.progress
	assert(p.coins==2 and p.hq==2 and p.experience()==xp and p.levels.apc==2 and p.medical==1)
	p.cleared=10
	p.hq=1
	p.coins=100
	assert(ui.Service.medical_quote(p).is_empty())
	p.hq=2
	assert(ui.Service.medical_quote(p).level==2)
	# Earlier ranks cannot buy HQ or locked units, even if wealthy.
	p.cleared=4
	p.hq=1
	p.levels.tanks=0
	assert(ui.Service.hq_quote(p).is_empty() and ui.Service.quote(p,ui.r,"tanks").is_empty())
	p.cleared=5
	assert(p.rank()=="corporal" and not ui.Service.hq_quote(p).is_empty() and not ui.Service.quote(p,ui.r,"tanks").is_empty())
	p.cleared=7
	p.levels.apc=0
	assert(ui.Service.quote(p,ui.r,"apc").is_empty())
	p.cleared=8
	assert(not ui.Service.quote(p,ui.r,"apc").is_empty())
	# Failed write on replay and loss never grants currency or XP.
	var wallet=p.coins
	p.writable=false
	assert(not p.accept({"winner_side":0},0,0,ui.r) and p.coins==wallet and p.reward==0 and not p.first_victory)
	assert(p.accept({"winner_side":1},0,0,ui.r) and p.coins==wallet and p.experience()==1200 and p.reward==0)
	assert(not p.accept({"winner_side":0},20,0,ui.r))
	for i in 20:
		assert(ui.Progress.repeat_win_reward(i)>0 and ui.Progress.first_win_reward(ui.r,i)>ui.Progress.repeat_win_reward(i))
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("PASS old wave-9 spending trap recovered with 8 actual replay wins, HQ purchase, persisted wallet and XP, rank gates, rollback")
	quit()
