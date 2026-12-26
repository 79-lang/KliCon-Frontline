extends RefCounted
const BACKGROUND=preload("../art/day.png")
const HUD=preload("../art/hud.png")
# Only implemented facilities receive player-facing badges and hit targets.
# Other buildings remain part of the illustrated scenery, not empty menus.
const AREAS={
 "Headquarters":[Rect2(370,1046,319,198),Rect2(464,930,131,116)],
 "Settings":[Rect2(925,0,155,125)]
}
const MEDICAL_AREA=[Rect2(74,1090,265,185),Rect2(137,982,131,108)]
const WAREHOUSE_AREA=[Rect2(700,1050,335,300),Rect2(805,930,130,108)]
const GARAGE_AREA=[Rect2(245,1370,625,288),Rect2(480,1286,130,80)]
const TEXT={
 "Headquarters":["Штаб","Командный пункт базы."]
}

static func hit(p,profile=null):
	if profile!=null:
		for item in [["Medical",MEDICAL_AREA],["Warehouse",WAREHOUSE_AREA],["Garage",GARAGE_AREA]]:
			for box in item[1]:
				if box.has_point(p): return item[0]
	for key in AREAS:
		for box in AREAS[key]:
			if box.has_point(p):
				return key
	return ""

static func mount(parent,parts):
	# Supply a clean background before placing parts over embedded artwork.
	for key in parts:
		if not AREAS.has(key):
			continue
		var asset=parts[key]
		var node
		if asset is PackedScene:
			node=asset.instantiate()
		else:
			node=Sprite2D.new()
			node.texture=asset
		node.position=AREAS[key][0].get_center()
		parent.add_child(node)

# Original flat briefcase silhouette, shared with the development and HQ cards.
static func draw_briefcase(c,box,tint):
	var p=box.position
	var k=box.size
	var handle=Rect2(p+k*Vector2(0.34,0.12),k*Vector2(0.32,0.25))
	c.draw_rect(handle,tint,false,maxf(3,k.x*0.07))
	var body=Rect2(p+k*Vector2(0.09,0.29),k*Vector2(0.82,0.60))
	c.draw_rect(body,tint)
	c.draw_line(p+k*Vector2(0.09,0.51),p+k*Vector2(0.91,0.51),Color("0b172a"),maxf(2,k.x*0.035))
	c.draw_rect(Rect2(p+k*Vector2(0.44,0.46),k*Vector2(0.12,0.16)),Color("0b172a"))

static func growth_stage(level):
	return maxi(0,level-1)

# The approved HQ upgrade now visibly changes the illustrated base.
# These small original foreground details follow the roof perspective;
# no changed legacy background asset and no separate visual save state.
static func draw_hq_growth(c,level):
	if growth_stage(level)==0:
		return
	# Roof annex / new awning on the building's right edge.
	var roof=PackedVector2Array([Vector2(638,1067),Vector2(676,1058),Vector2(705,1072),Vector2(665,1084)])
	var front=PackedVector2Array([Vector2(638,1067),Vector2(665,1084),Vector2(665,1111),Vector2(638,1097)])
	var side=PackedVector2Array([Vector2(665,1084),Vector2(705,1072),Vector2(705,1097),Vector2(665,1111)])
	c.draw_colored_polygon(front,Color("958574"))
	c.draw_colored_polygon(side,Color("625b50"))
	c.draw_colored_polygon(roof,Color("c8b9a7"))
	for polygon in [front,side,roof]:
		var outline=polygon.duplicate()
		outline.append(outline[0])
		c.draw_polyline(outline,Color("352c29"),3,true)
	c.draw_line(Vector2(647,1080),Vector2(647,1095),Color("d3c3b1"),4)
	c.draw_line(Vector2(676,1086),Vector2(697,1080),Color("a8a08f"),4)
	# A pennant is a recognizable upgrade cue even on a small screen.
	c.draw_line(Vector2(630,1072),Vector2(630,982),Color("342e2a"),7,true)
	c.draw_line(Vector2(628,1065),Vector2(628,984),Color("dfd3b9"),2,true)
	var flag=PackedVector2Array([Vector2(632,984),Vector2(684,992),Vector2(671,1006),Vector2(684,1023),Vector2(632,1015)])
	c.draw_colored_polygon(flag,Color("25466d"))
	var edge=flag.duplicate()
	edge.append(edge[0])
	c.draw_polyline(edge,Color("302b2a"),3,true)
	c.draw_line(Vector2(639,998),Vector2(658,1003),Color("f1b54c"),5)
	c.draw_line(Vector2(658,1003),Vector2(639,1008),Color("f1b54c"),5)
	if level>=3:
		c.draw_rect(Rect2(594,1097,28,22),Color("7299a6"))
		c.draw_rect(Rect2(594,1097,28,22),Color("352c29"),false,3)
	if level>=4:
		c.draw_line(Vector2(678,1065),Vector2(678,1010),Color("352c29"),5)
		c.draw_line(Vector2(664,1026),Vector2(692,1026),Color("352c29"),4)

# Replace the downward baked emblem on the building's sign with the same
# abstract upward-facing rank marker as the HUD. Preserve the sign's frame.
static func draw_facade_rank(c):
	var sign=PackedVector2Array([Vector2(512,1146),Vector2(579,1156),Vector2(580,1224),Vector2(512,1217)])
	c.draw_colored_polygon(sign,Color("233a50"))
	preload("rank_badge.gd").draw(c,Rect2(518,1159,56,56),c.progress.rank_index(),Color("f1b54c"))

static func draw_hq_badge(c):
	var p=AREAS.Headquarters[1].get_center()
	var shape=PackedVector2Array([p+Vector2(-43,-46),p+Vector2(43,-46),p+Vector2(53,-36),p+Vector2(53,38),p+Vector2(13,38),p+Vector2(0,55),p+Vector2(-13,38),p+Vector2(-53,38),p+Vector2(-53,-36)])
	c.draw_colored_polygon(shape,Color("0b172a"))
	var edge=shape.duplicate()
	edge.append(edge[0])
	c.draw_polyline(edge,c.WHITE,4,true)
	draw_briefcase(c,Rect2(p-Vector2(37,40),Vector2(74,74)),c.GOLD)
	preload("rank_badge.gd").draw(c,Rect2(p+Vector2(39,-53),Vector2(62,62)),c.progress.rank_index(),c.GOLD)

static func draw_medical_icon(c,box,tint):
	var p=box.position
	var s=box.size
	c.draw_rect(Rect2(p+s*Vector2(0.37,0.13),s*Vector2(0.26,0.74)),tint)
	c.draw_rect(Rect2(p+s*Vector2(0.13,0.37),s*Vector2(0.74,0.26)),tint)

static func draw_medical_growth(c,level):
	if level==0: return
	var roof=PackedVector2Array([Vector2(282,1188),Vector2(319,1172),Vector2(349,1193),Vector2(313,1208)])
	var front=PackedVector2Array([Vector2(282,1188),Vector2(313,1208),Vector2(313,1251),Vector2(282,1235)])
	var side=PackedVector2Array([Vector2(313,1208),Vector2(349,1193),Vector2(349,1235),Vector2(313,1251)])
	c.draw_colored_polygon(front,Color("eee0c7"))
	c.draw_colored_polygon(side,Color("ad9a7e"))
	c.draw_colored_polygon(roof,Color("fde6c4"))
	for polygon in [roof,front,side]:
		var edge=polygon.duplicate()
		edge.append(edge[0])
		c.draw_polyline(edge,Color("594a40"),3,true)
	draw_medical_icon(c,Rect2(292,1206,18,22),Color("b54f45"))
	if level>=2:
		c.draw_rect(Rect2(95,1210,40,28),Color("86a6a5"))
		c.draw_rect(Rect2(95,1210,40,28),Color("3e504d"),false,3)
		c.draw_line(Vector2(95,1220),Vector2(135,1220),Color("3e504d"),3)
		draw_medical_icon(c,Rect2(105,1222,18,15),Color("fff3d7"))
		c.draw_rect(Rect2(137,1218,30,20),Color("c3b19b"))
		c.draw_rect(Rect2(137,1218,30,20),Color("594a40"),false,3)

static func draw_medical_badge(c):
	var p=MEDICAL_AREA[1].get_center()
	c.draw_circle(p,50,Color("0b172a"))
	c.draw_arc(p,50,0,TAU,40,c.WHITE,4,true)
	draw_medical_icon(c,Rect2(p-Vector2(35,35),Vector2(70,70)),c.GOLD if c.progress.logistics.wounded>0 else c.BLUE)
	var badge=Rect2(p+Vector2(-83,53),Vector2(166,40))
	c.draw_rect(badge,Color("0b172a"))
	var text=("HURT %d" if c.locale.language=="en" else "РАНЕНЫ %d")%c.progress.logistics.wounded
	c.label(badge.position.x,badge.end.y-9,badge.size.x,text,25,c.WHITE)

static func draw_logistics_badge(c,area,key):
	var p=area[1].get_center()
	var logistics=c.progress.logistics
	var unlocked=key!="Garage" or logistics.has_vehicles(c.progress)
	var amount=logistics.supplies if key=="Warehouse" else logistics.vehicle_readiness
	var maximum=logistics.supply_capacity() if key=="Warehouse" else 100
	var color=Color("86949d") if not unlocked else (c.BLUE if amount==maximum else c.GOLD)
	c.draw_circle(p,45,Color("0b172a"))
	c.draw_arc(p,45,0,TAU,40,c.WHITE,4,true)
	var box=Rect2(p-Vector2(28,28),Vector2(56,56))
	c.draw_rect(box.grow(-5),color,false,5)
	if key=="Warehouse":
		c.draw_line(box.position+Vector2(8,18),box.end-Vector2(8,38),color,4)
		c.draw_line(box.position+Vector2(28,8),box.end-Vector2(28,8),color,4)
	else:
		c.draw_line(box.position+Vector2(11,43),box.position+Vector2(43,11),color,8,true)
		c.draw_circle(box.position+Vector2(43,11),9,color)
	var badge=Rect2(p+Vector2(-85,47),Vector2(170,39))
	c.draw_rect(badge,Color("0b172a"))
	var text=("%d/%d"%[amount,maximum] if key=="Warehouse" else "%d%%"%amount) if unlocked else ("VEHICLE" if c.locale.language=="en" else "ТЕХНИКА")
	c.label(badge.position.x,badge.end.y-8,badge.size.x,text,25,color)

static func draw_logistics_growth(c):
	var l=c.progress.logistics
	# Small original storage crates and workshop awning details.
	if l.warehouse_level>=2:
		for pos in [Vector2(740,1266),Vector2(776,1279)]:
			var box=Rect2(pos,Vector2(35,30))
			c.draw_rect(box,Color("ad8458"))
			c.draw_rect(box,Color("493c31"),false,3)
			c.draw_line(box.position+Vector2(5,3),box.end-Vector2(4,3),Color("594737"),4)
	if l.garage_level>=2:
		var box=Rect2(828,1448,45,36)
		c.draw_rect(box,Color("7196a0"))
		c.draw_rect(box,Color("394d50"),false,3)
		c.draw_line(box.position+Vector2(22,3),box.end-Vector2(23,3),Color("c5d2ce"),3)

static func draw_readiness(c):
	var l=c.progress.logistics
	c.panel(Rect2(25,291,610,108),Color("0b172aea"),Color("485d72"))
	c.label(32,331,596,("Camp: %d/%d • Ready: %d" if c.locale.language=="en" else "Лагерь: %d/%d • Готовы: %d")%[l.personnel,l.personnel_capacity(c.progress.hq),l.ready_personnel()],33,c.WHITE)
	c.label(32,375,596,("Field: %d personnel • Ammo: %d/%d" if c.locale.language=="en" else "На поле: %d чел. • Боезапас: %d/%d")%[l.squad_personnel(c.team,c.r),l.supplies,l.supply_capacity()],29,c.BLUE)

static func draw_base(c,key):
	c.draw_texture_rect(BACKGROUND,Rect2(0,0,1080,1920),false)
	draw_hq_growth(c,c.progress.hq)
	# The texture has obsolete badge graphics baked into it. Only keep its header.
	var region=Rect2(0,0,1080,120)
	c.draw_texture_rect_region(HUD,region,region)
	c.draw_rect(Rect2(17,9,129,102),Color("0b172a"))
	preload("rank_badge.gd").draw(c,Rect2(39,24,74,74),c.progress.rank_index(),c.GOLD)
	draw_facade_rank(c)
	draw_hq_badge(c)
	draw_medical_growth(c,c.progress.medical)
	draw_logistics_growth(c)
	draw_medical_badge(c)
	draw_logistics_badge(c,WAREHOUSE_AREA,"Warehouse")
	draw_logistics_badge(c,GARAGE_AREA,"Garage")
	draw_readiness(c)
	for rect in [Rect2(293,12,216,94),Rect2(665,12,248,94)]:
		c.draw_rect(rect,Color("0b172a"))
	c.label(293,80,216,str(c.progress.coins),49)
	c.label(665,80,248,"%d/%d"%[c.progress.logistics.personnel,c.progress.logistics.personnel_capacity(c.progress.hq)],49)
	for name in ["Settings","Currency","Army Capacity"]:
		if c.Nav.ICONS.has(name):
			var center=Vector2({"Settings":1002,"Currency":245,"Army Capacity":601}[name],59)
			var box=Rect2(center-Vector2(49,49),Vector2(98,98))
			c.draw_rect(box,Color("0b172a"))
			c.draw_texture_rect(c.Nav.ICONS[name],box,false,c.GOLD)
	if AREAS.has(key) or key in ["Medical","Warehouse","Garage"]:
		var areas={"Medical":MEDICAL_AREA,"Warehouse":WAREHOUSE_AREA,"Garage":GARAGE_AREA}
		var box=areas.get(key,AREAS.get(key,[])).back().grow(-6)
		c.draw_rect(box,Color("ffcb6338"))
		for x in [box.position.x,box.end.x]:
			for y in [box.position.y,box.end.y]:
				var a=Vector2(x,y)
				c.draw_line(a,a+Vector2(signf(box.get_center().x-x)*25,0),c.GOLD,6)
				c.draw_line(a,a+Vector2(0,signf(box.get_center().y-y)*25),c.GOLD,6)
