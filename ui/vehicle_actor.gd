extends Node2D
# Original symbolic prototype visuals, not real vehicle models.
var previous:Vector2
var current:Vector2
var class_id="tanks"
var level=1
var side=0
var state="Idle"
var facing=Vector2.RIGHT
var intensity=1.0
var last_hp=0.0
var flash=0.0
var age=0.0

# Block silhouettes use a small shared grid rather than a realistic vehicle image.
# Sprite-like hard edges intentionally match the infantry's nearest-filtered art.
static func pixel(c,p,k,box,tint):
	c.draw_rect(Rect2(p+box.position*k,box.size*k),tint)

static func draw_unit(c,pos,key,team,size,unit_level=1,face_team=true):
	# Preview points toward the opposing half; actual battle has its own rotation.
	if team==1 and face_team:
		c.draw_set_transform(pos,PI)
		pos=Vector2.ZERO
	var hi=Color("85d8fc") if team==0 else Color("ffb09a")
	var mid=Color("4387b5") if team==0 else Color("c46a58")
	var low=Color("244864") if team==0 else Color("703c39")
	var dark=Color("101d2c")
	var edge=Color("304356")
	var gleam=Color("bbd3da")
	var k=3.6*size
	# Shared ground shadow, contained inside the deployment cell.
	pixel(c,pos,k,Rect2(-10,-6,20,14),Color(0.02,0.04,0.07,0.50))
	if key=="tanks":
		# Broad, short silhouette with dark modular side blocks.
		for sx in [-1,1]:
			var x=-11 if sx<0 else 7
			pixel(c,pos,k,Rect2(x,-6,4,12),dark)
			pixel(c,pos,k,Rect2(x+1,-7,2,14),edge)
			for y in [-5,-2,1,4]:
				pixel(c,pos,k,Rect2(x,y,4,1),Color("47586a"))
		# Offset layers and two cut corners imply a bevel.
		pixel(c,pos,k,Rect2(-7,-7,14,14),dark)
		pixel(c,pos,k,Rect2(-6,-6,12,12),low)
		pixel(c,pos,k,Rect2(-5,-7,10,12),mid)
		pixel(c,pos,k,Rect2(-5,-6,10,1),hi)
		pixel(c,pos,k,Rect2(-6,4,12,1),edge)
		# Raised central badge / turret silhouette.
		pixel(c,pos,k,Rect2(-5,-3,10,8),dark)
		pixel(c,pos,k,Rect2(-4,-4,8,7),low)
		pixel(c,pos,k,Rect2(-3,-4,6,6),mid)
		pixel(c,pos,k,Rect2(-3,-4,6,1),hi)
		pixel(c,pos,k,Rect2(-1,-8,2,5),dark)
		pixel(c,pos,k,Rect2(-1,-8,1,4),hi)
		pixel(c,pos,k,Rect2(2,0,2,2),edge)
		pixel(c,pos,k,Rect2(2,0,1,1),gleam)
		pixel(c,pos,k,Rect2(-6,5,3,1),hi)
		pixel(c,pos,k,Rect2(3,5,3,1),hi)
	elif key=="artillery":
		# Distinct stylized long silhouette and hexagonal game badge.
		pixel(c,pos,k,Rect2(-9,-3,18,9),dark)
		pixel(c,pos,k,Rect2(-7,-5,14,10),mid)
		pixel(c,pos,k,Rect2(-5,-4,10,2),hi)
		pixel(c,pos,k,Rect2(-2,-11,4,9),dark)
		pixel(c,pos,k,Rect2(-1,-11,2,8),hi)
		pixel(c,pos,k,Rect2(-7,5,5,4),low)
		pixel(c,pos,k,Rect2(2,5,5,4),low)
		pixel(c,pos,k,Rect2(-7,7,4,1),gleam)
		pixel(c,pos,k,Rect2(3,7,4,1),gleam)
	elif key=="helicopters":
		# Abstract floating sprite, broad light rotor cross and diamond body.
		pixel(c,pos,k,Rect2(-4,-7,8,12),dark)
		pixel(c,pos,k,Rect2(-3,-9,6,12),mid)
		pixel(c,pos,k,Rect2(-2,-7,4,3),hi)
		pixel(c,pos,k,Rect2(-1,3,2,8),low)
		pixel(c,pos,k,Rect2(-5,9,10,2),hi)
		pixel(c,pos,k,Rect2(-12,-2,24,2),gleam)
		pixel(c,pos,k,Rect2(-1,-4,2,6),hi)
	elif key=="aircraft":
		# Original arcade jet-shape token, not a real model.
		pixel(c,pos,k,Rect2(-2,-11,4,20),dark)
		pixel(c,pos,k,Rect2(-1,-12,2,19),hi)
		pixel(c,pos,k,Rect2(-5,-4,10,6),mid)
		pixel(c,pos,k,Rect2(-9,-1,18,4),mid)
		pixel(c,pos,k,Rect2(-12,2,24,2),hi)
		pixel(c,pos,k,Rect2(-5,7,10,3),low)
		pixel(c,pos,k,Rect2(-2,-7,4,2),gleam)
	else:
		# Taller transport silhouette with six squared side blocks,
		# distinct from the tank even at preview size.
		for sx in [-1,1]:
			var x=-8 if sx<0 else 5
			for y in [-6,-1,4]:
				pixel(c,pos,k,Rect2(x,y,3,3),dark)
				pixel(c,pos,k,Rect2(x+1,y+1,1,1),edge)
		pixel(c,pos,k,Rect2(-5,-8,10,16),dark)
		pixel(c,pos,k,Rect2(-6,-6,12,13),low)
		pixel(c,pos,k,Rect2(-4,-8,8,2),mid)
		pixel(c,pos,k,Rect2(-5,-6,10,10),mid)
		pixel(c,pos,k,Rect2(-4,-7,8,1),hi)
		# Cabin and centered deck hatch use a different visual language
		# from the tank's raised center.
		pixel(c,pos,k,Rect2(-4,-5,8,3),dark)
		pixel(c,pos,k,Rect2(-3,-5,6,1),gleam)
		pixel(c,pos,k,Rect2(-4,-1,8,5),low)
		pixel(c,pos,k,Rect2(-3,0,6,3),mid)
		pixel(c,pos,k,Rect2(-3,0,6,1),hi)
		pixel(c,pos,k,Rect2(-2,2,4,1),edge)
		pixel(c,pos,k,Rect2(-4,5,8,2),dark)
		pixel(c,pos,k,Rect2(-4,5,2,1),hi)
		pixel(c,pos,k,Rect2(2,5,2,1),hi)

	# Level II has two bright identification squares and a brighter top stripe.
	if unit_level>=2:
		pixel(c,pos,k,Rect2(-4,-2,2,2),gleam)
		pixel(c,pos,k,Rect2(2,-2,2,2),gleam)
		pixel(c,pos,k,Rect2(-2,5,4,1),hi)

	if team==1 and face_team:
		c.draw_set_transform(Vector2.ZERO)

func setup(f,p):
	class_id=f.class_id
	level=f.level
	side=f.side
	facing=Vector2.UP if side==0 else Vector2.DOWN
	previous=p
	current=p
	position=p
	last_hp=f.hp
	queue_redraw()

func face(d):
	if d.length_squared()>0.000001:
		facing=d.normalized()

func select_clip():
	pass

func muzzle():
	return current

func sample(f,p,fired,winner):
	previous=current
	current=p
	if f.hp<=0:
		if state!="Death":
			state="Death"
			age=0
	elif fired:
		state="Shoot"
		flash=0.15
	elif f.hp<last_hp:
		state="Hit"
		flash=0.12
	elif winner==side:
		state="Victory"
	else:
		state="Walk" if not previous.is_equal_approx(current) else "Idle"
	last_hp=f.hp

func render(alpha,delta):
	age+=delta
	position=previous.lerp(current,alpha)
	rotation=facing.angle()+PI/2
	flash=maxf(0,flash-delta)
	modulate=Color(1.0,0.75,0.65,1.0) if flash>0 else Color.WHITE
	if state=="Death":
		modulate.a=clampf(1.0-age*2.0,0,1)
	queue_redraw()

func _draw():
	draw_unit(self,Vector2.ZERO,class_id,side,0.85,level,false)
