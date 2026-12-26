extends AnimatedSprite2D
const Catalog=preload("art_catalog.gd")
static var BANKS=Catalog.banks()
const CFG=preload("../data/presentation.json")
const BASE=preload("formation_view.gd")
var previous:Vector2
var current:Vector2
var state="Idle"
var age=0.0
var moving=false
var last_hp=0.0
var side=0
var heading="NE"
var facing=Vector2.RIGHT
var aim=false
var hurt=0.0
var recoil=0.0
var intensity=1.0
var anchor=Vector2.ZERO
var role=""
const Roles=preload("infantry_roles.gd")

func setup(f,p):
	side=f.side
	role=f.body.get("role","") if "body" in f else ""
	sprite_frames=BANKS[side]
	previous=p
	current=p
	position=p
	last_hp=f.hp
	face(Vector2(-1,1) if side else Vector2(1,-1))
	select_clip()

func face(d):
	if d.length_squared()<0.000001:
		return
	facing=d.normalized()
	var idx=posmod(roundi(d.angle()/(PI/4)),8)
	heading=["E","SE","S","SW","W","NW","N","NE"][idx]

func valid_clip(key):
	return sprite_frames.has_animation(key) and sprite_frames.get_frame_count(key)>0

func select_clip():
	var key=state+"_"+heading
	var mirror={"W":"E","NW":"NE","SW":"SE"}.get(heading,"")
	flip_h=false
	if not valid_clip(key):
		if mirror!="" and valid_clip(state+"_"+mirror):
			key=state+"_"+mirror
			flip_h=true
		else:
			key=state if valid_clip(state) else "Idle"
			flip_h=facing.x< -0.001 or (absf(facing.x)<=0.001 and side==1)
	if not valid_clip(key):
		key="Idle"
	var pivot=CFG.data.anchors.get(Catalog.TEAMS[side]+"."+key,CFG.data.anchors.get(key,CFG.data.pivot))
	anchor=Vector2(32-pivot[0],32-pivot[1])
	if flip_h:
		anchor.x=-anchor.x
	if animation!=key or not is_playing():
		play(key)

func enter(next):
	if state==next and next not in ["Shoot","Hit"]:
		return
	state=next
	age=0
	stop()
	select_clip()

func sample(f,p,fired,winner):
	previous=current
	current=p
	moving=not previous.is_equal_approx(current)
	aim=f.target>=0
	var events=["Idle"]
	if moving: events.append("Walk")
	if aim: events.append("Aim")
	if fired:
		recoil=0.0
		events.append("Shoot")
	if f.hp<last_hp:
		hurt=0.125
		events.append("Hit")
	if winner==side: events.append("Victory")
	if f.hp<=0: events.append("Death")
	var next="Idle"
	for event in events:
		if CFG.data.priority[event]>CFG.data.priority[next]:
			next=event
	if state in ["Shoot","Hit","Reload"] and is_playing() and CFG.data.priority[state]>CFG.data.priority[next]:
		next=state
	if next!=state or (fired and next=="Shoot") or (next=="Hit" and f.hp<last_hp):
		enter(next)
	elif state in ["Walk","Idle","Aim"]:
		select_clip()
	last_hp=f.hp
	queue_redraw()

func _draw():
	if last_hp>0:
		Roles.marker(self,Vector2(0,-16),role,1.4)

func muzzle():
	var angle={"NW":"NE","SW":"SE","W":"E"}.get(heading,heading)
	var key="Shoot_"+angle
	var custom=CFG.data.muzzles.get(Catalog.TEAMS[side]+"."+key)
	if custom!=null and valid_clip(key):
		return current+Vector2((custom[0]-32)*(-1 if heading!=angle else 1),custom[1]-32)*BASE.factor()
	if side==0:
		var origin=preload("res://art/living/rifle/animations.json").data.muzzles.Shoot_NE
		var reversed=heading=="NW" or (heading!="NE" and facing.x< -0.001)
		var pos=current+Vector2((origin[0]-32)*(-1 if reversed else 1),origin[1]-32)*BASE.factor()
		return pos
	var origin_red=preload("res://art/living/red_se/animations.json").data.muzzles.Shoot_SE
	var sign_red=-1 if flip_h else 1
	return current+Vector2((origin_red[0]-32)*sign_red,origin_red[1]-32)*BASE.factor()

func render(alpha,delta):
	age+=delta
	position=previous.lerp(current,alpha)
	if state in ["Shoot","Hit","Reload"] and (not is_playing() or animation=="Idle" or age>=0.85):
		enter("Aim" if aim else ("Walk" if moving else "Idle"))
	scale=Vector2.ONE*BASE.factor()
	offset=anchor
	rotation=0
	modulate=Color.WHITE
	if sprite_frames.get_frame_count(animation)==1:
		match state:
			"Walk": offset.y-=3*absf(sin(age*13))
			"Death":
				rotation=minf(1.45,age*6)
				modulate.a=clampf(1-age*2,0,1)
			"Victory": offset.y-=5*absf(sin(age*9))
	elif state=="Death" and not is_playing():
		visible=false
	offset.y+=26
	position-=facing*3.0*(recoil/0.105)*intensity
	if hurt>0:
		modulate=modulate.lerp(Color(1.65,0.5,0.4,modulate.a),intensity*hurt/0.125)
	hurt=maxf(0,hurt-delta)
	recoil=maxf(0,recoil-delta)
