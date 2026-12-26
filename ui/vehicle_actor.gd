extends Node2D
# Original symbolic prototype visuals, not real vehicle models.
var previous:Vector2
var current:Vector2
var class_id="tanks"
var side=0
var state="Idle"
var facing=Vector2.RIGHT
var intensity=1.0
var last_hp=0.0
var flash=0.0
var age=0.0

static func draw_unit(c,pos,key,team,size):
	var tint=Color("65bbef") if team==0 else Color("ed8273")
	var dim=Color("1c2a3a")
	var w=Vector2(80,48)*size
	c.draw_rect(Rect2(pos-w/2,w),dim)
	c.draw_rect(Rect2(pos-w/2,w),tint,false,3*size)
	if key=="tanks":
		for sign_x in [-1,1]:
			c.draw_rect(Rect2(pos+Vector2(sign_x*31-7,-23)*size,Vector2(14,46)*size),Color("0c1620"))
		c.draw_rect(Rect2(pos-Vector2(19,15)*size,Vector2(38,30)*size),tint)
		c.draw_rect(Rect2(pos-Vector2(5,26)*size,Vector2(10,20)*size),tint)
	else:
		for sign_x in [-1,1]:
			for y in [-17,0,17]:
				c.draw_circle(pos+Vector2(sign_x*32,y)*size,6*size,Color("0c1620"))
		c.draw_rect(Rect2(pos-Vector2(24,18)*size,Vector2(48,36)*size),tint)
		c.draw_rect(Rect2(pos-Vector2(16,13)*size,Vector2(32,9)*size),dim)
		c.draw_line(pos-Vector2(17,-4)*size,pos+Vector2(17,4)*size,dim,2*size)
		
func setup(f,p):
	class_id=f.class_id
	side=f.side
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
	draw_unit(self,Vector2.ZERO,class_id,side,0.85)
