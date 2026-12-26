extends RefCounted
const BACKGROUND=preload("../art/day.png")
const HUD=preload("../art/hud.png")
# Only implemented facilities receive player-facing badges and hit targets.
# Other buildings remain part of the illustrated scenery, not empty menus.
const AREAS={
 "Headquarters":[Rect2(370,1046,319,198),Rect2(464,930,131,116)],
 "Settings":[Rect2(925,0,155,125)]
}
const TEXT={
 "Headquarters":["Штаб","Командный пункт базы."]
}

static func hit(p):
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

static func draw_hq_badge(c):
	var p=AREAS.Headquarters[1].get_center()
	var shape=PackedVector2Array([p+Vector2(-43,-46),p+Vector2(43,-46),p+Vector2(53,-36),p+Vector2(53,38),p+Vector2(13,38),p+Vector2(0,55),p+Vector2(-13,38),p+Vector2(-53,38),p+Vector2(-53,-36)])
	c.draw_colored_polygon(shape,Color("0b172a"))
	var edge=shape.duplicate()
	edge.append(edge[0])
	c.draw_polyline(edge,c.WHITE,4,true)
	draw_briefcase(c,Rect2(p-Vector2(37,40),Vector2(74,74)),c.GOLD)

static func draw_base(c,key):
	c.draw_texture_rect(BACKGROUND,Rect2(0,0,1080,1920),false)
	draw_hq_growth(c,c.progress.hq)
	# The texture has obsolete badge graphics baked into it. Only keep its header.
	var region=Rect2(0,0,1080,120)
	c.draw_texture_rect_region(HUD,region,region)
	draw_hq_badge(c)
	for rect in [Rect2(293,12,216,94),Rect2(665,12,248,94)]:
		c.draw_rect(rect,Color("0b172a"))
	c.label(293,80,216,str(c.progress.coins),49)
	c.label(665,80,248,"%d/%d"%[c.team.size(),c.capacity()],49)
	for name in ["Settings","Currency","Army Capacity"]:
		if c.Nav.ICONS.has(name):
			var center=Vector2({"Settings":1002,"Currency":245,"Army Capacity":601}[name],59)
			var box=Rect2(center-Vector2(49,49),Vector2(98,98))
			c.draw_rect(box,Color("0b172a"))
			c.draw_texture_rect(c.Nav.ICONS[name],box,false,c.GOLD)
	if AREAS.has(key):
		var box=AREAS[key].back().grow(-6)
		c.draw_rect(box,Color("ffcb6338"))
		for x in [box.position.x,box.end.x]:
			for y in [box.position.y,box.end.y]:
				var a=Vector2(x,y)
				c.draw_line(a,a+Vector2(signf(box.get_center().x-x)*25,0),c.GOLD,6)
				c.draw_line(a,a+Vector2(0,signf(box.get_center().y-y)*25),c.GOLD,6)
