extends SceneTree
var ui
func _initialize():
	run.call_deferred()

func send(p,down):
	var e=InputEventScreenTouch.new()
	e.index=0
	e.pressed=down
	e.position=ui.to_global(p)
	root.push_input(e,true)

func tap(p):
	send(p,true)
	send(p,false)

func run():
	ui=load("res://Main.tscn").instantiate()
	ui.progress.path="user://ui12-test.json"
	ui.progress.sandbox=true
	root.add_child(ui)
	assert(ui.set_level("infantry",2))
	await process_frame
	var viewport=Rect2(0,0,540,1200)
	var display=Vector2(1080,2400)
	var physical_safe=Rect2(0,96,1080,2208)
	assert(ui.safe_box(viewport,display,physical_safe)==Rect2(0,48,540,1104))
	assert(ui.safe_box(viewport,Vector2.ZERO,physical_safe)==viewport)
	assert(ui.safe_box(viewport,display,Rect2(-10,-10,1100,2420))==viewport)
	assert(ui.safe_box(viewport,display,Rect2(2000,2000,50,50))==viewport)
	var boxes=[Rect2(0,0,720,1280),Rect2(0,0,1080,2160),Rect2(0,0,1080,2340),Rect2(0,0,1080,2400),Rect2(40,112,1000,2190),Rect2(0,0,1536,2048),ui.safe_box(viewport,display,physical_safe)]
	for box in boxes:
		ui.fit_box(box)
		assert(box.grow(1).encloses(Rect2(ui.position,Vector2(1080,1920)*ui.scale)))
		for key in ui.Map.AREAS:
			for zone in ui.Map.AREAS[key]:
				var p=zone.get_center()
				send(p,true)
				assert(ui.focus_key==key)
				send(p,false)
				assert(ui.modal==key)
				await process_frame
				tap(ui.nav_point("Frontline"))
				assert(ui.modal==key and ui.screen=="base")
				tap(ui.Info.CLOSE.get_center())
				assert(ui.modal=="")
		for screen in ["base"]:
			assert(ui.screen==screen)
			for tab in ui.Nav.TABS:
				tap(ui.nav_point(tab))
				assert(absf(ui.to_global(ui.nav_rect().end).y-box.end.y)<1.1 if box.size.y/box.size.x>=1920.0/1080 else true)
				tap(ui.nav_point("Base"))
			tap(ui.nav_point("Development"))
			assert(ui.screen=="development")
			tap(ui.nav_point("Base"))
			assert(ui.screen=="base")
			assert("World" not in ui.Nav.TABS and ui.Nav.badge(ui,"Frontline")=="")
			tap(ui.nav_point("Frontline"))
			assert(ui.screen=="deploy")
		var p=ui.point(0.5,1.5)
		tap(p)
		assert(ui.modal=="unit_inspection" and ui.inspected.side==0 and ui.inspected.level==2)
		assert(ui.inspected.count==2 and ui.inspected.hp==100 and ui.inspected.total_hp==200)
		tap(ui.nav_point("Development"))
		assert(ui.modal=="unit_inspection" and ui.screen=="deploy")
		tap(ui.Inspection.CLOSE.get_center())
		var enemy=ui.foes[0]
		var enemy_point=ui.point(enemy.col+0.5,enemy.row+0.5)
		send(enemy_point,true)
		ui.pressed-=210
		send(enemy_point,false)
		assert(ui.modal=="")
		send(p,true)
		ui.pointer_moved=true
		send(p,false)
		assert(ui.modal=="")
		tap(enemy_point)
		assert(ui.modal=="unit_inspection" and ui.inspected.side==1)
		assert(ui.inspected.hp==enemy.upgrades.body.hp)
		tap(ui.Inspection.CLOSE.get_center())
		send(p,true)
		ui.pressed-=210
		send(ui.REMOVE_ZONE.get_center(),false)
		assert(ui.team.size()==2)
		send(ui.slot(0).get_center(),true)
		send(p,false)
		assert(ui.team.size()==3 and ui.progress.levels.infantry==2)
		assert(ui.FIGHT.end.y<ui.nav_rect().position.y)
		assert(ui.SETUP_GRID.y+8*ui.SETUP_CELL<ui.FIGHT.position.y)
		assert(ui.REMOVE_ZONE.end.y<ui.FIGHT.position.y and ui.slot(0).end.y<ui.FIGHT.position.y)
		assert(box.grow(1).encloses(Rect2(ui.to_global(ui.nav_rect().position),ui.nav_rect().size*ui.scale)))
		assert(ui.nav_rect().end.y>=1920 and absf(ui.to_global(ui.nav_rect().end).y-box.end.y)<1.1 if box.size.y/box.size.x>=1920.0/1080 else ui.setup_growth==0)
		assert(ui.SETUP_CELL==160 if box.size.y/box.size.x>=2.2 else ui.SETUP_CELL>=152)
		assert(ui.SETUP_GRID.x>=ui.REMOVE_ZONE.end.x and ui.SETUP_GRID.x+ui.Form.COLS*ui.SETUP_CELL<=1080)
		for x in ui.Form.COLS:
			for y in 8:
				assert(ui.cell(ui.point(x+0.5,y+0.5))==Vector2i(x,y))
		tap(ui.nav_point("Development"))
		assert(ui.screen=="development")
		tap(ui.nav_point("Frontline"))
		assert(ui.screen=="deploy")
		await process_frame
		tap(ui.BACK.get_center())
		assert(ui.screen=="base")
	for n in [1,2,3,4,6,9,12]:
		var poses=ui.Formation.layout(n)
		for r in poses:
			assert(Rect2(-83,-83,166,166).encloses(r))
	assert(ui.Formation.layout(1)[0].get_center()==Vector2.ZERO)
	assert(ui.Formation.layout(1)[0].size==ui.Formation.layout(2)[1].size)
	print("PASS viewport touch injection: 7 layouts and safe-area conversion, all base regions, modal isolation, tabs, removal and placement, preview layout")
	quit()
