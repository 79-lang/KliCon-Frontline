extends RefCounted
const ORDER=preload("../data/army.json")
static var ICONS=preload("art_catalog.gd").icons()
const NAMES=["Пехота","Танки","БТР","Артиллерия","Вертолёты","Самолёты"]

static func slot(i):
	return Rect2(23,402+176*i,200,164)

static func state(c,i):
	if i!=0:
		return "Locked"
	if c.blocked()!="":
		return "Unavailable"
	if c.source<0 and c.drag:
		return "Pressed" if c.finger.distance_to(c.origin)<15 else "Dragging"
	return "Normal"

static func draw(c):
	for i in ORDER.data.order.size():
		var id=ORDER.data.order[i]
		var p=slot(i).get_center()
		var mode=state(c,i)
		var locked=mode=="Locked"
		var disabled=mode=="Unavailable"
		var ink=Color("899caf") if locked or disabled else c.GOLD
		c.draw_circle(p,74,Color("09182b"))
		c.draw_circle(p,70,Color("1c3349") if not disabled else Color("282f38"))
		c.draw_arc(p,71,0,TAU,72,ink,5,true)
		if mode=="Dragging":
			c.draw_arc(p,80,0,TAU,72,c.GOLD,4,true)
		if not locked and not disabled:
			c.draw_circle(p,66,c.GOLD)
			ink=Color("081629")
			if mode=="Pressed": p.y+=4
		var q=p-Vector2(0,10)
		icon(c,q,i,ink)
		var badge=p+Vector2(46,48)
		c.draw_circle(badge,29,Color("071525"))
		c.draw_arc(badge,27,0,TAU,40,c.GOLD if not locked else ink,3,true)
		if locked:
			c.lock(badge)
		else:
			c.label(badge.x-26,badge.y+12,52,str(c.progress.levels[id]),37,c.WHITE)
			if disabled:
				c.draw_line(p+Vector2(-45,-47),p+Vector2(44,37),c.RED,6)

static func icon(c,q,i,ink):
	var id=ORDER.data.order[i]
	if ICONS.has(id):
		c.draw_texture_rect(ICONS[id],Rect2(q-Vector2(49,49),Vector2(98,98)),false,ink)
	else:
		symbol(c,q,i,ink)

static func symbol(c,p,i,k):
	if i<=2:
		c.draw_rect(Rect2(p+Vector2(-42,-7),Vector2(84,23)),k)
		c.draw_rect(Rect2(p+Vector2(-24,-23),Vector2(43,16)),k)
		if i==1:
			c.draw_line(p-Vector2(0,18),p+Vector2(47,-26),k,8)
			c.draw_line(p+Vector2(-35,25),p+Vector2(35,25),k,11)
		else:
			for x in [-30,-10,10,30]:
				c.draw_circle(p+Vector2(x,24),8,k)
	elif i==3:
		c.draw_line(p-Vector2(18,0),p+Vector2(39,-36),k,12)
		c.draw_line(p,p+Vector2(38,26),k,8)
		c.draw_circle(p+Vector2(-17,12),20,k)
		c.draw_circle(p+Vector2(-17,12),8,c.INK)
	elif i==4:
		c.draw_line(p+Vector2(-41,-26),p+Vector2(41,-26),k,6)
		c.draw_line(p-Vector2(0,26),p,k,6)
		c.draw_circle(p+Vector2(8,3),21,k)
		c.draw_line(p,p+Vector2(-48,-10),k,9)
		c.draw_line(p+Vector2(-21,30),p+Vector2(32,30),k,5)
	else:
		var poly=PackedVector2Array()
		for v in [Vector2(0,-44),Vector2(10,-12),Vector2(46,7),Vector2(46,16),Vector2(9,8),Vector2(6,28),Vector2(19,39),Vector2(-19,39),Vector2(-6,28),Vector2(-9,8),Vector2(-46,16),Vector2(-46,7),Vector2(-10,-12)]:
			poly.append(p+v)
		c.draw_colored_polygon(poly,k)
