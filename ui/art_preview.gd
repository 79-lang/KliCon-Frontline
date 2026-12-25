extends RefCounted
const B=preload("res://art/optional/preview/Blue_NE_96.png")
const WOODS=preload("res://art/forest.png")
const DEPLOYMENT_FRAME=55.3
const BATTLE_FRAME=41.216
const SPACING=52.0

# A static art decision preview, not replacement animation or battle simulation.
static func formation_rects(center,frame):
	var out=[]
	for y in 2:
		for x in 3:
			var p=center+Vector2(x-1.0,y-0.5)*SPACING
			out.append(Rect2(p-Vector2.ONE*frame/2,Vector2.ONE*frame))
	return out

static func draw_group(c,tex,center,frame):
	var cell=Rect2(center-Vector2(87,87),Vector2(174,174))
	c.draw_rect(cell,Color("254f6970"))
	c.draw_rect(cell,Color("70d5ff"),false,3)
	for box in formation_rects(center,frame):
		c.draw_texture_rect(tex,box,false)

static func draw_screen(c,full):
	c.draw_texture_rect(WOODS,full,false)
	c.strip(0,156)
	c.label(0,114,200,"‹",108,c.GOLD)
	c.label(190,101,850,"ВИЗУАЛЬНЫЙ ТЕСТ ПЕХОТЫ",47)
	var a=c.View.Actor.BANKS[0].get_frame_texture("Idle",0)
	c.panel(Rect2(48,190,984,150),Color("09182be8"),Color("435e78"))
	c.label(48,250,984,"Два кадра • одна клетка • прежний масштаб",37,c.WHITE)
	c.label(48,305,984,"Статический образец, анимации не заменены",32,c.BLUE)
	c.label(70,406,400,"ТЕКУЩИЙ",42,c.WHITE)
	c.label(610,406,400,"DETAILED B",42,c.GOLD)
	c.label(70,465,400,"64 × 64",34,c.BLUE)
	c.label(610,465,400,"96 × 96",34,c.BLUE)

	c.label(48,535,984,"РАССТАНОВКА • РАМКА 55,3 PX",36,c.GOLD)
	draw_group(c,a,Vector2(270,650),DEPLOYMENT_FRAME)
	draw_group(c,B,Vector2(810,650),DEPLOYMENT_FRAME)

	c.label(48,854,984,"БОЙ • РАМКА 41,2 PX",36,c.GOLD)
	draw_group(c,a,Vector2(270,970),BATTLE_FRAME)
	draw_group(c,B,Vector2(810,970),BATTLE_FRAME)

	c.label(48,1184,984,"УВЕЛИЧЕННЫЙ КАДР • 4×",36,c.GOLD)
	var frame=BATTLE_FRAME*4
	for pair in [[a,Vector2(270,1370)],[B,Vector2(810,1370)]]:
		c.panel(Rect2(pair[1]-Vector2(118,118),Vector2(236,236)),Color("09182bd9"),Color("435e78"))
		c.draw_texture_rect(pair[0],Rect2(pair[1]-Vector2.ONE*frame/2,Vector2.ONE*frame),false)

	c.panel(Rect2(48,1540,984,235),Color("09182be8"),Color("435e78"))
	c.label(64,1610,952,"Обе группы: шесть фигур, 3+3",42,c.WHITE)
	c.label(64,1675,952,"Новый образец — кандидат UI/UX B",36,c.GOLD)
	c.label(64,1733,952,"Оцени силуэт, цвета и читаемость на телефоне",30,c.BLUE)
