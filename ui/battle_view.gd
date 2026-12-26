extends Node2D
const Actor=preload("rifleman.gd")
const VehicleActor=preload("vehicle_actor.gd")
var actors=[]
var squads={}
var project:Callable
var fx=preload("effects.gd").new()
var cursor=0
var elapsed=0.0
var interval=0.05
var final=false
var language="ru"
var class_ordinals={}
var next_ordinals={}

func setup(sim,projection):
	project=projection
	interval=sim.rules.dt
	var parent=get_parent()
	if parent!=null and "locale" in parent:
		language=parent.locale.language
	ensure_actors(sim)
	add_child(fx)
	capture(sim)

# Disembarked groups can appear after initial setup. Fighter IDs are append-only.
func ensure_actors(sim):
	while actors.size()<sim.fighters.size():
		var f=sim.fighters[actors.size()]
		var actor=Actor.new() if f.class_id=="infantry" else VehicleActor.new()
		add_child(actor)
		actor.setup(f,project.call(f.x,f.y))
		actors.append(actor)

func capture(sim):
	if final:
		return
	ensure_actors(sim)
	elapsed=sim.accumulated
	final=not sim.result.is_empty()
	var fired={}
	for f in sim.fighters:
		var a=actors[f.id]
		a.intensity=fx.intensity
		if f.target>=0:
			var target=sim.fighters[f.target]
			a.face(Vector2(target.x-f.x,f.y-target.y))
		elif f.hp>0:
			a.face(project.call(f.x,f.y)-a.current)
	while cursor<sim.log_entries.size():
		var shot=sim.log_entries[cursor]
		cursor+=1
		fired[shot[1]]=true
		var actor=actors[shot[1]]
		actor.face(Vector2(shot[6]-shot[4],shot[5]-shot[7]))
		actor.select_clip()
		fx.shot(actor.muzzle(),project.call(shot[6],shot[7]),shot[3],cursor)
	squads.clear()
	for f in sim.fighters:
		var key=Vector2i(f.side,f.squad_id)
		if not squads.has(key):
			var class_key="%d:%s"%[f.side,f.class_id]
			if not class_ordinals.has(key):
				next_ordinals[class_key]=next_ordinals.get(class_key,0)+1
				class_ordinals[key]=next_ordinals[class_key]
			squads[key]={"side":f.side,"class_id":f.class_id,"ordinal":class_ordinals[key],"max":0.0,"hp":0.0,"count":0,"total":0}
		var g=squads[key]
		g.max+=f.body.hp
		g.hp+=f.hp
		g.total+=1
		g.count+=int(f.hp>0)
		actors[f.id].sample(f,project.call(f.x,f.y),fired.has(f.id),sim.result.get("winner_side"))
	queue_redraw()

func _process(delta):
	elapsed+=delta
	var alpha=clampf(elapsed/interval,0,1)
	for a in actors:
		a.render(alpha,delta)

func _draw():
	var rows=[0,0]
	var sizes=[0,0]
	for g in squads.values():
		sizes[g.side]+=1
	for g in squads.values():
		var side=g.side
		var box=group_box(side,rows[side],sizes[side])
		rows[side]+=1
		var color=Color("76d6ff") if side==0 else Color("ff9279")
		if not g.count:
			color=Color("8996aa")
		draw_rect(box,Color("081526"))
		draw_rect(box,Color("344f69"),false,2)
		var font=ThemeDB.fallback_font
		var compact=sizes[side]>7
		var title=squad_title(g.class_id,g.ordinal,language)
		var width=box.size.x-8
		var title_size=mini(27 if compact else 33,int(box.size.y*0.27))
		while title_size>12 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>width:
			title_size-=1
		draw_string(font,box.position+Vector2(4,minf(55,box.size.y*0.30)),title,HORIZONTAL_ALIGNMENT_CENTER,width,title_size,color)
		var count_text="%d/%d"%[g.count,g.total]
		draw_string(font,box.position+Vector2(4,box.size.y*0.46),count_text,HORIZONTAL_ALIGNMENT_CENTER,width,mini(22 if compact else 28,int(box.size.y*0.18)),color)
		var bar=Rect2(box.position+Vector2(9,box.size.y*0.50),Vector2(box.size.x-18,clampf(box.size.y*0.07,4,10)))
		draw_rect(bar,Color("314259"))
		bar.size.x*=g.hp/g.max
		draw_rect(bar,color)
		var value="%d/%d"%[ceili(g.hp),g.max]
		draw_string(font,box.position+Vector2(4,box.size.y*0.89),value if compact else value+" HP",HORIZONTAL_ALIGNMENT_CENTER,width,mini(19 if compact else 27,int(box.size.y*0.26)),Color.WHITE)

static func squad_title(key,ordinal,lang="ru"):
	var names={"infantry":"Infantry","tanks":"Tank","apc":"APC","artillery":"Artillery","helicopters":"Helicopter","aircraft":"Aircraft"} if lang=="en" else {"infantry":"Пехота","tanks":"Танк","apc":"БТР","artillery":"Артиллерия","helicopters":"Вертолёт","aircraft":"Самолёт"}
	return "%s (%d)"%[names.get(key,key.capitalize()),ordinal]

static func group_box(side,index,count):
	var cols=2 if count>7 else 1
	var step=minf(169,600.0/ceilf(float(count)/cols))
	return Rect2(8+(index%cols)*123,(1006 if side==0 else 294)+floori(float(index)/cols)*step,117 if cols==2 else 240,step-5)
