extends RefCounted
const Rail=preload("unit_rail.gd")
const NOTE=["","Тяжёлая броня для передовой.","Перевозит и поддерживает пехоту.","Огонь по дальним целям.","Воздушная поддержка отрядов.","Удары с воздуха по наземным целям."]
const Map=preload("base_map.gd")
const CLOSE=Rect2(228,1125,624,126)
static func show_info(c,key):
	var info=Map.TEXT.get(key,[key,"Раздел пока недоступен."])
	c.draw_rect(Rect2(0,0,1080,1920),Color("01091490"))
	c.panel(Rect2(86,647,908,667),Color("0b192dfc"))
	var i=Rail.NAMES.find(key)
	if i>0:
		Rail.icon(c,Vector2(540,738),i,c.GOLD)
		c.label(86,864,908,key,58)
		c.label(86,966,908,NOTE[i],39)
		c.label(86,1053,908,"Класс пока недоступен",37,c.GOLD)
		c.button(CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)
		return
	c.label(86,745,908,key if key in Map.TEXT else "РАЗДЕЛ ЗАКРЫТ",32,c.GOLD)
	c.label(86,849,908,info[0],58)
	c.draw_line(Vector2(230,894),Vector2(850,894),Color("556681"),3)
	var y=985
	for line in info[1].split("\n"):
		c.label(86,y,908,line,37)
		y+=56
	c.button(CLOSE,"ЗАКРЫТЬ",c.GREEN,c.WHITE,40)
