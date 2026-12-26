extends SceneTree
const Sim=preload("../combat/simulation.gd")
const Form=preload("../combat/formation.gd")
const AI=preload("../combat/tactics.gd")
var r=preload("../data/rules.json").data
var count=0
func _initialize():
	run.call_deferred()

func duel(row,random_fn,mode="Defense",level=1):
	var sim=Sim.new()
	var teams=[Form.line([level],0),Form.line([1],1)]
	teams[1][0].row=row
	if row==4:
		teams[0][0].row=2
	assert(sim.setup({"mode":mode,"teams":teams,"seed":78,"player_side":0},r,random_fn))
	return sim

func run():
	var gun=r.weapons.rifle
	assert(AI.damage(gun,0,0.75,0.5)==0)
	assert(AI.damage(gun,0,0.5,0.5)==16)
	assert(AI.damage(gun,100,0.5,0.5)==8)
	var hit=func():return 0.5
	var miss=func():return 0.75
	var s=duel(6,hit)
	s.ended.connect(func(_r):count+=1)
	for i in 160:
		s.step()
	assert(count==1 and s.tick==150 and s.result.reason=="mutual_elimination" and s.log_entries[0][0]==30)
	s=duel(4,hit)
	s.step()
	assert(s.spent==[1,1] and s.fighters[0].hp==84)
	for fps in [30,60]:
		s=duel(4,miss)
		for i in 60*fps:
			s.update(1.0/fps)
		assert(s.result.reason=="timeout" and s.tick==1200 and s.spent==[60,60])
	var logs=[]
	for mode in ["Defense","Attack","Defense"]:
		s=duel(6,Callable(),mode)
		while s.result.is_empty():
			s.step()
		logs.append(s.log_entries)
	assert(logs[0]==logs[1] and logs[1]==logs[2])
	s=duel(4,hit,"Defense",2)
	s.fighters[0].hp=10
	s.fighters[2].y-=0.1
	s.step()
	assert(s.fighters[0].hp==0 and s.fighters[1].hp==100)
	for i in 20:
		s.step()
	assert(s.fighters[0].hp==0 and s.spent[0]==3)
	var line=Form.line([2,2,2],0)
	assert(not Form.valid([],0,r) and not Form.valid(line+line,0,r))
	assert(not Form.valid([line[0],line[0]],0,r))
	assert(not Form.player(line,0,r,2,{"infantry":2}))
	assert(Form.player(line,0,r,3,{"infantry":2}))
	# The rightmost cell and the next row's first cell must never alias.
	var edge=[line[0].duplicate(true),line[1].duplicate(true)]
	edge[0].col=4
	edge[0].row=0
	edge[0].squad_id=Form.cell_id(4,0)
	edge[1].col=0
	edge[1].row=1
	edge[1].squad_id=Form.cell_id(0,1)
	assert(Form.valid(edge,0,r))
	edge[0].col=5
	assert(not Form.valid(edge,0,r))
	line[0].level=7
	assert(not Form.valid(line,0,r))
	var ui=load("res://Main.tscn").instantiate()
	ui.progress.path="user://test-only.json"
	var old=FileAccess.open(ui.progress.path,FileAccess.WRITE)
	old.store_string(JSON.stringify({"schema":1,"coins":137,"cleared":2}))
	old.close()
	root.add_child(ui)
	assert(ui.progress.coins==137 and ui.progress.cleared==2)
	ui.click(Vector2(324,1820))
	assert(ui.screen=="development")
	ui.click(Vector2(540,1820))
	assert(ui.screen=="base")
	ui.click(Vector2(972,1820))
	assert(ui.modal=="World" and ui.screen=="base")
	ui.click(ui.Info.CLOSE.get_center())
	ui.progress.cleared=0
	ui.click(ui.FRONT.get_center())
	assert(ui.screen=="deploy")
	var p=ui.point(0.5,1.5)
	ui.touch(0,true,p)
	ui.touch(0,false,p)
	assert(ui.team.size()==3 and ui.modal=="unit_inspection")
	ui.click(ui.Inspection.CLOSE.get_center())
	ui.touch(0,true,p)
	ui.pressed-=200
	ui.touch(0,false,ui.REMOVE_ZONE.get_center())
	assert(ui.team.size()==2)
	ui.touch(0,true,ui.slot(0).get_center())
	ui.touch(0,false,p)
	assert(Form.cost(ui.team,r)==6)
	ui.touch(0,true,ui.slot(0).get_center())
	ui.touch(0,false,ui.point(3.5,1.5))
	assert(ui.team.size()==3)
	var before_reset_area=ui.team.duplicate(true)
	ui.click(Vector2(100,1550))
	assert(ui.team==before_reset_area)
	ui.seed_rng.seed=16
	for w in 3:
		assert(ui.wave==w)
		await process_frame
		await process_frame
		ui.click(ui.FIGHT.get_center())
		await process_frame
		ui.sim.update(61)
		ui._physics_process(1.0)
		assert(ui.screen=="result")
		await process_frame
		await process_frame
		ui.click(ui.AGAIN.get_center())
		assert(ui.screen=="deploy" and ui.wave==w)
		ui.begin()
		ui.sim.update(61)
		ui._physics_process(1.0)
		if w<2:
			ui.click(ui.NEXT.get_center())
	ui.click(ui.HOME.get_center())
	assert(ui.screen=="base")
	var saved=ui.Progress.new()
	saved.path=ui.progress.path
	saved.restore(r)
	var earned=0
	for w in saved.cleared:
		earned+=11+w
	assert(saved.cleared>=2 and saved.coins==137+earned)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saved.path))
	print("PASS combat, validation, drag, replay, save")
	quit()
