extends SceneTree
const App=preload("../Main.tscn")
func _initialize():
	run.call_deferred()

func run():
	var ui=App.instantiate()
	var path="user://army014-test.json"
	ui.progress.path=path
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string('{"schema":1,"coins":219,"cleared":2}')
	f.close()
	root.add_child(ui)
	ui.set_physics_process(false)
	ui.deploy(1)
	var enemy=ui.foes.duplicate(true)
	var migrated=JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(migrated.schema==3 and migrated.levels.infantry==2 and migrated.coins==219 and migrated.cleared==2)
	var wallet=219
	for level in [1,2]:
		assert(ui.set_level("infantry",level))
		assert(ui.team.all(func(s):return s.level==level))
		assert(ui.foes==enemy)
		var restored=ui.Progress.new()
		restored.path=path
		restored.restore(ui.r)
		assert(restored.levels.infantry==level and restored.coins==wallet and restored.cleared==2)
		assert(ui.Rail.state(ui,0)=="Unavailable")
		var old=ui.point(0.5,1.5)
		var new_pos=ui.point(3.5,3.5)
		ui.touch(0,true,old)
		ui.pressed-=200
		ui.touch(0,false,new_pos)
		assert(ui.at(Vector2i(3,3))>=0)
		ui.touch(0,true,new_pos)
		ui.pressed-=200
		ui.touch(0,false,Vector2(110,1190))
		assert(ui.team.size()==2 and ui.Rail.state(ui,0)=="Normal")
		for i in range(1,6):
			assert(ui.Rail.state(ui,i)=="Locked" and not ui.Rail.visible_class(ui,i))
			ui.touch(0,true,ui.slot(i).get_center())
			assert(ui.drag==0)
			ui.touch(0,false,new_pos)
			assert(ui.modal=="" and ui.drag==0)
			assert(ui.team.size()==2)
		ui.touch(0,true,ui.slot(0).get_center())
		assert(ui.drag==level and ui.Rail.state(ui,0)=="Pressed")
		ui.finger=old
		assert(ui.Rail.state(ui,0)=="Dragging")
		ui.touch(0,false,old)
		assert(ui.team.size()==3 and ui.Form.cost(ui.team,ui.r)==level*3)
		ui.click(Vector2(100,1550))
		assert(ui.team.all(func(s):return s.level==level))
		ui.seed_rng.seed=33
		ui.begin()
		assert(not ui.set_level("infantry",3-level))
		assert(ui.sim.fighters.size()==level*3+enemy.reduce(func(n,s): return n+ui.r.classes[s.class_id][str(s.level)].offsets.size(),0))
		var a=ui.view.actors[0]
		var bank=a.sprite_frames
		for clip in ["Idle_NE","Walk_NE","Aim_NE","Shoot_NE"]:
			assert(bank.get_frame_count(clip)==(8 if clip=="Walk_NE" else 4))
			assert(bank.get_animation_speed(clip)=={"Idle_NE":4,"Walk_NE":10,"Aim_NE":6,"Shoot_NE":16}[clip])
			assert(bank.get_animation_loop(clip)==(clip!="Shoot_NE"))
			for j in bank.get_frame_count(clip):
				assert(bank.get_frame_texture(clip,j).get_size()==Vector2(64,64))
		for sign_x in [-1,1]:
			a.face(Vector2(sign_x,-1))
			a.enter("Shoot")
			a.render(1,0)
			assert(a.flip_h==(sign_x<0))
			assert(a.offset==Vector2.ZERO and is_equal_approx(a.scale.x,0.644))
			assert(a.muzzle().is_equal_approx(a.position+Vector2(28*sign_x,-21)*0.644))
		while ui.screen=="battle":
			ui._physics_process(0.05)
			for actor in ui.view.actors:
				actor.render(1,0.05)
				if actor.side==0:
					assert(actor.recoil==0)
			assert(ui.view.fx.bursts.size()==ui.sim.log_entries.size())
		ui._physics_process(1)
		wallet+=ui.progress.reward
		ui.click(ui.AGAIN.get_center())
	assert(ui.foes==enemy)
	for vertical in [false,true]:
		var rects=ui.Formation.layout(6,vertical)
		assert(rects[2].position.y>rects[0].position.y if vertical else rects[2].position.y==rects[0].position.y)
		assert(is_equal_approx(rects[0].size.x,55.3))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS schema migration; level persistence 1/2, move, limit, locked classes cannot deploy, independent waves; frames, pivot, muzzle, recoil, FX counts and layouts")
	quit()
