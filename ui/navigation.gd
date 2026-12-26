extends RefCounted
const Service=preload("../combat/upgrades.gd")
const TABS=["Upgrades","Development","Base","Frontline"]
const TAB_WIDTH=270.0
const BAR=Rect2(0,1740,1080,180)
const ICONS={
	"Upgrades":preload("res://art/living/icons/Upgrades.png"),
	"Development":preload("res://art/living/icons/Development.png"),
	"Base":preload("res://art/living/icons/Base.png"),
	"Frontline":preload("res://art/living/icons/Frontline.png"),
	"World":preload("res://art/living/icons/World.png"),
	"Settings":preload("res://art/living/icons/Settings.png"),
	"Currency":preload("res://art/living/icons/Currency.png"),
	"Army Capacity":preload("res://art/living/icons/ArmyCapacity.png"),
	"Locked":preload("res://art/living/icons/Locked.png"),
	"Medical":preload("res://art/living/icons/Medical.png"),
	"Headquarters":preload("res://art/living/icons/Headquarters.png"),
	"Ammunition":preload("res://art/living/icons/Ammunition.png"),
	"Garage":preload("res://art/living/icons/Garage.png"),
	"Infantry":preload("res://art/living/icons/Infantry.png")
}
static func hit(p,offset=0.0):
	return TABS[int(p.x/TAB_WIDTH)] if Rect2(BAR.position+Vector2(0,offset),BAR.size).has_point(p) else ""

static func tab_center(key,offset=0.0):
	var i=TABS.find(key)
	return Vector2((i+0.5)*TAB_WIDTH,BAR.get_center().y+offset) if i>=0 else Vector2(-1,-1)

# Pure status indicators: they never purchase, unlock, or change the hit area.
static func badge(c,key):
	match key:
		"Upgrades":
			for class_key in ["infantry","tanks","apc"]:
				var offer=Service.quote(c.progress,c.r,class_key)
				if not offer.is_empty() and offer.eligible and offer.affordable:
					return "↑"
			return ""
		"Development":
			var offer=Service.hq_quote(c.progress)
			return "↑" if not offer.is_empty() and offer.affordable else ""
		"Frontline":
			return ""
	return ""

static func draw_bar(c,active,pressed,offset=0.0):
	c.draw_rect(Rect2(BAR.position+Vector2(0,offset),BAR.size),Color("0b172a"))
	c.draw_rect(Rect2(0,1740+offset,1080,4),c.GOLD)
	for i in TABS.size():
		var key=TABS[i]
		var x=TAB_WIDTH*i
		var current=active==key
		var locked=false
		var ink=Color("0b172a") if current else (Color("ccd4df") if locked else c.WHITE)
		if current or pressed==key:
			var style=StyleBoxFlat.new()
			style.set_corner_radius_all(22)
			style.bg_color=c.GOLD if current else Color("344662")
			c.draw_style_box(style,Rect2(x+7,1754+offset,TAB_WIDTH-14,154))
		var p=Vector2(x+TAB_WIDTH/2,1805+offset+(4 if pressed==key else 0))
		if ICONS.has(key):
			c.draw_texture_rect(ICONS[key],Rect2(p-Vector2(45,45),Vector2(90,90)),false,ink)
		else:
			icon(c,p,i,ink)
		if locked:
			c.lock(Vector2(x+180,1789+offset))
		else:
			var status=badge(c,key)
			if status!="":
				var marker=StyleBoxFlat.new()
				marker.set_corner_radius_all(16)
				marker.set_border_width_all(3)
				marker.bg_color=c.GOLD if not current else Color("0b172a")
				marker.border_color=Color("0b172a") if not current else c.GOLD
				c.draw_style_box(marker,Rect2(x+TAB_WIDTH-59,1760+offset,45,40))
				c.label(x+TAB_WIDTH-59,1790+offset,45,status,25,Color("0b172a") if not current else c.GOLD)
		c.label(x,1890+offset,TAB_WIDTH,key,29 if i==1 else 34,ink)

static func icon(c,p,i,color):
	match i:
		0,2:
			var pts=[-36,0,0,-34,36,0,21,0,21,30,-21,30,-21,0]
			if i==2:
				pts=[-36,0,0,-34,36,0,25,0,25,30,8,30,8,6,-8,6,-8,30,-25,30,-25,0]
			var poly=PackedVector2Array()
			for j in range(0,pts.size(),2):
				poly.append(p+Vector2(pts[j],pts[j+1]))
			c.draw_colored_polygon(poly,color)
		1:
			for j in 3:
				c.draw_rect(Rect2(p.x-32+j*24,p.y+6-j*18,17,24+j*18),color)
		3:
			var path=PackedVector2Array()
			for a in [Vector2(0,-32),Vector2(31,-21),Vector2(25,10),Vector2(0,34),Vector2(-25,10),Vector2(-31,-21),Vector2(0,-32)]:
				path.append(a+p)
			c.draw_polyline(path,color,7,true)
		4:
			c.draw_arc(p,32,0,TAU,48,color,5,true)
			for j in 24:
				var t=TAU*j/24
				var u=TAU*(j+1)/24
				c.draw_line(p+Vector2(14*cos(t),32*sin(t)),p+Vector2(14*cos(u),32*sin(u)),color,4)
			c.draw_line(p-Vector2(32,0),p+Vector2(32,0),color,4)
