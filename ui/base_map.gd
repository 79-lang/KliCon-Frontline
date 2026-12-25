extends RefCounted
const BACKGROUND=preload("../art/day.png")
const HUD=preload("../art/hud.png")
# Coordinates in 1080 x 1920 design space. Icon and building share one action.
const AREAS={
 "Watchtower":[Rect2(110,306,278,451),Rect2(174,757,150,108)],
 "Medical Tent":[Rect2(52,1072,298,213),Rect2(128,957,120,115)],
 "Headquarters":[Rect2(370,1046,319,198),Rect2(464,930,131,116)],
 "Ammunition Warehouse":[Rect2(695,1065,349,271),Rect2(784,949,130,116)],
 "Vehicle Garage":[Rect2(232,1345,669,354),Rect2(490,1246,121,99)],
 "Tank":[Rect2(357,785,390,144)],
 "Settings":[Rect2(925,0,155,125)]
}
const TEXT={
 "Watchtower":["Сторожевая вышка","Наблюдательный пост у въезда.\nОтсюда видна дорога через каньон."],
 "Medical Tent":["Медицинская палатка","Полевой медпункт гарнизона.\nЛечение пока недоступно."],
 "Headquarters":["Штаб","Командный пункт базы.\nПовышение штаба доступно в Development."],
 "Ammunition Warehouse":["Склад боеприпасов","Здесь хранятся боеприпасы гарнизона.\nУправление запасами пока закрыто."],
 "Vehicle Garage":["Гараж","Здесь обслуживают технику базы.\nРемонт пока недоступен."],
 "Tank":["Танк","Бронетехника гарнизона.\nВ тестовых волнах участвует пехота."],
 "Settings":["Настройки","Параметры игры пока недоступны.\nВолны и расстановка сохраняются автоматически."]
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
		var asset=parts[key]
		var node
		if asset is PackedScene:
			node=asset.instantiate()
		else:
			node=Sprite2D.new()
			node.texture=asset
		node.position=AREAS[key][0].get_center()
		parent.add_child(node)

static func draw_base(c,key):
	c.draw_texture_rect(BACKGROUND,Rect2(0,0,1080,1920),false)
	var region=Rect2(0,0,1080,1730)
	c.draw_texture_rect_region(HUD,region,region)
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
