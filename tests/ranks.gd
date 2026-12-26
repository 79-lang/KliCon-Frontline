extends SceneTree
const App=preload("../Main.tscn")
const PATH="user://v04-rank-test.json"

func _initialize():
	run.call_deferred()

func open_game():
	var ui=App.instantiate()
	ui.progress.path=PATH
	root.add_child(ui)
	ui.set_physics_process(false)
	return ui

func run():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+".tmp"))
	var ui=open_game()
	var p=ui.progress
	assert(p.experience()==0 and p.rank()=="recruit" and p.next_rank_xp()==750)
	assert(p.rank_name()=="Новобранец" and p.rank_name("en")=="Recruit")
	var before=p.coins
	ui.screen="upgrades"
	assert(not ui.Service.purchase(ui,"tanks"))
	assert(not ui.Service.purchase(ui,"apc"))
	assert(p.coins==before)
	assert(p.accept({"winner_side":1},0,0,ui.r))
	assert(p.experience()==0)
	assert(not p.accept({"winner_side":0},5,0,ui.r))
	assert(p.experience()==0)
	for i in 5:
		assert(p.accept({"winner_side":0},i,0,ui.r))
		assert(p.experience()==(i+1)*150)
	assert(p.rank()=="corporal" and p.next_rank_xp()==1200)
	assert(p.accept({"winner_side":0},4,0,ui.r))
	assert(p.experience()==750 and p.reward==7 and not p.first_victory)
	assert(p.levels.tanks==0 and p.levels.apc==0)
	assert(not ui.Service.quote(p,ui.r,"tanks").is_empty())
	assert(ui.Service.quote(p,ui.r,"apc").is_empty())
	assert(not ui.Rail.visible_class(ui,1))
	var offer=ui.Service.quote(p,ui.r,"tanks")
	assert(offer.level==1 and offer.rank_wave==5 and offer.eligible)
	var wallet=p.coins
	p.coins=offer.cost-1
	assert(not ui.Service.purchase(ui,"tanks") and p.levels.tanks==0)
	p.coins=wallet
	var old_path=p.path
	p.path=PATH+"/child"
	assert(not ui.Service.purchase(ui,"tanks") and p.coins==wallet and p.levels.tanks==0)
	p.path=old_path
	assert(ui.Service.purchase(ui,"tanks"))
	assert(p.levels.tanks==1 and p.coins==wallet-offer.cost and ui.Rail.visible_class(ui,1))
	for i in range(5,8):
		assert(p.accept({"winner_side":0},i,0,ui.r))
	assert(p.rank()=="sergeant" and p.experience()==1200 and p.next_rank_xp()==1800)
	assert(p.levels.apc==0)
	assert(ui.Service.purchase(ui,"apc"))
	assert(p.levels.apc==1)
	var expected=p.coins
	ui.free()
	ui=open_game()
	p=ui.progress
	assert(p.levels.tanks==1 and p.levels.apc==1 and p.experience()==1200 and p.coins==expected)
	# Existing level-II/current level-I vehicles and their deployment persist in
	# old profiles despite the new eligibility gate. No new vehicle is granted.
	ui.free()
	var f=FileAccess.open(PATH,FileAccess.WRITE)
	assert(f!=null)
	f.store_string(JSON.stringify({"schema":3,"hq":2,"cleared":6,"coins":42,"levels":{"infantry":3,"tanks":2,"apc":1},"deployment":[{"class_id":"tanks","col":4,"row":1},{"class_id":"apc","col":2,"row":1}]}))
	f.close()
	ui=open_game()
	p=ui.progress
	assert(p.experience()==900 and p.rank()=="corporal")
	assert(p.levels.tanks==2 and p.levels.apc==1 and p.coins==42 and ui.team.size()==2)
	assert(ui.Rail.visible_class(ui,1) and ui.Rail.visible_class(ui,2))
	var raw=JSON.stringify(ui.SaveTransfer.payload(ui))
	assert(not ui.SaveTransfer.decode(ui,raw).is_empty())
	assert(ui.team[0].col==4)
	ui.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+".tmp"))
	await process_frame
	print("PASS XP/ranks: first wins only, no automatic ownership, purchase gates and rollback, legacy vehicle ownership and transfer")
	quit()
