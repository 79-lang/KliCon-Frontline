extends SceneTree
const App=preload("../Main.tscn")
const Sim=preload("../combat/simulation.gd")
const Form=preload("../combat/formation.gd")
func _initialize():
	run.call_deferred()

func run():
	var ui=App.instantiate()
	ui.progress.sandbox=true
	root.add_child(ui)
	ui.set_physics_process(false)
	assert(ui.r.waves.size()==32)
	assert(ui.progress.coins==10 and ui.progress.cleared==0)
	for i in 16:
		ui.deploy(i)
		var start_coins=ui.progress.coins
		var wins=0
		var draws=0
		for seed in 80:
			var sim=Sim.new()
			var cfg={"mode":"Defense","player_side":0,"teams":[ui.team,ui.foes],"capacity":ui.capacity(),"levels":ui.progress.levels,"seed":20009+seed}
			assert(sim.setup(cfg,ui.r))
			sim.update(61)
			assert(not sim.result.is_empty())
			if sim.result.winner_side==0:
				wins+=1
			elif sim.result.winner_side==null:
				draws+=1
		print("CAMPAIGN wave %02d: %d wins, %d draws / 80, HQ %d, infantry %d, coins %d"%[i+1,wins,draws,ui.progress.hq,ui.progress.levels.infantry,start_coins])
		assert(wins>=40 and (i!=0 or wins>=64))
		# Exercise progression independently of the random outcome.
		assert(ui.progress.accept({"winner_side":0},i,0,ui.r))
		if i==0 or i==3:
			ui.screen="upgrades"
			var previous=ui.team.duplicate(true)
			assert(ui.Service.purchase(ui,"infantry"))
			for j in previous.size():
				assert(ui.team[j].col==previous[j].col and ui.team[j].row==previous[j].row)
			assert(ui.progress.levels.infantry==(2 if i==0 else 3))
		if i==4:
			assert(ui.progress.levels.tanks==0 and ui.progress.rank()=="corporal")
			ui.screen="upgrades"
			assert(ui.Service.purchase(ui,"tanks"))
			assert(ui.progress.levels.tanks==1)
		if i==7:
			assert(ui.progress.levels.apc==0 and ui.progress.rank()=="sergeant")
			ui.screen="development"
			assert(ui.Service.purchase_hq(ui))
			assert(ui.capacity()==4 and ui.team.size()==3)
			ui.deploy(i)
			ui.touch(0,true,ui.slot(0).get_center())
			ui.touch(0,false,ui.point(3.5,1.5))
			assert(ui.team.size()==4)
		if i==9:
			ui.screen="upgrades"
			assert(ui.Service.purchase(ui,"apc"))
		if i==11:
			assert(ui.progress.coins==132 and ui.progress.cleared==12)
			assert(ui.progress.levels.tanks==1 and ui.progress.levels.apc==1)
			ui.deploy(12)
			for j in [0,3]:
				ui.touch(0,true,ui.point(j+0.5,1.5))
				ui.pressed-=200
				ui.touch(0,false,ui.REMOVE_ZONE.get_center())
			for pair in [[1,0],[2,3]]:
				ui.touch(0,true,ui.slot(pair[0]).get_center())
				ui.touch(0,false,ui.point(pair[1]+0.5,1.5))
			assert(ui.team.size()==4 and ui.team[ui.at(Vector2i(0,1))].class_id=="tanks" and ui.team[ui.at(Vector2i(3,1))].class_id=="apc")
	assert(ui.progress.coins==254 and ui.progress.cleared==16)
	# Level selector is hidden until first clear; locked slots cannot be selected.
	ui.progress.cleared=0
	ui.deploy(0)
	ui.click(ui.Waves.OPEN.get_center())
	assert(ui.modal=="" and ui.wave==0)
	ui.progress.cleared=1
	ui.click(ui.Waves.OPEN.get_center())
	assert(ui.modal=="wave_picker")
	ui.click(ui.Waves.box(2).get_center())
	assert(ui.modal=="wave_picker" and ui.wave==0)
	ui.click(ui.Waves.box(1).get_center())
	assert(ui.modal=="" and ui.wave==1)
	ui.progress.cleared=12
	ui.deploy(11)
	ui.click(ui.Waves.OPEN.get_center())
	ui.click(ui.Waves.box(13).get_center())
	assert(ui.modal=="wave_picker" and ui.wave==11)
	ui.click(ui.Waves.box(12).get_center())
	assert(ui.modal=="" and ui.wave==12)
	ui.progress.cleared=16
	ui.deploy(15)
	for previous in range(14,-1,-1):
		ui.click(ui.Waves.OPEN.get_center())
		ui.click(ui.Waves.box(previous).get_center())
		assert(ui.wave==previous and ui.modal=="")
	for following in range(1,16):
		ui.click(ui.Waves.OPEN.get_center())
		ui.click(ui.Waves.box(following).get_center())
		assert(ui.wave==following and ui.modal=="")
	ui.click(ui.Waves.OPEN.get_center())
	ui.click(ui.Waves.box(49).get_center())
	assert(ui.modal=="wave_picker" and ui.wave==15)
	ui.click(ui.Waves.NEXT.get_center())
	assert(ui.wave_page==1)
	ui.click(ui.Waves.box(0).get_center())
	assert(ui.modal=="wave_picker" and ui.wave==15)
	ui.click(ui.Waves.PREV.get_center())
	assert(ui.wave_page==0)
	ui.click(ui.Waves.CLOSE.get_center())
	assert(ui.can_next()) # old ending now opens wave 17
	ui.progress.cleared=24
	ui.deploy(23)
	assert(ui.can_next())
	ui.progress.cleared=32
	ui.deploy(31)
	assert(not ui.can_next())
	ui.sim=Sim.new()
	ui.sim.result={"winner_side":0}
	assert(ui.campaign_complete())
	ui.sim.result={"winner_side":1}
	assert(not ui.campaign_complete())
	await process_frame
	ui.free()
	print("PASS campaign progression, 1280 independently seeded battles, infantry III, HQ II, paginated wave selector and locked navigation")
	quit()
