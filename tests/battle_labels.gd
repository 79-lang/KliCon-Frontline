extends SceneTree
const App=preload("../Main.tscn")
const View=preload("../ui/battle_view.gd")
const Vehicle=preload("../ui/vehicle_actor.gd")
const Fighter=preload("../combat/fighter.gd")
const PATH="user://v05-battle-labels-test.json"

class PixelProbe extends RefCounted:
	var points=[]
	var origin=Vector2.ZERO
	var angle=0.0
	func draw_set_transform(p:Vector2,rot:float=0.0,_s:Vector2=Vector2.ONE):
		origin=p
		angle=rot
	func draw_rect(rect:Rect2,_color:Color,_filled:bool=true,_width:float=-1.0,_aa:bool=false):
		points.append(origin+rect.get_center().rotated(angle))

func _initialize():
	run.call_deferred()

func run():
	for lang in ["ru","en"]:
		var ui=App.instantiate()
		ui.progress.path=PATH
		root.add_child(ui)
		ui.set_physics_process(false)
		ui.locale.language=lang
		ui.deploy(0)
		ui.begin()
		assert(ui.screen=="battle")
		assert(ui.view.language==lang)
		var ordinals={}
		for g in ui.view.squads.values():
			var key="%d:%s"%[g.side,g.class_id]
			ordinals[key]=ordinals.get(key,0)+1
			assert(g.ordinal==ordinals[key])
			assert(View.squad_title(g.class_id,g.ordinal,lang)==("%s (%d)"%["Infantry" if lang=="en" else "Пехота",g.ordinal]))
		var n=ui.sim.fighters.size()
		var original=ui.sim.fighters[0]
		# Simulate append-only disembarkation without changing combat rules.
		var tank=Fighter.new(n,{"side":0,"class_id":"tanks","level":1,"col":0,"row":0,"squad_id":999},0,original.body,original.gun)
		var passenger=Fighter.new(n+1,{"side":0,"class_id":"infantry","level":1,"col":0,"row":0,"squad_id":1000},0,original.body,original.gun)
		ui.sim.fighters.append(tank)
		ui.sim.fighters.append(passenger)
		ui.view.capture(ui.sim)
		assert(ui.view.actors.size()==n+2)
		assert(ui.view.actors[n] is Vehicle and ui.view.actors[n+1] is View.Actor)
		assert(ui.view.squads[Vector2i(0,999)].ordinal==1)
		assert(ui.view.squads[Vector2i(0,1000)].ordinal==ordinals["0:infantry"]+1)
		ui.view.capture(ui.sim)
		assert(ui.view.squads[Vector2i(0,1000)].ordinal==ordinals["0:infantry"]+1)
		ui.free()
	assert(View.squad_title("tanks",2,"ru")=="Танк (2)")
	assert(View.squad_title("apc",1,"en")=="APC (1)")
	# Compare real drawing inputs: enemy silhouette rotates by PI around cell centre.
	for cls in ["tanks","apc"]:
		var ally=PixelProbe.new()
		var foe=PixelProbe.new()
		var center=Vector2(345,678)
		Vehicle.draw_unit(ally,center,cls,0,1.0)
		Vehicle.draw_unit(foe,center,cls,1,1.0)
		assert(ally.points.size()==foe.points.size())
		for i in ally.points.size():
			assert((ally.points[i]+foe.points[i]).is_equal_approx(center*2))
		assert(foe.origin==Vector2.ZERO and foe.angle==0.0)
	print("PASS localized per-class squad ordinals, wave entry point and mirrored vehicle preview geometry")
	quit()
